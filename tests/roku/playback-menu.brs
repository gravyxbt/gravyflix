sub Main()
    m.focus = {id:"play",moves:0}
    m.top = {id:"scene",focus:m.focus,SetFocus:recordModeFocus,FindNode:findModeHint,hint:{}}
    m.movieTitle = {text:"Night Service"}
    m.playbackMenu = {visible:false}
    m.play = modeAction("play")
    m.restart = modeAction("restart")
    m.moreInfo = modeAction("moreInfo")
    m.infoBody = modeAction("reader")
    m.audioOriginal = true
    m.compatibleRetry = false
    m.mode = "details"
    openWithOptions()
    check(m.playbackMenu.cursor = 2 and m.playbackMenu.model.items[2].checked, "Original is highlighted and checked on entry")
    check(onKeyEvent("OK",false) and m.playbackMenu.visible, "A stray release cannot accept a choice")
    closeWithHold("OK","play")
    check(m.audioOriginal and not m.compatibleRetry, "OK without movement preserves Original")
    check(not onKeyEvent("OK",false), "After closing, ordinary title key releases are unhandled")

    m.retryUsed = true
    for each key in ["back","left","options"]
        m.restart.SetFocus(true)
        openWithOptions()
        check(onKeyEvent("down",true) and m.playbackMenu.cursor = 2, "Down stops at the last row")
        onKeyEvent("down",false)
        check(onKeyEvent("up",true) and m.playbackMenu.cursor = 1 and m.audioOriginal, "Pointing to Compatible does not commit it")
        onKeyEvent("up",false)
        closeWithHold(key,"restart")
        check(m.mode = "details" and m.audioOriginal and m.retryUsed, "Cancel keeps the title and playback policy intact")
    end for
    check(onKeyEvent("left",true) and m.titleKey = "left", "A fresh Left navigates the title immediately after closing")
    onKeyEvent("left",false)
    openWithOptions()
    m.restart.visible = false
    closeWithHold("back","play")

    m.moreInfo.SetFocus(true)
    openWithOptions()
    closeWithHold("options","moreInfo")
    m.mode = "info"
    m.infoBody.SetFocus(true)
    openWithOptions()
    onKeyEvent("up",true)
    onKeyEvent("up",false)
    closeWithHold("OK","reader")
    check(m.compatibleRetry and not m.audioOriginal and not m.retryUsed, "Compatible maps to the existing playback plan")
    check(m.mode = "info" and Instr(1,m.top.hint.text,"Compatible") > 0, "Selecting restores the reader and updates the action hint")
    openWithOptions()
    check(m.playbackMenu.cursor = 1 and m.playbackMenu.model.items[1].checked, "Reopening highlights the last selection")
    onKeyEvent("up",true)
    onKeyEvent("up",true)
    onKeyEvent("up",false)
    check(m.playbackMenu.cursor = 0, "Held Up stops at the first mode")
    onKeyEvent("down",true)
    onKeyEvent("down",true)
    onKeyEvent("down",false)
    check(m.playbackMenu.cursor = 2, "Held Down advances through the choices")
    onKeyEvent("up",true)
    onKeyEvent("up",true)
    onKeyEvent("up",false)
    closeWithHold("OK","reader")
    check(not m.compatibleRetry and not m.audioOriginal, "Automatic clears overrides")
    for each key in ["OK", "back"]
        m.mode = "info"
        m.infoBody.SetFocus(true)
        m.readerOpenClock = CreateObject("roTimespan")
        for i = 1 to 3
            check(onKeyEvent("OK", true) and m.infoBody.HasFocus(), "Opening repeats cannot arm an immediate close")
        end for
        check(onKeyEvent("OK", false) and m.mode = "info", "Releasing the opener does not close More info")
        for i = 1 to 3
            check(onKeyEvent(key, true) and m.infoBody.HasFocus(), "The reader keeps focus throughout a held key")
        end for
        check(onKeyEvent(key, false) and m.mode = "details" and m.moreInfo.HasFocus(), "Release returns once to More info")
    end for
    m.mode = "info"
    m.infoBody.SetFocus(true)
    m.readerOpenClock = {TotalMilliseconds:elapsedSinceNativeOpen}
    check(onKeyEvent("OK",true) and onKeyEvent("OK",false) and m.mode = "details", "A native Button that consumed the release cannot swallow a later OK")
    print "PASS: Playback mode menu"
end sub

function elapsedSinceNativeOpen() as integer
    return 1200
end function

sub closeTitleInfo()
    m.mode = "details"
    m.moreInfo.SetFocus(true)
end sub

sub openWithOptions()
    moves = m.focus.moves
    for i = 1 to 4
        check(onKeyEvent("options",true) and m.playbackMenu.visible, "Options opens once and stays open through repeats")
    end for
    check(onKeyEvent("options",false) and m.playbackMenu.visible, "Releasing the opener cannot close the menu")
    check(m.focus.id = "scene" and m.focus.moves = moves + 1, "Opening transfers focus to the scene exactly once")
end sub

sub closeWithHold(key as string, opener as string)
    moves = m.focus.moves
    original = m.audioOriginal
    compatible = m.compatibleRetry
    for i = 1 to 4
        check(onKeyEvent(key,true) and m.playbackMenu.visible, "The menu consumes every held " + key + " event")
    end for
    check(onKeyEvent("up",false) and m.playbackMenu.visible, "A different key release cannot close the picker")
    check(m.focus.id = "scene" and m.focus.moves = moves, "Focus remains with the scene until " + key + " release")
    check(m.audioOriginal = original and m.compatibleRetry = compatible, "The requested mode is not committed early")
    check(onKeyEvent(key,false) and not m.playbackMenu.visible, "Matching release closes the picker")
    check(m.focus.id = opener and m.focus.moves = moves + 1, "Restore focus once to " + opener)
end sub

function moveTitleFocus(key as string) as boolean
    m.titleKey = key
    return true
end function
function modeAction(id as string) as object
    return {id:id,visible:true,focus:m.focus,HasFocus:modeHasFocus,SetFocus:recordModeFocus}
end function
function modeHasFocus() as boolean
    return m.focus.id = m.id
end function
sub recordModeFocus(flag as boolean)
    if flag
        m.focus.id = m.id
        m.focus.moves++
    end if
end sub
function findModeHint(id as string) as object
    return m.hint
end function
sub check(condition as boolean, message as string)
    if not condition then print "FAIL: "; message : stop
end sub
