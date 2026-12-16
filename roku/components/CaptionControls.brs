' Keep the selected language separate from the Roku-wide closed caption mode.
sub readPlayerCaptions()
    supplied = invalid
    if m.top.content <> invalid then supplied = m.top.content.subtitleTracks
    m.tracks = SubtitleMenuTracks(m.top.availableSubtitleTracks, supplied)
    m.trackId = m.top.currentSubtitleTrack
    ' The writable choice updates before the decoder reports its new track.
    ' Prefer our explicit request until that notification or a system change.
    if m.requestedTrack <> ""
        if m.trackId = m.requestedTrack or m.top.subtitleTrack <> m.requestedTrack or not hasSubtitleTrack(m.requestedTrack)
            m.requestedTrack = ""
        else
            m.trackId = m.requestedTrack
        end if
    end if
    if m.trackId = invalid or m.trackId = "" then m.trackId = m.top.subtitleTrack
    if m.trackId = invalid then m.trackId = ""
    m.captionMode = m.top.globalCaptionMode
    if m.captionMode = invalid then m.captionMode = ""
end sub

function captionsMayShow(mode as dynamic) as boolean
    return mode <> invalid and mode <> "" and mode <> "Off"
end function

sub layoutForCaptions()
    ' Embedded captions can be visible before the decoder lists any tracks.
    ' Reserve the same space as the intro and next-episode prompts.
    keepClear = captionsMayShow(m.captionMode)
    m.transportBar.keepCaptionsClear = keepClear
    m.subtitleMenu.compact = m.top.state <> "paused" or keepClear
end sub

' Intro and countdown can appear with no transport bar. Use the upper
' corner whenever Roku may show captions, including tracks detected late.
sub positionPlaybackPrompts()
    if not captionsMayShow(m.top.globalCaptionMode)
        m.nextUp.translation = [704,500]
        m.skipIntro.translation = [1000,616]
    else
        m.nextUp.translation = [704,52]
        m.skipIntro.translation = [1000,52]
    end if
end sub

sub updateCaptionStatus()
    status = CaptionModeName(m.captionMode)
    if m.tracks.Count() = 0
        status = "Unavailable"
    else if m.captionMode <> "Off"
        for each track in m.tracks
            if track.id = m.trackId
                if m.captionMode = "On" then status = track.label else status = track.label + "  ·  " + status
                exit for
            end if
        end for
    end if
    m.transportBar.captionStatus = status
end sub

sub openSubtitleMenu()
    resetSeekPreview()
    m.peeking = false
    m.controlsTimer.control = "stop"
    m.pendingTrack = ""
    readPlayerCaptions()
    showSubtitleTracks(true)
    refreshPlayerControls()
end sub

sub showSubtitleTracks(initial as boolean)
    m.menuPage = "tracks"
    m.menuData = SubtitleTrackMenu(m.top.heading.name, m.tracks, m.trackId, m.captionMode)
    index = CheckedIndex(m.menuData)
    if not initial or m.captionMode = "Off" then index = 0
    m.subtitleMenu.model = m.menuData
    m.subtitleMenu.cursor = index
end sub

sub showCaptionModes()
    m.menuPage = "modes"
    m.menuData = CaptionModeMenu(m.captionMode, m.isTV)
    if m.pendingTrack <> ""
        for each track in m.tracks
            if track.id = m.pendingTrack then m.menuData.context = track.label
        end for
    end if
    m.subtitleMenu.model = m.menuData
    m.subtitleMenu.cursor = CheckedIndex(m.menuData)
    ' Keep the check on Off, but offer On as the next explicit confirmation.
    if m.pendingTrack <> "" and m.captionMode = "Off" then m.subtitleMenu.cursor = 1
end sub

sub returnToSubtitleTracks()
    staged = m.pendingTrack
    m.pendingTrack = ""
    showSubtitleTracks(false)
    for i = 0 to m.tracks.Count() - 1
        if m.tracks[i].id = staged then m.subtitleMenu.cursor = i + 1
    end for
end sub

function hasSubtitleTrack(id as string) as boolean
    for each track in m.tracks
        if track.id = id then return true
    end for
    return false
end function

sub requestSubtitleTrack(id as string)
    m.requestedTrack = id
    m.top.subtitleTrack = id
end sub

sub onCaptionChange()
    positionPlaybackPrompts()
    ' A decoder can acknowledge a request after we have closed the sheet
    ' or handed the screen to Roku's timeline. Retire it even while hidden.
    if m.requestedTrack <> ""
        if m.top.currentSubtitleTrack = m.requestedTrack or m.top.subtitleTrack <> m.requestedTrack then m.requestedTrack = ""
    end if
    if not m.transportBar.visible and not m.subtitleMenu.visible then return
    ' Tracks can arrive after playback starts. Preserve the pointed-to ID
    ' across a reordering, separate from the check on the playing language.
    oldId = ""
    index = m.subtitleMenu.cursor - 1
    if m.menuPage = "tracks" and index >= 0 and index < m.tracks.Count() then oldId = m.tracks[index].id
    readPlayerCaptions()
    layoutForCaptions()
    if m.transportBar.visible
        updateCaptionStatus()
    else if m.menuPage = "modes" and m.tracks.Count() > 0 and (m.pendingTrack = "" or hasSubtitleTrack(m.pendingTrack))
        highlighted = m.menuData.items[m.subtitleMenu.cursor].value
        showCaptionModes()
        for i = 0 to m.menuData.items.Count() - 1
            if m.menuData.items[i].value = highlighted then m.subtitleMenu.cursor = i
        end for
    else
        m.pendingTrack = ""
        showSubtitleTracks(false)
        for i = 0 to m.tracks.Count() - 1
            if m.tracks[i].id = oldId then m.subtitleMenu.cursor = i + 1
        end for
    end if
end sub

sub chooseSubtitleItem()
    index = m.subtitleMenu.cursor
    if index < 0 or index >= m.menuData.items.Count()
        closeSubtitleMenu()
        return
    end if
    if m.menuPage = "modes"
        value = m.menuData.items[index].value
        ' This is the only device preference write. It follows OK on the
        ' explicitly labelled Roku-wide mode list, never opening or browsing.
        if m.pendingTrack <> "" and not hasSubtitleTrack(m.pendingTrack)
            m.pendingTrack = ""
            showSubtitleTracks(false)
            return
        end if
        ' Enabling captions can select the system language. Apply the chosen
        ' track last, even if setting the mode synchronously notifies observers.
        staged = m.pendingTrack
        if value <> m.captionMode then m.top.globalCaptionMode = value
        if staged <> "" and value <> "Off" then requestSubtitleTrack(staged)
    else if index = 0
        showCaptionModes()
        return
    else if m.captionMode = "Off"
        ' No global side effect for picking a language. Let the viewer decide
        ' whether captions should be on, replay only, muted, or remain off.
        m.pendingTrack = m.tracks[index - 1].id
        showCaptionModes()
        return
    else
        requestSubtitleTrack(m.tracks[index - 1].id)
    end if
    closeSubtitleMenu()
end sub

sub closeSubtitleMenu(cleanFrame = false as boolean)
    m.menuPage = ""
    m.menuData = invalid
    m.pendingTrack = ""
    m.cleanFrame = cleanFrame
    refreshPlayerControls()
end sub
