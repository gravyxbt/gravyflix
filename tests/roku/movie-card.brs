sub Main()
    m.art = {}
    m.cover = {loadStatus:"loading"}
    m.coverMatte = {}
    m.caption = {SetFields:applyFields}
    m.title = {SetFields:applyFields, font:{}}
    m.played = {}
    m.progress = {}
    m.tile = {}
    m.ring = {}
    m.top = {itemContent:{title:"A film", portraitArt:true, cardImage:"poster", progress:0.5}}
    onContent()
    check(m.art.uri = "" and m.cover.uri = "poster" and not m.coverMatte.visible, "A portrait never loads into the cropped landscape slot")
    m.cover.loadStatus = "ready"
    onCoverStatus()
    check(m.coverMatte.visible and m.title.text = "A film", "The cover gets a frame only when ready")
    check(m.title.width + m.caption.translation[0] + 12 <= 136, "The caption leaves a gutter before the poster")
    check(m.title.maxLines = 4 and m.caption.vertAlignment = "center", "Portrait captions have four centered lines")
    halfHeight = m.title.maxLines * 21 / 2
    check(m.caption.translation[1] - halfHeight >= 8 and m.caption.translation[1] + halfHeight <= 100, "Four 16px lines fit above the progress rail")
    check(m.progress.visible and m.played.width = 92, "Resume progress retains the correct proportion")
    longName = "A series with a very long title and an even longer subtitle"
    m.top.itemContent = {title:longName, portraitArt:false, cardImage:"wide", progress:0}
    onContent()
    check(m.art.uri = "wide" and m.cover.uri = "" and not m.coverMatte.visible, "A recycled slot restores full landscape art")
    check(m.title.width = 184 and m.title.maxLines = 2 and m.caption.vertAlignment = "bottom" and not m.progress.visible, "Caption and progress state reset on reuse")
    check(m.title.text = longName and m.title.font.size = 18, "Roku can wrap the full original title at the landscape size")
    check(m.caption.translation[1] <= 100 and m.caption.translation[1] - m.title.maxLines * 23 >= 52, "Both complete lines stay within the shade and six pixels clear of progress")
    m.top.itemContent.movieData = {poster_url:"backup"}
    m.art.loadStatus = "failed"
    onArtStatus()
    check(m.cover.uri = "backup" and m.art.uri = "", "Failed banners use a matching portrait")
    check(m.title.font.size = 16 and m.title.maxLines = 4 and m.caption.translation[1] = 54, "Fallback portraits restore the smaller centered caption")
    m.top.itemContent.movieData = {poster_url:"different"}
    onArtStatus()
    check(m.cover.uri = "backup" and m.title.text = longName, "A failed banner cannot re-trigger after switching formats")
    m.cover.loadStatus = "failed"
    onCoverStatus()
    check(not m.coverMatte.visible and m.title.width = 184 and m.title.font.size = 18 and m.title.text = longName, "A broken portrait releases its column and restores full-size type")
    m.top.itemContent = {title:"Зимняя дорога", portraitArt:false, cardImage:"road", progress:0.2}
    onContent()
    check(m.title.text = "Зимняя дорога" and m.title.font.uri = "pkg:/fonts/DejaVuSans-Bold.ttf", "The same layout refreshes its text and glyph support")
    m.cover.loadStatus = "ready"
    onCoverStatus()
    check(not m.coverMatte.visible and m.art.uri = "road", "A stale poster event cannot cover a recycled landscape")
    m.top.rowListHasFocus = true
    m.top.gridHasFocus = false
    m.top.rowFocusPercent = 0.5
    m.top.focusPercent = 1.0
    onFocus()
    check(m.ring.opacity = 0.5, "Row focus follows both native animation axes")
    m.top.rowListHasFocus = false
    onFocus()
    check(m.ring.opacity = 0 and m.tile.scale[0] = 1, "Moving into the hero clears the card ring")
    m.top.gridHasFocus = true
    onFocus()
    check(m.ring.opacity = 1 and m.tile.scale[0] > 1, "Search receives the same focused card")
    check(120 - m.tile.scale[0] * 109 >= 0 and 120 + m.tile.scale[0] * 109 <= 236, "The ring fits the 236px shelf and the wider search grid")
    check(71 - m.tile.scale[1] * 64 >= 0 and 71 + m.tile.scale[1] * 64 <= 144, "The full ring stays inside the 144px cell at maximum zoom")
    m.top.itemContent = invalid
    onContent()
    check(not m.tile.visible and m.art.uri = "" and m.cover.uri = "" and not m.coverMatte.visible, "Unbound cards release their art")
    print "PASS: Movie card recycling"
end sub
sub applyFields(fields as object)
    m.Append(fields)
end sub
sub check(condition as boolean, message as string)
    if not condition then print "FAIL: "; message : stop
end sub
