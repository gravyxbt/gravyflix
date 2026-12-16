sub Main()
    m.top = {dismissed:0,releasedFocus:0,activated:0,FindNode:overlayNode,countdown:{},art:{},title:{text:""}}
    m.okHeld = false
    check(onKeyEvent("back",true), "Countdown Back is consumed by overlay")
    check(m.top.dismissed = 1 and m.top.activated = 0, "First Back dismisses without starting another title")
    check(not onKeyEvent("back",false), "Back release does not dismiss twice")
    check(m.top.dismissed = 1, "Dismiss happens once")
    m.top.remaining = 700
    onCountdown()
    check(m.top.countdown.text = "Up next in 11m 40s", "Long credits use minutes and seconds")
    m.top.remaining = 1
    onCountdown()
    check(m.top.countdown.text = "Up next in 1s", "The final second uses a compact label")
    m.top.remaining = 0
    onCountdown()
    check(m.top.countdown.text = "Up next", "The handoff has no stale countdown")
    m.top.item = {kind:"episode",title:"Harbor",show_title:"North",landscape_url:"",poster_url:"portrait"}
    onItem()
    check(m.top.title.text = "North · Harbor", "The countdown identifies the series and episode")
    m.nextGuide = {calls:0,Say:recordNextSpeech}
    m.top.visible = true
    announceNextTitle()
    check(Instr(1,m.nextGuide.message,"North · Harbor. OK to play now. Back to cancel.") > 0, "Screen Reader announces the new meaning of OK")
    m.top.remaining = 9
    onCountdown()
    m.top.visible = false
    announceNextTitle()
    check(m.nextGuide.calls = 1, "Countdown ticks and dismissal stay quiet")
    check(m.top.art.uri = "portrait" and m.top.art.loadDisplayMode = "scaleToFit", "Portrait artwork is never cropped as a landscape")
    m.top.item = {kind:"movie",title:"Sunrise",backdrop_url:"panorama"}
    onItem()
    check(m.top.art.uri = "panorama" and m.top.art.loadDisplayMode = "scaleToZoom", "Next landscape replaces the previous portrait")
    m.top.item = {kind:"movie",title:"Horizon"}
    onItem()
    check(m.top.art.uri = "pkg:/images/card-fallback.png", "Missing artwork resets to the packaged image")
    print "PASS: Next-up Back dismissal"
end sub
sub recordNextSpeech(message as string, interrupt as boolean, preventRepeat as boolean)
    m.calls++
    m.message = message
end sub
function overlayNode(id as string) as object
    return m[id]
end function
sub check(condition as boolean, message as string)
    if not condition then print "FAIL: "; message : stop
end sub
