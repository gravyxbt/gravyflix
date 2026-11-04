function ProfileAvatarNames() as object
    return ["ember","ocean","iris","forest","sunset","slate"]
end function
function ProfileAvatarUri(avatar as string) as string
    for each name in ProfileAvatarNames()
        if name = avatar then return "pkg:/images/profiles/" + name + ".png"
    end for
    return "pkg:/images/profiles/ember.png"
end function
function NextProfileAvatar(avatar as string) as string
    names = ProfileAvatarNames()
    for i = 0 to names.Count() - 1
        if names[i] = avatar then return names[(i+1) mod names.Count()]
    end for
    return names[0]
end function

function RememberedProfile() as integer
    registry = CreateObject("roRegistrySection", "Gravyflix")
    value = Val(registry.Read("profileId"))
    if value < 1 then return 1
    return value
end function
sub RememberProfile(id as integer)
    registry = CreateObject("roRegistrySection", "Gravyflix")
    registry.Write("profileId",id.ToStr())
    registry.Flush()
end sub
