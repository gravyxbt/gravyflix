' Shared presentation data for the title and full-screen player.
function MenuCursor(index as integer, key as string, count as integer) as integer
    if key = "up" then index--
    if key = "down" then index++
    if index >= count then index = count - 1
    if index < 0 then index = 0
    return index
end function

function PlaybackModeMenu(title as string, selected as integer) as object
    choices = [
        {label:"Automatic", detail:"Gravyflix checks the file and chooses a format for your Roku."}
        {label:"Compatible H.264/AAC", detail:"Prepare H.264 video with AAC sound. Large files may take longer."}
        {label:"Original file", detail:"Play the original picture and sound without conversion."}
    ]
    for i = 0 to choices.Count() - 1
        choices[i].checked = i = selected
        choices[i].more = false
    end for
    return {title:"Playback mode", context:title, icon:"options", items:choices}
end function

function CaptionModeName(mode as string) as string
    if mode = "Instant replay" then return "On instant replay"
    if mode = "When mute" then return "On mute"
    if mode = "On" or mode = "Off" then return mode
    return "System setting"
end function

function CaptionModeMenu(mode as string, tv as boolean) as object
    modes = ["Off", "On", "Instant replay"]
    if tv or mode = "When mute" then modes.Push("When mute")
    choices = []
    for each value in modes
        choices.Push({
            label:CaptionModeName(value), value:value, checked:value = mode, more:false
            detail:"This changes the caption setting for every app on this Roku."
        })
    end for
    return {title:"Caption mode", context:"Roku settings", icon:"captions", items:choices}
end function

function SubtitleTrackMenu(title as string, tracks as object, current as string, mode as string) as object
    menu = {
        title:"Subtitles", context:title, icon:"captions", items:[]
        empty:"No subtitle tracks are available for this video."
    }
    if tracks.Count() = 0 then return menu
    menu.items.Push({
        label:"Roku captions  ·  " + CaptionModeName(mode), checked:false, more:true
        detail:"Choose when captions appear across this Roku."
    })
    hint = "Use this subtitle track for the current video."
    if mode = "Instant replay" then hint = "Captions will appear only during instant replay."
    if mode = "When mute" then hint = "Captions will appear only when the TV is muted."
    if mode = "Off" then hint = "Select this track, then choose when to show captions."
    for each track in tracks
        menu.items.Push({label:track.label, checked:track.id = current, more:false, detail:hint})
    end for
    return menu
end function

function CheckedIndex(model as object) as integer
    for i = 0 to model.items.Count() - 1
        if model.items[i].checked then return i
    end for
    return 0
end function

function PlayerClock(seconds as integer) as string
    if seconds < 0 then seconds = 0
    hours = Int(seconds / 3600)
    minutes = Int(seconds / 60) mod 60
    clock = minutes.ToStr()
    if hours > 0
        if minutes < 10 then clock = "0" + clock
        clock = hours.ToStr() + ":" + clock
    end if
    seconds = seconds mod 60
    if seconds < 10 then return clock + ":0" + seconds.ToStr()
    return clock + ":" + seconds.ToStr()
end function

function PlayerProgress(position as dynamic, duration as dynamic) as object
    if position = invalid or position < 0 then position = 0
    result = {elapsed:PlayerClock(Int(position)), total:"", leftText:"", fraction:0.0}
    if duration = invalid or duration <= 0 then return result
    if position > duration then position = duration
    result.elapsed = PlayerClock(Int(position))
    result.total = PlayerClock(Int(duration))
    result.fraction = position / duration
    minutes = Int((duration - position + 59.999) / 60)
    if minutes < 1
        result.leftText = "0:00 left"
    else if duration - position < 60
        result.leftText = PlayerClock(Int(duration - position)) + " left"
    else if minutes < 60
        result.leftText = minutes.ToStr() + "m left"
    else
        result.leftText = Int(minutes / 60).ToStr() + "h"
        if minutes mod 60 > 0 then result.leftText += " " + (minutes mod 60).ToStr() + "m"
        result.leftText += " left"
    end if
    return result
end function

function BoundedSeek(seconds as integer, duration as float) as integer
    if duration <= 1 or seconds < 0 then return 0
    if seconds >= duration then return Int(duration) - 1
    return seconds
end function

function SeekPreview(position as float, target as integer, duration as float) as object
    origin = PlayerProgress(position, duration)
    preview = PlayerProgress(target, duration)
    preview.preview = true
    preview.origin = origin.fraction
    preview.originClock = origin.elapsed
    difference = target - Int(position)
    sign = "+"
    if difference < 0 then sign = "-"
    preview.delta = sign + PlayerClock(Int(Abs(difference)))
    return preview
end function
