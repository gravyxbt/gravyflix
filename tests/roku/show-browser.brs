sub Main()
    m.top = {FindNode:findChild, SetFocus:recordFocus, episodeRequested:0}
    init()
    m.textMeasure = {font:{}, localBoundingRect:measureLine}
    m.showTitle.width = 616
    m.episodeSubtitles.font.size = 18
    m.episodes.numRows = 4
    m.preview.translation = [302,0]
    m.seasons.itemFocused = 0
    first = {id:11, episode_title:"Episode 1 · Pilot", duration:3600, completed:true, subtitle_summary:{count:0}}
    second = {id:12, episode_title:"Episodes 2–3 · The Crossing", duration:1800, resume_position:420, subtitle_summary:{count:1, has_full:true, languages:["eng"]}}
    nextSeason = {id:21, title:"Episode 1 · Return"}
    m.top.showData = {
        kind:"show", title:"The Winter Harbor", backdrop_url:"wide.jpg", poster_url:"one-sheet.jpg"
        season_count:2, episode_count:3, cast:["A. Star"], description:"A town waits for the winter thaw."
        subtitle_summary:{episode_total:3, episodes_available:1, episodes_full:1}
        seasons:[{title:"Season 1", episodes:[first, second]}, {title:"Season 2", episodes:[nextSeason]}, {title:"Extras", episodes:[]}]
    }
    onShow()
    check(m.showArt.uri = "wide.jpg" and not m.posterFrame.visible, "Widescreen art takes priority")
    check(m.showTitle.font.size = 54 and m.showCast.text = "Starring: A. Star", "Series heading and cast")
    check(m.showSubtitles.text = "Subtitles: Full tracks on 1 of 3 episodes", "Series captions stay distinct")
    check(m.episodes.content.GetChild(0).watched and m.episodes.content.GetChild(0).shortDescriptionLine1 = "1h", "Completed row and runtime")
    check(m.episodes.content.GetChild(1).playStart = 420, "Partial progress reaches the row")
    check(episodeRowContent({title:"Credits", duration:1800, resume_position:1780}).playStart = 0, "The episode row agrees with title-page resume eligibility")
    focusBrowser()
    check(m.primaryHint.visible and m.actionHint.text = "Episodes" and m.destination.text = "Library", "Season actions include the library return path")
    m.top.fromSearch = true
    focusBrowser()
    check(m.destination.text = "Search", "A series opened from a result identifies Search as its return path")
    check(onKeyEvent("right", true) and m.episodes.focused, "Right moves into episodes")
    check(not m.episodeScroll.visible, "Short seasons need no scroll hint")
    check(m.actionHint.text = "Details" and m.destination.text = "Seasons", "Episode actions explain how to return to seasons")
    m.top.fromSearch = false
    m.seasons.focused = false
    m.episodes.itemFocused = 1
    onEpisodeFocus()
    check(m.preview.text = "23m left  ·  Episodes 2–3 · The Crossing" and m.episodeCount.text = "2 of 2", "Selected episode preview")
    check(m.episodeSubtitles.text = "Subtitles: Available · English", "Selected caption state is independent")
    previewWidth = m.preview.width
    check(previewWidth > 500 and m.preview.translation[0] + previewWidth + 20 = m.episodeSubtitles.translation[0], "A short caption frees space for the preview without overlap")
    second.subtitle_summary = {count:3, has_full:true, has_sdh:true, languages:["eng","spa"]}
    onEpisodeFocus()
    check(m.preview.width < previewWidth and m.episodeSubtitles.width + m.episodeSubtitles.translation[0] = 1152, "Multiple caption languages stay aligned to the safe area")
    root = m.episodes.content
    updateProgress({id:12, duration:1800, completed:false, resume_position:720})
    check(m.preview.text = "18m left  ·  Episodes 2–3 · The Crossing" and root.GetChild(1).playStart = 720, "Saved position updates only the current row and its preview")
    updateProgress({id:12, duration:0, completed:true, resume_position:1800})
    check(root.GetChild(1).watched and root.GetChild(1).playStart = 0 and root.GetChild(1).length = 1800, "Completion clears progress and retains known duration")
    check(m.episodes.itemFocused = 1 and m.episodes.focused and m.top.episodeRequested = 0, "History does not steal focus or open a title")
    updateProgress({id:21, duration:0, completed:true, resume_position:0})
    updateProgress({id:9001, duration:3600, completed:true, resume_position:0})
    check(m.seasonIndex = 0 and m.episodeCount.text = "2 of 2", "Old or unrelated updates cannot move the cursor")
    m.episodes.itemSelected = 1
    onEpisode()
    check(m.top.selectedEpisode.id = 12 and m.top.selectedEpisode.completed and m.top.episodeRequested = 1, "Selection uses the latest acknowledged playback state")
    check(onKeyEvent("back", true) and m.seasons.focused, "Back from episodes moves to seasons")
    check(m.destination.text = "Library", "Back updates the displayed return path")
    m.episodes.focused = false
    onEpisode()
    check(m.top.episodeRequested = 1 and not onKeyEvent("back", true), "Inactive rows cannot select and season Back bubbles")
    m.seasons.itemFocused = 1
    check(onKeyEvent("right", true), "Quick Right switches to the newly focused season")
    check(m.episodes.focused and m.seasonIndex = 1, "Adjacent season loads before the episode list receives focus")
    m.seasons.focused = false
    m.episodes.focused = false
    check(m.preview.text = nextSeason.title and m.episodes.content.GetChild(0).shortDescriptionLine1 = "", "Unknown runtime and missing episode_title")
    check(m.episodes.content.GetChild(0).watched, "A save from another season is reflected when opened")
    loadSeason(0)
    check(m.episodes.jumpToItem = 1 and m.episodeCount.text = "2 of 2", "Season switch retains selected episode")
    check(selectEpisodeId(21) and m.seasons.jumpToItem = 1 and m.episodes.jumpToItem = 0, "Autoplay updates season and row")
    check(not selectEpisodeId(99) and m.seasonIndex = 1, "Unknown autoplay target preserves selection")
    loadSeason(2)
    focusEpisodes()
    check(m.empty.visible and not m.episodes.focused and m.episodeSubtitles.text = "", "Empty collections clear stale details and avoid dead focus")
    check(not m.primaryHint.visible and m.returnHint.translation[0] = 0, "An empty collection only hints at the available Back action")

    m.top.showData.continue_watching = true
    m.top.showData.resume_episode = second
    m.top.showData.backdrop_url = ""
    m.top.showData.title = "A much longer title for the series display"
    m.top.showData.cast = []
    onShow()
    check(m.episodes.jumpToItem = 1 and m.episodeCount.text = "2 of 2", "Resume selects its exact physical episode")
    check(m.showTitle.font.size = 36 and m.showCast.text = "", "Long title and missing cast do not retain the previous layout")
    check(m.showPoster.uri = "one-sheet.jpg" and not m.posterFrame.visible, "Portrait artwork waits for loading")
    m.showPoster.loadStatus = "ready"
    onPosterStatus()
    check(m.posterFrame.visible, "A ready portrait is shown uncropped")
    m.top.showData.landscape_url = "landscape.jpg"
    onShow()
    check(m.showArt.uri = "landscape.jpg" and not m.posterFrame.visible, "Landscape art replaces a previous portrait")
    m.showArt.loadStatus = "failed"
    onBackdropStatus()
    check(m.showPoster.uri = "one-sheet.jpg", "Failed wide art falls back to an available portrait")
    m.top.showData.title = "WWWWWWWW WWWWWWWWW"
    m.top.showData.seasons[1].title = "Сезон 2"
    onShow()
    check(m.showTitle.font.size = 36, "A broad 18-character title can use both lines")
    check(m.seasons.font.uri = "pkg:/fonts/DejaVuSans.ttf" and m.seasons.focusedFont.uri = "pkg:/fonts/DejaVuSans-Bold.ttf", "Mixed-script season lists work in either focus state")
    m.top.showData.title = "WWWWWWWWWWWWWWWWWW"
    onShow()
    check(m.showTitle.font.size = 30, "A wide unbroken title shrinks again")
    check(m.episodeSubtitles.font.size = 18 and m.showTitle.font.uri = "pkg:/fonts/Outfit-Bold.ttf", "Measuring wide titles preserves the caption and display fonts")
    m.top.showData.title = "Зима"
    onShow()
    check(m.showTitle.text = "Зима" and m.showTitle.font.size = 54 and m.showTitle.font.uri = "pkg:/fonts/DejaVuSans-Bold.ttf", "Short titles recover the full display size in a new script")
    check(m.episodeSubtitles.font.size = 18 and m.episodeSubtitles.font.uri = "pkg:/fonts/DM-Sans.ttf", "Measuring a Cyrillic title never changes the footer font")
    m.top.showData = {kind:"show", title:"Empty", seasons:[]}
    onShow()
    focusBrowser()
    check(m.top.focused and m.showArt.uri = "pkg:/images/hero-fallback.png" and m.showPoster.uri = "", "Missing art and seasons reset together")
    check(m.showTitle.text = "Empty" and m.showTitle.font.size = 54 and m.showTitle.font.uri = "pkg:/fonts/Outfit-Bold.ttf", "Next title restores the primary typeface")
    check(m.seasons.font.uri = "pkg:/fonts/DM-Sans.ttf" and m.seasons.focusedFont.uri = "pkg:/fonts/Outfit-Bold.ttf", "New shows restore the display fonts")
    check(m.showDescription.text = "" and m.captionLine.translation[1] = 132, "Missing synopsis and cast collapse the banner copy")
    check(not onKeyEvent("back", false) and m.top.episodeRequested = 1, "Browsing never issues phantom selections")
    seasons = []
    for s = 1 to 64
        episodes = []
        for e = 1 to 64
            episodes.Push({id:s*1000+e, title:"Episode " + e.ToStr(), duration:1800})
        end for
        seasons.Push({title:"Season " + s.ToStr(), episodes:episodes})
    end for
    m.top.showData = {kind:"show", title:"Archive", seasons:seasons, season_count:64, episode_count:4096, continue_watching:true, resume_episode:{id:64064}}
    onShow()
    check(m.seasonIndex = 63 and m.episodes.jumpToItem = 63, "A deep resume target remains reachable")
    check(m.episodes.content.GetChildCount() = 64, "Only the displayed season creates episode ContentNodes")
    m.seasons.focused = false
    focusEpisodes()
    check(m.episodeScroll.visible and m.episodeCount.width = 168, "Long seasons show episode scrolling beside the count")
    focusBrowser()
    check(not m.episodeScroll.visible and m.episodeCount.width = 200, "The cue disappears when Up and Down move through seasons")
    root = m.episodes.content
    for i = 1 to 50
        updateProgress({id:64064, duration:1800, completed:false, resume_position:400+i})
    end for
    check(root.GetChild(63).playStart = 450 and m.episodeCount.text = "64 of 64", "Periodic integer-ID saves preserve the list and focus in a large series")
    print "PASS: Series browser"
end sub

function findChild(id as string) as object
    return {font:{}, focusedFont:{}, focused:false, SetFocus:recordFocus, HasFocus:hasFocus, ObserveField:observe}
end function

function measureLine() as object
    if Left(m.text, 1) = "W" then return {width:Len(m.text) * m.font.size}
    if m.font.size = 54 then return {width:Len(m.text) * 28}
    return {width:Len(m.text) * 9}
end function

sub recordFocus(value as boolean)
    m.focused = value
end sub

function hasFocus() as boolean
    return m.focused
end function

sub observe(field as string, handler as string)
end sub

sub check(condition as boolean, message as string)
    if not condition then print "FAIL: "; message : stop
end sub
