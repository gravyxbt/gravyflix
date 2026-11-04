sub Main()
    m.top = {canCancel:false,exitRequested:0}
    m.managing = false
    m.busy = false
    check(not onKeyEvent("back",true), "Startup Back may exit instead of trapping focus")
    m.top.canCancel = true
    check(onKeyEvent("back",true) and m.top.exitRequested = 1, "Back cancels profile switching")
    check(not onKeyEvent("back",false), "Key release does not emit a second request")
    m.busy = true
    check(onKeyEvent("back",true) and m.top.exitRequested = 2, "Slow requests do not trap Back")
    print "PASS: Profile picker navigation"
end sub
sub check(condition as boolean,message as string)
    if not condition then print "FAIL: "; message : stop
end sub
