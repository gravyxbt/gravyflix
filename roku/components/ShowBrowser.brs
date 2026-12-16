sub init()
    m.top.focusable = true
    for each id in [
        "seasons", "episodes", "showArt", "showPoster", "posterFrame", "seriesCopy", "showTitle",
        "showDescription", "showCast", "captionLine", "showSubtitles", "episodeHeading",
        "episodeCount", "episodeScroll", "empty", "primaryHint", "actionHint", "returnHint", "destination", "preview", "episodeSubtitles"
    ]
        m[id] = m.top.FindNode(id)
    end for
    m.seasonIndex = -1
    m.positions = {}
    m.rebuilding = false
    m.textMeasure = CreateObject("roSGNode", "Label")
    m.textMeasure.font = CreateObject("roSGNode", "Font")
    m.showArt.ObserveField("loadStatus", "onBackdropStatus")
    m.showPoster.ObserveField("loadStatus", "onPosterStatus")
    m.seasons.ObserveField("itemFocused", "onSeason")
    m.seasons.ObserveField("itemSelected", "focusEpisodes")
    m.episodes.ObserveField("itemFocused", "onEpisodeFocus")
    m.episodes.ObserveField("itemSelected", "onEpisode")
end sub

sub onShow()
    ' Hold the catalog snapshot once. Reading an assocarray field on every remote
    ' press would copy the complete series, including every episode and cast list.
    m.show = m.top.showData
    if m.show = invalid then return
    m.seasonIndex = -1
    m.positions = {}
    presentation = MoviePresentation(m.show)
    m.posterFrame.visible = false
    m.showPoster.uri = ""
    m.showArt.uri = presentation.heroImage
    onBackdropStatus()
    setSeriesCopy(TitleFacts(m.show, presentation, ""))
    m.episodeHeading.text = "Episodes"

    root = CreateObject("roSGNode", "ContentNode")
    labels = []
    for each season in m.show.seasons
        root.CreateChild("ContentNode").title = season.title
        labels.Push(season.title)
    end for
    ' A LabelList shares its pair of fonts across all visible seasons.
    names = labels.Join(" ")
    m.seasons.font.uri = CinemaFontUri(names)
    m.seasons.focusedFont.uri = CinemaFontUri(names, true)
    m.rebuilding = true
    m.seasons.content = root
    m.rebuilding = false
    if root.GetChildCount() = 0
        m.episodes.content = CreateObject("roSGNode", "ContentNode")
        showEmptySeason()
        return
    end if
    ' Direct resume can open details before the browser has ever received focus.
    if m.show.continue_watching = true and m.show.resume_episode <> invalid
        if selectEpisodeId(m.show.resume_episode.id) then return
    end if
    m.seasons.jumpToItem = 0
    loadSeason(0)
end sub

function lineWidth(text as string, size as integer, bold = false as boolean) as integer
    CinemaSizedLabel(m.textMeasure, text, size, bold)
    return Int(m.textMeasure.localBoundingRect().width + 0.99)
end function

sub setSeriesCopy(metadata as string)
    ' Measure candidates on a separate font so the visible title receives
    ' its final size before SceneGraph wraps it.
    name = m.show.title
    titleSize = 54
    if Len(name) > 56
        titleSize = 30
    else if Len(name) > 18 or lineWidth(name, 54, true) > m.showTitle.width - 6
        titleSize = 36
        if Instr(1, name, " ") = 0 and lineWidth(name, 36, true) > m.showTitle.width then titleSize = 30
    end if
    CinemaSizedLabel(m.showTitle, name, titleSize, true)
    CinemaLabel(m.top.FindNode("summary"), metadata)
    synopsis = TitleSummary(m.show, 220)
    m.seriesCopy.translation = [64,38]
    detailY = 222
    if synopsis = "Summary not available yet."
        synopsis = ""
        m.seriesCopy.translation = [64,78]
        detailY = 132
    end if
    CinemaLabel(m.showDescription, synopsis)
    CinemaLabel(m.showCast, TitleCast(m.show))
    m.showCast.translation = [0,detailY]
    if m.showCast.text <> "" then detailY += 30
    m.showSubtitles.text = SubtitleIndicatorLabel(m.show.subtitle_summary, true)
    m.captionLine.translation = [0,detailY]
end sub

sub onBackdropStatus()
    if m.show = invalid then return
    if m.showArt.uri = "pkg:/images/hero-fallback.png" or m.showArt.loadStatus = "failed"
        m.showPoster.uri = MediaText(m.show.poster_url)
        onPosterStatus()
    else
        m.posterFrame.visible = false
    end if
end sub

sub onPosterStatus()
    portraitOnly = m.showArt.uri = "pkg:/images/hero-fallback.png" or m.showArt.loadStatus = "failed"
    m.posterFrame.visible = portraitOnly and m.showPoster.uri <> "" and m.showPoster.loadStatus = "ready"
end sub

sub onSeason()
    if not m.rebuilding then loadSeason(m.seasons.itemFocused)
end sub

function episodeRowContent(episode as object) as object
    item = CreateObject("roSGNode", "ContentNode")
    item.title = FirstMediaText(episode, ["episode_title", "title"])
    item.length = Int(MediaNumber(episode.duration))
    item.playStart = 0
    if TitleProgress(episode).canResume then item.playStart = Int(MediaNumber(episode.resume_position))
    item.watched = episode.completed = true
    item.shortDescriptionLine1 = RuntimeLabel(item.length)
    return item
end function

sub loadSeason(index as integer)
    if index = m.seasonIndex or index < 0 then return
    if index >= m.show.seasons.Count() then return
    m.seasonIndex = index
    season = m.show.seasons[index]
    m.episodeHeading.text = "Episodes"
    if season.title = "Extras" or season.title = "Discs" or season.title = "Parts" then m.episodeHeading.text = season.title
    root = CreateObject("roSGNode", "ContentNode")
    for each episode in season.episodes
        root.AppendChild(episodeRowContent(episode))
    end for
    ' Content replacement can synchronously report focus on row zero. Restore
    ' the season's saved position before accepting more remote input.
    position = m.positions[index.ToStr()]
    if position = invalid then position = 0
    m.rebuilding = true
    m.episodes.content = root
    m.rebuilding = false
    if root.GetChildCount() = 0
        showEmptySeason()
        return
    end if
    m.empty.visible = false
    setBrowseHints(false)
    m.episodes.jumpToItem = position
    showPreview(position)
end sub

sub showEmptySeason()
    m.empty.visible = true
    setBrowseHints(false)
    m.episodeCount.text = ""
    m.preview.text = ""
    m.episodeSubtitles.text = ""
end sub

sub setBrowseHints(inEpisodes as boolean)
    m.primaryHint.visible = not m.empty.visible
    ' Only advertise scrolling when the remote actually moves through this list.
    m.episodeScroll.visible = inEpisodes and m.episodes.content.GetChildCount() > m.episodes.numRows
    m.episodeCount.width = 200
    if m.episodeScroll.visible then m.episodeCount.width = 168
    m.returnHint.translation = [164,0]
    if m.empty.visible then m.returnHint.translation = [0,0]
    if inEpisodes
        m.actionHint.text = "Details"
        m.destination.text = "Seasons"
    else
        m.actionHint.text = m.episodeHeading.text
        m.destination.text = "Library"
        if m.top.fromSearch = true then m.destination.text = "Search"
    end if
end sub

sub onEpisodeFocus()
    if m.rebuilding then return
    showPreview(m.episodes.itemFocused)
end sub

sub showPreview(index as integer)
    if m.seasonIndex < 0 then return
    season = m.show.seasons[m.seasonIndex]
    if index < 0 or index >= season.episodes.Count() then return
    m.positions[m.seasonIndex.ToStr()] = index
    episode = season.episodes[index]
    m.episodeCount.text = (index + 1).ToStr() + " of " + season.episodes.Count().ToStr()
    caption = SubtitleIndicatorLabel(episode.subtitle_summary)
    if caption <> m.episodeSubtitles.text
        captionWidth = lineWidth(caption, m.episodeSubtitles.font.size) + 8
        if captionWidth <= 8 or captionWidth > 516 then captionWidth = 516
        m.episodeSubtitles.width = captionWidth
        m.episodeSubtitles.translation = [1152 - captionWidth,0]
        m.preview.width = 1152 - captionWidth - m.preview.translation[0] - 20
        CinemaLabel(m.episodeSubtitles, caption)
    end if
    text = FirstMediaText(episode, ["episode_title", "title"])
    remaining = TitleProgress(episode).remaining
    if remaining <> "" then text = remaining + "  ·  " + text
    CinemaLabel(m.preview, text)
end sub

sub onEpisode()
    if m.seasonIndex < 0 or m.rebuilding or not m.episodes.HasFocus() then return
    season = m.show.seasons[m.seasonIndex]
    index = m.episodes.itemSelected
    if index >= 0 and index < season.episodes.Count()
        m.top.selectedEpisode = season.episodes[index]
        m.top.episodeRequested++
    end if
end sub

sub focusBrowser()
    if m.seasonIndex < 0
        m.top.SetFocus(true)
        return
    end if
    m.seasons.SetFocus(true)
    setBrowseHints(false)
end sub

sub focusEpisodes()
    if m.seasons.HasFocus() then loadSeason(m.seasons.itemFocused)
    if m.seasonIndex < 0 or m.empty.visible then return
    m.episodes.SetFocus(true)
    setBrowseHints(true)
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    if key = "right" and m.seasons.HasFocus()
        focusEpisodes()
        return true
    end if
    if (key = "left" or key = "back") and m.episodes.HasFocus()
        focusBrowser()
        return true
    end if
    return false
end function

function findEpisode(id as dynamic) as dynamic
    if m.show = invalid or id = invalid then return invalid
    ' Regular history saves refer to the highlighted row. Only a new resume
    ' target, autoplay jump, or late save should need to search the series.
    if m.seasonIndex >= 0
        current = m.positions[m.seasonIndex.ToStr()]
        if current <> invalid
            episode = m.show.seasons[m.seasonIndex].episodes[current]
            if episode.id = id then return {season:m.seasonIndex, index:current, episode:episode}
        end if
    end if
    for seasonIndex = 0 to m.show.seasons.Count() - 1
        season = m.show.seasons[seasonIndex]
        for episodeIndex = 0 to season.episodes.Count() - 1
            if season.episodes[episodeIndex].id = id
                return {season:seasonIndex, index:episodeIndex, episode:season.episodes[episodeIndex]}
            end if
        end for
    end for
    return invalid
end function

' Keep Back aligned with the last episode opened by resume or autoplay.
function selectEpisodeId(id as dynamic) as boolean
    target = findEpisode(id)
    if target = invalid then return false
    m.positions[target.season.ToStr()] = target.index
    m.seasons.jumpToItem = target.season
    loadSeason(target.season)
    m.episodes.jumpToItem = target.index
    showPreview(target.index)
    return true
end function

' Acknowledged playback updates one row, never the selection or the entire list.
sub updateProgress(saved as object)
    target = findEpisode(saved.id)
    if target = invalid then return
    episode = target.episode
    episode.completed = saved.completed = true
    episode.resume_position = MediaNumber(saved.resume_position)
    if episode.completed then episode.resume_position = 0
    if MediaNumber(saved.duration) > 0 then episode.duration = saved.duration
    if target.season <> m.seasonIndex then return
    m.episodes.content.ReplaceChild(episodeRowContent(episode), target.index)
    if m.positions[m.seasonIndex.ToStr()] = target.index then showPreview(target.index)
end sub
