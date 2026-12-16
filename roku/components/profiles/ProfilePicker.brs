sub init()
    m.pickerContent = m.top.FindNode("pickerContent")
    m.grid = m.top.FindNode("grid")
    m.manageButton = m.top.FindNode("manage")
    m.retry = m.top.FindNode("retry")
    m.heading = m.top.FindNode("heading")
    m.subtitle = m.top.FindNode("subtitle")
    m.message = m.top.FindNode("message")
    m.profiles = []
    m.managing = false
    m.busy = false
    m.grid.ObserveField("itemSelected", "onSelected")
    m.manageButton.ObserveField("buttonSelected", "toggleManage")
    m.retry.ObserveField("buttonSelected", "loadProfiles")
end sub
sub showPicker()
    m.pickerContent.opacity = 1
    m.managing = false
    m.heading.text = "Who’s watching?"
    loadProfiles()
end sub
sub loadProfiles()
    m.subtitle.text = ""
    m.message.translation = [80,328]
    m.message.text = "Loading profiles…"
    m.message.focusable = true
    if m.top.visible then m.message.SetFocus(true)
    m.grid.visible = false
    m.manageButton.visible = false
    m.retry.visible = false
    runRequest("list")
end sub
sub runRequest(action as string, profile = invalid as dynamic)
    if m.busy then return
    m.busy = true
    if action <> "list" then m.message.text = "Saving profile…"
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
    m.message.focusable = false
    result = event.GetData()
    if result.error <> invalid
        m.message.text = result.error
        ' The generic task error suggests OK to retry, but a failed save
        ' returns to the original profile, where OK opens the name editor.
        if Instr(1, result.error, "press OK to retry") > 0
            m.message.text = "Couldn’t load profiles. Check the server connection."
            if m.grid.visible then m.message.text = "Couldn’t save the profile. Check the server connection."
        end if
        m.retry.visible = not m.grid.visible
        if m.top.visible
            if m.grid.visible then m.grid.SetFocus(true) else m.retry.SetFocus(true)
        end if
        return
    end if
    if result.saved <> invalid
        m.top.profileEdited = result.saved
        m.top.preferredId = result.saved.id
        loadProfiles()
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
    ' Center all available choices, including the optional Add profile slot.
    columns = root.GetChildCount()
    m.grid.numColumns = columns
    m.grid.translation = profileRowPosition(columns)
    m.grid.content = root
    m.grid.visible = true
    m.grid.jumpToItem = preferred
    m.manageButton.visible = true
    m.retry.visible = false
    m.message.translation = [80,610]
    m.message.text = ""
    updatePickerMode()
    if m.top.visible then m.grid.SetFocus(true)
end sub
function profileRowPosition(columns as integer) as object
    return [(1280 - columns * 176 - (columns - 1) * 16) / 2,276]
end function
sub updatePickerMode()
    if m.managing
        m.heading.text = "Manage profiles"
        m.subtitle.text = "OK to edit a name     ·     Options to change an avatar"
        m.manageButton.text = "Done"
        m.manageButton.icon = "done"
        m.manageButton.variant = "compact"
        m.manageButton.translation = [552,540]
    else
        m.heading.text = "Who’s watching?"
        m.subtitle.text = ""
        m.manageButton.text = "Manage profiles"
        m.manageButton.icon = "manage"
        m.manageButton.variant = "wide"
        m.manageButton.translation = [512,540]
    end if
end sub
sub onSelected()
    if m.busy or not m.top.visible or not m.grid.visible or not m.grid.HasFocus() then return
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
function profileDraft(profile as object) as object
    ' Keep failed edits out of the row used for playback and profile switching.
    return {id:profile.id, name:profile.name, avatar:profile.avatar}
end function
sub editProfile(profile as object)
    m.editing = profileDraft(profile)
    m.dialog = CreateObject("roSGNode", "StandardKeyboardDialog")
    m.dialog.title = "Your profile name"
    m.dialog.text = profile.name
    m.dialog.buttons = ["Save", "Cancel"]
    if m.dialog.textEditBox <> invalid then m.dialog.textEditBox.maxTextLength = 20
    m.dialog.ObserveField("buttonSelected", "onNameEntered")
    m.dialog.ObserveField("wasClosed", "onEditorClosed")
    ' Leave only the film background behind the system keyboard. Its
    ' footprint varies by device and can otherwise slice through the logo.
    m.pickerContent.opacity = 0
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
    end if
end sub
sub toggleManage()
    if m.busy or not m.top.visible or not m.grid.visible then return
    m.managing = not m.managing
    ' Change the instructions in place so Done and Back preserve the highlighted profile.
    updatePickerMode()
    m.grid.SetFocus(true)
end sub
function onKeyEvent(key as string, press as boolean) as boolean
    if not press or not m.top.visible then return false
    if key = "back"
        if m.managing
            m.managing = false
            updatePickerMode()
            if not m.busy and m.grid.visible then m.grid.SetFocus(true)
        else
            if not m.top.canCancel then return false
            m.top.exitRequested++
        end if
        return true
    end if
    if m.busy then return true
    if not m.grid.visible then return true
    if key = "options"
        if not m.managing
            toggleManage()
        else if m.grid.HasFocus()
            index = m.grid.itemFocused
            if index >= 0 and index < m.profiles.Count()
                profile = profileDraft(m.profiles[index])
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
    end if
    return false
end function

sub onEditorClosed()
    m.pickerContent.opacity = 1
    if m.top.visible and m.grid.visible and not m.busy then m.grid.SetFocus(true)
end sub
