' Title-specific display and focus are isolated from the playback Tasks.
sub initializeTitleView()
    for each id in [
        "titleArt", "poster", "titlePortrait", "movieTitle", "titleContext", "titleMetadata", "movieInfo", "titleCast",
        "titleStack", "titleActions", "play", "restart", "moreInfo", "watchMeter", "elapsed", "timeLeft", "titleReveal",
        "backHint", "audioControls", "titleCopy", "infoPanel", "infoHeading", "infoBody", "scrollHint"
    ]
        m[id] = m.top.FindNode(id)
    end for
    m.play.ObserveField("buttonSelected", "onPrimaryAction")
    m.restart.ObserveField("buttonSelected", "onRestart")
    m.moreInfo.ObserveField("buttonSelected", "openTitleInfo")
    m.top.FindNode("infoClose").ObserveField("buttonSelected", "closeTitleInfo")
    m.movieInfo.ObserveField("text", "layoutTitleCopy")
    ' ScrollableText has no overflow field. Keep a detached label and allow
    ' one layout pass for fonts that are not ready on the first read.
    m.infoMeasure = CreateObject("roSGNode", "Label")
    m.infoMeasure.lineSpacing = m.infoBody.lineSpacing
    m.infoMeasure.wrap = true
    m.infoLayoutTimer = m.infoPanel.CreateChild("Timer")
    m.infoLayoutTimer.duration = 0.1
    m.infoLayoutTimer.repeat = false
    m.infoLayoutTimer.ObserveField("fire", "finishInfoLayout")
    m.titleArt.ObserveField("loadStatus", "onTitleArtStatus")
    m.poster.ObserveField("loadStatus", "onTitlePortraitStatus")
end sub

sub onPrimaryAction()
    ' Start over, automatic retry and autoplay apply only to that single request.
    m.launchIntent = "resume"
    m.fallbackResume = 0
    onPlay()
end sub

sub presentTitle(movie as object)
    view = MoviePresentation(movie)
    heading = TitleHeading(movie)
    m.titlePortrait.visible = false
    m.poster.uri = ""
    m.titleArt.uri = view.heroImage
    onTitleArtStatus()
    titleSize = 64
    if Len(heading.name) > 17 then titleSize = 46
    if Len(heading.name) > 42 then titleSize = 38
    if Len(heading.name) > 58 then titleSize = 32
    CinemaSizedLabel(m.movieTitle, heading.name, titleSize, true)
    CinemaLabel(m.titleContext, heading.context, true)
    CinemaLabel(m.titleMetadata, TitleFacts(movie, view, heading.chapter), true)
    CinemaLabel(m.titleCast, TitleCast(movie))
    m.detailsInfo = ""
    if view.description <> "" then m.detailsInfo = TitleSummary(movie, 320)
    CinemaLabel(m.movieInfo, m.detailsInfo)
    m.sourceInfo = TitleSourceLine(movie)
    m.moreInfo.visible = m.detailsInfo <> "" or m.titleCast.text <> "" or Len(heading.name) > 30 or m.sourceInfo <> ""
    m.returnHint = "Back to library"
    if m.library.searchOpen then m.returnHint = "Back to search"
    if m.fromShow then m.returnHint = "Back to episodes"
    m.backHint.text = m.returnHint
    m.titleActions.visible = true
    m.audioControls.visible = true
    updateTitleProgress()
    updateAudioHint()
    m.titleReveal.control = "stop"
    m.titleReveal.control = "start"
end sub

sub onTitleArtStatus()
    if m.selected = invalid then return
    if m.titleArt.uri = "pkg:/images/hero-fallback.png" or m.titleArt.loadStatus = "failed"
        m.poster.uri = MediaText(m.selected.poster_url)
        onTitlePortraitStatus()
    else
        m.titlePortrait.visible = false
    end if
end sub

sub onTitlePortraitStatus()
    usePortrait = m.titleArt.uri = "pkg:/images/hero-fallback.png" or m.titleArt.loadStatus = "failed"
    m.titlePortrait.visible = usePortrait and m.poster.uri <> "" and m.poster.loadStatus = "ready"
end sub

sub updateTitleProgress()
    state = TitleProgress(m.selected)
    if not state.canResume and m.restart.HasFocus() then m.play.SetFocus(true)
    m.play.text = "Play"
    m.moreInfo.translation = [192,0]
    if state.canResume
        m.play.text = "Resume"
        m.moreInfo.translation = [424,0]
    end if
    m.restart.visible = state.canResume
    m.watchMeter.visible = state.remaining <> ""
    m.elapsed.width = 310 * state.fraction
    m.timeLeft.text = state.remaining
    layoutTitleCopy()
end sub

sub layoutTitleCopy()
    m.titleStack.translation = [64,294]
    m.titleActions.translation = [64,504]
    if m.watchMeter.visible then m.titleStack.translation = [64,264]
    if m.movieInfo.text = "" and m.titleCast.text = ""
        m.titleStack.translation = [64,306]
        if not m.watchMeter.visible then m.titleActions.translation = [64,442]
    end if
end sub

function moveTitleFocus(key as string) as boolean
    actions = [m.play]
    if m.restart.visible then actions.Push(m.restart)
    if m.moreInfo.visible then actions.Push(m.moreInfo)
    for index = 0 to actions.Count() - 1
        if actions[index].HasFocus()
            if key = "right" and index < actions.Count() - 1
                actions[index+1].SetFocus(true)
                return true
            else if key = "left" and index > 0
                actions[index-1].SetFocus(true)
                return true
            end if
        end if
    end for
    return false
end function

sub openTitleInfo()
    if m.mode <> "details" or not m.moreInfo.visible then return
    heading = m.movieTitle.text
    paragraphs = []
    if Len(heading) > 26
        paragraphs.Push(heading)
        heading = "About this movie"
        if m.selected.kind = "episode" then heading = "About this episode"
    end if
    if m.titleMetadata.text <> "" then paragraphs.Push(m.titleMetadata.text)
    if m.detailsInfo <> "" then paragraphs.Push(TitleSummary(m.selected, 1200))
    if m.titleCast.text <> "" then paragraphs.Push(m.titleCast.text)
    if m.sourceInfo <> "" then paragraphs.Push(m.sourceInfo)
    CinemaLabel(m.infoHeading, heading, true)
    CinemaLabel(m.infoBody, paragraphs.Join(Chr(10) + Chr(10)))
    ' Reserve the native scrollbar and its spacing when estimating line wraps.
    m.infoMeasure.width = m.infoBody.width - 30
    m.infoMeasure.font = m.infoBody.font
    m.infoMeasure.text = m.infoBody.text
    m.readerOpenClock = CreateObject("roTimespan")
    m.readerOpenClock.Mark()
    m.readerCloseKey = ""
    m.mode = "info"
    m.titleCopy.visible = false
    m.infoPanel.visible = true
    m.scrollHint.visible = m.infoMeasure.localBoundingRect().height > m.infoBody.height
    m.infoLayoutTimer.control = "start"
    m.backHint.text = "Back to title"
    m.infoBody.SetFocus(true)
end sub

sub finishInfoLayout()
    if m.mode <> "info" or m.infoMeasure.text = "" then return
    height = m.infoMeasure.localBoundingRect().height
    if height > 0 then m.scrollHint.visible = height > m.infoBody.height
    m.infoMeasure.text = ""
end sub

sub closeTitleInfo()
    if m.mode <> "info" then return
    m.readerOpenClock = invalid
    m.infoLayoutTimer.control = "stop"
    m.infoMeasure.text = ""
    m.scrollHint.visible = false
    m.mode = "details"
    m.infoPanel.visible = false
    m.infoBody.text = ""
    m.titleCopy.visible = true
    m.backHint.text = m.returnHint
    m.moreInfo.SetFocus(true)
end sub
