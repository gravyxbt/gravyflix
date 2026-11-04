sub init()
    m.grid = m.top.FindNode("grid")
    m.manageButton = m.top.FindNode("manage")
    m.message = m.top.FindNode("message")
    m.profiles = []
    m.managing = false
    m.busy = false
    m.grid.ObserveField("itemSelected", "onSelected")
    m.manageButton.ObserveField("buttonSelected", "toggleManage")
end sub
sub showPicker()
    m.managing = false
    m.top.SetFocus(true)
    runRequest("list")
end sub
sub runRequest(action as string, profile = invalid as dynamic)
    if m.busy then return
    m.busy = true
    m.message.text = "Loading profiles..."
    m.task = CreateObject("roSGNode", "ProfilesTask")
    m.task.baseUrl = m.top.baseUrl
    m.task.action = action
    if profile <> invalid
        m.task.profileId = profile.id
        m.task.profileName = profile.name
        m.task.avatar = profile.avatar
    end if
    m.task.ObserveField("result", "onResult")
    m.task.control = "RUN"
end sub
sub onResult(event as object)
    if not event.GetRoSGNode().IsSameNode(m.task) then return
    m.busy = false
    result = event.GetData()
    if result.error <> invalid
        m.message.text = result.error
        if m.top.visible then m.top.SetFocus(true)
        return
    end if
    if result.saved <> invalid
        m.top.profileEdited = result.saved
        m.top.preferredId = result.saved.id
        runRequest("list")
        return
    end if
    m.profiles = result.profiles
    renderProfiles()
end sub
sub renderProfiles()
    root = CreateObject("roSGNode", "ContentNode")
    preferred = 0
    for each profile in m.profiles
        item = root.CreateChild("ContentNode")
        item.title = profile.name
        item.url = ProfileAvatarUri(profile.avatar)
        item.shortDescriptionLine1 = UCase(Left(profile.name,1))
        if profile.id = m.top.preferredId then preferred = root.GetChildCount() - 1
    end for
    if m.profiles.Count() < 6
        item = root.CreateChild("ContentNode")
        item.title = "Add profile"
        item.url = ProfileAvatarUri("slate")
        item.shortDescriptionLine1 = "+"
    end if
    columns = root.GetChildCount()
    if columns > 3 then columns = 3
    m.grid.numColumns = columns
    m.grid.translation = [(1280 - columns * 210 - (columns - 1) * 24) / 2,286]
    if root.GetChildCount() > 3 then m.grid.translation = [301,268]
    m.grid.content = root
    m.grid.jumpToItem = preferred
    m.top.FindNode("heading").text = "Who’s watching?"
    m.top.FindNode("subtitle").text = "Your stories. Your place in them."
    m.manageButton.text = "Manage profiles"
    m.message.text = "One library. A different journey for everyone."
    if m.managing
        m.top.FindNode("heading").text = "Make it yours."
        m.top.FindNode("subtitle").text = "OK to edit a name. Options to change the look."
        m.manageButton.text = "Done"
        m.message.text = "Back returns to choosing a profile."
    end if
    if m.top.visible then m.grid.SetFocus(true)
end sub
sub onSelected()
    if m.busy then return
    index = m.grid.itemSelected
    if index < 0 then return
    if index >= m.profiles.Count()
        editProfile({id:0,name:"",avatar:ProfileAvatarNames()[m.profiles.Count() mod 6]})
    else if m.managing
        editProfile(m.profiles[index])
    else
        m.top.selectedProfile = m.profiles[index]
        m.top.activated++
    end if
end sub
sub editProfile(profile as object)
    m.editing = profile
    m.dialog = CreateObject("roSGNode", "StandardKeyboardDialog")
    m.dialog.title = "Your profile name"
    m.dialog.text = profile.name
    m.dialog.buttons = ["Save", "Cancel"]
    if m.dialog.textEditBox <> invalid then m.dialog.textEditBox.maxTextLength = 20
    m.dialog.ObserveField("buttonSelected", "onNameEntered")
    m.dialog.ObserveField("wasClosed", "onEditorClosed")
    m.top.GetScene().dialog = m.dialog
end sub
sub onNameEntered()
    if m.dialog.buttonSelected = 0
        name = m.dialog.text.Trim()
        if Len(name) = 0 or Len(name) > 20
            m.dialog.message = ["Use a name between 1 and 20 characters."]
            return
        end if
        m.editing.name = name
        action = "update"
        if m.editing.id = 0 then action = "create"
        m.dialog.close = true
        runRequest(action,m.editing)
    else
        m.dialog.close = true
        m.grid.SetFocus(true)
    end if
end sub
sub toggleManage()
    if m.busy then return
    m.managing = not m.managing
    renderProfiles()
end sub
function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    if key = "back"
        if m.managing
            m.managing = false
            renderProfiles()
        else
            if not m.top.canCancel then return false
            m.top.exitRequested++
        end if
        return true
    end if
    if m.busy then return true
    if key = "options"
        if not m.managing
            toggleManage()
        else
            index = m.grid.itemFocused
            if index >= 0 and index < m.profiles.Count()
                profile = m.profiles[index]
                profile.avatar = NextProfileAvatar(profile.avatar)
                runRequest("update",profile)
            end if
        end if
        return true
    end if
    if key = "down"
        m.manageButton.SetFocus(true)
        return true
    else if key = "up" and m.manageButton.HasFocus()
        m.grid.SetFocus(true)
        return true
    else if key = "OK" and m.top.HasFocus()
        runRequest("list")
        return true
    end if
    return false
end function

sub onEditorClosed()
    if m.top.visible and not m.busy then m.grid.SetFocus(true)
end sub
