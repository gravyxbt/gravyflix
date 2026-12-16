' Handle transport keys on the focused Video component before they reach the scene.
' Unhandled keys keep Roku's native seeking, replay and player UI behavior.
sub init()
    m.heldTransportKey = ""
    m.top.backHeld = false
    m.nativeTransportKey = ""
    m.pauseOwnsUI = false
    m.skipIntro = invalid
    m.skipTimer = invalid
    m.nextUp = invalid
    m.transportBar = invalid
    if Type(m.top) = "roSGNode"
        m.nextUp = m.top.FindNode("nextUp")
        m.top.ObserveField("content", "resetTransportKeys")
        initializeIntroControls()
        initializePlayerControls()
    end if
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if key = "back"
        if press and m.top.backHeld then return true
        m.top.backHeld = press
    end if
    if m.transportBar <> invalid
        if playerOverlayKey(key, press) then return true
    end if
    ' Video's native Back handling can consume the key after overlay focus returns.
    ' Send an explicit exit command to the scene instead of relying on bubbling.
    if key = "back" and press
        if m.nextUp <> invalid
            if m.nextUp.visible
                m.nextUp.dismissed++
                return true
            end if
        end if
        m.top.exitRequested++
        return true
    end if
    transport = key = "OK" or key = "play" or key = "pause" or key = "playonly"
    if not transport
        if press and (key = "options" or key = "left" or key = "right" or key = "fastforward" or key = "rewind" or key = "replay")
            ' During a cold open, using Options or seeking must leave a
            ' future intro available. Key-up can arrive after the marker.
            if m.skipIntroShown = true then expireSkipIntro()
            yieldCountdown()
        end if
        return false
    end if
    if press and key <> "OK" then yieldCountdown()
    ' Once delegated, keep the whole down/repeat/up sequence with the native player.
    ' Confirming a seek can hide the timeline before key-up arrives.
    if m.nativeTransportKey = key
        if not press then m.nativeTransportKey = ""
        return false
    end if
    ' Conversely a pause can reveal Roku's bar before this key comes up.
    ' Keep the rest of our original press out of the native seek handler.
    if m.heldTransportKey = key
        if not press then m.heldTransportKey = ""
        return true
    end if
    ' The firmware owns the selected timeline position. Do not issue resume here:
    ' that resumes the old position instead of committing its pending seek.
    if nativeTimelineVisible()
        if press then m.nativeTransportKey = key
        m.heldTransportKey = ""
        print "VIDEO: native timeline handles "; key; " press="; press
        return false
    end if
    if not press then return true
    m.heldTransportKey = key
    if key = "OK"
        if m.transportBar <> invalid
            if m.subtitleMenu.visible
                chooseSubtitleItem()
                return true
            end if
        end if
        if m.nextUp <> invalid
            if m.nextUp.visible
                m.nextUp.activated++
                return true
            end if
        end if
        if activateSkipIntro() then return true
    end if
    state = m.top.state
    if state = "playing" and key <> "playonly"
        print "VIDEO: pause requested by "; key
        pauseForViewer()
    else if state = "paused" and key <> "pause"
        print "VIDEO: resume requested by "; key
        resumeForViewer()
    end if
    return true
end function

sub yieldCountdown()
    if m.nextUp = invalid then return
    if not m.nextUp.visible then return
    ' Scene observers can run after the pause event. Clear the card before
    ' any pause or menu callback can mistake the countdown for a live action.
    m.nextUp.visible = false
    m.nextUp.releasedFocus++
end sub

sub resetTransportKeys()
    ' A title handoff may move focus before the previous OK key-up arrives.
    m.heldTransportKey = ""
    m.top.backHeld = false
    m.nativeTransportKey = ""
    if m.transportBar <> invalid then resetPlayerControls()
end sub
