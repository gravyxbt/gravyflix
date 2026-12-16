' Presentation helpers shared by the movie/episode and series title pages.
function TitleSummary(item as dynamic, limit = 420 as integer) as string
    if item = invalid then return "Summary not available yet."
    text = MediaText(item.description)
    if text = "" then text = MediaText(item.overview)
    if text = "" or text = "Choose a season or collection to browse." then return "Summary not available yet."
    if Len(text) > limit
        text = Left(text, limit)
        lastSpace = Instr(1, text, " ")
        for i = Len(text) to 1 step -1
            if Mid(text, i, 1) = " "
                lastSpace = i
                exit for
            end if
        end for
        if lastSpace > limit - 40 then text = Left(text, lastSpace - 1)
        text += "…"
    end if
    if item.kind = "episode" and item.description_scope = "series" then text = "Series overview: " + text
    return text
end function

function TitleCast(item as dynamic) as string
    if item = invalid then return ""
    names = item.cast
    if Type(names) <> "roArray" and Type(names) <> "Array" then return ""
    text = ""
    count = 0
    for each value in names
        name = MediaText(value)
        if name <> ""
            if text <> "" then text += ", "
            text += name
            count++
            if count >= 5 then exit for
        end if
    end for
    if text = "" then return ""
    prefix = "Starring: "
    if item.kind = "episode" and item.cast_scope = "series" then prefix = "Series cast: "
    return prefix + text
end function

' The catalog includes labels such as "Episodes 3–4 · The Crossing". Only
' split a recognized catalog prefix; a film or episode can itself contain ·.
function TitleHeading(item as object) as object
    heading = {name:MediaText(item.title), context:"MOVIE", chapter:""}
    if item.kind <> "episode" then return heading
    seriesName = MediaText(item.show_title)
    heading.context = "EPISODE"
    if seriesName <> "" then heading.context = UCase(seriesName)
    section = MediaText(item.section_title)
    season = Int(MediaNumber(item.season_number))
    if section <> ""
        heading.chapter = section
        return heading
    end if
    if season > 0 then heading.chapter = "Season " + season.ToStr()
    if item.season_number <> invalid and season = 0 then heading.chapter = "Specials"
    episode = Int(MediaNumber(item.episode_number))
    if episode <= 0 then return heading
    number = "Episode " + episode.ToStr()
    last = Int(MediaNumber(item.episode_end))
    if last > episode then number = "Episodes " + episode.ToStr() + "–" + last.ToStr()
    prefix = number + " · "
    if Left(heading.name, Len(prefix)) = prefix and Len(heading.name) > Len(prefix)
        heading.name = Mid(heading.name, Len(prefix) + 1)
    else if heading.name = number and seriesName <> ""
        heading.name = seriesName
        heading.context = "SERIES"
    end if
    if heading.name <> number
        if heading.chapter <> "" then heading.chapter += "  ·  "
        heading.chapter += number
    end if
    return heading
end function

function TitleFacts(item as object, presentation as object, chapter as string) as string
    facts = []
    if chapter <> "" then facts.Push(chapter)
    if presentation.metadataLine <> "" then facts.Push(presentation.metadataLine)
    if Type(item.genres) = "roArray" or Type(item.genres) = "Array"
        count = 0
        for each genre in item.genres
            name = MediaText(genre)
            if name <> ""
                facts.Push(name)
                count++
                if count = 2 then exit for
            end if
        end for
    end if
    return facts.Join("  ·  ")
end function

function TitleProgress(item as object) as object
    seconds = MediaNumber(item.resume_position)
    duration = MediaNumber(item.duration)
    canResume = item.completed <> true and seconds > 15
    if duration > 0 and seconds >= duration - 30 then canResume = false
    progress = {canResume:canResume, fraction:0.0, remaining:""}
    if canResume and duration > seconds
        progress.fraction = seconds / duration
        ' Round a partial last minute up so a resumable title never shows 0m.
        progress.remaining = RuntimeLabel(duration - seconds + 59) + " left"
    end if
    return progress
end function

' These describe the library copy. The playback plan can deliver a different format.
function TitleSourceLine(item as object) as string
    details = []
    width = Int(MediaNumber(item.width))
    height = Int(MediaNumber(item.height))
    if width > 0 and height > 0 then details.Push(width.ToStr() + " × " + height.ToStr())
    video = UCase(MediaText(item.video_codec))
    if video = "H264" then video = "H.264"
    if video <> "" then details.Push(video)
    audio = UCase(MediaText(item.audio_codec))
    channels = Int(MediaNumber(item.audio_channels))
    if channels = 1 then audio += " mono"
    if channels = 2 then audio += " stereo"
    if channels > 2 then audio += " " + channels.ToStr() + " channels"
    if audio.Trim() <> "" then details.Push(audio.Trim())
    if details.Count() = 0 then return ""
    return "Original file  ·  " + details.Join("  ·  ")
end function

' Keep the response to a failure above any device/server detail that may wrap.
function PlaybackFailureText(reason as dynamic, code = invalid as dynamic) as string
    heading = "Playback unavailable"
    if code <> invalid then heading = "Playback failed (" + code.ToStr() + ")"
    text = heading + Chr(10) + "Press OK to retry or * for playback options."
    detail = MediaText(reason)
    if detail <> "" then text += Chr(10) + detail
    return text
end function
