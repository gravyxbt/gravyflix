sub initializeProfiles()
    m.profileId = 1
    m.activeProfile = invalid
    m.picker = m.top.FindNode("profilePicker")
    m.picker.baseUrl = ServerUrl()
    m.picker.preferredId = RememberedProfile()
    m.picker.ObserveField("profileEdited", "onProfileEdited")
    m.picker.ObserveField("activated", "onProfileSelected")
    m.picker.ObserveField("exitRequested", "closeProfiles")
    m.library.ObserveField("profilesRequested", "openProfiles")
    openProfiles()
end sub
sub openProfiles()
    if m.mode <> "library" and m.mode <> "profiles" then return
    m.mode = "profiles"
    m.library.visible = false
    m.picker.canCancel = m.activeProfile <> invalid
    if m.activeProfile <> invalid then m.picker.preferredId = m.activeProfile.id
    m.picker.visible = true
    m.picker.CallFunc("showPicker")
end sub
sub closeProfiles()
    if m.activeProfile = invalid then return
    m.picker.visible = false
    m.library.visible = true
    m.mode = "library"
    m.library.CallFunc("focusHome")
    if m.historyDirty = true then loadMovies(false, true)
end sub
sub onProfileSelected()
    if m.mode <> "profiles" then return
    profile = m.picker.selectedProfile
    if profile = invalid then return
    if m.activeProfile <> invalid
        if profile.id = m.activeProfile.id
            m.activeProfile = profile
            m.library.profileName = profile.name
            closeProfiles()
            return
        end if
        ' Clear private search and browsing state while the picker still
        ' covers the library. Cancelling and reselecting keep that state.
        m.library.CallFunc("resetForProfile")
    end if
    if m.task <> invalid then m.task.UnobserveField("result")
    m.profileId = profile.id
    m.activeProfile = profile
    RememberProfile(profile.id)
    m.library.profileName = profile.name
    m.historySessions = {}
    m.savedTitles = {}
    m.historyDirty = false
    m.progressVersions = {}
    m.movies = []
    m.loading = false
    m.library.visible = true
    m.picker.visible = false
    m.mode = "library"
    loadMovies()
end sub

sub onProfileEdited()
    if m.activeProfile = invalid then return
    profile = m.picker.profileEdited
    if profile.id = m.activeProfile.id
        m.activeProfile = profile
        m.library.profileName = profile.name
    end if
end sub
