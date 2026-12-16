sub init()
    ' During loading the view itself holds focus until a control is ready.
    if m.top.HasField("focusable") then m.top.focusable = true
    m.hero = m.top.FindNode("hero")
    m.rows = m.top.FindNode("rows")
    m.nav = m.top.FindNode("nav")
    m.search = m.top.FindNode("search")
    m.inSearch = false
    m.browseTab = "home"
    m.statusPanel = m.top.FindNode("statusPanel")
    m.status = m.top.FindNode("status")
    m.statusDetail = m.top.FindNode("statusDetail")
    m.statusDiagnostic = m.top.FindNode("statusDiagnostic")
    m.retry = m.top.FindNode("retry")
    m.loading = m.top.FindNode("loading")
    m.emptyHeading = "Your library is empty"
    m.noticeTimer = m.top.FindNode("noticeTimer")
    m.hasMovies = false
    m.updatingCache = false
    m.allRow = -1
    m.showsRow = -1
    m.rows.ObserveField("focusedItem", "onMovieFocused")
    m.rows.ObserveField("selectionRequested", "onMovieSelected")
    m.rows.ObserveField("primaryRequested", "onRowPlay")
    m.rows.ObserveField("exitUp", "focusHero")
    m.hero.ObserveField("playRequested", "onHeroPlay")
    m.hero.ObserveField("detailsRequested", "onHeroDetails")
    m.hero.ObserveField("exitUp", "focusNavigation")
    m.hero.ObserveField("exitDown", "focusRows")
    m.nav.ObserveField("exitDown", "focusHero")
    m.nav.ObserveField("activated", "onNavigation")
    m.search.ObserveField("titleRequested", "onSearchSelected")
    m.search.ObserveField("playRequested", "onSearchPlay")
    m.search.ObserveField("exitRequested", "leaveSearch")
    m.search.ObserveField("exitUp", "focusNavigation")
    m.retry.ObserveField("buttonSelected", "onRetry")
    m.noticeTimer.ObserveField("fire", "clearNotice")
end sub

sub resetForProfile()
    m.inSearch = false
    m.search.visible = false
    m.search.CallFunc("resetQuery")
    m.browseTab = "home"
    m.nav.selectedTab = "home"
    ' Rebuild the shelves and search index without the old viewer's progress.
    m.top.movies = []
end sub

sub onMoviesChanged()
    movies = m.top.movies
    if movies = invalid then return
    m.search.movies = movies
    definitions = BuildHomeRows(movies)
    root = CreateObject("roSGNode", "ContentNode")
    m.allRow = -1
    m.showsRow = -1
    for each definition in definitions
        row = root.CreateChild("ContentNode")
        row.title = definition.title
        if definition.key = "all" then m.allRow = root.GetChildCount() - 1
        if definition.key = "shows" then m.showsRow = root.GetChildCount() - 1
        for each entry in definition.items
            item = row.CreateChild("MovieContent")
            item.SetFields({
                mediaId:HomeItemKey(entry.movieData.id), title: entry.title, description: entry.description
                metadataLine: entry.metadataLine, cardImage: entry.cardImage
                portraitArt: entry.portraitArt, heroImage: entry.heroImage
                progress: entry.progress, movieData: entry.movieData, homeRowKey: definition.key, historySort: entry.history_sort
            })
        end for
    end for
    m.hasMovies = root.GetChildCount() > 0
    m.rows.content = root
    if m.hasMovies
        m.hero.content = root.GetChild(0).GetChild(0)
        m.top.statusText = ""
        onStatus()
        if not m.top.visible then return
        ' A refresh can reload the catalog while Search is open.
        ' Never send remote focus to a shelf that the viewer cannot see.
        if m.inSearch
            m.search.CallFunc("focusSearch")
        else
            m.nav.selectedTab = "home"
            m.rows.CallFunc("jumpToRow", 0)
        end if
    else
        m.top.statusText = m.emptyHeading + Chr(10) + "Add movies or episodes to your media folder, then scan your library."
    end if
end sub

sub onStatus()
    showingStatus = m.top.statusText <> ""
    clearNotice()
    m.loading.control = "stop"
    m.statusPanel.visible = showingStatus
    m.statusDiagnostic.text = ""
    m.nav.brandOnly = showingStatus
    m.search.visible = not showingStatus and m.inSearch
    m.hero.visible = not showingStatus and m.hasMovies and not m.inSearch
    m.rows.visible = not showingStatus and m.hasMovies and not m.inSearch
    if not showingStatus
        m.retry.visible = false
        return
    end if
    m.top.FindNode("marker").opacity = 1
    ' Keep the viewer's next step above the button and diagnostics below it.
    lines = m.top.statusText.Split(Chr(10))
    CinemaLabel(m.status, lines[0], true)
    m.retry.visible = lines.Count() > 1
    if lines.Count() = 1
        m.statusDetail.text = ""
        m.loading.control = "start"
        focusHome()
        return
    end if
    CinemaLabel(m.statusDetail, lines[1])
    if lines.Count() > 2
        diagnostics = []
        for i = 2 to lines.Count() - 1
            diagnostics.Push(lines[i])
        end for
        CinemaLabel(m.statusDiagnostic, diagnostics.Join(Chr(10)))
    end if
    m.offerScan = lines[0] = m.emptyHeading
    if m.offerScan
        m.retry.text = "Scan library"
        m.retry.icon = "list"
        m.retry.translation = [64,392]
    else
        m.retry.text = "Try again"
        m.retry.icon = "restart"
        m.retry.translation = [64,416]
    end if
    focusHome()
end sub

sub onRetry()
    if not m.top.visible or not m.statusPanel.visible or not m.retry.visible then return
    if not m.retry.HasFocus() then return
    if m.offerScan
        m.top.refreshRequested++
    else
        m.top.retryRequested++
    end if
end sub

sub focusHome()
    if not m.top.visible then return
    if m.hasMovies and m.top.statusText = ""
        if m.inSearch then m.search.CallFunc("focusSearch") else focusRows()
    else if m.statusPanel.visible and m.retry.visible
        m.retry.SetFocus(true)
    else
        m.top.SetFocus(true)
    end if
end sub

sub focusRows()
    if m.hasMovies and m.top.statusText = "" then m.rows.CallFunc("focusList")
end sub

sub focusHero()
    if not m.hasMovies or m.top.statusText <> "" then return
    if m.inSearch then m.search.CallFunc("focusSearch") else m.hero.CallFunc("focusAction")
end sub

sub focusNavigation()
    if not m.top.visible or m.nav.brandOnly then return
    m.nav.SetFocus(true)
end sub

sub onMovieFocused()
    item = m.rows.focusedItem
    if item = invalid then return
    m.hero.content = item
    if m.inSearch or m.updatingCache then return
    ' Movies and Shows are jumps within Home. Keep the chosen tab only
    ' while browsing its shelf, without moving the RowList cursor.
    selectedTab = m.nav.selectedTab
    if (selectedTab = "movies" and item.homeRowKey <> "all") or (selectedTab = "shows" and item.homeRowKey <> "shows")
        m.nav.selectedTab = "home"
    end if
end sub

sub onMovieSelected()
    if m.updatingCache = true then return
    item = m.rows.selectedItem
    if item = invalid then return
    if item.homeRowKey = "continue" and HomeResumeTarget(item.movieData) <> invalid
        m.top.playMovie = item.movieData
        m.top.playRequested++
    else
        m.top.selectedMovie = item.movieData
        m.top.titleRequested++
    end if
end sub

sub onHeroPlay()
    if m.updatingCache = true or not m.hero.visible then return
    if m.hero.content = invalid then return
    m.top.playMovie = m.hero.content.movieData
    m.top.playRequested++
end sub

sub onRowPlay()
    if m.updatingCache or not m.rows.visible then return
    item = m.rows.selectedItem
    if item = invalid then return
    m.top.playMovie = item.movieData
    m.top.playRequested++
end sub

sub onHeroDetails()
    if m.updatingCache = true or not m.hero.visible then return
    if m.hero.content = invalid then return
    m.top.selectedMovie = m.hero.content.movieData
    m.top.titleRequested++
end sub

sub onNavigation()
    if m.top.statusText <> "" then return
    clearNotice()
    if m.nav.activated = "profiles"
        m.top.profilesRequested++
        return
    end if
    if m.nav.activated <> "search" and m.inSearch then hideSearch()
    if m.nav.activated = "movies"
        if m.allRow >= 0
            m.nav.selectedTab = "movies"
            m.rows.CallFunc("jumpToRow", m.allRow)
        else
            showNotice("No movies in your library yet.")
        end if
    else if m.nav.activated = "shows"
        if m.showsRow >= 0
            m.nav.selectedTab = "shows"
            m.rows.CallFunc("jumpToRow", m.showsRow)
        else
            showNotice("No TV shows in your library yet.")
        end if
    else if m.nav.activated = "home"
        m.nav.selectedTab = "home"
        m.rows.CallFunc("jumpToRow", 0)
    else if m.nav.activated = "search"
        enterSearch()
    end if
end sub

sub enterSearch()
    if not m.inSearch then m.browseTab = m.nav.selectedTab
    m.inSearch = true
    m.nav.selectedTab = "search"
    m.hero.visible = false
    m.rows.visible = false
    m.search.visible = true
    m.search.CallFunc("focusSearch")
end sub

sub hideSearch()
    m.nav.selectedTab = m.browseTab
    m.inSearch = false
    m.search.visible = false
    m.hero.visible = m.hasMovies
    m.rows.visible = m.hasMovies
end sub

sub leaveSearch()
    hideSearch()
    m.nav.selectedTab = m.browseTab
    focusNavigation()
end sub

sub onSearchSelected()
    if not m.inSearch or not m.search.visible or m.updatingCache then return
    m.top.selectedMovie = m.search.selectedMovie
    m.top.titleRequested++
end sub

sub onSearchPlay()
    if not m.inSearch or not m.search.visible or m.updatingCache then return
    m.top.playMovie = m.search.playMovie
    m.top.playRequested++
end sub

sub showNotice(message as string)
    m.hero.notice = message
    m.noticeTimer.control = "stop"
    m.noticeTimer.control = "start"
end sub

sub clearNotice()
    m.hero.notice = ""
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    ' OK belongs to the focused native control, including Scan library and Try again.
    if key = "options" and not m.inSearch
        m.top.refreshRequested++
        return true
    end if
    ' Back always bubbles to MainScene, which preserves the existing exit behavior.
    return false
end function

' Patch a progress delta on existing nodes; never reset RowList content or focus.
' Reconcile Continue Watching without replacing other shelves or stealing focus.
sub updateCachedMovies(movies as object)
    if movies.Count() = 0 then return
    m.search.CallFunc("updateCachedMovies", movies)
    if m.rows.content = invalid then return
    m.updatingCache = true
    byId = {}
    for each movie in movies
        byId[HomeItemKey(movie.id)] = movie
    end for
    for rowIndex = 0 to m.rows.content.GetChildCount() - 1
        row = m.rows.content.GetChild(rowIndex)
        for itemIndex = 0 to row.GetChildCount() - 1
            item = row.GetChild(itemIndex)
            key = item.mediaId
            if byId.DoesExist(key)
                movie = byId[key]
                presentation = MoviePresentation(movie)
                item.movieData = movie
                item.progress = presentation.progress
                item.historySort = presentation.history_sort
            end if
        end for
    end for
    shelfChanged = false
    anchor = invalid
    for rowIndex = m.rows.content.GetChildCount() - 1 to 0 step -1
        row = m.rows.content.GetChild(rowIndex)
        if row.GetChildCount() > 0
            if row.GetChild(0).homeRowKey = "continue"
                for itemIndex = row.GetChildCount() - 1 to 0 step -1
                    item = row.GetChild(itemIndex)
                    if byId.DoesExist(item.mediaId)
                        if HomeResumeTarget(byId[item.mediaId]) = invalid
                            if not shelfChanged then anchor = m.rows.CallFunc("captureFocus")
                            shelfChanged = true
                            row.RemoveChild(item)
                        end if
                    end if
                end for
                if row.GetChildCount() = 0 then m.rows.content.RemoveChild(row)
            end if
        end if
    end for
    ' New progress can create a shelf even when there was no Continue Watching row.
    continueRow = invalid
    for i = 0 to m.rows.content.GetChildCount() - 1
        row = m.rows.content.GetChild(i)
        if row.GetChildCount() > 0
            if row.GetChild(0).homeRowKey = "continue" then continueRow = row
        end if
    end for
    for each entry in BuildContinueEntries(movies)
        present = false
        if continueRow <> invalid
            for i = 0 to continueRow.GetChildCount() - 1
                if continueRow.GetChild(i).mediaId = HomeItemKey(entry.movieData.id) then present = true
            end for
        end if
        if not present
            if not shelfChanged then anchor = m.rows.CallFunc("captureFocus")
            shelfChanged = true
            if continueRow = invalid
                continueRow = CreateObject("roSGNode", "ContentNode")
                continueRow.title = "Continue Watching"
                m.rows.content.InsertChild(continueRow, 0)
            end if
            item = continueRow.CreateChild("MovieContent")
            item.SetFields({mediaId:HomeItemKey(entry.movieData.id),title:entry.title, description:entry.description,
                metadataLine:entry.metadataLine, cardImage:entry.cardImage,
                portraitArt:entry.portraitArt, heroImage:entry.heroImage,
                progress:entry.progress, movieData:entry.movieData, homeRowKey:"continue", historySort:entry.history_sort})
        end if
    end for
    if continueRow <> invalid
        ' Sort small node references only. Reading every movieData field here
        ' would copy all the episodes of every series onto the render thread.
        ordered = []
        for i = 0 to continueRow.GetChildCount() - 1
            item = continueRow.GetChild(i)
            ordered.Push({item:item, stamp:MediaText(item.historySort)})
        end for
        ordered.SortBy("stamp", "r")
        for i = 0 to ordered.Count() - 1
            item = ordered[i].item
            if continueRow.GetChild(i).mediaId <> item.mediaId
                if not shelfChanged then anchor = m.rows.CallFunc("captureFocus")
                shelfChanged = true
                continueRow.RemoveChild(item)
                continueRow.InsertChild(item, i)
            end if
        end for
    end if
    m.allRow = -1
    m.showsRow = -1
    for i = 0 to m.rows.content.GetChildCount() - 1
        item = m.rows.content.GetChild(i).GetChild(0)
        if item <> invalid
            if item.homeRowKey = "all" then m.allRow = i
            if item.homeRowKey = "shows" then m.showsRow = i
        end if
    end for
    if shelfChanged then m.rows.CallFunc("restoreFocus", anchor)
    m.hero.CallFunc("refreshAction")
    m.updatingCache = false
end sub

function HomeItemKey(id as dynamic) as string
    if GetInterface(id, "ifString") <> invalid then return id
    return id.ToStr()
end function

sub onProfileName()
    m.nav.profileName = m.top.profileName
end sub
