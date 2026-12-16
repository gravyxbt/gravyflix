sub Main()
    m.top = {titleRequested:0,playRequested:0,exitRequested:0,exitUp:0,FindNode:findPreview}
    focus = {id:"grid"}
    m.keyboard = {text:"iron",id:"keyboard",focus:focus,SetFocus:recordFocus,localBoundingRect:keyboardBounds}
    item = {mediaId:"1",movieData:{id:1,kind:"movie",title:"Iron Man"},progress:0,title:"Iron Man",metadataLine:"2008"}
    root = {children:[item],GetChild:childAt,GetChildCount:childCount}
    m.grid = {content:root,itemFocused:0,itemSelected:0,visible:true,id:"grid",focus:focus,SetFocus:recordFocus,HasFocus:hasFocus}
    m.browse = {id:"browse",focus:focus,SetFocus:recordFocus,HasFocus:hasFocus}
    m.clearButton = {id:"clear",focus:focus,SetFocus:recordFocus,HasFocus:hasFocus}
    m.hint = {}
    m.delay = {}
    m.layoutDelay = {}
    m.zone = "results"
    m.rebuilding = false
    m.index = [{key:"1",title:"iron man",title_sort:"iron man",cast:"original cast",genres:"",movieData:item.movieData}]
    onResultSelected()
    check(m.top.titleRequested = 1 and m.top.selectedMovie.id = 1, "OK publishes an explicit title command")
    focus.id = "other"
    onResultSelected()
    check(m.top.titleRequested = 1, "Hidden grid notifications cannot open titles")
    updateCachedMovies([{id:1,kind:"movie",title:"Iron Man",resume_position:120,duration:1000,cast:["Robert Downey Jr."]}])
    check(m.index[0].cast = "original cast", "A history update does not rebuild or normalize the search index")
    check(m.index[0].movieData.resume_position = 120, "Search playback payload still receives fresh progress")
    check(m.keyboard.text = "iron" and m.grid.itemFocused = 0, "Background update preserves query and selected result")
    check(m.top.titleRequested = 1, "Background progress update cannot emit a selection")
    check(m.grid.content.children[0].progress = 0.12, "Progress updates without rebuilding result nodes")
    focusSearch()
    check(m.zone = "results" and m.grid.HasFocus(), "Returning from a title focuses the retained results")
    check(onKeyEvent("play",true) and m.top.playRequested = 1, "Play on a result issues a playback command")
    check(m.top.playMovie.id = 1 and m.top.playMovie.resume_position = 120, "Movie Play uses the refreshed resume point")
    check(onKeyEvent("play",true) and m.top.playRequested = 1, "A held key never launches twice")
    focusSearch() ' Playback received key-up.
    series = {kind:"show",id:"show:iron",title:"Iron City",continue_watching:true,resume_episode:{id:9}}
    root.children.Push({movieData:series, mediaId:series.id})
    m.grid.itemFocused = 1
    check(onKeyEvent("play",true) and m.top.playRequested = 2, "A new Play works immediately after returning to results")
    check(m.top.playMovie.id = series.id and m.top.playMovie.resume_episode.id = 9, "Play forwards the focused series to Home even when the last OK was a movie")
    check(not onKeyEvent("play",false) and m.top.titleRequested = 1, "Play release never sends OK")
    check(m.grid.itemFocused = 1 and m.keyboard.text = "iron" and root.GetChildCount() = 2, "Play preserves selection, query and results")
    root.children[1].title = "Iron City"
    root.children[1].metadataLine = "Series"
    updateCachedMovies([{kind:"show",id:"show:iron",title:"Iron City"}])
    check(Instr(1,m.hint.text,"for episodes") > 0, "Unwatched series explain that Play opens the episode browser")
    m.grid.itemFocused = 0
    onResultFocused()
    check(Instr(1,m.hint.text,"to watch") > 0, "The movie playback hint follows the current card")
    m.grid.itemFocused = 1
    m.rebuilding = true
    onKeyEvent("play",true)
    onKeyEvent("play",false)
    m.rebuilding = false
    focus.id = "other"
    onKeyEvent("play",true)
    onKeyEvent("play",false)
    check(m.top.playRequested = 2, "A rebuilding or unfocused grid cannot launch a title")
    focusSearch()
    check(onKeyEvent("back",true), "Back from results is handled")
    check(m.zone = "keyboard" and m.keyboard.text = "iron", "Back returns to editing without erasing query")
    check(onKeyEvent("play",true) and m.grid.HasFocus(), "Play from the keyboard still jumps to results")
    check(onKeyEvent("play",true) and m.top.playRequested = 2, "Holding the keyboard shortcut cannot start playback")
    onKeyEvent("play",false)
    check(onKeyEvent("back",true) and m.zone = "keyboard", "Jumping to results preserves Back to edit")
    check(onKeyEvent("back",true) and m.top.exitRequested = 1, "Back from keyboard exits Search")
    check(onKeyEvent("up",true) and m.top.exitUp = 1, "Keyboard top boundary returns to navigation")
    check(not onKeyEvent("options",true), "Native keyboard Options behavior is preserved")
    check(not onKeyEvent("back",false), "Key releases cannot navigate")
    check(onKeyEvent("down",true) and m.browse.HasFocus(), "Browse takes native focus from the keyboard")
    check(not onKeyEvent("OK",true), "The native buttons own OK")
    onClearSelected()
    check(m.keyboard.text = "iron", "A stale Clear notification cannot erase a search")
    onBrowseSelected()
    check(m.grid.HasFocus() and m.zone = "results", "Browse selection enters the results")
    focusKeyboard()
    focusActions()
    check(onKeyEvent("right",true) and m.clearButton.HasFocus(), "Clear receives native focus")
    check(onKeyEvent("left",true) and m.browse.HasFocus(), "Left returns to Browse")
    check(onKeyEvent("play",true) and m.grid.HasFocus() and m.top.playRequested = 2, "Play from the action row only navigates to the grid")
    onKeyEvent("play",false)
    focusKeyboard()
    focusActions()
    m.grid.visible = false
    updateActions()
    check(m.clearButton.HasFocus() and m.browse.opacity < 1, "Losing the last match moves focus to Clear")
    check(onKeyEvent("left",true) and m.clearButton.HasFocus(), "Cannot highlight Browse with no matches")
    onBrowseSelected()
    check(m.clearButton.HasFocus(), "A stale Browse notification cannot open empty results")
    check(onKeyEvent("up",true) and m.zone = "keyboard", "Actions can return to the keyboard")
    check(focus.id = "keyboard", "Actions release native focus when typing")
    m.grid.visible = true
    check(onKeyEvent("down",true) and m.browse.HasFocus(), "Browse is the default again when matches are available")
    check(onKeyEvent("right",true) and m.clearButton.HasFocus(), "Clear is reachable with matches")
    onClearSelected()
    check(m.keyboard.text = "" and focus.id = "keyboard", "Clear empties the query and focuses the keyboard")
    check(not m.grid.visible and m.clearButton.opacity < 1 and m.browse.opacity < 1, "Both actions are dimmed after clearing")
    check(onKeyEvent("down",true) and m.zone = "keyboard", "An empty query has no operable actions")
    check(onKeyEvent("play",true) and m.zone = "keyboard" and m.top.playRequested = 2, "Play with no results remains in the keyboard")
    onKeyEvent("play",false)
    m.keyboard.text = "unmatched"
    m.grid.visible = true
    onQueryChanged()
    check(onKeyEvent("play",true) and not m.grid.visible and m.zone = "keyboard", "Play flushes pending text before trying to focus stale results")
    m.layoutAttempts = 0
    for attempt = 1 to 8
        fitKeyboard()
    end for
    s = m.keyboard.scale[0]
    check(Abs(m.keyboard.translation[0] + (180 - 8) * s - 224) < 0.01, "Compact keyboards center in the same pane as both actions")
    check(m.layoutDelay.control = "stop", "Layout retries remain bounded")
    check(m.top.titleRequested = 1, "Navigation never creates a duplicate selection")
    m.keyboard.text = "private search"
    m.zone = "results"
    m.grid.visible = true
    m.playHeld = true
    focus.id = "profilePicker"
    onQueryChanged()
    resetQuery()
    check(m.zone = "keyboard" and m.keyboard.text = "" and m.delay.control = "stop" and not m.playHeld, "The next profile starts with no search text or pending query")
    check(m.grid.content = invalid and not m.grid.visible and focus.id = "profilePicker", "Old results disappear without stealing focus from the picker")
    print "PASS: Search navigation and cache updates"
end sub
function keyboardBounds() as object
    return {x:-8,y:0,width:360,height:470}
end function
function hasFocus() as boolean
    return m.focus.id = m.id
end function
sub recordFocus(value as boolean)
    if value then m.focus.id = m.id
end sub
function findPreview(id as string) as object
    return {text:""}
end function
function childAt(index as integer) as dynamic
    if index < 0 or index >= m.children.Count() then return invalid
    return m.children[index]
end function
function childCount() as integer
    return m.children.Count()
end function
sub check(condition as boolean, message as string)
    if not condition then print "FAIL: "; message : stop
end sub
