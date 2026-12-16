sub Main()
    m.mode = "library"
    m.profileId = 1
    m.savedTitles = {}
    m.loading = true
    m.historyDirty = false
    m.fromShow = false
    m.historySessions = {"9":"current"}
    event = {GetData:completedResult}
    onHistorySaved(event)
    check(m.historyDirty, "A save during an in-flight browse queues another refresh")
    check(m.requested = invalid, "In-flight browse is not replaced")
    m.loading = false
    m.historySessions = {"9":"current"}
    onHistorySaved(event)
    check(not m.historyDirty and m.requested, "Acknowledged history refreshes cached shelves")
    m.mode = "details"
    m.fromShow = true
    m.selected = {id:9,resume_position:800,completed:false,duration:2400}
    m.play = {text:"Resume",SetFocus:recordFocus}
    m.restart = {visible:true,focused:true,HasFocus:hasButtonFocus}
    m.moreInfo = {}
    m.watchMeter = {visible:true}
    m.elapsed = {}
    m.timeLeft = {}
    m.titleStack = {}
    m.titleActions = {}
    m.titleCast = {text:""}
    m.movieInfo = {text:"The synopsis"}
    m.showBrowser = {CallFunc:patchEpisode}
    m.historySessions = {"9":"current"}
    onHistorySaved(event)
    check(m.selected.completed and m.selected.resume_position = 0 and m.play.text = "Play", "Finished title no longer offers Resume")
    check(not m.restart.visible and not m.watchMeter.visible and m.play.focused, "Restart loses focus safely before it disappears")
    check(m.moreInfo.translation[0] = 192 and m.showBrowser.progress.completed, "More info closes the gap and the row reflects completion")
    m.historySessions = {"9":"newer-replay", "8":"last-episode"}
    m.restart.focused = false
    m.historyDirty = false
    onHistorySaved({GetData:partialResult})
    check(m.selected.completed and m.targets.DoesExist("9"), "A partial save waits for the profile's current position")
    applyTitleProgress({id:9,completed:false,resume_position:600,duration:1800})
    check(m.selected.resume_position = 600 and m.selected.duration = 1800 and not m.selected.completed, "Saved progress updates the active title")
    check(m.restart.visible and m.play.text = "Resume" and m.timeLeft.text = "20m left", "Title actions and remaining time reflect partial playback")
    check(m.moreInfo.translation[0] = 424 and m.watchMeter.visible and Abs(m.elapsed.width - 310/3) < 1, "Time bar and actions fit a resumed movie")
    check(m.showBrowser.progress.resume_position = 600 and m.showBrowser.progress.id = 9, "Partial progress reaches the correct row")
    onHistorySaved({GetData:previousResult})
    check(m.showBrowser.progress.id = 8 and m.selected.resume_position = 600, "Late autoplay saves update their own row only")
    check(m.historySessions.Count() = 0, "Acknowledged sessions are released")
    m.historySessions = {"9":"replay-again"}
    m.historyDirty = false
    onHistorySaved(event)
    applyTitleProgress({id:9,completed:true,resume_position:0})
    check(not m.selected.completed and not m.historyDirty and m.play.text = "Resume", "Late older-session acknowledgement cannot complete a replay")
    m.profileId = 2
    m.historySessions = {"9":"current"}
    onHistorySaved(event)
    check(not m.historyDirty and m.historySessions.Count() = 1, "Late save from another profile does not refresh this profile")
    m.profileId = 1
    m.loading = true
    onHistorySaved({GetData:unconfirmedResult})
    check(m.historyDirty and m.play.text = "Resume" and m.selected.resume_position = 600, "Session that never played cannot erase an earlier resume point")
    print "PASS: History save acknowledgements"
end sub
function completedResult() as object
    return {profile_id:1,movie_id:9,completed:true,session_id:"current"}
end function
function partialResult() as object
    return {profile_id:1,movie_id:9,completed:false,session_id:"newer-replay"}
end function
function previousResult() as object
    return {profile_id:1,movie_id:8,completed:true,session_id:"last-episode"}
end function
function unconfirmedResult() as object
    return {profile_id:1,movie_id:9,completed:false,session_id:"current"}
end function
function hasButtonFocus() as boolean
    return m.focused
end function
sub recordFocus(focus as boolean)
    m.focused = focus
end sub
sub patchEpisode(name as string, saved as object)
    if name = "updateProgress" then m.progress = saved
end sub
sub loadMovies(rescan as boolean, preserve as boolean)
    m.targets = m.savedTitles
    m.savedTitles = {}
    m.requested = preserve
end sub
sub check(condition as boolean, message as string)
    if not condition then print "FAIL: "; message : stop
end sub
