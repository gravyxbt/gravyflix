sub Main()
    m.top = {state:"playing",control:"",trickPlayBar:{visible:false},exitRequested:0}
    init()
    check(onKeyEvent("OK", true), "OK handled")
    check(m.top.control = "pause", "OK pauses playing video")
    m.top.state = "paused"
    onKeyEvent("OK", true)
    check(m.top.control = "pause", "Held OK does not immediately resume")
    onKeyEvent("OK", false)
    onKeyEvent("OK", true)
    check(m.top.control = "resume", "Second OK resumes")
    onKeyEvent("OK", false)
    m.top.state = "playing"
    onKeyEvent("play", true)
    check(m.top.control = "pause", "Play/Pause pauses")
    onKeyEvent("play", false)
    m.top.state = "paused"
    onKeyEvent("play", true)
    check(m.top.control = "resume", "Play/Pause resumes")
    onKeyEvent("play", false)
    m.top.control = ""
    onKeyEvent("pause", true)
    check(m.top.control = "", "Pause-only does not resume")
    onKeyEvent("pause", false)
    onKeyEvent("playonly", true)
    check(m.top.control = "resume", "Play-only resumes")
    onKeyEvent("playonly", false)
    m.top.state = "playing"
    m.top.control = ""
    onKeyEvent("playonly", true)
    check(m.top.control = "", "Play-only does not pause")
    check(onKeyEvent("back", true), "Video Back sends an explicit exit command")
    check(m.top.exitRequested = 1 and m.top.backHeld, "Back is delivered with the current button state")
    check(not onKeyEvent("back", false), "Back release does not send a second command")
    check(m.top.exitRequested = 1 and not m.top.backHeld, "Exactly one exit command per Back press")
    check(not onKeyEvent("right", true), "Native seeking preserved")
    check(not onKeyEvent("options", true), "Native Options preserved")
    ' Native seek confirmation must not be replaced with control=resume.
    init()
    m.top.state = "paused"
    m.top.control = ""
    m.top.trickPlayBar.visible = true
    check(not onKeyEvent("OK", true), "Timeline OK delegated to native seek handler")
    check(m.top.control = "", "Seek confirmation does not resume the old position")
    m.top.trickPlayBar.visible = false
    check(not onKeyEvent("OK", true), "Held confirmation remains native after bar hides")
    check(not onKeyEvent("OK", false), "Native seek receives matching key release")
    m.top.state = "playing"
    check(onKeyEvent("OK", true), "Normal OK restored after seek confirmation")
    check(m.top.control = "pause", "Normal playback can pause again")
    onKeyEvent("OK", false)
    m.top.state = "paused"
    m.top.control = ""
    m.top.trickPlayBar.visible = true
    check(not onKeyEvent("play", true), "Timeline Play/Pause delegated to native handler")
    check(m.top.control = "", "Timeline Play/Pause does not bypass pending seek")
    check(not onKeyEvent("play", false), "Native Play/Pause receives key release")
    m.top.trickPlayBar = invalid
    check(onKeyEvent("OK", true), "Missing timeline safely uses normal controls")
    check(m.top.control = "resume", "Normal paused playback resumes without timeline")
    ' Skip Intro is selected visually without stealing native player focus.
    init()
    m.top.state = "playing"
    m.top.position = 30
    m.top.duration = 1200
    m.top.enableTrickPlay = true
    m.top.intro = {start:30,end:65}
    m.top.trickPlayBar = {visible:false}
    m.skipIntro = {visible:false}
    m.skipTimer = {control:""}
    for each key in ["options", "replay", "left", "right", "fastforward", "rewind"]
        resetIntroControls()
        m.top.position = 15
        updateSkipIntro()
        check(not onKeyEvent(key,true) and not m.skipIntroUsed, "Cold-open " + key + " keeps the upcoming intro available")
        m.top.position = 30
        updateSkipIntro()
        check(not onKeyEvent(key,false) and m.skipIntro.visible, "Key-up cannot dismiss a newly available intro")
    end for
    resetIntroControls()
    updateSkipIntro()
    check(m.skipIntro.visible and m.skipTimer.control = "start", "Intro shows button and starts ten-second timer")
    m.top.position = 34
    m.top.state = "paused"
    updateSkipIntro()
    check(not m.skipIntro.visible and m.skipTimer.control = "stop", "A pause stops the intro clock")
    m.top.state = "playing"
    updateSkipIntro()
    check(m.skipIntro.visible and m.skipTimer.duration = 6, "Resume only uses the six seconds left in this intro window")
    m.nextUp = {visible:true}
    updateSkipIntro()
    check(not m.skipIntro.visible, "Only Up Next is drawn when it has OK priority")
    m.nextUp.visible = false
    updateSkipIntro()
    check(m.skipIntro.visible, "Dismissing Up Next restores an eligible intro action")
    m.nextUp = invalid
    m.top.control = ""
    check(onKeyEvent("OK", true), "Skip OK consumed")
    check(m.top.seek = 65 and m.top.control = "", "Skip seeks to marker without toggling pause")
    m.top.seek = 0
    onKeyEvent("OK", true)
    check(m.top.seek = 0, "Held Skip OK cannot trigger again")
    onKeyEvent("OK", false)
    onKeyEvent("OK", true)
    check(m.top.control = "pause", "Following OK returns to pause")
    onKeyEvent("OK", false)
    resetIntroControls()
    updateSkipIntro()
    m.top.control = ""
    m.top.seek = 0
    m.top.trickPlayBar.visible = true
    check(not onKeyEvent("OK",true), "Timeline confirmation takes priority over Skip Intro")
    check(m.top.seek = 0 and m.top.control = "", "Timeline is not overridden by intro seek")
    onKeyEvent("OK",false)
    m.top.trickPlayBar.visible = false
    expireSkipIntro()
    check(not m.skipIntro.visible and m.skipIntroUsed, "Button expires without skipping")
    resetIntroControls()
    m.top.position = 45
    updateSkipIntro()
    check(not m.skipIntro.visible, "Late seek into intro does not show expired window")
    m.top.position = 65
    updateSkipIntro()
    check(not m.skipIntro.visible, "End of intro hides button")
    resetIntroControls()
    m.top.position = 30
    updateSkipIntro()
    onKeyEvent("right",true)
    check(not m.skipIntro.visible, "Native seek dismisses button")

    resetIntroControls()
    m.top.enableTrickPlay = false
    updateSkipIntro()
    check(not m.skipIntro.visible and m.skipTimer.control = "stop", "A non-seekable video never advertises Skip intro")
    m.top.enableTrickPlay = true
    for each length in [64,65]
        m.top.duration = length
        updateSkipIntro()
        check(not m.skipIntro.visible, "A skip cannot target the end of the stream or a later time")
    end for
    m.top.duration = 0
    m.top.content = {length:60}
    updateSkipIntro()
    check(not m.skipIntro.visible, "Use the known content length until Video reports its own duration")
    m.top.duration = 1200
    updateSkipIntro()
    check(m.skipIntro.visible, "An eligible skip can appear once the duration is known")
    m.top.control = ""
    m.top.seek = 0
    m.top.enableTrickPlay = false
    check(onKeyEvent("OK",true) and m.top.control = "" and m.top.seek = 0 and not m.skipIntro.visible, "A late restriction cannot seek or turn Skip into Pause")
    onKeyEvent("OK",false)
    m.top.enableTrickPlay = true
    updateSkipIntro()
    m.top.duration = 50
    check(onKeyEvent("OK",true) and m.top.control = "" and m.top.seek = 0 and not m.skipIntro.visible, "A late runtime correction consumes a stale Skip click safely")
    onKeyEvent("OK",false)

    ' A visually selected countdown never takes focus from this player.
    init()
    m.top.state = "playing"
    m.top.control = ""
    m.top.exitRequested = 0
    m.top.trickPlayBar = {visible:false}
    m.nextUp = {visible:true,dismissed:0,activated:0,releasedFocus:0}
    check(onKeyEvent("back",true), "First Back dismisses the visible countdown in the Video handler")
    check(m.nextUp.dismissed = 1 and m.top.exitRequested = 0, "Countdown cancellation does not exit playback")
    m.nextUp.visible = false ' Controller hides it; no focus change is required.
    check(onKeyEvent("back",true) and m.top.exitRequested = 0, "Holding Back after countdown dismissal cannot exit the video")
    onKeyEvent("back",false)
    check(onKeyEvent("OK",true) and m.top.control = "pause", "OK can pause immediately after dismissal")
    onKeyEvent("OK",false)
    m.top.state = "paused"
    check(onKeyEvent("play",true) and m.top.control = "resume", "Play/Pause can resume after dismissal")
    onKeyEvent("play",false)
    check(not onKeyEvent("fastforward",true), "Fast-forward remains available after dismissal")
    check(not onKeyEvent("rewind",true), "Rewind remains available after dismissal")
    check(onKeyEvent("back",true) and m.top.exitRequested = 1, "Next Back can exit after dismissal")
    m.top.state = "playing"
    m.top.control = ""
    m.nextUp.visible = true
    check(onKeyEvent("OK",true) and m.nextUp.activated = 1, "Countdown OK starts next rather than pausing")
    onKeyEvent("OK",true)
    check(m.nextUp.activated = 1, "Held OK cannot activate next twice")
    onKeyEvent("OK",false)
    check(not onKeyEvent("right",true) and m.nextUp.releasedFocus = 1, "Seeking dismisses the visual countdown and remains native")
    check(not m.nextUp.visible, "The countdown retires before the timeline can appear")
    resetTransportKeys()
    m.nextUp.visible = true
    m.top.state = "playing"
    m.top.control = ""
    check(onKeyEvent("play",true) and m.top.control = "pause", "Pause still works while countdown is visible")
    check(m.nextUp.releasedFocus = 2, "Transport controls dismiss countdown without a focus handoff")
    resetTransportKeys()
    m.nextUp.visible = false
    m.top.control = ""
    check(onKeyEvent("OK",true) and m.top.control = "pause", "New title resets held keys so the first OK can pause")
    print "PASS: Video controls"
end sub

sub check(condition as boolean, message as string)
    if not condition
        print "FAIL: "; message
        stop
    end if
end sub
