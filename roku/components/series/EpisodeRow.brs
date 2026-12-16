sub init()
    for each id in ["number", "title", "status", "runtime", "progress", "track", "played"]
        m[id] = m.top.FindNode(id)
    end for
    m.numbered = CreateObject("roRegex", "^Episodes? ([0-9]{1,3}(?:–[0-9]{1,3})?) · (.+)$", "")
end sub

sub onContent()
    item = m.top.itemContent
    if item = invalid then return
    ' Preserve the catalog title for narration. Only split a numbered episode
    ' when it has a distinct name. Extras and unnamed files keep the full row.
    parts = m.numbered.Match(item.title)
    if parts.Count() = 3 and Len(parts[1]) <= 5
        m.number.text = parts[1]
        if Len(parts[1]) = 1 then m.number.text = "0" + parts[1]
        m.title.translation = [100,0]
        m.title.width = 530
        CinemaLabel(m.title, parts[2])
    else
        m.number.text = ""
        m.title.translation = [20,0]
        m.title.width = 610
        CinemaLabel(m.title, item.title)
    end if
    m.runtime.text = item.shortDescriptionLine1
    m.status.text = ""
    if item.watched then m.status.text = "Watched"
    m.progress.visible = not item.watched and item.playStart > 15 and item.length > item.playStart
    played = 0
    if m.progress.visible
        played = 92.0 * item.playStart / item.length
        if played < 3 then played = 3
        if played > 92 then played = 92
    end if
    m.played.width = played
end sub

sub onFocus()
    ' Match the native MarkupList indicator. The other column keeps a faint footprint.
    if m.top.listHasFocus and m.top.focusPercent > 0.5
        m.title.color = "0x090B10FF"
        m.number.color = "0x383B43FF"
        m.status.color = "0x383B43FF"
        m.track.color = "0x090B1038"
        m.played.color = "0xBD3027FF"
    else
        m.title.color = "0xFFF9F3FF"
        m.number.color = "0xAEB2C0FF"
        m.status.color = "0xCCD0D8FF"
        m.track.color = "0xFFFFFF38"
        m.played.color = "0xFF5448FF"
    end if
    m.runtime.color = m.status.color
end sub
