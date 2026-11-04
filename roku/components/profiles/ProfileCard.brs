sub init()
    m.tile = m.top.FindNode("tile")
    m.ring = m.top.FindNode("ring")
end sub
sub onContent()
    item = m.top.itemContent
    if item = invalid then return
    m.top.FindNode("avatar").uri = item.url
    m.top.FindNode("initial").text = item.shortDescriptionLine1
    m.top.FindNode("name").text = item.title
end sub
sub onFocus()
    amount = m.top.focusPercent
    if not m.top.gridHasFocus then amount = 0
    m.tile.scale = [1 + .065 * amount, 1 + .065 * amount]
    m.ring.opacity = amount
end sub
