' Small progress signatures are built on the API Task, never on the render thread.
function ProgressItemKey(item as object) as string
    if GetInterface(item.id, "ifString") <> invalid then return item.id
    return item.id.ToStr()
end function

function ProgressSnapshot(item as object) as object
    targetId = invalid
    if item.resume_episode <> invalid then targetId = item.resume_episode.id
    return {id:item.id, position:item.resume_position, duration:item.duration,
        completed:item.completed, updated:item.history_updated_at,
        continuing:item.continue_watching, targetId:targetId}
end function

function ProgressVersion(item as object) as string
    snapshot = ProgressSnapshot(item)
    if item.kind = "show"
        snapshot.episodes = []
        for each season in item.seasons
            for each episode in season.episodes
                snapshot.episodes.Push(ProgressSnapshot(episode))
            end for
        end for
    end if
    return FormatJson(snapshot)
end function

function LibraryProgressResult(movies as object, previous as object, progressOnly as boolean) as object
    versions = {}
    changed = []
    for each movie in movies
        key = ProgressItemKey(movie)
        version = ProgressVersion(movie)
        versions[key] = version
        if not previous.DoesExist(key)
            changed.Push(movie)
        else if previous[key] <> version
            changed.Push(movie)
        end if
    end for
    if progressOnly then return {movies:changed,versions:versions,progressOnly:true}
    return {movies:movies,versions:versions,progressOnly:false}
end function

' Preserve catalog order and cached titles; a full refresh discovers new titles.
function MergeLibraryProgress(cached as object, changed as object) as object
    byId = {}
    for each movie in changed
        byId[ProgressItemKey(movie)] = movie
    end for
    for i = 0 to cached.Count() - 1
        key = ProgressItemKey(cached[i])
        if byId.DoesExist(key) then cached[i] = byId[key]
    end for
    return cached
end function
