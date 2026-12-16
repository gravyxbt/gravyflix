sub Main()
    m.top = {FindNode:findNode, SetFocus:recordFocus}
    m.audioControls = {}
    m.backHint = {}
    m.returnHint = "Back to search"
    for each kind in ["movie","episode"]
        m.mode = "video"
        m.selected = {kind:kind}
        m.video = {control:"",visible:true,state:"playing"}
        m.nextUp = {visible:true}
        m.queuedAutoplay = {id:7}
        m.autoplayCancelled = false
        m.nextItem = {id:7}
        m.playbackTask = {cancelled:false,UnobserveField:recordUnobserve}
        task = m.playbackTask
        m.prefetchTask = {cancelled:false}
        speculative = m.prefetchTask
        m.details = {visible:false}
        m.titleActions = {visible:false}
        m.play = {SetFocus:recordFocus}
        m.movieInfo = {font:{uri:"pkg:/fonts/DM-Sans.ttf"}}
        m.detailsInfo = "Мир на рассвете"
        m.historyEnded = false
        m.loading = true
        check(onKeyEvent("back",true), "Scene Back fallback exits playback")
        check(m.mode = "details" and m.details.visible and not m.video.visible, "Back returns to title details for " + kind)
        check(m.video.control = "stop" and m.historyEnded, "Playback stops and progress is recorded")
        check(m.autoplayCancelled and m.queuedAutoplay = invalid and not m.nextUp.visible, "Countdown and queued autoplay are cancelled")
        check(task.cancelled and speculative.cancelled and m.playbackTask = invalid and m.prefetchTask = invalid, "Preparation tasks are released")
        check(m.play.focused and m.titleActions.visible, "Title page receives remote focus")
        check(onKeyEvent("back",true) and m.mode = "details", "Holding Back across a playback exit stops at the title")
        check(onKeyEvent("back",false) and not m.returnBackHeld, "Scene fallback releases the Back guard")
        check(m.movieInfo.text = m.detailsInfo and m.movieInfo.font.uri = "pkg:/fonts/DejaVuSans.ttf", "Restored synopsis uses a font with the title's script")
        m.video.state = "finished"
        onVideoState()
        check(m.mode = "details", "Late finished event cannot reopen autoplay")
    end for
    m.mode = "transition"
    m.queuedAutoplay = {id:8}
    m.video.backHeld = true
    exitPlayback()
    check(m.mode = "details" and m.queuedAutoplay = invalid, "Exit cancels an autoplay handoff too")
    check(onKeyEvent("back",true) and m.mode = "details", "Back repeats from a Video exit notification stay on the title")
    check(onKeyEvent("back",false) and not m.returnBackHeld, "The title receives a late Back release")
    m.mode = "video"
    m.video.backHeld = false
    exitPlayback()
    check(not m.returnBackHeld, "An early release in Video cannot consume the next Back on the title")
    m.video.state = "stopped"
    onVideoState()
    check(m.mode = "details", "Late stopped event cannot launch the queued title")
    showPlaybackPreparation()
    check(m.mode = "preparing" and not m.audioControls.visible and not m.titleActions.visible, "Preparation hides unavailable playback actions")
    check(m.backHint.text = "Back to cancel" and m.top.focused, "Preparation has a single, accurate Back destination")
    task = {cancelled:false,UnobserveField:recordUnobserve}
    m.playbackTask = task
    check(onKeyEvent("back",true) and task.cancelled and m.mode = "details", "The initial Back cancels preparation immediately")
    check(m.backHint.text = "Back to search" and m.audioControls.visible and m.titleActions.visible, "Cancellation restores the title's original hints")
    check(onKeyEvent("back",true) and m.mode = "details", "Holding Back after cancellation cannot leave the title")
    check(onKeyEvent("back",false) and not m.returnBackHeld, "Release restores normal title navigation")
    m.mode = "video"
    m.autoplayCancelled = false
    m.nextItem = {id:8}
    m.nextUp.visible = false
    m.video.state = "finished"
    m.autoCount = 0
    onVideoState()
    check(m.mode = "details" and m.autoCount = 0, "Finishing with controls covering Up Next never starts an unseen title")
    m.mode = "video"
    m.nextUp.visible = true
    onVideoState()
    check(m.autoCount = 1, "A visible Up Next still starts automatically at the end")
    print "PASS: Playback exit and autoplay cancellation"
end sub
sub requestAutoplay()
    m.autoCount++
end sub
sub endHistory(state as string)
    if m.mode <> "details" then print "FAIL: stop race was not guarded" : stop
    m.historyEnded = true
end sub
sub historyState(state as string)
end sub
sub hideNextUp()
    m.nextUp.visible = false
end sub
sub stopNextEpisodePreparation()
    if m.prefetchTask <> invalid then m.prefetchTask.cancelled = true
    m.prefetchTask = invalid
end sub
function findNode(id as string) as object
    return {visible:false}
end function
sub recordFocus(flag as boolean)
    m.focused = flag
end sub
sub recordUnobserve(field as string)
end sub
sub check(condition as boolean, message as string)
    if not condition then print "FAIL: "; message : stop
end sub
