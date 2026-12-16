' Stand in for the Video fields and deliver its change notifications explicitly.
sub Main()
    testPausedControls()
    testPeekAndSeek()
    testPausePreview()
    testHiddenPreview()
    testPausedOptions()
    testCaptionModes()
    testTrackChanges()
    testTemporaryPlayerStates()
    testOverlayPriority()
    testSuppressionCleanup()
    print "PASS: Player overlay"
end sub

sub playerFixture(mode = "On" as string)
    m.english = {TrackName:"WebVTT/EN", Language:"eng"}
    m.french = {TrackName:"WebVTT/FR", Language:"fra"}
    m.top = {
        state:"playing", control:"", controlsEnabled:true, enableUI:true, enableTrickPlay:true, exitRequested:0
        duration:0, position:900, content:{length:3600}, heading:{name:"Night Service"}
        trickPlayBar:{visible:false}, globalCaptionMode:mode, suppressCaptions:false
        availableSubtitleTracks:[m.english, m.french], currentSubtitleTrack:m.english.TrackName
        subtitleTrack:"", SetFocus:recordFocus
    }
    init()
    m.isTV = false
    m.nextUp = {visible:false, releasedFocus:0, activated:0, dismissed:0}
    m.transportBar = {visible:false}
    m.subtitleMenu = {visible:false, cursor:0}
    m.controlsTimer = {control:""}
    m.skipIntro = {visible:false}
    m.skipTimer = {}
    m.playerGuide = {calls:0,Say:recordTransportSpeech}
    resetIntroControls()
    resetPlayerControls()
end sub

sub recordTransportSpeech(message as string, interrupt as boolean, preventRepeat as boolean)
    m.calls++
    m.message = message
end sub

sub recordFocus(value as boolean)
    m.focused = value
end sub

sub tap(key as string, count = 1 as integer)
    for i = 1 to count
        check(onKeyEvent(key, true), "Overlay should handle " + key + " press")
        check(onKeyEvent(key, false), "Overlay should handle " + key + " release")
    end for
end sub

sub setState(state as string)
    m.top.state = state
    onPlayerState()
end sub

sub testPausedControls()
    playerFixture()
    tap("OK")
    check(m.top.control = "pause" and not m.transportBar.visible, "Wait for the actual paused state")
    check(not m.top.enableUI and m.pauseOwnsUI, "Gravyflix disables automatic Roku pause chrome before requesting pause")
    setState("paused")
    check(m.transportBar.visible and m.transportBar.paused and not m.top.suppressCaptions, "Pause leaves the current caption readable")
    check(m.transportBar.keepCaptionsClear, "The paused HUD sits above an active language")
    check(Instr(1,m.playerGuide.message,"OK to Resume. Down for subtitles.") > 0, "The screen reader announces both remote actions")
    check(Instr(1,m.playerGuide.message,"Up hides controls. Left or right to seek.") > 0, "Speech matches the visible directions")
    check(m.transportBar.heading.name = "Night Service" and m.transportBar.captionStatus = "English", "Show the current title and active track")
    p = m.transportBar.progress
    check(p.elapsed = "15:00" and p.total = "1:00:00" and p.fraction = 0.25, "Use content length until Video reports duration")
    m.top.duration = 1800
    updatePlayerProgress()
    refreshPlayerControls()
    check(m.playerGuide.calls = 1, "Progress ticks and refreshes never repeat speech")
    check(m.transportBar.progress.fraction = 0.5 and m.transportBar.progress.leftText = "15m left", "Replace provisional duration without a state change")
    m.top.position = 1796
    updatePlayerProgress()
    check(m.transportBar.progress.leftText = "0:04 left", "The last minute counts down to the second")
    m.top.position = 1805
    updatePlayerProgress()
    check(m.transportBar.progress.fraction = 1 and m.transportBar.progress.elapsed = "30:00", "A late position callback cannot overrun the end of the timeline")
    tap("up")
    check(not m.transportBar.visible and not m.top.suppressCaptions, "Up reveals an unobstructed paused frame")
    tap("up")
    check(m.transportBar.visible and m.controlsTimer.control = "stop", "Paused controls never time out")
    tap("down")
    check(m.subtitleMenu.visible and not m.transportBar.visible, "The Down shortcut replaces the timeline with Subtitles")
    tap("back")
    check(m.transportBar.visible and m.top.exitRequested = 0, "Back from subtitles restores the paused bar")
    onToggleSelected()
    check(m.top.control = "resume" and m.top.enableUI, "The Resume action restores Roku UI")
    setState("playing")
    check(not m.transportBar.visible and not m.top.suppressCaptions, "Resuming clears the bar and restores captions")
end sub

sub testPeekAndSeek()
    playerFixture()
    check(onKeyEvent("up", true) and onKeyEvent("up", true), "Consume Up repeats")
    check(m.transportBar.visible and not m.transportBar.paused and m.controlsTimer.control = "start", "Held Up opens one timed peek")
    check(Instr(1,m.playerGuide.message,"Left or right to seek. Subtitles English.") > 0, "Playing controls announce the visible seek and label the current language")
    check(not m.top.suppressCaptions, "The timed peek leaves live dialogue captions on")
    onKeyEvent("up", false)
    endPlayerPeek()
    check(not m.transportBar.visible and not m.top.suppressCaptions, "Peek expiry restores playback")
    tap("up")
    tap("down")
    endPlayerPeek()
    check(m.controlsTimer.control = "stop" and m.subtitleMenu.visible, "A late timer cannot dismiss the subtitle menu")
    check(m.subtitleMenu.compact and not m.top.suppressCaptions, "Live selection leaves room for captions and never suppresses dialogue")
    tap("right")
    check(m.menuPage = "tracks", "Right on a track cannot seek or accidentally change it")
    tap("up")
    tap("right")
    check(m.menuPage = "modes", "Right follows the modes chevron")
    tap("left")
    check(m.menuPage = "tracks", "Left returns from modes")
    check(onKeyEvent("left", true) and onKeyEvent("left", true) and onKeyEvent("left", false), "Holding Left while closing never rewinds")
    check(not m.subtitleMenu.visible, "Left closes the subtitle panel")
    for each key in ["fastforward", "rewind", "replay", "options"]
        if not m.subtitleMenu.visible then tap("down")
        check(not onKeyEvent(key, true) and not onKeyEvent(key, false), "Native transport keeps both events for " + key)
        check(not m.subtitleMenu.visible and not m.top.suppressCaptions, "Native transport dismisses the sheet")
    end for
    check(onKeyEvent("OK", true) and m.top.control = "pause", "Local OK starts a pause")
    setState("paused")
    m.top.trickPlayBar.visible = true
    refreshPlayerControls()
    check(m.transportBar.visible and not m.top.enableUI, "Late native bar flags cannot obscure a viewer pause")
    check(onKeyEvent("OK", true) and onKeyEvent("OK", false), "A local pause retains its repeats and release after the native bar appears")
    tap("down")
    check(m.subtitleMenu.visible and not m.top.enableUI, "Down remains available during an ordinary pause")
    tap("back")
    check(not onKeyEvent("right", true) and m.top.enableUI and not onKeyEvent("right", false), "Before a seek Roku gets both events and its own UI")
    refreshPlayerControls()
    check(not m.transportBar.visible and not m.top.suppressCaptions, "Native timeline takes over when seeking")
    m.top.control = ""
    check(not onKeyEvent("down", true) and not onKeyEvent("down", false), "Native seek owns navigation")
    check(not onKeyEvent("OK", true), "Native seek receives confirmation")
    m.top.trickPlayBar.visible = false
    refreshPlayerControls()
    check(not onKeyEvent("OK", true) and not onKeyEvent("OK", false), "Native confirmation retains repeats and release")
    check(m.transportBar.visible and m.top.control = "", "A confirmed seek cannot resume the old position")
    tap("OK")
    check(m.top.control = "resume", "The next OK works normally")
    for each key in ["left", "right", "fastforward", "rewind", "replay"]
        playerFixture()
        tap("play")
        setState("paused")
        check(not onKeyEvent(key, true) and m.top.enableUI and not onKeyEvent(key, false), "Native UI restored before " + key)
    end for
    playerFixture()
    m.top.trickPlayBar.visible = true
    setState("paused")
    check(not m.transportBar.visible and m.top.enableUI, "A pause from native scrubbing leaves the timeline intact")
    m.top.trickPlayBar.visible = false
    refreshPlayerControls()
    check(m.transportBar.visible, "External pause shows Gravyflix when the system timeline closes")
end sub

sub testPausePreview()
    playerFixture()
    m.top.duration = 1800
    tap("play")
    setState("paused")
    tap("right", 3)
    p = m.transportBar.progress
    check(p.preview and p.origin = 0.5 and p.originClock = "15:00", "The seek bar retains the original viewing point")
    check(p.delta = "+0:30" and p.elapsed = "15:30" and m.seekTarget = 930, "Three taps preview thirty seconds ahead")
    check(m.top.seek = invalid and m.top.position = 900 and not m.top.enableUI, "Moving the playhead never seeks or updates history")
    check(Instr(1,m.playerGuide.message,"15:30") > 0, "The screen reader announces the preview on release")
    tap("up")
    check(not m.transportBar.visible and m.top.seek = invalid, "Hide leaves the movie paused without committing")
    tap("up")
    check(m.transportBar.visible and m.transportBar.progress.delta = "+0:30" and m.seekTarget = 930, "Up restores the original preview")
    check(Instr(1,m.playerGuide.message,"Seek to 15:30") > 0, "A restored preview speaks the prospective time")
    tap("left", 2)
    check(onKeyEvent("left",true) and m.seekTarget = invalid and m.transportBar.progress.delta = invalid, "Reversing to the original position retires the zero delta")
    check(onKeyEvent("left",true) and onKeyEvent("left",false), "Holding past the origin continues previewing")
    check(m.transportBar.progress.delta = "-0:10", "Reversing past the origin updates the signed delta")
    tap("back")
    check(m.seekTarget = invalid and m.transportBar.progress.elapsed = "15:00", "Back cancels without leaving the paused bar")
    check(m.top.exitRequested = 0 and m.top.seek = invalid and m.top.control = "pause", "Cancelling never plays, exits or writes seek")
    check(onKeyEvent("left",true), "Paused timeline owns a held Left")
    tap("back")
    check(onKeyEvent("left",true) and m.seekTarget = invalid, "A held direction cannot reopen a cancelled seek")
    check(onKeyEvent("left",false) and m.seekKey = "", "The matching late release stays out of native Video")
    for i = 1 to 13
        check(onKeyEvent("right",true), "A held seek stays inside our timeline")
    end for
    check(m.seekTarget = 1220, "Holding accelerates from ten to thirty and sixty second steps")
    check(onKeyEvent("right",false), "Seek release remains local")
    tap("right")
    check(m.seekTarget = 1230, "Releasing resets acceleration")
    m.top.duration = 1200
    updatePlayerProgress()
    check(m.seekTarget = 1199, "An updated duration clamps the preview before the end")
    tap("right")
    check(m.seekTarget = 1199, "Preview cannot seek past the last second")
    check(onKeyEvent("OK",true) and m.top.seek = 1199 and m.top.control = "resume" and m.top.enableUI, "OK applies the preview and requests playback")
    setState("playing")
    m.top.seek = invalid
    check(onKeyEvent("OK",true) and onKeyEvent("OK",false), "Held confirmation cannot fire a second command")
    check(m.top.seek = invalid and m.top.control = "resume" and m.seekTarget = invalid, "Confirmed target is consumed once")
    check(not onKeyEvent("left",true) and not onKeyEvent("left",false), "Ordinary playing seeks remain native")
    m.top.position = 4
    tap("play")
    setState("paused")
    tap("left")
    check(m.seekTarget = 0, "The preview can return to the beginning")
    tap("down")
    check(m.seekTarget = invalid and m.subtitleMenu.visible, "Subtitles cannot commit a stale seek")
    tap("left")
    tap("right")
    tap("play")
    check(m.top.seek = 14 and m.top.control = "resume", "Play/Pause also confirms the target")
    playerFixture("Off")
    m.top.duration = 1200
    tap("play")
    setState("paused")
    check(not m.transportBar.keepCaptionsClear, "Captions off allows the lower bar")
    tap("right")
    check(not onKeyEvent("rewind",true) and m.top.enableUI, "A transport key hands off to native trick play")
    check(not m.transportBar.visible and m.seekTarget = invalid and m.top.seek = invalid, "Native trick play cancels the uncommitted preview")
    playerFixture("Off")
    m.top.duration = 1200
    m.top.enableTrickPlay = false
    tap("play")
    setState("paused")
    check(not m.transportBar.seekEnabled and m.transportBar.visible, "A non-seekable title never advertises Seek")
    check(Instr(1,m.playerGuide.message,"to seek") = 0, "Speech never suggests an unavailable seek")
    check(Instr(1,m.playerGuide.message,"Subtitles Off.") > 0, "A spoken Off identifies the caption setting")
    for each key in ["left", "right", "rewind", "fastforward", "replay"]
        check(not onKeyEvent(key,true) and not onKeyEvent(key,false), "Do not bypass disabled trick play")
        check(m.transportBar.visible and m.pauseOwnsUI and m.seekTarget = invalid, "An unavailable seek leaves the pause bar intact")
    end for
    tap("down")
    tap("left")
    check(m.transportBar.visible and not m.subtitleMenu.visible, "Subtitles still work on a non-seekable title")
    m.top.enableTrickPlay = true
    refreshPlayerControls()
    tap("right")
    check(m.transportBar.seekEnabled and m.seekTarget = 910, "Seeking can become available during the same pause")
    m.top.enableTrickPlay = false
    refreshPlayerControls()
    check(m.seekTarget = invalid and not m.transportBar.seekEnabled, "Losing seek support retires an uncommitted preview")
    tap("OK")
    check(m.top.control = "resume" and m.top.seek = invalid, "Resume stays at the actual position when seeking is disabled")
end sub

sub testHiddenPreview()
    playerFixture()
    m.top.duration = 1800
    tap("play")
    setState("paused")
    m.top.position = 0
    tap("left")
    check(m.seekTarget = invalid and m.transportBar.progress.preview = invalid and m.top.seek = invalid, "At the beginning, Left never offers a zero-second jump")
    check(Instr(1,m.playerGuide.message,"0:00 of 30:00. OK to Resume.") > 0, "The screen reader confirms the boundary and Resume action")
    m.top.position = 900
    tap("right")
    check(Instr(1,m.playerGuide.message,"Seek to 15:10.") > 0, "A ten-second step announces the target")
    tap("left")
    check(Instr(1,m.playerGuide.message,"15:00 of 30:00. OK to Resume.") > 0 and Instr(1,m.playerGuide.message,"Back to cancel") = 0, "At the origin, speech returns to Resume without a stale cancel instruction")
    check(onKeyEvent("right",true), "Begin a held seek")
    tap("up")
    check(onKeyEvent("right",true) and m.seekTarget = 910 and not m.transportBar.visible, "Auto-repeat cannot move or reopen a hidden target")
    tap("up")
    check(onKeyEvent("right",true) and m.seekTarget = 910, "After revealing, a held direction still waits for release")
    onKeyEvent("right",false)
    tap("right")
    check(m.seekTarget = 920, "A fresh step continues from the restored target")
    tap("up")
    tap("back")
    check(m.transportBar.visible and m.seekTarget = invalid and m.top.exitRequested = 0, "Back cancels a hidden preview and restores the pause bar")
    tap("right")
    tap("up")
    tap("OK")
    check(m.top.control = "resume" and m.top.seek = invalid and m.seekTarget = invalid, "A clean frame cannot confirm a jump the viewer cannot see")
end sub

sub testPausedOptions()
    playerFixture()
    m.nextUp.visible = true
    tap("play")
    setState("paused")
    check(not m.nextUp.visible and m.nextUp.releasedFocus = 1, "Pause retires the countdown synchronously without waiting for the scene")
    check(not m.top.enableUI and m.transportBar.visible and m.pauseOwnsUI, "A late countdown notification cannot steal the pause bar")
    for i = 1 to 2
        if i = 2 then tap("down")
        calls = m.playerGuide.calls
        check(not onKeyEvent("options",true) and not onKeyEvent("options",false), "Options always belongs to the system")
        check(not m.transportBar.visible and not m.subtitleMenu.visible and not m.top.controlsVisible, "Options clears both overlays while paused")
        check(not m.top.suppressCaptions and calls = m.playerGuide.calls, "The Roku menu has a clean, silent handoff")
        tap("up")
        check(m.transportBar.visible, "Up can restore controls after Options")
    end for
    playerFixture()
    m.nextUp.visible = true
    setState("paused")
    check(m.nextUp.releasedFocus = 1 and m.transportBar.visible, "A pause from outside the app also retires the countdown")
end sub

sub testCaptionModes()
    playerFixture("Off")
    tap("down")
    check(m.subtitleMenu.cursor = 0 and m.menuPage = "tracks", "Off starts on the caption mode link")
    tap("down", 2)
    tap("OK")
    check(m.menuPage = "modes" and m.subtitleMenu.model.items.Count() = 3, "A player offers Off, On and replay")
    check(m.subtitleMenu.cursor = 1 and m.subtitleMenu.model.items[0].checked, "A pending language offers On while Off stays checked")
    check(m.top.globalCaptionMode = "Off" and m.top.subtitleTrack = "", "Choosing a language while Off only stages it")
    m.top.availableSubtitleTracks = [m.french, m.english]
    onCaptionChange()
    check(m.pendingTrack = m.french.TrackName and m.subtitleMenu.model.items[m.subtitleMenu.cursor].value = "On", "Reordering tracks preserves the pending language and highlighted mode")
    check(onKeyEvent("back", true) and onKeyEvent("back", true), "Back repeats do not dismiss the parent menu")
    onKeyEvent("back", false)
    check(m.menuPage = "tracks" and m.pendingTrack = "" and m.top.globalCaptionMode = "Off", "Back discards the pending language and mode")
    check(m.subtitleMenu.cursor = 1, "Back returns to the language that opened the mode list")
    tap("back")
    check(not m.subtitleMenu.visible and m.top.exitRequested = 0 and m.top.control = "", "Browsing never exits or pauses playback")
    tap("down", 2)
    tap("OK")
    tap("up")
    tap("OK")
    check(m.top.globalCaptionMode = "Off" and m.top.subtitleTrack = "" and not m.subtitleMenu.visible, "Confirming Off leaves the staged track unapplied")
    tap("down", 2)
    tap("OK", 2)
    check(m.top.globalCaptionMode = "On" and m.top.subtitleTrack = m.french.TrackName, "Two intentional OK presses enable the staged language")

    playerFixture("Off")
    m.isTV = true
    m.top.availableSubtitleTracks = [m.english, m.french]
    tap("down", 3)
    tap("OK")
    check(m.subtitleMenu.model.items.Count() = 4, "A TV also offers captions when muted")
    check(m.subtitleMenu.model.items[2].label = "On instant replay", "The mode names the instant replay action")
    tap("down", 2)
    check(m.top.globalCaptionMode = "Off", "Pointing at a mode cannot change the device setting")
    check(onKeyEvent("OK", true) and onKeyEvent("OK", true), "Held OK applies only once")
    onKeyEvent("OK", false)
    check(m.top.globalCaptionMode = "When mute" and m.top.subtitleTrack = m.french.TrackName, "Mode confirmation applies the exact selected language")
    check(m.top.control = "" and not m.subtitleMenu.visible and not m.top.suppressCaptions, "Confirmation returns to video without toggling pause")
    m.top.currentSubtitleTrack = m.french.TrackName
    m.isTV = false
    tap("down")
    check(m.subtitleMenu.cursor = 2, "Reopening highlights the active language")
    tap("up", 2)
    tap("OK")
    check(m.menuPage = "modes" and m.subtitleMenu.cursor = 3, "A device reporting When mute retains its setting even if the model is unknown")
    tap("up")
    tap("OK")
    check(m.top.globalCaptionMode = "Instant replay" and m.top.subtitleTrack = m.french.TrackName, "An explicit mode-only choice preserves the track")
end sub

sub testTrackChanges()
    playerFixture("")
    setState("paused")
    onCaptionChange()
    check(not m.transportBar.keepCaptionsClear and m.nextUp.translation[1] = 500 and m.skipIntro.translation[1] = 616, "An unreported caption mode uses one consistent placement")
    playerFixture()
    m.top.availableSubtitleTracks = []
    setState("paused")
    check(m.transportBar.captionStatus = "Unavailable", "No language is invented before tracks arrive")
    check(Instr(1, m.playerGuide.message, "Down for subtitles") = 0 and Instr(1, m.playerGuide.message, "Subtitles Unavailable.") > 0, "Only announce the subtitle shortcut if there are tracks to choose")
    check(m.transportBar.keepCaptionsClear, "Embedded captions retain space before language discovery")
    tap("down")
    check(m.subtitleMenu.compact, "The empty sheet also leaves embedded captions visible")
    check(m.subtitleMenu.model.items.Count() = 0, "The empty state has no editable Roku preferences")
    tap("OK")
    check(m.transportBar.visible and m.top.control = "", "OK on an empty sheet cannot play or edit a preference")
    tap("down")
    m.top.content.subtitleTracks = [m.english]
    onCaptionChange()
    check(m.subtitleMenu.model.items.Count() = 2, "Delayed content tracks populate an open menu")
    m.top.availableSubtitleTracks = [m.english, m.french]
    onCaptionChange()
    tap("down", 2)
    m.top.availableSubtitleTracks = [m.french, m.english]
    onCaptionChange()
    check(m.subtitleMenu.cursor = 1 and m.subtitleMenu.model.items[2].checked, "Reordering keeps the pointed language independent of the checked one")
    tap("OK")
    check(m.top.subtitleTrack = m.french.TrackName and m.top.globalCaptionMode = "On", "A language-only selection preserves global mode")
    check(m.transportBar.captionStatus = "French" and Instr(1, m.playerGuide.message, "French.") > 0, "The paused bar reads the chosen language during decoder lag")
    m.top.currentSubtitleTrack = m.french.TrackName
    onCaptionChange()
    check(m.transportBar.captionStatus = "French", "The paused bar follows the active track notification")
    m.top.currentSubtitleTrack = m.english.TrackName
    onCaptionChange()
    check(m.transportBar.captionStatus = "English", "A later system choice supersedes the acknowledged language")

    playerFixture("Off")
    tap("down", 2)
    tap("OK")
    m.top.availableSubtitleTracks = [m.french]
    onCaptionChange()
    check(m.menuPage = "tracks" and m.pendingTrack = "" and m.subtitleMenu.model.items.Count() = 2, "A vanished pending language returns to remaining tracks")
    check(m.top.globalCaptionMode = "Off" and m.top.subtitleTrack = "", "Removing a track never changes settings")
    tap("OK")
    m.top.availableSubtitleTracks = []
    onCaptionChange()
    check(m.menuPage = "tracks" and m.subtitleMenu.model.items.Count() = 0, "Losing all tracks removes the mode list")
    tap("play")
    check(m.top.control = "pause" and not m.subtitleMenu.visible and not m.top.suppressCaptions, "Play/Pause dismisses an empty menu and keeps working")
end sub

sub testTemporaryPlayerStates()
    playerFixture("Off")
    tap("down", 3)
    tap("OK")
    setState("buffering")
    check(m.subtitleMenu.visible and m.top.controlsVisible and m.menuPage = "modes", "Rebuffering keeps the open caption setting on screen")
    check(m.pendingTrack = m.french.TrackName and m.subtitleMenu.cursor = 1, "A staged language and mode survive buffering")
    check(m.top.globalCaptionMode = "Off" and m.top.subtitleTrack = "", "Buffering never commits a pending change")
    tap("down")
    setState("playing")
    check(m.subtitleMenu.cursor = 2, "The viewer can still navigate the sheet while buffering")
    tap("OK")
    check(m.top.globalCaptionMode = "Instant replay" and m.top.subtitleTrack = m.french.TrackName and m.top.control = "", "OK after a rebuffer confirms the choice without pausing")

    playerFixture("Off")
    tap("down", 3)
    tap("OK")
    setState("buffering")
    tap("back", 2)
    setState("playing")
    check(m.top.exitRequested = 0 and not m.subtitleMenu.visible and m.top.globalCaptionMode = "Off", "Back cancels while buffering without exiting the movie")

    playerFixture()
    tap("down", 2)
    tap("OK")
    m.top.trickPlayBar.visible = true
    refreshPlayerControls()
    setState("buffering")
    m.top.trickPlayBar.visible = false
    setState("playing")
    tap("up")
    check(m.transportBar.captionStatus = "French", "A temporary native seek retains a language request through decoder lag")
    tap("up")
    m.top.currentSubtitleTrack = m.french.TrackName
    onCaptionChange()
    check(m.requestedTrack = "", "A decoder acknowledgement retires the request even when the HUD is hidden")
    m.top.currentSubtitleTrack = m.english.TrackName
    tap("up")
    check(m.transportBar.captionStatus = "English", "A later decoder change wins after acknowledgement")
    tap("down", 2)
    tap("OK")
    resetTransportKeys()
    check(m.requestedTrack = "", "A new movie never inherits an outstanding language request")
end sub

sub testOverlayPriority()
    playerFixture()
    positionPlaybackPrompts()
    check(m.nextUp.translation[1] = 52 and m.skipIntro.translation[1] = 52, "Up next and Skip intro leave space for captions, even before metadata arrives")
    m.top.globalCaptionMode = "Off"
    onCaptionChange()
    check(m.nextUp.translation[1] = 500 and m.skipIntro.translation[1] = 616, "Prompts return to the lower corner with captions off")
    m.top.intro = {start:900, end:960}
    updateSkipIntro()
    check(m.skipIntro.visible, "Eligible intro is available")
    check(m.playerGuide.calls = 1 and Instr(1,m.playerGuide.message,"OK to skip the intro") > 0, "When OK changes meaning the intro shortcut is spoken")
    updateSkipIntro()
    check(m.playerGuide.calls = 1, "Position ticks do not keep reading Skip intro")
    tap("up")
    check(not m.skipIntro.visible, "Peek hides Skip intro")
    endPlayerPeek()
    check(m.skipIntro.visible, "An eligible Skip intro returns after peek")
    tap("down")
    check(not m.skipIntro.visible, "Subtitle menu owns OK ahead of Skip intro")
    m.nextUp.visible = true
    refreshPlayerControls()
    check(not m.subtitleMenu.visible and not m.top.suppressCaptions, "The countdown removes conflicting controls")
    tap("down")
    check(m.nextUp.releasedFocus = 1 and not m.nextUp.visible and m.subtitleMenu.visible, "One Down dismisses Up next and opens subtitles")
    tap("back")
    check(m.top.exitRequested = 0 and m.nextUp.activated = 0 and m.top.seek = invalid, "No accidental skip, autoplay or exit")
end sub

sub testSuppressionCleanup()
    playerFixture()
    tap("play")
    setState("paused")
    check(not m.top.suppressCaptions and not m.top.enableUI, "Captions stay enabled during pause")
    m.top.controlsEnabled = false
    refreshPlayerControls()
    check(m.top.enableUI, "Disabling controls restores the built-in UI")
    playerFixture()
    m.top.enableUI = false
    tap("play")
    setState("paused")
    tap("play")
    check(not m.top.enableUI, "Do not undo a pre-existing native UI override")
    playerFixture()
    tap("pause")
    setState("paused")
    resetTransportKeys()
    check(m.top.enableUI and not m.top.suppressCaptions, "A new title restores native presentation after a pause")
    playerFixture()
    m.top.suppressCaptions = true
    tap("down")
    tap("back")
    check(m.top.suppressCaptions, "Preserve pre-existing suppression owned by another component")
    m.top.suppressCaptions = false
    tap("down")
    m.top.controlsEnabled = false
    refreshPlayerControls()
    check(not m.top.suppressCaptions and not m.subtitleMenu.visible, "Disabling controls removes their suppression")
    check(not onKeyEvent("down", true) and not onKeyEvent("down", false), "Disabled player does not intercept navigation")
    m.top.controlsEnabled = true
    tap("up")
    resetTransportKeys()
    check(not m.top.suppressCaptions and not m.transportBar.visible and m.controlsTimer.control = "stop", "A new title clears the old timer and caption suppression")
    tap("down")
    setState("stopped")
    check(not m.subtitleMenu.visible and not m.top.suppressCaptions and m.top.globalCaptionMode = "On", "Stopping cleans up without touching device preferences")
end sub

sub check(condition as boolean, message as string)
    if not condition then print "FAIL: "; message : stop
end sub
