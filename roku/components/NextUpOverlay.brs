sub init()
    m.okHeld = false
    m.nextGuide = CreateObject("roAudioGuide")
    m.top.ObserveField("visible", "announceNextTitle")
end sub

sub announceNextTitle()
    if not m.top.visible or m.nextGuide = invalid then return
    name = m.top.FindNode("title").text
    if name <> "" then m.nextGuide.Say("Up next. " + name + ". OK to play now. Back to cancel.", true, false)
end sub

sub onItem()
    item = m.top.item
    if item = invalid then return
    CinemaLabel(m.top.FindNode("title"), AutoplayLabel(item), true)
    presentation = MoviePresentation(item)
    art = m.top.FindNode("art")
    art.loadDisplayMode = "scaleToZoom"
    if presentation.portraitArt then art.loadDisplayMode = "scaleToFit"
    art.uri = presentation.cardImage
    m.okHeld = false
end sub

sub onCountdown()
    ' Credit markers can be several minutes before the end of a movie.
    seconds = m.top.remaining
    text = "Up next"
    if seconds > 0
        text += " in "
        if seconds >= 60 then text += Int(seconds / 60).ToStr() + "m "
        text += (seconds mod 60).ToStr() + "s"
    end if
    m.top.FindNode("countdown").text = text
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if key = "OK"
        if not press
            m.okHeld = false
        else if not m.okHeld
            m.okHeld = true
            m.top.activated++
        end if
        return true
    end if
    if key = "back" and press
        m.top.dismissed++
        return true
    end if
    if press then m.top.releasedFocus++
    ' This node is a child of Video: seeking and transport keys bubble to the existing player.
    return false
end function
