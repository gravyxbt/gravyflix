sub initializeHistory()
    m.historyTask = invalid
    m.historyDirty = false
    m.historySessions = {}
    m.savedTitles = {}
    m.historyClock = CreateObject("roTimespan")
    m.historyPosition = 0
    m.historyDuration = 0
    m.video.ObserveField("position", "onHistoryPosition")
end sub

sub onRestart()
    m.launchIntent = "restart"
    m.fallbackResume = 0
    onPlay()
end sub

sub beginHistory(plan as object)
    m.resumePending = 0
    if plan.resume_position <> invalid then m.resumePending = plan.resume_position
    m.historyPosition = 0
    m.historyDuration = 0
    if m.selected.duration <> invalid then m.historyDuration = m.selected.duration
    m.historyClock.Mark()
    if plan.session_id = invalid then return
    m.historyTask = CreateObject("roSGNode", "HistoryTask")
    m.historyTask.baseUrl = ServerUrl()
    ' Autoplay can start the next episode before the last save is acknowledged.
    m.savedTitles.Delete(m.selected.id.ToStr())
    m.historySessions[m.selected.id.ToStr()] = plan.session_id
    m.historyTask.sessionId = plan.session_id
    m.historyTask.movieId = m.selected.id
    m.historyTask.profileId = m.profileId
    m.historyTask.ObserveField("saved", "onHistorySaved")
    m.historyTask.control = "RUN"
end sub

sub onHistoryPosition()
    if m.mode <> "video" then return
    previous = m.historyPosition
    m.historyPosition = m.video.position
    if m.video.duration > 0 then m.historyDuration = m.video.duration
    if m.historyClock.TotalSeconds() >= 15 or Abs(m.historyPosition - previous) > 8
        reportHistoryState(m.video.state)
    end if
end sub

sub historyState(state as string)
    if state = "playing" and m.resumePending <> invalid and m.resumePending > 0
        m.video.seek = m.resumePending
        m.historyPosition = m.resumePending
        m.resumePending = 0
    end if
    if state = "playing" or state = "paused" or state = "buffering"
        if m.video.duration > 0 then m.historyDuration = m.video.duration
        reportHistoryState(state)
    else if state = "finished" or state = "stopped" or state = "error"
        endHistory(state)
    end if
end sub

sub reportHistoryState(state as string)
    if m.historyTask = invalid then return
    if state <> "playing" and state <> "paused" and state <> "buffering" then return
    m.historyTask.snapshot = {position:m.historyPosition,duration:m.historyDuration,state:state}
    m.historyClock.Mark()
end sub

sub endHistory(state as string)
    if m.historyTask = invalid then return
    m.historyTask.snapshot = {position:m.historyPosition,duration:m.historyDuration,state:state}
    m.historyTask = invalid
end sub

sub onHistorySaved(event as object)
    saved = event.GetData()
    if saved.profile_id <> m.profileId then return
    key = saved.movie_id.ToStr()
    if m.historySessions[key] <> saved.session_id then return
    m.historySessions.Delete(key)
    m.historyDirty = true
    ' The server confirms completion immediately. For a partial save the
    ' position can belong to a newer device, so use the ordinary browse delta.
    if saved.completed = true then applyTitleProgress({id:saved.movie_id,completed:true,resume_position:0})
    m.savedTitles[key] = true
    refreshSavedTitles()
end sub

sub refreshSavedTitles()
    if not m.historyDirty or m.loading then return
    if m.mode = "library" or m.mode = "details" or m.mode = "info" or m.mode = "show"
        m.historyDirty = false
        loadMovies(false, true)
    end if
end sub

sub applyTitleProgress(saved as object)
    key = saved.id.ToStr()
    if m.historySessions.DoesExist(key) or m.savedTitles.DoesExist(key) then return
    if m.fromShow or m.mode = "show" then m.showBrowser.CallFunc("updateProgress", saved)
    if m.selected = invalid or m.mode = "library" or m.mode = "profiles" then return
    if saved.id <> m.selected.id then return
    m.selected.completed = saved.completed = true
    m.selected.resume_position = saved.resume_position
    if saved.duration <> invalid then m.selected.duration = saved.duration
    updateTitleProgress()
end sub
