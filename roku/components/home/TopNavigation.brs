sub init()
    m.tabs = ["home", "movies", "shows", "search", "profiles"]
    m.labels = []
    for each id in m.tabs
        m.labels.Push(m.top.FindNode(id))
    end for
    m.index = 0
    m.navGuide = CreateObject("roAudioGuide")
    m.highlight = m.top.FindNode("highlight")
    m.profileHighlight = m.top.FindNode("profileHighlight")
    m.profileIcon = m.top.FindNode("profileIcon")
    m.selectedLine = m.top.FindNode("selectedLine")
    onSelectedTab()
    m.top.ObserveField("focusedChild", "onFocus")
end sub

sub updateVisibility()
    if m.top.HasField("focusable") then m.top.focusable = not m.top.brandOnly
    m.top.FindNode("tabs").visible = not m.top.brandOnly
    updateNavHint()
end sub

sub updateNavHint()
    ' Movies and Shows take the viewer to a shelf within Home.
    focused = m.top.HasFocus() and not m.top.brandOnly
    jump = focused and (m.index = 1 or m.index = 2)
    m.top.FindNode("jumpHint").visible = jump
    ' Options belongs to Roku's keyboard while Search is open.
    m.top.FindNode("refreshHint").visible = not jump and m.top.selectedTab <> "search"
    ' Focus stays on the group. Speak the highlighted label once per move.
    if not focused
        m.spokenTab = invalid
    else if m.navGuide <> invalid and m.spokenTab <> m.index
        message = m.labels[m.index].text + "."
        if jump then message += " OK to jump to this shelf."
        if m.tabs[m.index] = "profiles" then message += " OK to choose a profile."
        m.navGuide.Say(message, true, false)
        m.spokenTab = m.index
    end if
end sub

sub onFocus()
    focused = m.top.HasFocus()
    updateNavHint()
    m.highlight.visible = focused and m.tabs[m.index] <> "profiles"
    m.highlight.translation = [m.index * 128, 0]
    m.profileHighlight.visible = focused and m.tabs[m.index] = "profiles"
    m.selectedLine.visible = not focused or m.tabs[m.index] <> m.top.selectedTab
    for i = 0 to m.tabs.Count() - 1
        color = "0xCCD0D8FF"
        if m.tabs[i] = m.top.selectedTab then color = "0xFFF9F3FF"
        if focused and i = m.index then color = "0x090B10FF"
        m.labels[i].color = color
        if m.tabs[i] = "profiles" then m.profileIcon.blendColor = color
    end for
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press or m.top.brandOnly then return false
    if key = "left"
        if m.index > 0 then m.index--
    else if key = "right"
        if m.index < m.tabs.Count() - 1 then m.index++
    else if key = "down"
        m.top.exitDown++
    else if key = "OK"
        m.top.activated = m.tabs[m.index]
    else
        return false
    end if
    onFocus()
    return true
end function

sub onSelectedTab()
    if m.tabs = invalid or m.selectedLine = invalid then return
    for i = 0 to m.tabs.Count() - 1
        if m.tabs[i] = m.top.selectedTab
            m.index = i
            m.selectedLine.translation = [40 + i * 128, 45]
            exit for
        end if
    end for
    updateVisibility()
    onFocus()
end sub

sub onProfileName()
    name = m.top.profileName
    if name = "" then name = "Profiles"
    CinemaLabel(m.top.FindNode("profiles"), name, true)
end sub
