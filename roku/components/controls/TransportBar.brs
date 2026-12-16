sub init()
    for each id in ["nowPlaying", "episodeContext", "stateIcon", "stateLabel", "togglePlay", "timeline",
        "elapsedTime", "totalTime", "remaining", "played", "playhead", "captionLabel",
        "seekRange", "seekSpan", "seekOrigin", "seekReadout", "seekTarget", "seekDelta",
        "transportLayout", "pausedShade", "playingShade", "trackDivider", "trackShortcut"]
        m[id] = m.top.FindNode(id)
    end for
    m.seeking = false
    onState()
end sub

sub onHeading()
    heading = m.top.heading
    if heading = invalid then return
    titleSize = 48
    if Len(heading.name) > 30 then titleSize = 38
    CinemaSizedLabel(m.nowPlaying, heading.name, titleSize, true)
    context = ""
    if heading.context <> "MOVIE" then context = heading.context
    if heading.chapter <> "" then context += "  ·  " + heading.chapter
    CinemaLabel(m.episodeContext, context)
end sub

sub onState()
    ' A paused frame can still have captions. Position and playback state
    ' are independent so moving the controls never changes the primary action.
    bottom = m.top.paused and m.top.keepCaptionsClear <> true
    m.pausedShade.visible = bottom
    m.playingShade.visible = not bottom
    if bottom
        m.transportLayout.translation = [64,416]
    else
        m.transportLayout.translation = [64,68]
    end if
    if m.seeking
        m.stateIcon.uri = "pkg:/images/icon-seek.png"
        m.stateLabel.text = "SEEKING"
        m.togglePlay.icon = "play"
        m.togglePlay.text = "Play here"
    else if m.top.paused
        m.stateIcon.uri = "pkg:/images/icon-pause.png"
        m.stateLabel.text = "PAUSED"
        m.togglePlay.icon = "play"
        m.togglePlay.text = "Resume"
    else
        m.stateIcon.uri = "pkg:/images/icon-play.png"
        m.stateLabel.text = "NOW PLAYING"
        m.togglePlay.icon = "pause"
        m.togglePlay.text = "Pause"
    end if
end sub

sub onProgress()
    value = m.top.progress
    if value = invalid then return
    m.totalTime.text = value.total
    m.remaining.text = value.leftText
    m.timeline.visible = value.total <> ""
    pixels = Int(value.fraction * 1152 + 0.5)
    m.played.width = pixels
    preview = value.preview = true and m.timeline.visible
    if preview <> m.seeking
        m.seeking = preview
        m.seekReadout.visible = preview
        m.seekRange.visible = preview
        if not preview
            m.seekTarget.text = ""
            m.seekDelta.text = ""
            m.seekSpan.width = 0
        end if
        onState()
    end if
    if preview
        m.elapsedTime.text = value.originClock
        m.seekTarget.text = value.elapsed
        m.seekDelta.text = value.delta
        origin = Int(value.origin * 1152 + 0.5)
        startPixel = origin
        if pixels < origin then startPixel = pixels
        m.seekSpan.translation = [startPixel,0]
        m.seekSpan.width = Abs(pixels - origin)
        tick = origin - 2
        if tick < 0 then tick = 0
        if tick > 1147 then tick = 1147
        m.seekOrigin.translation = [tick,-14]
    else
        m.elapsedTime.text = value.elapsed
    end if
    ' Keep the complete playhead inside the TV-safe region at both ends.
    if pixels < 11 then pixels = 11
    if pixels > 1141 then pixels = 1141
    m.playhead.translation = [pixels - 11, -8]
end sub

sub onCaptionStatus()
    value = m.top.captionStatus
    ' Match the spoken cue. Down still opens the information sheet and
    ' both shortcuts return as soon as the decoder reports a track.
    available = value <> "Unavailable"
    m.trackShortcut.visible = available
    m.trackDivider.visible = available
    if not available then value = "Subtitles unavailable"
    if Len(value) > 38 then value = Left(value, 37) + "…"
    m.captionLabel.width = 0
    CinemaLabel(m.captionLabel, value)
    ' Reserve space for both remote hints on the left and the CC icon.
    if m.captionLabel.localBoundingRect().width > 392 then m.captionLabel.width = 392
end sub
