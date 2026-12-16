sub Main()
    m.top = {visible:true,canCancel:false,exitRequested:0}
    m.managing = false
    m.busy = false
    check(not onKeyEvent("back",true), "Startup Back may exit instead of trapping focus")
    m.top.canCancel = true
    check(onKeyEvent("back",true) and m.top.exitRequested = 1, "Back cancels profile switching")
    check(not onKeyEvent("back",false), "Key release does not emit a second request")
    m.busy = true
    check(onKeyEvent("back",true) and m.top.exitRequested = 2, "Slow requests do not trap Back")
    for slots = 1 to 6
        origin = profileRowPosition(slots)
        rightEdge = origin[0] + slots * 176 + (slots - 1) * 16
        check(origin[0] >= 64 and rightEdge <= 1216, "All profile counts stay inside the TV-safe region")
        check(origin[0] = 1280 - rightEdge, "The row remains centered as profiles are added")
        check(origin[1] + 234 < 540, "No profile name overlaps Manage profiles")
    end for
    m.busy = false
    m.grid = {visible:true, itemFocused:4, content:"original", SetFocus:recordProfileFocus, HasFocus:profileHasFocus}
    m.heading = {}
    m.subtitle = {}
    m.message = {SetFocus:recordProfileFocus}
    m.retry = {visible:false, focused:false, SetFocus:recordProfileFocus}
    m.manageButton = {SetFocus:recordProfileFocus, HasFocus:profileHasFocus}
    check(onKeyEvent("down",true) and m.manageButton.focused, "Down reaches the action row")
    check(onKeyEvent("up",true) and m.grid.focused, "Up returns to the profile row")
    check(onKeyEvent("options",true) and m.managing and m.manageButton.text = "Done", "Options enters management")
    check(onKeyEvent("back",true) and not m.managing, "Back leaves management without closing the picker")
    check(m.grid.content = "original" and m.grid.itemFocused = 4, "Changing modes keeps the highlighted profile")
    check(m.manageButton.text = "Manage profiles" and m.manageButton.icon = "manage", "Manage action is restored")
    check(m.top.exitRequested = 2, "Leaving management does not switch screens")

    m.profiles = [{id:23, name:"Sam", avatar:"ember"}]
    m.grid.itemFocused = 0
    m.grid.focused = false
    m.managing = true
    check(onKeyEvent("options",true) and not m.busy, "Options on Done cannot change an avatar")
    draft = profileDraft(m.profiles[0])
    draft.name = "Casey"
    draft.avatar = NextProfileAvatar(draft.avatar)
    m.busy = true
    m.task = {action:"update"}
    onResult(failedProfileRequest("Already in use"))
    check(m.grid.focused and not m.retry.visible and not m.busy, "Failed save returns to the loaded profile")
    check(m.message.text = "Already in use", "Validation feedback stays visible")
    check(m.profiles[0].name = "Sam" and m.profiles[0].avatar = "ember", "A failed update cannot change the selected profile")
    m.grid.focused = false
    m.grid.itemFocused = 1
    m.task.action = "create"
    onResult(failedProfileRequest("Check the server, then press OK to retry."))
    check(m.grid.focused and m.grid.itemFocused = 1 and m.profiles.Count() = 1, "Failed create returns to Add profile")
    check(Instr(1, m.message.text, "press OK to retry") = 0, "Save failures do not suggest the wrong OK action")
    m.grid.visible = false
    m.grid.focused = false
    m.task.action = "list"
    onResult(failedProfileRequest("Temporarily unavailable"))
    check(m.retry.visible and m.retry.focused and not m.grid.focused, "Failed list gives native focus to Try again")
    m.pickerContent = {opacity:0}
    onEditorClosed()
    check(m.pickerContent.opacity = 1, "The name editor restores picker artwork on close")
    check(not m.grid.focused, "Late dialog notifications cannot focus a hidden grid")
    check(onKeyEvent("back",true) and not m.grid.focused, "Back in management never focuses a hidden grid")
    m.top.visible = false
    m.retry.focused = false
    onResult(failedProfileRequest("Offline"))
    check(not m.retry.focused and not m.grid.focused, "A late response cannot steal focus from the library")
    check(not onKeyEvent("down",true), "A closed picker cannot handle remote input")
    print "PASS: Profile picker navigation"
end sub
function failedProfileRequest(reason as string) as object
    return {reason:reason, GetRoSGNode:requestNode, GetData:requestError}
end function
function requestNode() as object
    return {IsSameNode:currentRequest}
end function
function currentRequest(task as object) as boolean
    return task.action <> invalid
end function
function requestError() as object
    return {error:m.reason}
end function
sub recordProfileFocus(value as boolean)
    m.focused = value
end sub
function profileHasFocus() as boolean
    return m.focused
end function
sub check(condition as boolean,message as string)
    if not condition then print "FAIL: "; message : stop
end sub
