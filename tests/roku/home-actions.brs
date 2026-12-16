sub Main()
    m.inSearch = false
    episode = {id:42,kind:"episode",season_number:2,episode_number:3,resume_position:125,duration:1300}
    show = {id:"show-test",kind:"show",resume_episode:episode}
    check(HomeResumeTarget(show).id = 42, "Series resume resolves to the exact episode")
    nextShow = {id:"show-next",title:"Show",kind:"show",continue_watching:true,
        resume_episode:{id:43,season_number:2,episode_number:4,resume_position:0,duration:1300}}
    check(HomeResumeTarget(nextShow).id = 43, "Completed episode advances directly to the next episode")
    check(HomeActionLabel(nextShow) = "Next Episode", "Unstarted continuation has a clear action")
    check(BuildHomeRows([nextShow])[0].key = "continue", "Series stays on Continue Watching at zero next-episode progress")
    check(HomeActionLabel(show) = "Resume", "Series hero says Resume")
    check(HomeHeroMetadata(show, "2 seasons") = "S2 E3  ·  20m left", "Series hero identifies the resumable episode")
    check(HomeHeroMetadata(nextShow, "2 seasons") = "S2 E4", "An unstarted continuation does not imply progress")
    check(HomeHeroMetadata({id:9,genres:["","Drama","Action"]}, "2004") = "2004  ·  Drama", "Hero uses the first nonempty genre")
    check(HomeHeroMetadata({id:9,genres:"Drama"}, "") = "", "Bad genres do not create stray separators")
    check(HomeHeroMetadata({id:9,resume_position:125,duration:1300}, "") = "20m left", "A partial minute rounds up")
    check(HomeActionLabel({kind:"show"}) = "Episodes", "Unwatched series opens its browser")
    check(HomeResumeTarget({kind:"show"}) = invalid, "No fabricated episode when progress is missing")
    check(HomeActionLabel({id:9,resume_position:120,duration:3600}) = "Resume", "Movie resume action")
    check(HomeActionLabel({id:9}) = "Play", "Unwatched movie action")
    check(HomeResumeTarget({kind:"show",resume_episode:{id:3,season_number:0,resume_position:120}}) = invalid, "Extras cannot be the series resume target")
    check(HomeResumeTarget({id:4,resume_position:125,duration:1300,completed:true}) = invalid, "Completed item is not resumable")
    check(HomeResumeTarget({id:4,resume_position:1290,duration:1300}) = invalid, "Near-complete item is not resumable")
    m.rows = {selectedItem:{homeRowKey:"continue",movieData:show}}
    m.top = {titleRequested:0,playRequested:0}
    onMovieSelected()
    check(m.top.playRequested = 1 and m.top.titleRequested = 0, "Continue Watching emits only an explicit play command")
    check(m.top.playMovie.resume_episode.id = 42, "Continue Watching OK publishes direct playback")
    check(m.top.selectedMovie = invalid, "Continue Watching bypasses season selection")
    m.hero = {visible:true, content:m.rows.selectedItem, CallFunc:recordRefresh}
    onHeroDetails()
    check(m.top.titleRequested = 1 and m.top.playRequested = 1 and m.top.selectedMovie.id = show.id, "Details opens the series without resuming the episode")
    m.hero.visible = false
    onHeroDetails()
    onHeroPlay()
    check(m.top.titleRequested = 1 and m.top.playRequested = 1, "A hidden hero cannot navigate or start playback")
    m.hero.visible = true
    m.hasMovies = true
    m.top.statusText = ""
    focusHero()
    check(m.hero.called = "focusAction", "Up from the shelf always focuses the primary action")
    m.rows.selectedItem.homeRowKey = "shows"
    m.top = {titleRequested:0,playRequested:0}
    onMovieSelected()
    check(m.top.titleRequested = 1 and m.top.playRequested = 0, "Regular selection emits only a title command")
    check(m.top.selectedMovie.kind = "show", "TV Shows shelf keeps normal season browsing")
    check(m.top.playMovie = invalid, "Normal browsing does not autoplay")
    m.search = {visible:true,playMovie:show}
    m.inSearch = true
    m.updatingCache = false
    onSearchPlay()
    check(m.top.playRequested = 1 and m.top.playMovie.id = show.id, "Search Play follows the same resume route as a shelf")
    m.search.visible = false
    onSearchPlay()
    check(m.top.playRequested = 1, "Hidden search cannot start playback")
    m.inSearch = false
    m.rows.selectedItem = {homeRowKey:"continue",movieData:{kind:"show"}}
    m.top = {titleRequested:0,playRequested:0}
    onMovieSelected()
    check(m.top.selectedMovie.kind = "show", "Missing resume data falls back safely to browsing")
    m.nav = {activated:"shows"}
    m.top.statusText = ""
    m.showsRow = 2
    m.rows = {CallFunc:recordJump}
    onNavigation()
    check(m.rows.lastRow = 2, "Shows navigation targets the TV Shows shelf")
    check(m.nav.selectedTab = "shows", "Selected navigation matches the Shows shelf")
    m.rows.focusedItem = {homeRowKey:"shows", movieData:show}
    onMovieFocused()
    check(m.nav.selectedTab = "shows", "Horizontal browsing keeps the selected Shows tab")
    m.rows.focusedItem = {homeRowKey:"all", movieData:{id:9}}
    onMovieFocused()
    check(m.nav.selectedTab = "home" and m.hero.content.movieData.id = 9 and m.rows.lastRow = 2, "Leaving Shows resets the underline without another jump")
    m.rows.focusedItem = {homeRowKey:"shows", movieData:show}
    onMovieFocused()
    check(m.nav.selectedTab = "home", "Home stays selected when browsing freely across category shelves")
    m.allRow = 3
    m.nav.activated = "movies"
    onNavigation()
    m.rows.focusedItem = {homeRowKey:"all", movieData:{id:11}}
    onMovieFocused()
    check(m.nav.selectedTab = "movies" and m.rows.lastRow = 3, "An explicit Movies jump keeps its underline on All Movies")
    m.rows.focusedItem = {homeRowKey:"genre:drama", movieData:{id:12}}
    m.updatingCache = true
    onMovieFocused()
    check(m.nav.selectedTab = "movies", "A transient focus event during a progress update cannot clear a tab")
    m.updatingCache = false
    onMovieFocused()
    check(m.nav.selectedTab = "home" and m.rows.lastRow = 3, "Browsing from Movies into a genre returns to Home in place")
    m.nav.activated = "shows"
    m.showsRow = -1
    m.rows.lastRow = -99
    m.noticeTimer = {}
    onNavigation()
    check(m.rows.lastRow = -99, "Empty Shows library does not jump to an invalid shelf")
    check(m.hero.notice = "No TV shows in your library yet.", "Empty Shows library explains what happened")
    originalItem = {mediaId:"9",homeRowKey:"continue",movieData:{id:9,title:"Movie"},progress:0}
    root = {children:[{children:[originalItem],GetChildCount:childCount,GetChild:childAt}],GetChildCount:childCount,GetChild:childAt}
    m.rows = {content:root,focusedItem:originalItem}
    m.search = {CallFunc:recordRefresh}
    m.hero = {CallFunc:recordRefresh}
    beforeTitleRequest = m.top.titleRequested
    beforePlayRequest = m.top.playRequested
    updateCachedMovies([{id:9,title:"Movie",resume_position:120,duration:1000}])
    check(m.rows.content.GetChild(0).GetChild(0).progress = 0.12, "Progress changes in place")
    check(m.rows.focusedItem.movieData.resume_position = 120, "Focused card receives current resume position")
    check(m.top.titleRequested = beforeTitleRequest and m.top.playRequested = beforePlayRequest, "Delayed cache update cannot emit navigation commands")
    check(m.hero.called = "refreshAction", "Hero resume label updates without reloading artwork")
    m.updatingCache = true
    m.rows.selectedItem = {homeRowKey:"all",movieData:{id:9}}
    onMovieSelected()
    check(m.top.titleRequested = beforeTitleRequest, "Reentrant selection notification during cache patch is ignored")
    m.updatingCache = false
    onMovieSelected()
    check(m.top.titleRequested = beforeTitleRequest + 1, "Selecting the same title again still works")
    m.hasMovies = true
    m.top.statusText = ""
    m.top.visible = true
    m.inSearch = true
    m.search = {visible:true,selectedMovie:{id:9},CallFunc:recordRefresh}
    focusHome()
    check(m.search.called = "focusSearch", "Back to library restores Search instead of the home shelves")
    m.nav.activated = "search"
    m.hero = {visible:true}
    m.rows = {visible:true}
    enterSearch()
    check(m.search.visible and not m.rows.visible and not m.hero.visible, "Search replaces the browsing area")
    previousTitle = m.top.titleRequested
    onSearchSelected()
    check(m.top.titleRequested = previousTitle + 1 and m.top.selectedMovie.id = 9, "Search opens the existing title page with an explicit command")
    continuing = {id:"continue",children:[{id:"old",mediaId:"9",homeRowKey:"continue",movieData:{id:9,kind:"movie",resume_position:120,duration:1000}}],GetChildCount:childCount,GetChild:childAt,RemoveChild:removeNode}
    allRow = {id:"all",children:[{id:"keep",mediaId:"9",homeRowKey:"all",movieData:{id:9}}],GetChildCount:childCount,GetChild:childAt}
    m.rows = {content:{children:[continuing,allRow],GetChildCount:childCount,GetChild:childAt,RemoveChild:removeNode},CallFunc:recordAnchor}
    m.search = {CallFunc:recordRefresh}
    m.hero = {CallFunc:recordRefresh}
    previousTitle = m.top.titleRequested
    updateCachedMovies([{id:9,kind:"movie",title:"Movie",completed:true,resume_position:0,duration:1000}])
    check(m.rows.content.GetChildCount() = 1 and m.rows.content.GetChild(0).id = "all", "Completed movie and empty Continue Watching row are removed")
    check(m.allRow = 0, "Movies navigation is corrected when a preceding shelf disappears")
    check(m.rows.restored.id = 9 and m.top.titleRequested = previousTitle, "Focus anchor is restored without reopening a title")
    seriesNode = {id:"series-card",mediaId:show.id,homeRowKey:"continue",movieData:show,progress:0}
    shelf = {children:[seriesNode],GetChildCount:childCount,GetChild:childAt}
    m.rows = {content:{children:[shelf],GetChildCount:childCount,GetChild:childAt}}
    nextShow.id = show.id
    updateCachedMovies([nextShow])
    check(m.rows.content.GetChildCount() = 1, "Completed episode does not remove a continuing series")
    check(HomeResumeTarget(seriesNode.movieData).id = 43, "Background update advances the card to the next episode")
    untouched = {mediaId:"untouched",homeRowKey:"all",progress:0.5}
    shelf.children.Push(untouched)
    updateCachedMovies([nextShow])
    check(untouched.movieData = invalid and untouched.progress = 0.5, "Unchanged cards do not read or rewrite their full movie payload")
    old = {id:"b",homeRowKey:"continue",mediaId:"6",historySort:"2026-02-02",movieData:{id:6}}
    newer = {id:"a",homeRowKey:"continue",mediaId:"9",historySort:"2026-02-03",movieData:{id:9}}
    shelf = {children:[newer,old],GetChildCount:childCount,GetChild:childAt,RemoveChild:removeNode,InsertChild:insertNode}
    m.rows = {content:{children:[shelf],GetChildCount:childCount,GetChild:childAt},CallFunc:recordAnchor}
    updateCachedMovies([{id:6,title:"Revisited",duration:1800,resume_position:120,history_updated_at:"2026-02-04"}])
    check(shelf.children[0].mediaId = "6" and shelf.children[1].mediaId = "9", "Most recently watched title rises to the front")
    check(m.rows.restored.id = 9 and m.top.titleRequested = previousTitle, "A reordered shelf keeps the original title selected without reopening it")
    m.rows.restored = invalid
    updateCachedMovies([{id:6,title:"Revisited",duration:1800,resume_position:300,history_updated_at:"2026-02-05"}])
    check(m.rows.restored = invalid, "A position update with unchanged ordering leaves the cursor alone")
    m.top = {statusText:"Loading your library...", SetFocus:recordHomeFocus, FindNode:findHomeNode, HasField:hasHomeField,
        visible:true, refreshRequested:0, retryRequested:0, profilesRequested:0}
    init()
    check(m.top.focusable and m.retry.observer = "buttonSelected:onRetry", "The library can hold focus and observes the native retry button")
    onStatus()
    check(m.top.focused and m.nav.brandOnly and m.loading.control = "start" and not m.retry.visible, "Loading holds focus without a false action")
    check(not onKeyEvent("OK", true) and m.top.refreshRequested = 0, "OK does not restart a loading library")
    focusNavigation()
    check(not m.nav.focused, "Hidden navigation cannot steal focus from loading")
    m.top.statusText = m.emptyHeading + Chr(10) + "Add movies first."
    onStatus()
    check(m.retry.focused and m.retry.visible and m.retry.text = "Scan library" and m.loading.control = "stop", "Empty libraries focus the native Scan library button")
    onRetry()
    check(not onKeyEvent("OK", true) and m.top.refreshRequested = 1, "Scan emits one refresh through buttonSelected alone")
    m.top.statusText = "Scanning for new movies and episodes..."
    m.top.focused = false
    onStatus()
    onRetry()
    check(m.top.focused and not m.retry.visible and m.top.refreshRequested = 1, "A late button event cannot restart a scan")
    m.top.statusText = "Unable to refresh." + Chr(10) + "Server unavailable." + Chr(10) + "Request timed out after 15 seconds"
    m.retry.focused = false
    m.top.visible = false
    onStatus()
    onRetry()
    check(not m.retry.focused and m.top.refreshRequested = 1, "A hidden library cannot take focus or refresh over the profile picker")
    m.top.visible = true
    focusHome()
    check(m.retry.focused, "Returning to the library restores native retry focus")
    check(m.retry.text = "Try again" and m.statusDetail.text = "Server unavailable.", "Errors retain their cause and a single retry action")
    check(m.statusDiagnostic.text = "Request timed out after 15 seconds", "Diagnostics stay separate from the viewer guidance")
    onRetry()
    check(m.top.retryRequested = 1 and m.top.refreshRequested = 1 and not onKeyEvent("back", true), "Try again retries a read without requesting another scan")
    m.hasMovies = true
    m.top.statusText = ""
    onStatus()
    onRetry()
    check(not m.nav.brandOnly and m.hero.visible and m.rows.visible and not m.statusPanel.visible and not m.retry.visible, "Successful refresh restores browsing")
    check(m.top.retryRequested = 1 and m.top.refreshRequested = 1, "A hidden button no longer publishes requests")
    check(m.statusDiagnostic.text = "", "A successful retry removes the previous diagnostics")
    focusNavigation()
    check(m.nav.focused, "The navigation bar regains focus once the library is available")
    m.nav.activated = "profiles"
    onNavigation()
    check(m.top.profilesRequested = 1, "Profiles still opens from navigation")
    check(onKeyEvent("options", true) and m.top.refreshRequested = 2, "Options still requests a fresh scan")
    m.inSearch = true
    check(not onKeyEvent("options", true) and m.top.refreshRequested = 2, "Search owns the Options shortcut")
    m.top.visible = false
    m.search = {visible:true,CallFunc:recordRefresh}
    m.top.movies = [show]
    m.nav.selectedTab = "search"
    resetForProfile()
    check(not m.inSearch and not m.search.visible and m.search.called = "resetQuery", "A new viewer leaves Search with the old query cleared")
    check(m.nav.selectedTab = "home" and m.browseTab = "home" and m.top.movies.Count() = 0, "Switching viewers discards the old shelves before loading")
    print "PASS: Home resume actions"
end sub

sub recordHomeFocus(focused as boolean)
    m.focused = focused
end sub
function homeHasFocus() as boolean
    return m.focused
end function
function hasHomeField(id as string) as boolean
    return id = "focusable"
end function
function findHomeNode(id as string) as object
    return {focused:false, SetFocus:recordHomeFocus, HasFocus:homeHasFocus, ObserveField:recordObserver}
end function
sub recordObserver(field as string, callback as string)
    m.observer = field + ":" + callback
end sub

sub check(condition as boolean, message as string)
    if not condition then print "FAIL: "; message : stop
end sub

sub recordJump(name as string, row as integer)
    m.lastRow = row
end sub

function childCount() as integer
    return m.children.Count()
end function
function childAt(index as integer) as object
    return m.children[index]
end function
sub recordRefresh(name as string, data = invalid as dynamic)
    m.called = name
end sub

sub removeNode(node as object)
    for i = 0 to m.children.Count() - 1
        if m.children[i].id = node.id
            m.children.Delete(i)
            return
        end if
    end for
end sub
function recordAnchor(name as string, anchor = invalid as dynamic) as dynamic
    if name = "captureFocus" then return {row:1,column:0,rowKey:"all",id:9}
    m.restored = anchor
    return invalid
end function

sub insertNode(node as object, index as integer)
    m.children.Push(node)
    for i = m.children.Count() - 1 to index + 1 step -1
        m.children[i] = m.children[i-1]
    end for
    m.children[index] = node
end sub
