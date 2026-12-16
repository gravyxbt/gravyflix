sub Main()
    item = {mediaId:"9",movieData:{id:9,title:"Movie"}}
    row = {children:[item],GetChild:childAt}
    root = {children:[row],GetChild:childAt}
    m.list = {content:root,rowItemSelected:[0,0]}
    m.top = {selectionRequested:0}
    onSelected()
    check(m.top.selectionRequested = 1, "Native OK selection emits one command")
    m.top.selectedItem.movieData = {id:9,title:"Refreshed Movie",resume_position:200}
    check(m.top.selectionRequested = 1, "Updating the selected content node is not a new selection")
    onSelected()
    check(m.top.selectionRequested = 2, "Selecting the same card again emits a new command")
    m.list.rowItemSelected = [0,5]
    onSelected()
    check(m.top.selectionRequested = 2, "Invalid selection does not navigate")
    item.homeRowKey = "all"
    root.GetChildCount = childCount
    row.GetChildCount = childCount
    m.list.rowItemFocused = [0,0]
    m.list.SetFocus = rejectFocus
    restoreFocus({row:1,column:0,rowKey:"all",id:"9"})
    check(m.list.jumpToRowItem[0] = 0 and m.list.jumpToRowItem[1] = 0, "Removing an earlier shelf keeps the same movie selected")
    check(captureFocus().id = "9", "Focus capture uses scalar media IDs")
    row.children.Unshift({mediaId:"show-cached",homeRowKey:"all"})
    restoreFocus({row:0,column:0,rowKey:"all",id:"9"})
    check(m.list.jumpToRowItem[1] = 1, "Focus restoration does not read complete movie or episode payloads")
    row.children.Shift()
    m.top.exitUp = 0
    m.top.primaryRequested = 0
    root.children.Push(row)
    m.list.rowItemFocused = [1,0]
    check(not onKeyEvent("up",true) and m.top.exitUp = 0, "Up on a later shelf still moves to the previous row")
    check(onKeyEvent("left",true) and m.top.exitUp = 1, "The left boundary accesses hero actions without changing shelves")
    check(onKeyEvent("play",true) and m.top.primaryRequested = 1, "Play triggers the focused title on a lower shelf")
    check(not onKeyEvent("play",false) and m.top.primaryRequested = 1, "A released Play key cannot start a second action")
    m.list.rowItemFocused = [1,1]
    check(not onKeyEvent("left",true) and m.top.exitUp = 1, "Left remains native within the row")
    check(not onKeyEvent("play",true), "An empty focus cannot play an old title")
    row.children.Push({movieData:{id:10,title:"Next"}})
    m.list.rowItemFocused = [1,0]
    m.list.currFocusColumn = 0.18
    check(onKeyEvent("play",true) and m.top.selectedItem.movieData.id = 10 and m.list.jumpToRowItem[1] = 1, "Right then Play uses the incoming card")
    m.list.rowItemFocused = [1,1]
    m.list.currFocusColumn = 0.99999
    check(onKeyEvent("play",true) and m.top.selectedItem.movieData.id = 10, "Sub-pixel settling cannot move Play onto the previous card")
    m.list.currFocusColumn = 1.1
    check(onKeyEvent("play",true) and m.top.selectedItem.movieData.id = 10, "Overscroll at row end cannot discard a valid selection")
    m.list.currFocusColumn = 0.92
    check(onKeyEvent("play",true) and m.top.selectedItem.movieData.id = 9 and m.list.jumpToRowItem[1] = 0, "Left then Play uses the incoming card")
    print "PASS: Row selection events"
end sub
function childAt(index as integer) as dynamic
    if index < 0 or index >= m.children.Count() then return invalid
    return m.children[index]
end function
sub check(condition as boolean, message as string)
    if not condition then print "FAIL: "; message : stop
end sub

function childCount() as integer
    return m.children.Count()
end function
sub rejectFocus(flag as boolean)
    print "FAIL: Background shelf updates must not steal remote focus" : stop
end sub
