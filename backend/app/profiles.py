"""LAN household profiles; preferences and history isolation, not authentication."""
import sqlite3
import unicodedata
from fastapi import APIRouter, Depends, HTTPException, Request
from pydantic import BaseModel, Field, field_validator, ConfigDict
from .database import connection

AVATARS = ("ember", "ocean", "iris", "forest", "sunset", "slate")
MAX_PROFILES = 6
router = APIRouter(prefix="/api/profiles")

def initialize(db):
    db.execute("CREATE TABLE IF NOT EXISTS profiles (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, name_key TEXT UNIQUE NOT NULL, avatar TEXT NOT NULL)")
    db.execute("INSERT OR IGNORE INTO profiles(id,name,name_key,avatar) VALUES(1,'Home','home','ember')")

def require(profile_id, db=None):
    if db is None:
        with connection() as conn:return require(profile_id, conn)
    if not db.execute('SELECT 1 FROM profiles WHERE id=?',(profile_id,)).fetchone():
        raise HTTPException(404, 'Profile no longer exists. Choose another profile.')
    return profile_id

def request_profile(request: Request):
    value=request.headers.get('x-media-profile','1')
    if not value.isascii() or not value.isdecimal() or len(value)>9 or int(value)<1:
        raise HTTPException(400,'Invalid profile')
    return require(int(value))

def authorize(request: Request):
    if request.headers.get('x-media-control')!='1' and request.headers.get('x-media-client')!='roku':
        raise HTTPException(403,'Use Gravyflix to manage profiles.')
    origin=request.headers.get('origin')
    if origin and origin.rstrip('/')!=str(request.base_url).rstrip('/'):
        raise HTTPException(403,'Same-origin access required')

class ProfileInput(BaseModel):
    model_config=ConfigDict(extra='forbid')
    name: str = Field(min_length=1,max_length=20)
    avatar: str = 'ember'
    @field_validator('name')
    @classmethod
    def clean_name(cls,value):
        value=unicodedata.normalize('NFKC',value).strip()
        if not value or len(value)>20 or any(unicodedata.category(c).startswith('C') for c in value):
            raise ValueError('Use 1–20 visible characters for your name.')
        return value
    @field_validator('avatar')
    @classmethod
    def valid_avatar(cls,value):
        if value not in AVATARS:raise ValueError('Choose an available avatar.')
        return value

@router.get('')
def list_profiles():
    with connection() as db:
        return [dict(r) for r in db.execute('SELECT id,name,avatar FROM profiles ORDER BY id')]

@router.post('',dependencies=[Depends(authorize)],status_code=201)
def create_profile(body: ProfileInput):
    with connection() as db:
        db.execute('BEGIN IMMEDIATE')
        if db.execute('SELECT count(*) FROM profiles').fetchone()[0]>=MAX_PROFILES:
            raise HTTPException(409,'Your home can have up to six profiles.')
        try:
            cursor=db.execute('INSERT INTO profiles(name,name_key,avatar) VALUES(?,?,?)',(body.name,body.name.casefold(),body.avatar))
        except sqlite3.IntegrityError:raise HTTPException(409,'That profile name is already taken.') from None
        return dict(id=cursor.lastrowid,name=body.name,avatar=body.avatar)

@router.put('/{profile_id}',dependencies=[Depends(authorize)])
def update_profile(profile_id: int, body: ProfileInput):
    with connection() as db:
        require(profile_id,db)
        try:db.execute('UPDATE profiles SET name=?,name_key=?,avatar=? WHERE id=?',(body.name,body.name.casefold(),body.avatar,profile_id))
        except sqlite3.IntegrityError:raise HTTPException(409,'That profile name is already taken.') from None
    return dict(id=profile_id,name=body.name,avatar=body.avatar)
