sub Main()
    episodes = []
    for i = 1 to 1200
        episodes.Push({id:i,kind:"episode",resume_position:0,completed:false,duration:1200})
    end for
    show = {id:"show-large",kind:"show",seasons:[{episodes:episodes}],resume_position:0}
    movie = {id:9001,kind:"movie",resume_position:0,duration:7200}
    initial = LibraryProgressResult([show,movie],{},false)
    check(initial.movies.Count() = 2, "Startup returns the full catalog")
    unchanged = LibraryProgressResult([show,movie],initial.versions,true)
    check(unchanged.movies.Count() = 0, "A 1200-episode unchanged series never crosses back to the UI")
    show.seasons[0].episodes[100].resume_position = 225
    changed = LibraryProgressResult([show,movie],initial.versions,true)
    check(changed.movies.Count() = 1 and changed.movies[0].id = "show-large", "Only the changed series crosses to the UI")
    check(LibraryProgressResult([show,movie],changed.versions,true).movies.Count() = 0, "Repeated acknowledgements do not rewrite the same cards")
    show.resume_episode = show.seasons[0].episodes[101]
    show.continue_watching = true
    nextResult = LibraryProgressResult([show,movie],changed.versions,true)
    check(nextResult.movies.Count() = 1, "Next-episode change is detected even with zero progress")
    cached = [{id:"show-large",title:"old"},{id:9001,title:"untouched"}]
    updated = MergeLibraryProgress(cached,[show,{id:99999,title:"new"}])
    check(updated.Count() = 2 and updated[0].seasons[0].episodes.Count() = 1200, "Episode data stays available for autoplay and browsing")
    check(updated[1].title = "untouched", "Other titles and catalog ordering stay intact")
    movie.completed = true
    check(LibraryProgressResult([show,movie],nextResult.versions,true).movies.Count() = 1, "Completion changes are detected")
    saved = SavedTitleProgress([show,movie], {"101":true,"9001":true})
    check(saved.Count() = 2 and saved[0].id = 101 and saved[0].resume_position = 225 and saved[1].completed, "Only requested episode and movie positions are returned")
    check(saved[0].Count() = 4, "The UI receives only the progress fields")
    check(SavedTitleProgress([show], {"12345":true}).Count() = 0, "An unrelated series produces no updates")
    check(SavedTitleProgress([show], invalid).Count() = 0, "No pending saves require no extra positions")
    movie.resume_position = 350
    movie.completed = false
    earlier = LibraryProgressResult([show,movie], nextResult.versions, true, {"101":true})
    later = LibraryProgressResult([show,movie], earlier.versions, true, {"9001":true})
    check(earlier.movies.Count() = 1 and later.movies.Count() = 0, "A prior in-flight browse can already include a newer save")
    check(later.saved.Count() = 1 and later.saved[0].resume_position = 350, "A later acknowledgement still receives the authoritative position")
    print "PASS: Library progress deltas"
end sub
sub check(condition as boolean, message as string)
    if not condition then print "FAIL: "; message : stop
end sub
