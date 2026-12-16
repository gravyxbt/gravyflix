sub init()
    m.top.backgroundColor = "0x090B10FF"
    if m.top.HasField("focusable") then m.top.focusable = true
    m.top.backgroundUri = ""
    applyRokuPalette()
    for each id in ["library", "details", "video", "showBrowser", "playbackMenu"]
        m[id] = m.top.FindNode(id)
    end for
    observeTitleActions()
    m.library.ObserveField("refreshRequested", "refreshLibrary")
    m.library.ObserveField("retryRequested", "retryLibrary")
    initializeTitleView()
    m.video.ObserveField("state", "onVideoState")
    m.video.ObserveField("exitRequested", "exitPlayback")
    initializeAutoplay()
    initializeHistory()
    m.fromShow = false
    m.mode = "library"
    m.loading = false
    m.movies = []
    m.progressVersions = {}
    m.top.SetFocus(true)
    initializeProfiles()
end sub

sub observeTitleActions()
    ' Navigation observes explicit user commands, never mutable cached payloads.
    m.library.ObserveField("titleRequested", "onSelected")
    m.library.ObserveField("playRequested", "onHeroPlay")
    m.showBrowser.ObserveField("episodeRequested", "onEpisodeSelected")
end sub

sub refreshLibrary()
    loadMovies(true)
end sub

sub retryLibrary()
    ' Repeat only the failed operation. A catalog read never requires a scan.
    loadMovies(m.retryScan = true)
end sub

sub loadMovies(rescan = false as boolean, preserveLibrary = false as boolean)
    if m.loading then return
    m.loading = true
    m.historyDirty = false
    m.preserveLibrary = preserveLibrary
    if not preserveLibrary then m.library.statusText = "Loading your library..."
    m.task = CreateObject("roSGNode", "ApiTask")
    m.task.url = ServerUrl() + "/api/library/browse"
    m.task.progressOnly = preserveLibrary
    m.task.profileId = m.profileId
    if preserveLibrary
        if m.progressVersions <> invalid then m.task.knownProgress = m.progressVersions
        m.task.savedTitles = m.savedTitles
        m.savedTitles = {}
    end if
    if rescan
        m.library.statusText = "Scanning for new movies and episodes..."
        m.task.scanUrl = ServerUrl() + "/api/library/scan"
    end if
    m.task.ObserveField("result", "onMovies")
    m.task.control = "RUN"
end sub

sub onMovies(event = invalid as dynamic)
    if event <> invalid
        if not event.GetRoSGNode().IsSameNode(m.task) then return
    end if
    m.loading = false
    result = m.task.result
    if result.error <> invalid
        if m.preserveLibrary
            print "API: background library update failed: "; result.error
            if m.task.savedTitles <> invalid
                m.savedTitles.Append(m.task.savedTitles)
                m.historyDirty = true
            end if
            return
        end if
        m.retryScan = result.scanFailed = true
        heading = "We couldn’t load your library"
        if m.retryScan then heading = "We couldn’t scan your library"
        help = "Check that your Gravyflix server is online, then try again."
        m.library.statusText = heading + Chr(10) + help + Chr(10) + result.error
        return
    end if
    if result.versions <> invalid then m.progressVersions = result.versions
    if m.preserveLibrary
        if result.movies.Count() > 0
            m.movies = MergeLibraryProgress(m.movies, result.movies)
            m.library.CallFunc("updateCachedMovies", result.movies)
        end if
        if result.saved <> invalid
            for each saved in result.saved
                applyTitleProgress(saved)
            end for
        end if
    else
        m.movies = result.movies
        m.library.movies = m.movies
    end if
    if m.historyDirty = true then refreshSavedTitles()
end sub

sub onSelected()
    if m.mode <> "library" or not m.library.visible then return
    openTitle(m.library.selectedMovie)
end sub

sub onHeroPlay()
    if m.mode <> "library" or not m.library.visible then return
    item = m.library.playMovie
    if item = invalid then return
    target = HomeResumeTarget(item)
    if item.kind = "show" and target <> invalid
        resetAutoplay()
        m.fromShow = true
        m.showBrowser.fromSearch = m.library.searchOpen
        m.showBrowser.showData = item
        openMovie(target)
    else
        openTitle(item)
    end if
    if m.mode = "details" then onPlay()
end sub

sub openTitle(item as object)
    if item = invalid then return
    resetAutoplay()
    m.fromShow = false
    if item.kind = "show"
        m.library.visible = false
        m.showBrowser.fromSearch = m.library.searchOpen
        m.showBrowser.showData = item
        m.showBrowser.visible = true
        m.mode = "show"
        m.showBrowser.CallFunc("focusBrowser")
    else
        openMovie(item)
    end if
end sub

sub onEpisodeSelected()
    if m.mode <> "show" or not m.showBrowser.visible then return
    resetAutoplay()
    m.fromShow = true
    m.showBrowser.visible = false
    openMovie(m.showBrowser.selectedEpisode)
end sub

sub openMovie(movie as object)
    if movie = invalid then return
    m.launchIntent = "resume"
    m.compatibleRetry = false
    m.retryUsed = false
    m.fallbackResume = 0
    m.audioOriginal = false
    m.selected = movie
    print "UI: selected movie id "; m.selected.id
    presentTitle(movie)
    m.library.visible = false
    m.details.visible = true
    m.mode = "details"
    m.play.SetFocus(true)
    loadCaptionIndicator()
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if m.returnBackHeld = true
        ' Focus has returned from playback or preparation to the title.
        ' Do not let repeats of the same Back press leave that title too.
        if key = "back"
            if not press then m.returnBackHeld = false
            return true
        end if
        if press then m.returnBackHeld = false
    end if
    if m.playbackMenu <> invalid
        if m.playbackMenu.visible then return playbackMenuKey(key, press)
    end if
    if m.mode = "info" and m.readerOpenClock <> invalid
        ' Ignore opening repeats only until release or a gap in the repeat
        ' stream. A native Button can consume the opener's own key-up.
        if key = "OK" and press and m.readerOpenClock.TotalMilliseconds() < 700
            m.readerOpenClock.Mark()
            return true
        end if
        if key = "OK" or press then m.readerOpenClock = invalid
    end if
    if m.mode = "info" and (key = "back" or key = "OK")
        ' Keep the reader in front until key-up. Repeats cannot reactivate
        ' More info or navigate back a second time on the title underneath.
        if press
            m.readerCloseKey = key
        else if key = m.readerCloseKey
            m.readerCloseKey = ""
            closeTitleInfo()
        end if
        return true
    end if
    if not press then return false
    if m.mode = "info" and (key = "up" or key = "down" or key = "left" or key = "right") then return true
    if m.mode = "details" and (key = "left" or key = "right") then return moveTitleFocus(key)
    if key = "options" and (m.mode = "details" or m.mode = "info")
        showPlaybackOptions(true)
        return true
    end if
    if key = "back" and m.mode = "preparing"
        m.returnBackHeld = true
        showDetails()
        return true
    end if
    if key = "back" and (m.mode = "video" or m.mode = "transition")
        m.returnBackHeld = true
        exitPlayback()
        return true
    end if
    if key = "back" and m.mode = "show"
        m.showBrowser.visible = false
        m.library.visible = true
        m.mode = "library"
        m.library.CallFunc("focusHome")
        if m.historyDirty = true then loadMovies(false, true)
        return true
    end if
    if key = "back" and m.mode = "details"
        cancelCaptionIndicator()
        m.details.visible = false
        if m.fromShow
            m.showBrowser.visible = true
            m.mode = "show"
            m.showBrowser.CallFunc("focusEpisodes")
            return true
        end if
        m.library.visible = true
        m.mode = "library"
        m.library.CallFunc("focusHome")
        if m.historyDirty = true then loadMovies(false, true)
        return true
    end if
    return false
end function

sub exitPlayback()
    if m.mode <> "video" and m.mode <> "transition" then return
    ' The release may already have reached Video before this notification.
    if m.video.backHeld = true then m.returnBackHeld = true
    ' Change mode before stop: synchronous/late finished events must not autoplay.
    m.mode = "details"
    m.autoplayCancelled = true
    m.queuedAutoplay = invalid
    endHistory("stopped")
    m.video.control = "stop"
    showDetails()
    print "VIDEO: exited to title details"
end sub

sub showPlaybackPreparation()
    m.mode = "preparing"
    m.titleActions.visible = false
    m.audioControls.visible = false
    m.backHint.text = "Back to cancel"
    CinemaLabel(m.movieInfo, "Checking playback compatibility...")
    m.top.SetFocus(true)
end sub

sub onPlay()
    if m.mode <> "details" then return
    cancelCaptionIndicator()
    showPlaybackPreparation()
    m.playbackTask = CreateObject("roSGNode", "PlaybackTask")
    m.playbackTask.baseUrl = ServerUrl()
    m.playbackTask.movieId = m.selected.id
    m.playbackTask.profileId = m.profileId
    m.playbackTask.intent = m.launchIntent
    if m.audioOriginal then m.playbackTask.mode = "original"
    if m.compatibleRetry then m.playbackTask.mode = "compatible"
    m.playbackTask.ObserveField("statusText", "onAudioStatus")
    m.playbackTask.ObserveField("result", "onAudioReady")
    m.playbackTask.control = "RUN"
end sub

function needsPreparation() as boolean
    if isMkv() then return true
    if m.selected = invalid then return false
    if m.selected.filename = invalid then return false
    return LCase(Right(m.selected.filename, 4)) = ".avi"
end function

function isMkv() as boolean
    if m.selected = invalid then return false
    if m.selected.filename = invalid then return false
    return LCase(Right(m.selected.filename, 4)) = ".mkv"
end function

sub updateAudioHint()
    text = "Playback options  ·  Automatic"
    if m.compatibleRetry then text = "Playback options  ·  Compatible H.264/AAC"
    if m.audioOriginal then text = "Playback options  ·  Original file"
    m.top.FindNode("audioHint").text = text
end sub

sub onAudioStatus(event as object)
    if m.mode <> "preparing" then return
    if m.playbackTask = invalid then return
    if event.GetRoSGNode().IsSameNode(m.playbackTask) then CinemaLabel(m.movieInfo, event.GetData())
end sub

sub onAudioReady(event as object)
    if m.mode <> "preparing" then return
    if m.playbackTask = invalid then return
    if not event.GetRoSGNode().IsSameNode(m.playbackTask) then return
    plan = event.GetData()
    if plan.error <> invalid
        showDetails()
        CinemaLabel(m.movieInfo, PlaybackFailureText(plan.error))
        return
    end if
    startVideo(plan)
end sub

sub onSubtitlesReady(event as object)
    if m.mode <> "preparing" or m.subtitleTask = invalid then return
    if not event.GetRoSGNode().IsSameNode(m.subtitleTask) then return
    plan = {stream_url: m.selected.stream_url, stream_format: m.selected.stream_format}
    data = event.GetData()
    if data.tracks <> invalid then plan.subtitle_tracks = data.tracks
    if data.intro <> invalid then plan.intro = data.intro
    if data.credits_start <> invalid then plan.credits_start = data.credits_start
    m.subtitleTask.UnobserveField("result")
    m.subtitleTask = invalid
    startVideo(plan)
end sub

sub startVideo(plan as object)
    content = CreateObject("roSGNode", "ContentNode")
    content.title = m.selected.title
    content.url = plan.stream_url
    content.streamFormat = "mp4"
    if plan.stream_format <> invalid then content.streamFormat = plan.stream_format
    if m.selected.duration <> invalid then content.length = m.selected.duration
    print "VIDEO: starting "; content.url; " format="; content.streamFormat
    tracks = []
    if plan.subtitle_tracks <> invalid
        for each caption in plan.subtitle_tracks
            tracks.Push({Language: caption.language, Description: caption.description, TrackName: caption.url})
        end for
    end if
    content.SubtitleTracks = tracks
    print "SUBTITLE: attached "; tracks.Count(); " tracks; Down opens subtitle selection"
    ' The new foreground lease is already acquired: release the old lookahead now.
    stopNextEpisodePreparation()
    m.selected.credits_start = invalid
    if plan.credits_start <> invalid then m.selected.credits_start = plan.credits_start
    prepareAutoplayForSelection()
    m.video.intro = {}
    if plan.intro <> invalid then m.video.intro = plan.intro
    m.video.heading = TitleHeading(m.selected)
    m.video.controlsEnabled = true
    m.video.content = content
    m.mode = "video"
    m.details.visible = false
    m.video.visible = true
    m.video.SetFocus(true)
    m.currentDelivery = plan.delivery
    beginHistory(plan)
    if m.fallbackResume > 0
        m.resumePending = m.fallbackResume
        m.fallbackResume = 0
    end if
    m.video.control = "play"
end sub

sub showDetails()
    m.video.controlsEnabled = false
    stopNextEpisodePreparation()
    hideNextUp()
    cancelCaptionIndicator()
    if m.subtitleTask <> invalid
        m.subtitleTask.cancelled = true
        m.subtitleTask.UnobserveField("result")
        m.subtitleTask = invalid
    end if
    if m.playbackTask <> invalid
        m.playbackTask.cancelled = true
        m.playbackTask.UnobserveField("result")
        m.playbackTask.UnobserveField("statusText")
        m.playbackTask = invalid
    end if
    CinemaLabel(m.movieInfo, m.detailsInfo)
    m.titleActions.visible = true
    m.audioControls.visible = true
    m.backHint.text = m.returnHint
    m.video.visible = false
    m.details.visible = true
    m.mode = "details"
    m.play.SetFocus(true)
    if m.historyDirty = true then refreshSavedTitles()
end sub

sub onVideoState()
    state = m.video.state
    historyState(state)
    print "VIDEO: state "; state
    if m.mode = "transition"
        if state = "stopped" then launchQueuedAutoplay()
        return
    end if
    if m.mode <> "video" then return
    if state = "playing"
        updateNextUp()
        startNextEpisodePreparation()
    end if
    if state = "error"
        print "VIDEO ERROR: code="; m.video.errorCode; " message="; m.video.errorMsg
        print "VIDEO ERROR: "; m.video.errorStr
        print "VIDEO ERROR: info="; FormatJson(m.video.errorInfo)
        if m.video.errorCode = -5 and not m.retryUsed and not m.audioOriginal and m.currentDelivery <> "video_convert"
            m.fallbackResume = m.historyPosition
            m.retryUsed = true
            m.compatibleRetry = true
            updateAudioHint()
            showDetails()
            print "VIDEO: one compatible retry after decoder failure"
            onPlay()
            return
        end if
        showDetails()
        CinemaLabel(m.movieInfo, PlaybackFailureText(m.video.errorMsg, m.video.errorCode))
    else if state = "finished"
        ' Never start another title while the countdown was hidden behind
        ' subtitles, a seek, or another control through the end of the video.
        if m.nextItem <> invalid and not m.autoplayCancelled and m.nextUp.visible
            requestAutoplay()
        else
            showDetails()
        end if
    else if state = "stopped"
        showDetails()
    end if
end sub

sub cancelCaptionIndicator()
    if m.captionInfoTask <> invalid
        m.captionInfoTask.cancelled = true
        m.captionInfoTask.UnobserveField("result")
        m.captionInfoTask = invalid
    end if
end sub

sub loadCaptionIndicator()
    cancelCaptionIndicator()
    m.top.FindNode("subtitleHint").text = SubtitleIndicatorLabel(m.selected.subtitle_summary)
    m.captionInfoTask = CreateObject("roSGNode", "SubtitleTask")
    m.captionInfoTask.baseUrl = ServerUrl()
    m.captionInfoTask.movieId = m.selected.id
    m.captionInfoTask.ObserveField("result", "onCaptionIndicator")
    m.captionInfoTask.control = "RUN"
end sub

sub onCaptionIndicator(event as object)
    if (m.mode <> "details" and m.mode <> "info") or m.captionInfoTask = invalid then return
    if not event.GetRoSGNode().IsSameNode(m.captionInfoTask) then return
    data = event.GetData()
    if data.error = invalid
        m.top.FindNode("subtitleHint").text = SubtitleIndicatorLabel(SubtitleSummaryFromTracks(data))
    end if
    cancelCaptionIndicator()
end sub

sub showPlaybackOptions(openingKeyDown = false as boolean)
    m.openingOptions = openingKeyDown
    m.optionCloseKey = ""
    m.optionReturn = m.play
    if m.restart.HasFocus() then m.optionReturn = m.restart
    if m.moreInfo.HasFocus() then m.optionReturn = m.moreInfo
    if m.mode = "info" then m.optionReturn = m.infoBody
    choice = 0
    if m.compatibleRetry then choice = 1
    if m.audioOriginal then choice = 2
    m.playbackMenu.model = PlaybackModeMenu(m.movieTitle.text, choice)
    m.playbackMenu.cursor = choice
    m.playbackMenu.visible = true
    m.top.SetFocus(true)
end sub

function playbackMenuKey(key as string, press as boolean) as boolean
    ' Repeats from the press that opened the sheet cannot also dismiss it.
    if key = "options" and m.openingOptions
        if not press then m.openingOptions = false
        return true
    end if
    if press
        if m.optionCloseKey <> "" then return true
        if key = "up" or key = "down"
            m.playbackMenu.cursor = MenuCursor(m.playbackMenu.cursor, key, 3)
        else if key = "back" or key = "left" or key = "options" or key = "OK"
            m.optionCloseKey = key
        end if
        return true
    end if
    ' Keep focus on the scene until key-up so a held OK cannot activate Play
    ' and a held Back cannot leave the title beneath the picker.
    if key <> m.optionCloseKey then return true
    m.optionCloseKey = ""
    if key = "OK"
        m.audioOriginal = m.playbackMenu.cursor = 2
        m.compatibleRetry = m.playbackMenu.cursor = 1
        m.retryUsed = false
        updateAudioHint()
    end if
    m.playbackMenu.visible = false
    if m.optionReturn.visible then m.optionReturn.SetFocus(true) else m.play.SetFocus(true)
    return true
end function

' Let the native search keyboard, profile editor and dialogs inherit the same
' contrast and focus treatment without implementing their input behavior.
sub applyRokuPalette()
    if not m.top.HasField("palette") then return
    palette = CreateObject("roSGNode", "RSGPalette")
    if palette = invalid then return
    palette.colors = {
        PrimaryTextColor: "0xFFF9F3FF", SecondaryItemColor: "0xCCD0D8FF"
        FocusColor: "0xFFF9F3FF", FocusItemColor: "0x090B10FF"
        KeyboardColor: "0xFFFFFF20", InputFieldColor: "0xFFFFFF26"
        DialogBackgroundColor: "0x13151CFF", DialogTextColor: "0xFFF9F3FF"
        DialogItemColor: "0xFFF9F3FF", DialogSecondaryTextColor: "0xCCD0D8FF"
        DialogSecondaryItemColor: "0xCCD0D8FF", DialogKeyboardColor: "0xFFFFFF20"
        DialogInputFieldColor: "0xFFFFFF26", DialogFootprintColor: "0xFFFFFF26"
        DialogFocusColor: "0xFFF9F3FF", DialogFocusItemColor: "0x090B10FF"
    }
    m.top.palette = palette
end sub
