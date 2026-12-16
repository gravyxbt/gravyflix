sub init()
    m.tile = m.top.FindNode("tile")
    m.ring = m.top.FindNode("ring")
    m.name = m.top.FindNode("name")
end sub
sub onContent()
    item = m.top.itemContent
    if item = invalid then return
    m.top.FindNode("avatar").uri = item.url
    CinemaLabel(m.top.FindNode("initial"), item.shortDescriptionLine1, true)
    size = 21
    if Len(item.title) > 16 then size = 18
    CinemaSizedLabel(m.name, item.title, size)
end sub
sub onFocus()
    amount = m.top.focusPercent
    if not m.top.gridHasFocus then amount = 0
    m.tile.scale = [1 + .05 * amount, 1 + .05 * amount]
    m.ring.opacity = amount
    if amount >= .5
        m.name.color = "0xFFF9F3FF"
    else
        m.name.color = "0xCCD0D8FF"
    end if
end sub
