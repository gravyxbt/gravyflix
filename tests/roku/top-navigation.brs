sub Main()
    m.tabs = ["home", "movies", "shows", "search", "profiles"]
    m.index = 0
    m.highlight = {}
    m.labels = [{text:"Home"}, {text:"Movies"}, {text:"Shows"}, {text:"Search"}, {text:"Alex"}]
    m.navGuide = {calls:0,Say:recordTabSpeech}
    m.profileHighlight = {}
    m.profileIcon = {}
    m.selectedLine = {}
    m.top = {HasFocus:hasFocus, focused:true, FindNode:findNode, HasField:hasNavField, selectedTab:"home",
        brandOnly:false, tabs:{}, refreshHint:{}, jumpHint:{}, exitDown:0}
    onSelectedTab()
    check(m.top.focusable, "Visible navigation advertises that it accepts focus")
    check(m.navGuide.calls = 1 and m.navGuide.message = "Home.", "On entry the focused tab is spoken once")
    check(m.highlight.visible and m.labels[0].color = "0x090B10FF", "The focused label contrasts with its ivory pill")
    check(not m.selectedLine.visible, "Focus and selection do not double-highlight a tab")
    check(onKeyEvent("right", true), "Navigate to Movies")
    check(m.top.jumpHint.visible and not m.top.refreshHint.visible, "Movies explains that OK jumps within Home")
    check(m.navGuide.message = "Movies. OK to jump to this shelf.", "Movies speaks the same action")
    check(m.selectedLine.visible and m.selectedLine.translation[0] = 40 and m.highlight.translation[0] = 128, "Selection stays on Home until activation")
    check(m.labels[0].color = "0xFFF9F3FF", "The selected tab remains readable away from focus")
    check(onKeyEvent("right", true), "Navigate to Shows")
    check(m.top.jumpHint.visible, "Shows advertises the same shelf navigation")
    check(m.navGuide.message = "Shows. OK to jump to this shelf.", "Shows speaks the same action")
    check(onKeyEvent("OK", true) and m.top.activated = "shows", "OK activates Shows")
    check(m.navGuide.calls = 3, "Activating the highlighted tab does not repeat its label")
    onKeyEvent("right", true)
    onKeyEvent("right", true)
    check(m.index = 4, "Profiles are reachable at the right of navigation")
    check(m.navGuide.message = "Alex. OK to choose a profile.", "The profile name and action are announced")
    check(not m.top.jumpHint.visible and m.top.refreshHint.visible, "Jump directions disappear when leaving the shelf shortcuts")
    check(m.profileHighlight.visible and not m.highlight.visible, "Only the profile pill is visible")
    check(m.profileIcon.blendColor = "0x090B10FF" and m.labels[4].color = m.profileIcon.blendColor, "Profile and icon share the focused color")
    check(onKeyEvent("OK",true) and m.top.activated = "profiles", "OK opens profiles")
    onKeyEvent("left",true)
    onKeyEvent("left", true)
    check(m.index = 2, "Left returns to Shows")
    check(onKeyEvent("down", true) and m.top.exitDown = 1, "Down returns focus to the hero")
    check(not onKeyEvent("down", false) and m.top.exitDown = 1, "Key release does not move focus twice")
    check(not onKeyEvent("back", true), "Back bubbles out of navigation")
    m.top.focused = false
    calls = m.navGuide.calls
    m.top.selectedTab = "search"
    onSelectedTab()
    check(not m.highlight.visible and not m.profileHighlight.visible, "Moving down clears all focus pills")
    check(not m.top.refreshHint.visible and m.selectedLine.translation[0] = 424, "Search does not advertise the library refresh shortcut")
    m.top.brandOnly = true
    updateVisibility()
    check(not m.top.tabs.visible and not m.top.focusable, "Loading state keeps only the brand")
    check(not onKeyEvent("right", true) and not onKeyEvent("OK", true) and m.index = 3, "Hidden tabs cannot navigate or activate")
    m.top.brandOnly = false
    updateVisibility()
    check(m.top.tabs.visible and m.top.focusable, "Navigation is focusable again after loading")
    check(m.navGuide.calls = calls, "Background updates never speak unfocused tabs")
    m.top.focused = true
    onFocus()
    check(m.navGuide.calls = calls + 1 and m.navGuide.message = "Search.", "Refocusing the bar speaks its destination")
    print "PASS: Top navigation"
end sub
sub recordTabSpeech(message as string, interrupt as boolean, preventRepeat as boolean)
    m.calls++
    m.message = message
end sub
function hasFocus() as boolean
    return m.focused
end function
function hasNavField(id as string) as boolean
    return id = "focusable"
end function
function findNode(id as string) as object
    return m[id]
end function
sub check(condition as boolean, message as string)
    if not condition then print "FAIL: "; message : stop
end sub
