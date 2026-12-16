sub Main()
    m.top = {FindNode:transportNode, paused:false, keepCaptionsClear:false}
    init()
    check(m.togglePlay.text = "Pause" and m.togglePlay.icon = "pause", "Playing offers Pause")
    check(m.transportLayout.translation[1] + 242 < 450 and m.playingShade.visible and not m.pausedShade.visible, "Live controls stay above the caption area")
    m.top.paused = true
    onState()
    check(m.togglePlay.text = "Resume" and m.togglePlay.icon = "play", "Paused offers Resume")
    check(m.transportLayout.translation[1] = 416 and m.pausedShade.visible and not m.playingShade.visible, "The paused layout restores the bottom controls")
    m.top.keepCaptionsClear = true
    onState()
    check(m.transportLayout.translation[1] = 68 and m.playingShade.visible and not m.pausedShade.visible, "Paused controls move to the top while captions remain onscreen")
    check(m.stateLabel.text = "PAUSED" and m.stateIcon.uri = "pkg:/images/icon-pause.png" and m.togglePlay.text = "Resume", "Caption-safe pause preserves state and action")
    m.top.heading = {name:"White Water", context:"THE SOUNDING", chapter:"Season 1  ·  Episode 2"}
    onHeading()
    check(m.nowPlaying.text = "White Water" and m.episodeContext.text = "THE SOUNDING  ·  Season 1  ·  Episode 2", "Episode and series context stay distinct")
    m.top.heading.name = "A Very Long Night at the Lighthouse"
    onHeading()
    check(m.nowPlaying.font.size = 38 and m.nowPlaying.text = m.top.heading.name, "Long transport titles get a smaller display size")
    m.top.heading = {name:"Тишина", context:"MOVIE", chapter:""}
    onHeading()
    check(m.episodeContext.text = "" and m.nowPlaying.font.size = 48 and m.nowPlaying.font.uri = "pkg:/fonts/DejaVuSans-Bold.ttf", "A short movie heading restores the full size and correct script")
    check(PlayerClock(0) = "0:00" and PlayerClock(61) = "1:01" and PlayerClock(3600) = "1:00:00", "Clock fields have consistent padding")
    check(PlayerClock(36002) = "10:00:02", "Long videos retain all hour digits")
    m.top.progress = PlayerProgress(-1, invalid)
    onProgress()
    check(not m.timeline.visible and m.elapsedTime.text = "0:00" and m.totalTime.text = "", "Unknown duration never invents a progress fraction")
    m.top.progress = PlayerProgress(1.8, 0)
    onProgress()
    check(m.elapsedTime.text = "0:01" and m.remaining.text = "", "Provisional elapsed time works before runtime is known")
    m.top.progress = PlayerProgress(0, 6840)
    onProgress()
    check(m.timeline.visible and m.played.width = 0 and m.playhead.translation[0] = 0, "The left edge of the playhead remains on screen")
    m.top.progress = PlayerProgress(2580, 6840)
    onProgress()
    check(m.played.width = 435 and m.playhead.translation[0] = 424, "Progress fill matches elapsed fraction")
    check(m.remaining.text = "1h 11m left" and m.totalTime.text = "1:54:00", "Feature length supports hours and minutes")
    m.top.captionStatus = "English"
    onCaptionStatus()
    m.top.progress = SeekPreview(60, 90, 120)
    onProgress()
    check(m.stateLabel.text = "SEEKING" and m.stateIcon.uri = "pkg:/images/icon-seek.png" and m.togglePlay.text = "Play here", "Preview identifies its state and commit action")
    check(m.seekReadout.visible and m.seekRange.visible and m.elapsedTime.text = "1:00" and m.seekTarget.text = "1:30" and m.seekDelta.text = "+0:30", "Separate current and target clocks include the signed offset")
    check(m.remaining.text = "0:30 left" and m.played.width = 864 and m.playhead.translation[0] = 853, "The rail and remaining time track the target")
    check(m.seekOrigin.translation[0] = 574 and m.seekSpan.translation[0] = 576 and m.seekSpan.width = 288, "Forward preview marks its original position and interval")
    check(m.captionLabel.text = "English" and m.transportLayout.translation[1] = 68, "Preview preserves both the caption status and the clear frame")
    m.top.progress = SeekPreview(90, 10, 120)
    onProgress()
    check(m.seekSpan.translation[0] = 96 and m.seekSpan.width = 768 and m.seekOrigin.translation[0] = 862, "Backward preview extends from the target to the original clock")
    check(m.seekTarget.text = "0:10" and m.seekDelta.text = "-1:20" and m.elapsedTime.text = "1:30", "Repeated seeking refreshes all preview text")
    m.top.keepCaptionsClear = false
    onState()
    check(m.transportLayout.translation[1] = 416 and m.togglePlay.text = "Play here" and m.seekReadout.visible, "Repositioning during a preview does not discard it")
    m.top.progress = SeekPreview(0, 30, 120)
    onProgress()
    check(m.seekOrigin.translation[0] = 0, "The left origin tick stays inside the rail")
    m.top.progress = SeekPreview(120, 90, 120)
    onProgress()
    check(m.seekOrigin.translation[0] + 5 = 1152, "The right origin tick stays inside the rail")
    m.top.progress = PlayerProgress(120, 120)
    onProgress()
    check(not m.seekReadout.visible and not m.seekRange.visible and m.seekSpan.width = 0 and m.seekTarget.text = "" and m.seekDelta.text = "", "Cancellation clears the readout, markers and offset")
    check(m.stateLabel.text = "PAUSED" and m.elapsedTime.text = "2:00" and m.togglePlay.text = "Resume", "Cancel restores a normal paused playhead")
    m.top.progress = SeekPreview(60, 90, 120)
    onProgress()
    m.top.paused = false
    onState()
    m.top.progress = PlayerProgress(90, 120)
    onProgress()
    check(m.stateLabel.text = "NOW PLAYING" and m.togglePlay.text = "Pause" and not m.seekReadout.visible, "Commit restores playing controls")
    check(m.elapsedTime.text = "1:30" and m.transportLayout.translation[1] = 68 and m.playingShade.visible, "Normal playing always uses the top layout")
    m.top.progress = PlayerProgress(99, 120)
    onProgress()
    check(m.remaining.text = "0:21 left", "Last minute displays exact seconds")
    m.top.progress = PlayerProgress(200, 120)
    onProgress()
    check(m.remaining.text = "0:00 left" and m.elapsedTime.text = m.totalTime.text, "Overrun cannot display a negative remaining time")
    check(m.played.width = 1152 and m.playhead.translation[0] = 1130, "The right edge of the playhead remains on screen")
    m.top.captionStatus = "English · Commentary including extended notes for this episode"
    onCaptionStatus()
    check(m.captionLabel.width = 392 and Len(m.captionLabel.text) <= 38, "Long language names stay clear of remote controls")
    m.top.captionStatus = "Unavailable"
    onCaptionStatus()
    check(not m.trackShortcut.visible and not m.trackDivider.visible, "No unavailable language shortcut or orphan divider")
    check(m.captionLabel.text = "Subtitles unavailable", "A self-contained caption status replaces the shortcut")
    m.top.captionStatus = "Off"
    onCaptionStatus()
    check(m.trackShortcut.visible and m.trackDivider.visible, "Available tracks restore the Down shortcut even with captions off")
    check(m.captionLabel.width = 0 and m.captionLabel.text = "Off", "Short status resets the label width")
    print "PASS: Transport bar"
end sub

function transportNode(id as string) as object
    return {font:{},localBoundingRect:measureTransport}
end function

function measureTransport() as object
    return {width:Len(m.text) * 15}
end function

sub check(condition as boolean, message as string)
    if not condition then print "FAIL: "; message : stop
end sub
