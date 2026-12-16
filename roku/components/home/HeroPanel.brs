sub init()
    m.front = m.top.FindNode("artA")
    m.back = m.top.FindNode("artB")
    for each id in ["copy", "kind", "title", "metadata", "description", "message", "playAction", "detailsAction", "portrait", "posterFrame", "fadeOut", "fadeIn"]
        m[id] = m.top.FindNode(id)
    end for
    m.timer = m.top.FindNode("artDelay")
    m.fade = m.top.FindNode("crossfade")
    m.fallback = "pkg:/images/hero-fallback.png"
    m.wanted = m.fallback
    m.wantedPortrait = ""
    m.pending = ""
    m.fading = false
    m.front.ObserveField("loadStatus", "onArtLoaded")
    m.back.ObserveField("loadStatus", "onArtLoaded")
    m.portrait.ObserveField("loadStatus", "onPortraitLoaded")
    m.timer.ObserveField("fire", "requestArt")
    m.fade.ObserveField("state", "onFadeState")
    m.playAction.ObserveField("buttonSelected", "onPlay")
    m.detailsAction.ObserveField("buttonSelected", "onDetails")
end sub

sub onContent()
    content = m.top.content
    if content = invalid then return
    movie = content.movieData
    if movie = invalid then return
    m.kind.text = "MOVIE"
    if movie.kind = "show" then m.kind.text = "SERIES"
    if m.title.text <> content.title then setHeroTitle(content.title)
    summary = content.description
    if summary = "" or summary = "Choose a season or collection to browse." then summary = TitleCast(movie)
    if m.description.text <> summary
        ' Let the native label fit complete words, or characters in scripts
        ' without spaces. Keep the full summary for the selected title.
        m.description.ellipsizeOnBoundary = Instr(1, summary, " ") > 0
        CinemaLabel(m.description, summary)
    end if
    onNotice()
    updateActions(movie, content.metadataLine)

    ' Debounce both formats so a fast pass along the shelf never queues every poster.
    m.wanted = content.heroImage
    if m.wanted = "" then m.wanted = m.fallback
    m.wantedPortrait = MediaText(movie.poster_url)
    if m.wanted <> m.fallback or m.portrait.uri <> m.wantedPortrait then m.posterFrame.visible = false
    m.timer.control = "stop"
    m.timer.control = "start"
end sub

sub setHeroTitle(title as string)
    size = 52
    if Len(title) > 13 then size = 44
    if Len(title) > 18 then size = 33
    if Len(title) > 56 then size = 29
    ' Larger type gets one line even if the font is still loading. Only the
    ' smaller sizes can take two lines between the metadata and synopsis.
    m.title.maxLines = 1
    if size <= 33 then m.title.maxLines = 2
    CinemaSizedLabel(m.title, title, size, true)
    fitHeroTitle()
end sub

sub fitHeroTitle()
    if m.title.maxLines <> 1 or not m.title.isTextEllipsized then return
    ' Wide capitals and non-Latin scripts can overflow even a short heading.
    m.title.maxLines = 2
    CinemaSizedLabel(m.title, m.title.text, 33, true)
end sub

sub onNotice()
    m.message.text = m.top.notice
    m.description.visible = m.top.notice = ""
    m.copy.translation = [64,94]
    if m.description.text = "" and m.top.notice = "" then m.copy.translation = [64,122]
end sub

sub refreshAction()
    content = m.top.content
    if content <> invalid then updateActions(content.movieData, content.metadataLine)
end sub

sub updateActions(movie as object, metadata as string)
    label = HomeActionLabel(movie)
    CinemaLabel(m.metadata, HomeHeroMetadata(movie, metadata))
    m.playAction.text = label
    if label = "Next Episode"
        m.playAction.variant = "regular"
        m.detailsAction.translation = [296,276]
    else
        m.playAction.variant = "compact"
        m.detailsAction.translation = [256,276]
    end if
    ' A Continue Watching card starts playback. The hero always keeps a way
    ' into the corresponding title or season browser without starting playback.
    if movie.kind = "show"
        m.detailsAction.text = "Episodes"
        m.detailsAction.icon = "list"
    else
        m.detailsAction.text = "Details"
        m.detailsAction.icon = "about"
    end if
    if label = "Episodes"
        m.playAction.icon = "list"
        if m.detailsAction.HasFocus() then focusAction()
    else
        m.playAction.icon = "play"
    end if
    m.detailsAction.visible = label <> "Episodes"
end sub

sub requestArt()
    ' Check the current label again after layout using the existing timer.
    fitHeroTitle()
    if m.fading then return
    if m.wanted = m.front.uri
        m.pending = ""
        m.back.uri = ""
        if m.wanted = m.fallback
            m.portrait.uri = m.wantedPortrait
            onPortraitLoaded()
        else
            m.portrait.uri = ""
        end if
        return
    end if
    m.pending = m.wanted
    m.back.opacity = 0
    if m.back.uri = m.pending
        onArtLoaded()
    else
        m.back.uri = m.pending
    end if
end sub

sub onPortraitLoaded()
    onFallback = m.wanted = m.fallback and m.front.uri = m.fallback
    m.posterFrame.visible = onFallback and m.wantedPortrait <> "" and m.portrait.uri = m.wantedPortrait and m.portrait.loadStatus = "ready"
end sub

sub onArtLoaded()
    if m.fading or m.pending = "" then return
    if m.back.uri <> m.pending or m.pending <> m.wanted then return
    if m.back.loadStatus = "failed"
        if m.wanted = m.fallback then return
        m.wanted = m.fallback
        requestArt()
    else if m.back.loadStatus = "ready"
        m.fading = true
        m.fadeOut.fieldToInterp = m.front.id + ".opacity"
        m.fadeIn.fieldToInterp = m.back.id + ".opacity"
        m.fade.control = "start"
    end if
end sub

sub onFadeState()
    if m.fade.state <> "stopped" or not m.fading then return
    oldFront = m.front
    m.front = m.back
    m.back = oldFront
    m.front.opacity = 1
    m.back.opacity = 0
    m.pending = ""
    m.back.uri = ""
    m.fading = false
    requestArt()
end sub

sub focusAction()
    m.playAction.SetFocus(true)
end sub

sub onPlay()
    m.top.playRequested++
end sub

sub onDetails()
    m.top.detailsRequested++
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    if key = "right" and m.detailsAction.visible
        m.detailsAction.SetFocus(true)
    else if key = "left"
        focusAction()
    else if key = "up"
        m.top.exitUp++
    else if key = "down"
        m.top.exitDown++
    else
        return false
    end if
    return true
end function
