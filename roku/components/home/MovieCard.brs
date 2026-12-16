sub init()
    m.tile = m.top.FindNode("tile")
    m.art = m.top.FindNode("art")
    m.cover = m.top.FindNode("cover")
    m.coverMatte = m.top.FindNode("coverMatte")
    m.captionText = ""
    m.caption = m.top.FindNode("caption")
    m.title = m.top.FindNode("title")
    m.ring = m.top.FindNode("ring")
    m.progress = m.top.FindNode("progress")
    m.played = m.top.FindNode("played")
    m.art.ObserveField("loadStatus", "onArtStatus")
    m.cover.ObserveField("loadStatus", "onCoverStatus")
end sub

sub onContent()
    content = m.top.itemContent
    m.tile.visible = content <> invalid
    if content = invalid
        m.captionText = ""
        m.art.uri = ""
        m.cover.uri = ""
        m.coverMatte.visible = false
        return
    end if
    m.captionText = content.title
    setCardImage(content.cardImage, content.portraitArt)
    m.progress.visible = content.progress > 0 and content.progress < 1
    played = 184 * content.progress
    if played < 3 then played = 3
    m.played.width = played
end sub

sub onArtStatus()
    ' Read the full payload only if the wide image failed. Never retry a
    ' broken portrait or apply an old response to a recycled cell.
    if m.art.loadStatus <> "failed" or m.art.uri = "" then return
    content = m.top.itemContent
    if content = invalid then return
    if content.cardImage <> m.art.uri then return
    movie = content.movieData
    if movie = invalid then return
    poster = movie.poster_url
    if GetInterface(poster, "ifString") = invalid then return
    if poster <> "" and poster <> m.art.uri then setCardImage(poster, true)
end sub

sub setCardImage(uri as string, portrait as boolean)
    if portrait
        m.art.uri = ""
        m.cover.uri = uri
        onCoverStatus()
    else
        m.cover.uri = ""
        m.coverMatte.visible = false
        layoutCardCaption(false)
        m.art.uri = uri
    end if
end sub

sub onCoverStatus()
    m.coverMatte.visible = m.cover.uri <> "" and m.cover.loadStatus = "ready"
    ' A broken cover gets the full-width caption over the local backdrop.
    layoutCardCaption(m.cover.uri <> "" and m.cover.loadStatus <> "failed")
end sub

sub layoutCardCaption(portrait as boolean)
    if m.portrait = portrait and m.title.text = m.captionText then return
    m.portrait = portrait
    if portrait
        m.caption.SetFields({translation:[10,54], vertAlignment:"center"})
        m.title.SetFields({width:114, maxLines:4})
        CinemaSizedLabel(m.title, m.captionText, 16, true)
    else
        m.caption.SetFields({translation:[12,100], vertAlignment:"bottom"})
        m.title.SetFields({width:184, maxLines:2})
        CinemaSizedLabel(m.title, m.captionText, 18, true)
    end if
end sub

sub onFocus()
    ' Use the RowList's interpolated focus clock; no per-card timers or network work.
    amount = m.top.focusPercent * m.top.rowFocusPercent
    if not m.top.rowListHasFocus then amount = 0
    if m.top.gridHasFocus then amount = m.top.focusPercent
    size = 1.0 + 0.045 * amount
    m.tile.scale = [size, size]
    m.ring.opacity = amount
end sub
