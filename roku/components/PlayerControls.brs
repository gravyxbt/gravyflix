' Video keeps focus. Roku still handles native trick play, replay and Options.
sub initializePlayerControls()
    m.transportBar = m.top.FindNode("transportBar")
    m.subtitleMenu = m.top.FindNode("subtitleMenu")
    m.controlsTimer = m.top.FindNode("controlsTimer")
    m.playerGuide = CreateObject("roAudioGuide")
    m.controlsTimer.ObserveField("fire", "endPlayerPeek")
    m.transportBar.FindNode("togglePlay").ObserveField("buttonSelected", "onToggleSelected")
    m.isTV = CreateObject("roDeviceInfo").GetModelType() = "TV"
    resetPlayerControls()
    m.top.ObserveField("state", "onPlayerState")
    m.top.ObserveField("enableTrickPlay", "refreshPlayerControls")
    m.top.ObserveField("duration", "updatePlayerProgress")
    m.top.ObserveField("position", "updatePlayerProgress")
    for each name in ["availableSubtitleTracks", "currentSubtitleTrack", "subtitleTrack", "globalCaptionMode"]
        if m.top.HasField(name) then m.top.ObserveField(name, "onCaptionChange")
    end for
    positionPlaybackPrompts()
    m.nextUp.ObserveField("visible", "refreshPlayerControls")
    bar = m.top.trickPlayBar
    if bar <> invalid
        if bar.HasField("filledBarBlendColor") then bar.filledBarBlendColor = "0xFF5448FF"
        if bar.HasField("textColor") then bar.textColor = "0xFFF9F3FF"
        bar.ObserveField("visible", "refreshPlayerControls")
    end if
end sub

' Keep a viewer pause distinct from a pending native seek. Disable Roku's
' automatic pause UI *before* requesting the state change. Options remains
' available on full-screen Video. Native trick play restores the UI first.
sub pauseForViewer()
    if m.transportBar <> invalid and m.top.controlsEnabled and m.top.enableUI
        m.pauseOwnsUI = true
        m.top.enableUI = false
    end if
    m.top.control = "pause"
end sub

sub resumeForViewer()
    ' Play from a clean frame always resumes the picture the viewer can see.
    ' Only an on-screen "Play here" can confirm a prospective jump.
    if m.cleanFrame = true then resetSeekPreview()
    if m.seekTarget <> invalid
        target = m.seekTarget
        resetSeekPreview()
        ' One seek on confirmation. A rebuffer may already have taken the
        ' player out of the paused state, in which case it resumes itself.
        if m.top.enableTrickPlay and target <> Int(m.top.position) then m.top.seek = target
    end if
    if m.top.state = "paused" then m.top.control = "resume"
    restoreNativeUI()
end sub

sub restoreNativeUI()
    if m.pauseOwnsUI <> true then return
    m.pauseOwnsUI = false
    m.top.enableUI = true
end sub

sub resetPlayerControls(keepTrackRequest = false as boolean)
    m.controlsTimer.control = "stop"
    m.peeking = false
    m.cleanFrame = false
    m.panelKey = ""
    m.transportBar.visible = false
    m.subtitleMenu.visible = false
    m.top.controlsVisible = false
    m.menuPage = ""
    m.menuData = invalid
    m.tracks = []
    m.trackId = ""
    if not keepTrackRequest
        m.requestedTrack = ""
        m.seekKey = ""
    end if
    m.pendingTrack = ""
    resetSeekPreview()
    restoreNativeUI()
end sub

sub onPlayerState()
    m.controlsTimer.control = "stop"
    m.peeking = false
    m.cleanFrame = false
    if m.top.state = "paused"
        yieldCountdown()
    else
        resetSeekPreview()
        restoreNativeUI()
    end if
    refreshPlayerControls()
end sub

function nativeTimelineVisible() as boolean
    if m.pauseOwnsUI = true then return false
    if m.top.trickPlayBar = invalid then return false
    return m.top.trickPlayBar.visible
end function

sub refreshPlayerControls()
    if m.transportBar = invalid then return
    paused = m.top.state = "paused"
    ' The same stream can buffer between choosing a language and confirming
    ' a mode. Preserve the sheet and its cursor through that transition.
    if not m.top.controlsEnabled or (not paused and m.top.state <> "playing" and m.top.state <> "buffering")
        resetPlayerControls()
        return
    end if
    ' The native bar can also appear after the paused state event. Let it
    ' finish showing or committing a seek before painting our own timeline.
    if nativeTimelineVisible() or m.nextUp.visible
        resetPlayerControls(true)
        updateSkipIntro()
        return
    end if
    if m.seekTarget <> invalid and not m.top.enableTrickPlay then resetSeekPreview()
    showBar = m.menuPage = "" and ((paused and not m.cleanFrame) or m.peeking)
    entering = showBar and (not m.transportBar.visible or m.transportBar.paused <> paused)
    if entering
        readPlayerCaptions()
        m.transportBar.heading = m.top.heading
    end if
    layoutForCaptions()
    m.subtitleMenu.visible = m.menuPage <> ""
    m.transportBar.visible = showBar
    if showBar
        m.transportBar.seekEnabled = m.top.enableTrickPlay
        m.transportBar.paused = paused
        updatePlayerProgress()
        updateCaptionStatus()
        if entering then announceTransport(paused)
    end if
    m.top.controlsVisible = showBar or m.subtitleMenu.visible
    updateSkipIntro()
end sub

' Video keeps remote focus, so its visual key legends need a spoken equivalent.
' Announce on entry, never on the once-per-second progress notification.
sub announceTransport(paused as boolean)
    if m.playerGuide = invalid then return
    if m.seekTarget <> invalid
        announceSeekPreview()
        return
    end if
    state = "Playing."
    action = "Pause"
    if paused
        state = "Paused."
        action = "Resume"
    end if
    progress = m.transportBar.progress
    message = state + " " + m.transportBar.heading.name + ". " + progress.elapsed
    if progress.total <> "" then message += " of " + progress.total
    message += ". OK to " + action + ". "
    if m.tracks.Count() > 0 then message += "Down for subtitles. "
    message += "Up hides controls. "
    if m.transportBar.seekEnabled then message += "Left or right to seek. "
    message += "Subtitles " + m.transportBar.captionStatus + "."
    m.playerGuide.Say(message, true, false)
end sub

sub updatePlayerProgress()
    if not m.transportBar.visible then return
    duration = m.top.duration
    if duration = invalid or duration <= 0
        if m.top.content <> invalid then duration = m.top.content.length
    end if
    if m.seekTarget <> invalid
        if m.top.enableTrickPlay and m.top.duration > 1
            m.seekTarget = BoundedSeek(m.seekTarget, m.top.duration)
            m.transportBar.progress = SeekPreview(m.top.position, m.seekTarget, m.top.duration)
            return
        end if
        resetSeekPreview()
    end if
    m.transportBar.progress = PlayerProgress(m.top.position, duration)
end sub

sub endPlayerPeek()
    m.peeking = false
    refreshPlayerControls()
end sub

sub onToggleSelected()
    if not m.transportBar.visible then return
    m.top.SetFocus(true)
    if m.top.state = "paused" then resumeForViewer() else pauseForViewer()
end sub

function playerOverlayKey(key as string, press as boolean) as boolean
    if key = m.panelKey
        if not press then m.panelKey = ""
        return true
    end if
    if key = m.seekKey
        if not press
            finishSeekStep()
            return true
        end if
        ' A held direction can pass through the original time. Only a
        ' cancelled or hidden gesture resets the repeat counter.
        if m.seekRepeats = 0 then return true
    end if
    if not m.top.controlsEnabled or nativeTimelineVisible() then return false
    if m.top.state <> "playing" and m.top.state <> "paused"
        ' Keep the current menu operable through a stall. Do not offer
        ' playback controls during the initial load of a new stream.
        if m.top.state <> "buffering" or not m.subtitleMenu.visible then return false
    end if
    if (key = "back" or key = "left") and m.subtitleMenu.visible
        if press
            m.panelKey = key
            if m.menuPage = "modes"
                returnToSubtitleTracks()
            else
                closeSubtitleMenu()
            end if
        end if
        return true
    end if
    if key = "right" and m.subtitleMenu.visible
        if press
            m.panelKey = key
            if m.menuPage = "tracks" and m.subtitleMenu.cursor = 0 and m.menuData.items.Count() > 0 then showCaptionModes()
        end if
        return true
    end if
    if press and key = "back" and m.seekTarget <> invalid
        m.panelKey = key
        resetSeekPreview()
        if m.cleanFrame
            m.cleanFrame = false
            refreshPlayerControls()
        else
            updatePlayerProgress()
            announceTransport(true)
        end if
        return true
    end if
    if press and (key = "left" or key = "right")
        if stepPausedTimeline(key) then return true
    end if
    if key = "up" or key = "down"
        if not press then return true
        if m.subtitleMenu.visible
            m.subtitleMenu.cursor = MenuCursor(m.subtitleMenu.cursor, key, m.menuData.items.Count())
        else
            m.panelKey = key
            yieldCountdown()
            if key = "down"
                openSubtitleMenu()
            else if m.top.state = "paused"
                ' Up toggles visibility only. A held direction cannot change
                ' a hidden target, even if the bar reopens before key-up.
                m.seekRepeats = 0
                m.cleanFrame = not m.cleanFrame
                refreshPlayerControls()
            else
                m.peeking = not m.peeking
                m.controlsTimer.control = "stop"
                if m.peeking then m.controlsTimer.control = "start"
                refreshPlayerControls()
            end if
        end if
        return true
    end if
    if press and key <> "OK"
        seeking = key = "left" or key = "right" or key = "fastforward" or key = "rewind" or key = "replay"
        ' With seeking disabled there is no timeline to take over the screen.
        ' Leave the bar or language menu in place and keep native key routing.
        if seeking and not m.top.enableTrickPlay then return false
        if seeking or key = "options"
            ' Yield a clean frame to system controls. Never briefly show or
            ' speak the paused bar while the viewer is opening Roku Options.
            if key = "options" then m.requestedTrack = ""
            resetSeekPreview()
            m.peeking = false
            m.controlsTimer.control = "stop"
            closeSubtitleMenu(true)
            if seeking then restoreNativeUI()
        else if key = "play" or key = "playonly" or key = "pause"
            if m.subtitleMenu.visible then closeSubtitleMenu(key <> "pause")
            if m.peeking then endPlayerPeek()
        end if
    end if
    return false
end function
