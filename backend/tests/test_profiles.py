"""Profile isolation, legacy migration and receiver session ownership."""
from types import SimpleNamespace
from unittest.mock import Mock
import sqlite3
import pytest
from test_library import library, client
from app import watch_history as history, config
from app.database import connection
from app.scanner import scan_library
from app.main import get_movie

CONTROL={'X-Media-Control':'1'}
ROKU={'X-Media-Client':'roku'}

def add(client,name='Alex',avatar='ocean'):
    r=client.post('/api/profiles',json={'name':name,'avatar':avatar},headers=CONTROL)
    assert r.status_code==201,r.text
    return r.json()['id']

def prepare(library):
    for n in [1,2,3]:(library/f'Show.S01E{n:02}.mp4').write_bytes(b'fake')
    scan_library()
    with connection() as db:db.execute('UPDATE movies SET duration=1200')
    return [get_movie(i) for i in [1,2,3]]

def start(row,profile):return history.create(row,'test','roku',profile_id=profile)['session_id']

def test_profiles_crud_validation_and_compatibility(client):
    assert client.get('/api/profiles').json()==[dict(id=1,name='Home',avatar='ember')]
    assert client.post('/api/profiles',json=dict(name='No',avatar='ocean')).status_code==403
    assert client.post('/api/profiles',headers={**CONTROL,'Origin':'http://other.invalid'},json=dict(name='No')).status_code==403
    profile=add(client,' Alex ')
    assert client.put(f'/api/profiles/{profile}',headers=CONTROL,json=dict(name='Taylor',avatar='iris')).status_code==200
    assert client.post('/api/profiles',headers=CONTROL,json=dict(name='tAYLOR')).status_code==409
    for name in ['   ','a'*21,'line\nbreak']:
        assert client.post('/api/profiles',headers=CONTROL,json=dict(name=name)).status_code==422
    assert client.post('/api/profiles',headers=CONTROL,json=dict(name='Bad',avatar='../private')).status_code==422
    for i in range(4):add(client,'Member '+str(i))
    assert client.post('/api/profiles',headers=CONTROL,json=dict(name='Overflow')).status_code==409
    assert client.get('/api/history',headers={'X-Media-Profile':'99999'}).status_code==404
    for value in ['0','-1','abc','١','1234567890']:
        # HTTP headers cannot contain non-Latin-1 text.
        if value=='١':continue
        assert client.get('/api/history',headers={'X-Media-Profile':value}).status_code==400


def test_two_profiles_same_series_have_independent_resume_and_completion(client,library):
    rows=prepare(library);other=add(client)
    a=start(rows[0],1);b=start(rows[0],other)
    history.record(a,1,100,1200,'playing')
    history.record(b,1,700,1200,'playing')
    history.record(a,2,125,1200,'paused') # Older session in a DIFFERENT profile still owns its history.
    assert history.history(1)[0]['position']==125
    assert history.history(other)[0]['position']==700
    history.record(a,3,1175,1200,'stopped')
    home=client.get('/api/library/browse').json()[0]
    alex=client.get('/api/library/browse',headers={'X-Media-Profile':str(other)}).json()[0]
    assert home['resume_episode']['id']==rows[1]['id'] and home['resume_position']==0
    assert alex['resume_episode']['id']==rows[0]['id'] and alex['resume_position']==700
    assert history.create(rows[0],'other','roku',profile_id=1)['resume_position']==0
    assert history.create(rows[0],'other','roku',profile_id=other)['resume_position']==700
    history.initialize()
    assert history.history(other)[0]['position']==700


def test_session_is_bound_to_original_profile_even_if_request_header_changes(client,library):
    rows=prepare(library);other=add(client)
    sid=client.post('/api/playback/sessions',headers=ROKU,json=dict(movie_id=1,client_id='a',profile_id=other)).json()['session_id']
    r=client.post(f'/api/playback/sessions/{sid}/progress',headers={**ROKU,'X-Media-Profile':'1'},json=dict(sequence=1,position=200,duration=1200,state='playing'))
    assert r.status_code==200
    assert history.history(1)==[] and history.history(other)[0]['position']==200
    assert client.post('/api/playback/sessions',headers=ROKU,json=dict(movie_id=1,client_id='a',profile_id=999)).status_code==404


def test_legacy_history_migration_preserves_all_rows_once(client,library):
    rows=prepare(library)
    sid=start(rows[0],1);history.record(sid,1,340,1200,'playing')
    original=history.history()
    with connection() as db:
        db.execute('ALTER TABLE watch_history RENAME TO new_history')
        db.execute('CREATE TABLE watch_history(movie_id INTEGER PRIMARY KEY,position REAL,duration REAL,completed INTEGER,updated_at TEXT,signature TEXT,owner_version INTEGER)')
        db.execute('INSERT INTO watch_history SELECT movie_id,position,duration,completed,updated_at,signature,owner_version FROM new_history')
        db.execute('DROP TABLE new_history')
    history.initialize();history.initialize()
    assert history.history()==original
    other=add(client)
    assert history.history(other)==[]
    with connection() as db:
        assert db.execute('SELECT count(*) FROM watch_history').fetchone()[0]==len(original)
        assert db.execute('SELECT profile_id FROM playback_sessions WHERE id=?',(sid,)).fetchone()[0]==1


def test_cast_history_and_autoplay_keep_receiver_profile(client,library):
    from app.casting import CastManager
    from app import main
    rows=prepare(library);other=add(client)
    manager=CastManager();features=manager.features
    features.profile_id=other;features.current={'id':rows[0]['id']};features.next={'id':rows[1]['id']}
    status=SimpleNamespace(player_state='PLAYING',duration=1200,adjusted_current_time=500)
    manager.cast=SimpleNamespace(media_controller=SimpleNamespace(status=status))
    features.save(status)
    assert history.history(1)==[] and history.history(other)[0]['position']==500
    # Browser selection changes cannot reassign an existing server-owned session.
    features.profile_id=1
    status.adjusted_current_time=600
    features.save(status)
    assert history.history(1)==[] and history.history(other)[0]['position']==600
    features.profile_id=other
    manager.play_movie=Mock(return_value={})
    features.advance()
    assert manager.play_movie.call_args.kwargs['profile_id']==other


def test_cast_preparation_uses_selected_profiles_resume_position(client,library,monkeypatch):
    from app.casting import CastManager
    from app import cast_preparation
    rows=prepare(library);other=add(client)
    history.record(start(rows[0],1),1,100,1200,'playing')
    history.record(start(rows[0],other),1,450,1200,'playing')
    monkeypatch.setattr(cast_preparation,'decide',lambda *args:dict(delivery='direct',reason='test'))
    manager=CastManager();manager._play_movie=Mock(return_value={})
    pending=manager.play_movie(rows[0],intent='resume',profile_id=other)
    manager.preparation.thread.join(3)
    assert not manager.preparation.thread.is_alive()
    assert pending['profile_id']==other
    assert manager._play_movie.call_args.args[1]==450
    assert manager._play_movie.call_args.kwargs['profile_id']==other
    with connection() as db:
        assert db.execute("SELECT profile_id FROM playback_sessions WHERE client_type='cast'").fetchone()[0]==other


def test_cast_play_route_passes_profile_without_switching_existing_history(client,library,monkeypatch):
    from app import cast_api
    prepare(library);other=add(client)
    fake=Mock();fake.play_movie.return_value=dict(state='PREPARING')
    monkeypatch.setattr(cast_api,'manager',fake)
    assert client.post('/api/cast/play',headers=CONTROL,json=dict(movie_id=1,profile_id=other)).status_code==200
    assert fake.play_movie.call_args.kwargs['profile_id']==other
    assert client.post('/api/cast/play',headers=CONTROL,json=dict(movie_id=1,profile_id=99999)).status_code==404
