sub Main()
    m.tabs = ["home", "movies", "shows", "search", "profiles"]
    m.index = 0
    m.highlight = {}
    m.top = {HasFocus:hasFocus}
    check(onKeyEvent("right", true), "Navigate to Movies")
    check(onKeyEvent("right", true), "Navigate to Shows")
    check(onKeyEvent("OK", true) and m.top.activated = "shows", "OK activates Shows")
    onKeyEvent("right", true)
    onKeyEvent("right", true)
    check(m.index = 4, "Profiles are reachable at the right of navigation")
    check(onKeyEvent("OK",true) and m.top.activated = "profiles", "OK opens profiles")
    onKeyEvent("left",true)
    onKeyEvent("left", true)
    check(m.index = 2, "Left returns to Shows")
    check(not onKeyEvent("back", true), "Back bubbles out of navigation")
    print "PASS: Top navigation"
end sub
function hasFocus() as boolean
    return true
end function
sub check(condition as boolean, message as string)
    if not condition then print "FAIL: "; message : stop
end sub
