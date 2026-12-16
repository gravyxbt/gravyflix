sub Main()
    m.mode = "profiles"
    m.activeProfile = {id:1,name:"Home"}
    m.profileId = 1
    m.picker = {CallFunc:recordFocus,selectedProfile:{id:2,name:"Alex",avatar:"ocean"},visible:true}
    m.library = {visible:false,CallFunc:recordFocus}
    m.task = {UnobserveField:unobserve}
    m.historySessions = {"1":"old-session"}
    m.savedTitles = {"2":true}
    m.historyDirty = true
    m.progressVersions = {old:"profile-one"}
    m.movies = [{id:1,completed:true}]
    m.loading = true
    onProfileSelected()
    check(m.profileId = 2 and m.activeProfile.name = "Alex", "Switch activates only the selected profile")
    check(m.task.unobserved = "result", "Old profile catalog observer is detached")
    check(m.movies.Count() = 0 and m.progressVersions.Count() = 0, "Previous profile catalog and signatures are discarded")
    check(m.historySessions.Count() = 0 and m.savedTitles.Count() = 0 and not m.historyDirty, "Previous profile history acknowledgements cannot affect the new selection")
    check(m.library.visible and not m.picker.visible and m.requested = 1, "Switch loads the selected library once")
    check(m.remembered = 2, "Device remembers its own profile selection")
    check(m.library.called = "resetForProfile" and m.library.queryResets = 1, "A different viewer starts with private search state cleared")
    m.mode = "profiles"
    m.picker.selectedProfile = {id:2,name:"Taylor",avatar:"iris"}
    onProfileSelected()
    check(m.requested = 1 and m.library.profileName = "Taylor", "Reselecting the current profile preserves menu and query")
    m.mode = "library"
    m.picker.preferredId = 1
    openProfiles()
    check(m.picker.preferredId = 2, "Reopening the picker highlights the current viewer after switching")
    check(m.picker.canCancel and m.mode = "profiles", "Profile chooser can return to the active menu")
    closeProfiles()
    check(m.mode = "library" and m.library.called = "focusHome", "Back restores the cached menu")
    check(m.library.queryResets = 1, "Reselecting and cancelling never clear this viewer's search")
    print "PASS: Profile switching and cache isolation"
end sub
sub loadMovies(rescan = false as boolean, preserve = false as boolean)
    if m.requested = invalid then m.requested = 0
    m.requested++
end sub
sub RememberProfile(id as integer)
    m.remembered = id
end sub
function RememberedProfile() as integer
    return 1
end function
sub unobserve(field as string)
    m.unobserved = field
end sub
sub recordFocus(name as string)
    if name = "resetForProfile"
        if m.queryResets = invalid then m.queryResets = 0
        m.queryResets++
    end if
    m.called = name
end sub
sub check(condition as boolean,message as string)
    if not condition then print "FAIL: "; message : stop
end sub
