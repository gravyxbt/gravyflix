' The Video keeps focus. Only a visible Skip Intro changes what OK does.
sub initializeIntroControls()
    m.skipIntro = m.top.FindNode("skipIntro")
    m.skipTimer = m.top.FindNode("skipTimer")
    m.skipTimer.ObserveField("fire", "expireSkipIntro")
    m.top.ObserveField("position", "updateSkipIntro")
    m.top.ObserveField("duration", "updateSkipIntro")
    m.top.ObserveField("state", "updateSkipIntro")
    if m.nextUp <> invalid then m.nextUp.ObserveField("visible", "updateSkipIntro")
    resetIntroControls()
end sub

sub resetIntroControls()
    m.skipIntroUsed = false
    m.skipIntroShown = false
    if m.skipIntro <> invalid then m.skipIntro.visible = false
    if m.skipTimer <> invalid then m.skipTimer.control = "stop"
end sub

sub expireSkipIntro()
    m.skipIntroUsed = true
    if m.skipIntro <> invalid then m.skipIntro.visible = false
end sub

' Validate the same destination when painting Skip and when OK arrives.
' Some streams publish their runtime after the first position notification.
function availableIntroEnd() as dynamic
    if m.skipIntroUsed or m.top.enableTrickPlay <> true or m.top.state <> "playing" then return invalid
    marker = m.top.intro
    if marker = invalid or m.top.position = invalid then return invalid
    if marker.start = invalid or marker.end = invalid then return invalid
    if marker.start < 0 or marker.end <= marker.start then return invalid
    duration = m.top.duration
    if duration = invalid or duration <= 0
        if m.top.content <> invalid then duration = m.top.content.length
    end if
    if duration <> invalid and duration > 0 and marker.end >= duration then return invalid
    if m.top.position < marker.start or m.top.position >= marker.end then return invalid
    if m.top.position >= marker.start + 10 then return invalid
    return marker.end
end function

sub updateSkipIntro()
    if m.skipIntro = invalid then return
    if m.top.state <> "playing"
        ' Time spent paused or buffering is outside the intro's ten seconds.
        if m.skipIntroShown then m.skipTimer.control = "stop"
        m.skipIntroShown = false
        m.skipIntro.visible = false
        return
    end if
    if m.transportBar <> invalid
        if m.transportBar.visible or m.subtitleMenu.visible
            m.skipIntro.visible = false
            return
        end if
    end if
    ' On a short video the windows can overlap. OK always belongs to Up Next first.
    if m.nextUp <> invalid
        if m.nextUp.visible
            m.skipIntro.visible = false
            return
        end if
    end if
    target = availableIntroEnd()
    if target = invalid
        m.skipIntro.visible = false
        return
    end if
    bar = m.top.trickPlayBar
    if bar <> invalid
        if bar.visible
            m.skipIntro.visible = false
            return
        end if
    end if
    if not m.skipIntroShown
        m.skipIntroShown = true
        deadline = m.top.intro.start + 10
        if target < deadline then deadline = target
        m.skipTimer.duration = deadline - m.top.position
        m.skipTimer.control = "start"
        print "INTRO: Skip Intro available, end="; target
    end if
    if not m.skipIntro.visible and m.playerGuide <> invalid
        m.playerGuide.Say("Press OK to skip the intro, or Play Pause to pause.", true, false)
    end if
    m.skipIntro.visible = true
end sub

function activateSkipIntro() as boolean
    if m.skipIntro = invalid then return false
    if not m.skipIntro.visible then return false
    target = availableIntroEnd()
    if target = invalid
        ' The viewer pressed a still-visible button. Retire it without
        ' turning that press into an unexpected pause or an invalid seek.
        m.skipIntro.visible = false
        return true
    end if
    expireSkipIntro()
    m.skipTimer.control = "stop"
    print "INTRO: skipping to "; target
    m.top.seek = target
    return true
end function
