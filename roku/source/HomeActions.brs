
' Resolve household progress to a physical movie/episode, never a synthetic show ID.
function HomeResumeTarget(item as dynamic) as dynamic
    if item = invalid then return invalid
    target = item
    if item.kind = "show"
        target = item.resume_episode
        if target = invalid then return invalid
        if target.season_number = invalid or target.season_number <= 0 then return invalid
    end if
    if target.id = invalid or target.completed = true then return invalid
    if item.kind = "show" and item.continue_watching = true then return target
    if target.resume_position = invalid or target.resume_position <= 15 then return invalid
    if target.duration <> invalid
        if target.resume_position >= target.duration - 30 then return invalid
    end if
    return target
end function

function HomeActionLabel(item as dynamic) as string
    target = HomeResumeTarget(item)
    if target <> invalid
        if item.kind = "show" and target.resume_position = 0 then return "Next Episode"
        return "Resume"
    end if
    if item <> invalid
        if item.kind = "show" then return "Episodes"
    end if
    return "Play"
end function

' Keep the work's own metadata on its card. In the hero, identify the exact
' episode or time remaining before the viewer chooses to resume.
function HomeHeroMetadata(movie as object, metadata as string) as string
    target = HomeResumeTarget(movie)
    if target <> invalid
        if movie.kind = "show" and target.episode_number <> invalid
            metadata = "S" + target.season_number.ToStr() + " E" + target.episode_number.ToStr()
        end if
        position = MediaNumber(target.resume_position)
        remaining = MediaNumber(target.duration) - position
        if position > 0 and remaining > 0
            if metadata <> "" then metadata += "  ·  "
            metadata += RuntimeLabel(remaining + 59) + " left"
        end if
    end if
    if Type(movie.genres) = "roArray" or Type(movie.genres) = "Array"
        for each genre in movie.genres
            value = MediaText(genre)
            if value <> ""
                if metadata <> "" then metadata += "  ·  "
                metadata += value
                exit for
            end if
        end for
    end if
    return metadata
end function
