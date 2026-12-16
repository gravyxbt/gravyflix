sub init()
    m.grid = m.top.FindNode("results")
    m.delay = m.top.FindNode("queryDelay")
    m.layoutDelay = m.top.FindNode("keyboardLayoutDelay")
    m.layoutDelay.ObserveField("fire", "fitKeyboard")
    m.layoutAttempts = 0
    m.browse = m.top.FindNode("browse")
    m.clearButton = m.top.FindNode("clear")
    m.browse.ObserveField("buttonSelected", "onBrowseSelected")
    m.clearButton.ObserveField("buttonSelected", "onClearSelected")
    m.hint = m.top.FindNode("hint")
    m.index = []
    m.zone = "keyboard"
    m.playHeld = false
    m.rebuilding = false
    m.keyboard = CreateObject("roSGNode", "DynamicMiniKeyboard")
    if m.keyboard = invalid then m.keyboard = CreateObject("roSGNode", "MiniKeyboard")
    m.top.FindNode("keyboardHost").AppendChild(m.keyboard)
    if m.keyboard.HasField("domain") then m.keyboard.domain = "generic"
    if m.keyboard.textEditBox <> invalid
        if m.keyboard.textEditBox.HasField("maxTextLength") then m.keyboard.textEditBox.maxTextLength = 75
    end if
    if m.keyboard.HasField("keyGrid")
        if m.keyboard.keyGrid <> invalid
            keys = m.keyboard.keyGrid
            if keys.HasField("horizWrap") then keys.horizWrap = false
            if keys.HasField("vertWrap") then keys.vertWrap = false
            if keys.HasField("horizWrapping") then keys.horizWrapping = false
        end if
    end if
    m.keyboard.ObserveField("text", "onQueryChanged")
    m.delay.ObserveField("fire", "applyQuery")
    m.grid.ObserveField("itemFocused", "onResultFocused")
    m.grid.ObserveField("itemSelected", "onResultSelected")
    updateActions()
end sub

' Called before Home replaces the profile's catalog. Do not give the hidden
' keyboard focus or schedule a search against the outgoing viewer's results.
sub resetQuery()
    m.zone = "keyboard"
    m.playHeld = false
    m.keyboard.text = ""
    m.delay.control = "stop"
    m.layoutDelay.control = "stop"
    m.grid.content = invalid
    m.grid.visible = false
end sub

sub onLibraryChanged()
    if m.top.movies = invalid then return
    m.index = BuildSearchIndex(m.top.movies)
    applyQuery()
end sub

sub onQueryChanged()
    m.delay.control = "stop"
    m.delay.control = "start"
end sub

function resultAt(index as integer) as dynamic
    if m.grid.content = invalid or index < 0 then return invalid
    return m.grid.content.GetChild(index)
end function

sub applyQuery()
    m.delay.control = "stop"
    selected = resultAt(m.grid.itemFocused)
    selectedKey = ""
    if selected <> invalid then selectedKey = selected.mediaId
    matches = FindSearchMatches(m.index, m.keyboard.text)
    root = CreateObject("roSGNode", "ContentNode")
    position = 0
    for each movie in matches.items
        entry = MoviePresentation(movie)
        item = root.CreateChild("MovieContent")
        item.SetFields({mediaId:SearchItemKey(movie),title:entry.title,description:entry.description,metadataLine:entry.metadataLine,
            cardImage:entry.cardImage,portraitArt:entry.portraitArt,heroImage:entry.heroImage,
            progress:entry.progress,movieData:movie,homeRowKey:"search",browseEpisodes:HomeActionLabel(movie) = "Episodes"})
        if SearchItemKey(movie) = selectedKey then position = root.GetChildCount() - 1
    end for
    m.rebuilding = true
    m.grid.content = root
    m.grid.visible = root.GetChildCount() > 0
    m.top.FindNode("empty").visible = not m.grid.visible
    m.hint.visible = m.grid.visible
    if matches.normalized = ""
        m.top.FindNode("resultCount").text = ""
        m.top.FindNode("emptyHeading").text = "Search your library"
        m.top.FindNode("emptyDetail").text = "Enter a title, actor or genre."
    else if matches.total = 0
        m.top.FindNode("resultCount").text = ""
        m.top.FindNode("emptyHeading").text = "No matches"
        m.top.FindNode("emptyDetail").text = "Try part of a title, another name or a genre."
    else
        count = matches.total.ToStr() + " results"
        if matches.total = 1 then count = "1 result"
        if matches.total > matches.items.Count() then count = "First " + matches.items.Count().ToStr() + " of " + matches.total.ToStr() + " · Refine your search"
        m.top.FindNode("resultCount").text = count
        m.grid.jumpToItem = position
    end if
    m.rebuilding = false
    onResultFocused()
    if not m.grid.visible and m.zone = "results" then focusKeyboard()
    updateActions()
end sub

sub onResultFocused()
    item = resultAt(m.grid.itemFocused)
    text = ""
    if item <> invalid
        text = item.title
        if item.metadataLine <> "" then text += "  ·  " + item.metadataLine
    end if
    CinemaLabel(m.top.FindNode("preview"), text)
    updateResultHint(item)
end sub

' A series without a resume target opens its seasons from either button.
' Keep this as a scalar on the result so focusing it never copies a series.
sub updateResultHint(item as dynamic)
    if m.zone <> "results"
        m.hint.text = "Play/Pause jumps to results"
        return
    end if
    m.hint.text = "OK to open   ·   Play/Pause to watch   ·   Back to edit"
    if item <> invalid
        if item.browseEpisodes = true then m.hint.text = "OK or Play/Pause for episodes   ·   Back to edit"
    end if
end sub

sub onResultSelected()
    if m.rebuilding or not m.grid.HasFocus() then return
    item = resultAt(m.grid.itemSelected)
    if item = invalid then return
    m.top.selectedMovie = item.movieData
    m.top.titleRequested++
end sub

sub playFocusedResult()
    if m.rebuilding or not m.grid.visible or not m.grid.HasFocus() then return
    ' itemSelected belongs to the last OK. Play acts on the current highlight.
    item = resultAt(m.grid.itemFocused)
    if item = invalid then return
    movie = item.movieData
    if movie = invalid then return
    m.top.playMovie = movie
    m.top.playRequested++
end sub

sub focusSearch()
    ' A title can receive key-up after the grid handed off playback.
    m.playHeld = false
    if m.zone = "results" and m.grid.visible
        focusResults(false)
    else
        focusKeyboard()
    end if
end sub

sub focusKeyboard()
    m.zone = "keyboard"
    updateActions()
    m.keyboard.SetFocus(true)
    m.layoutAttempts = 0
    m.layoutDelay.control = "start"
    fitKeyboard()
end sub

sub focusResults(flush = true as boolean)
    if flush then applyQuery()
    if not m.grid.visible then return
    m.zone = "results"
    updateActions()
    m.grid.SetFocus(true)
end sub

sub focusActions(chooseClear = false as boolean)
    if m.keyboard.text = "" then return
    if m.zone = "keyboard"
        ' A fast Down after typing should use the new results, even during debounce.
        if m.delay.control = "start" then applyQuery()
    end if
    m.zone = "actions"
    updateActions()
    if chooseClear or not m.grid.visible then m.clearButton.SetFocus(true) else m.browse.SetFocus(true)
end sub

sub updateActions()
    ' A library refresh can remove the last match while Browse has focus.
    if not m.grid.visible and m.browse.HasFocus() then m.clearButton.SetFocus(true)
    m.browse.opacity = 1
    m.clearButton.opacity = 1
    if not m.grid.visible then m.browse.opacity = .45
    if m.keyboard.text = "" then m.clearButton.opacity = .45
    updateResultHint(resultAt(m.grid.itemFocused))
end sub

sub onBrowseSelected()
    if m.zone = "actions" and m.browse.HasFocus() and m.grid.visible then focusResults(false)
end sub

sub onClearSelected()
    if m.zone <> "actions" or not m.clearButton.HasFocus() or m.keyboard.text = "" then return
    m.keyboard.text = ""
    focusKeyboard()
    applyQuery()
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if key = "play" and not press then m.playHeld = false
    if not press then return false
    if key = "play"
        ' Holding the shortcut from the keyboard must not launch the first hit.
        if m.playHeld = true then return true
        m.playHeld = true
        if m.zone = "results"
            playFocusedResult()
        else
            focusResults(m.delay.control = "start")
        end if
        return true
    end if
    if m.zone = "results"
        if key = "back" or key = "left" or key = "up"
            focusKeyboard()
            return true
        end if
    else if m.zone = "actions"
        if key = "left" or key = "right"
            focusActions(key = "right")
        else if key = "up" or key = "back"
            focusKeyboard()
        else if key = "down"
            focusResults()
        else
            return false
        end if
        return true
    else
        ' Keyboard consumes its own letter navigation; only boundary keys bubble.
        if key = "right"
            focusResults()
        else if key = "down"
            focusActions()
        else if key = "up"
            m.top.exitUp++
        else if key = "back"
            m.top.exitRequested++
        else
            return false
        end if
        return true
    end if
    return false
end function

sub updateCachedMovies(movies as object)
    ' Playback changes progress, not searchable titles/cast/genres. Keep the index.
    if m.index = invalid then m.index = []
    byId = {}
    for each movie in movies
        byId[SearchItemKey(movie)] = movie
    end for
    for each entry in m.index
        if byId.DoesExist(entry.key) then entry.movieData = byId[entry.key]
    end for
    if m.grid.content = invalid then return
    m.rebuilding = true
    for i = 0 to m.grid.content.GetChildCount() - 1
        item = m.grid.content.GetChild(i)
        key = item.mediaId
        if byId.DoesExist(key)
            movie = byId[key]
            item.movieData = movie
            item.browseEpisodes = HomeActionLabel(movie) = "Episodes"
            item.progress = MoviePresentation(movie).progress
        end if
    end for
    m.rebuilding = false
    onResultFocused()
end sub

sub fitKeyboard()
    ' Native textures can finish constructing after init; bounded retries measure
    ' their final footprint instead of treating the widget as a fixed-size image.
    bounds = m.keyboard.localBoundingRect()
    placement = SearchKeyboardPlacement(bounds)
    if placement <> invalid
        m.keyboard.scale = [placement.scale, placement.scale]
        placement.translation[0] += (448 - bounds.width * placement.scale) / 2
        m.keyboard.translation = placement.translation
    end if
    m.layoutAttempts++
    if m.layoutAttempts >= 8 then m.layoutDelay.control = "stop"
end sub
