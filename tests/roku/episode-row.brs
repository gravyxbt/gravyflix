sub Main()
    m.top = {FindNode:findChild, itemContent:{title:"Episode 1 · Homecoming", watched:false, playStart:347, length:1800, shortDescriptionLine1:"30m"}, focusPercent:0.0, listHasFocus:false}
    init()
    onContent()
    check(m.number.text = "01" and m.title.text = "Homecoming", "Two-digit episode code with title")
    check(m.progress.visible and m.played.width > 15.0 and m.played.width < 18.0, "Rendered progress")
    m.top.itemContent.playStart = 16
    onContent()
    check(m.progress.visible and m.played.width = 3, "A newly resumable episode gets a visible mark")
    m.top.itemContent.playStart = 1799
    onContent()
    check(m.played.width > 91 and m.played.width <= 92, "Progress stays inside the track")
    m.top.itemContent.title = "Episodes 3–4 · The Storm"
    m.top.itemContent.watched = true
    onContent()
    check(m.number.text = "3–4" and m.title.text = "The Storm", "Combined episodes")
    check(m.status.text = "Watched" and not m.progress.visible and m.played.width = 0, "Watched state overrides stale progress")
    m.top.itemContent.title = "Featurette"
    m.top.itemContent.watched = false
    m.top.itemContent.length = 0
    onContent()
    check(m.number.text = "" and m.title.text = "Featurette" and m.title.width = 610, "Extras reclaim the full row")
    check(m.status.text = "" and not m.progress.visible, "No progress if duration is unknown")
    m.top.itemContent.title = "Episodes 102–103 · Финал"
    onContent()
    check(m.number.text = "" and m.title.text = m.top.itemContent.title, "Triple-digit ranges keep all information")
    check(m.title.font.uri = "pkg:/fonts/DejaVuSans.ttf", "Cyrillic titles use the wider font")
    m.top.itemContent.title = "Episode 24"
    onContent()
    check(m.title.text = "Episode 24", "Untitled installments keep their episode number")
    check(m.title.font.uri = "pkg:/fonts/DM-Sans.ttf", "Recycled cells restore the primary font")
    m.top.listHasFocus = true
    m.top.focusPercent = 1.0
    onFocus()
    check(m.title.color = "0x090B10FF", "High-contrast focus")
    m.top.listHasFocus = false
    onFocus()
    check(m.title.color = "0xFFF9F3FF", "Unfocused caption readability")
    print "PASS: Episode row"
end sub

function findChild(id as string) as object
    return {font:{}}
end function

sub check(condition as boolean, message as string)
    if not condition then print "FAIL: "; message : stop
end sub
