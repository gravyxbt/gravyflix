sub Main()
    m.mode = "details"
    m.fromShow = true
    m.library = {searchOpen:true}
    for each id in ["titleArt", "poster", "titlePortrait", "movieTitle", "titleContext", "titleMetadata", "movieInfo", "titleCast", "titleStack", "titleActions", "watchMeter", "elapsed", "timeLeft", "titleReveal", "backHint", "audioControls", "infoHeading", "infoPanel", "titleCopy"]
        m[id] = {font:{}}
    end for
    m.play = action(true)
    m.restart = action(false)
    m.moreInfo = action(false)
    m.selected = {id:1,kind:"episode",title:"Episode 3 · A Summer Night",episode_number:3,season_number:2,show_title:"Orbit",poster_url:"portrait",resume_position:400,duration:600,description:"A river crosses the city."}
    presentTitle(m.selected)
    check(m.movieTitle.text = "A Summer Night" and m.titleMetadata.text = "Season 2  ·  Episode 3  ·  10m", "Chapter and title use separate lines")
    check(m.titleContext.text = "ORBIT" and m.backHint.text = "Back to episodes", "Episode context and return action match")
    check(m.poster.uri = "portrait" and not m.titlePortrait.visible, "Portrait waits for decoding")
    m.poster.loadStatus = "ready"
    onTitlePortraitStatus()
    check(m.titlePortrait.visible, "Complete portrait becomes visible")
    check(moreFocus("right", m.restart), "Resume goes right to Start over")
    m.play.focused = false
    check(moreFocus("right", m.moreInfo), "Start over goes right to More info")
    m.restart.focused = false
    check(not moveTitleFocus("right"), "Right does not wrap off the last action")
    m.infoBody = {font:{}, width:650, height:306, SetFocus:recordFocus}
    m.infoMeasure = {height:250,localBoundingRect:measureReader}
    m.infoLayoutTimer = {}
    m.scrollHint = {}
    openTitleInfo()
    check(m.readerOpenClock <> invalid, "The reader watches for repeats of its opening OK")
    check(not m.scrollHint.visible, "Short overviews do not show an unnecessary scroll hint")
    check(m.infoMeasure.width = 620 and m.infoLayoutTimer.control = "start", "The reader reserves scrollbar space and schedules one settled measurement")
    check(m.mode = "info" and m.infoPanel.visible and m.infoBody.focused and not m.titleCopy.visible, "Full overview is scrollable and holds focus")
    check(Instr(1, m.infoBody.text, m.selected.description) > 0 and m.backHint.text = "Back to title", "Reading view includes the synopsis and clear return path")
    m.infoMeasure.height = 320
    finishInfoLayout()
    check(m.scrollHint.visible and m.infoMeasure.text = "" and m.infoBody.text <> "", "Delayed word wrapping can reveal overflow without clearing the visible reader")
    closeTitleInfo()
    m.infoMeasure.height = 520
    openTitleInfo()
    check(m.scrollHint.visible, "Reading controls explain how to move through a longer synopsis")
    m.infoMeasure.height = 306
    finishInfoLayout()
    check(not m.scrollHint.visible, "Settled text exactly filling the viewport hides a stale hint")
    closeTitleInfo()
    m.infoMeasure.height = 0
    openTitleInfo()
    m.infoMeasure.height = 500
    closeTitleInfo()
    finishInfoLayout()
    check(not m.scrollHint.visible and m.infoLayoutTimer.control = "stop" and m.infoMeasure.text = "", "Closing before measurement cancels pending hints and releases the copy")
    check(m.infoBody.text = "" and m.mode = "details" and m.backHint.text = "Back to episodes", "Close resets scroll text and restores the correct context")
    check(m.moreInfo.focused, "Close restores More info focus")
    m.selected.completed = true
    updateTitleProgress()
    check(moreFocus("left", m.play), "Hidden Start over is skipped")
    m.moreInfo.focused = false
    m.fromShow = false
    m.selected = {id:2,kind:"movie",title:"The Remarkably Long Journey Across the Northern Edge of the Continent"}
    presentTitle(m.selected)
    check(m.backHint.text = "Back to search", "From Search, movie Back names the result grid")
    openTitleInfo()
    closeTitleInfo()
    check(m.backHint.text = "Back to search", "Returning from More info keeps the original destination")
    m.library.searchOpen = false
    check(m.movieTitle.text = m.selected.title and m.movieTitle.font.size = 32, "Very long titles use the compact two-line display")
    m.selected.title = "One Extraordinary Night"
    presentTitle(m.selected)
    check(m.movieTitle.text = m.selected.title and m.movieTitle.font.size = 46, "Medium-length titles regain their larger size")
    m.selected = {id:2,kind:"movie",title:"Зимняя дорога",backdrop_url:"wide",poster_url:"portrait"}
    presentTitle(m.selected)
    check(not m.moreInfo.visible and not moveTitleFocus("right"), "Sparse metadata leaves only Play focusable")
    check(m.titleArt.uri = "wide" and not m.titlePortrait.visible and m.backHint.text = "Back to library", "New banner clears previous poster and show context")
    check(m.movieTitle.font.uri = "pkg:/fonts/DejaVuSans-Bold.ttf" and m.movieTitle.font.size = 64, "A short Cyrillic title restores full size in the fallback font")
    check(m.titleActions.translation[1] = 442, "Empty synopsis tightens the title to action spacing")
    m.movieInfo.text = "Playback failed."
    layoutTitleCopy()
    check(m.titleActions.translation[1] = 504, "An error expands the layout even on titles without metadata")
    m.titleArt.loadStatus = "failed"
    onTitleArtStatus()
    check(m.titlePortrait.visible, "Broken banner can still use portrait art")
    CinemaLabel(m.movieTitle, "Mélodie · São Paulo", true)
    check(m.movieTitle.font.uri = "pkg:/fonts/Outfit-Bold.ttf", "Recycled label restores display font")
    m.fallbackResume = 100
    onRestart()
    check(m.intent = "restart" and m.fallbackResume = 0, "Start over cancels an old retry position")
    onPrimaryAction()
    check(m.intent = "resume", "Primary action after cancelling a restart resumes normally")
    m.launchIntent = "autoplay"
    onPrimaryAction()
    check(m.intent = "resume", "Primary action after autoplay also resumes normally")
    print "PASS: Title focus and artwork"
end sub
function measureReader() as object
    return {height:m.height}
end function
function action(focused as boolean) as object
    return {focused:focused,visible:true,HasFocus:hasButtonFocus,SetFocus:recordFocus}
end function
function moreFocus(key as string, target as object) as boolean
    target.focused = false
    handled = moveTitleFocus(key)
    return handled and target.focused
end function
function hasButtonFocus() as boolean
    return m.focused
end function
sub recordFocus(focus as boolean)
    m.focused = focus
end sub
sub onPlay()
    m.intent = m.launchIntent
end sub
sub updateAudioHint()
end sub
sub check(condition as boolean, message as string)
    if not condition then print "FAIL: "; message : stop
end sub
