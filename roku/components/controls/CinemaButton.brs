sub init()
    m.top.height = 52
    ' Keep the real button label for the audio guide, and lay out the visible
    ' glyph and caption as a single centered unit regardless of their width.
    m.top.textColor = "0xFFFFFF00"
    m.top.focusedTextColor = "0xFFFFFF00"
    m.top.iconUri = ""
    m.top.focusedIconUri = ""
    m.contents = m.top.FindNode("buttonContents")
    m.surface = m.top.FindNode("legendSurface")
    m.caption = m.top.FindNode("buttonCaption")
    m.glyph = m.top.FindNode("buttonGlyph")
    m.top.ObserveField("text", "updateCaption")
    m.top.ObserveField("focusable", "styleAction")
    m.top.ObserveField("focusedChild", "updateActionFocus")
    styleAction()
end sub

sub updateCaption()
    m.caption.width = 0
    m.caption.text = m.top.text
    ' Keep the native label intact for speech. Only constrain the drawn
    ' caption if the complete icon and label would overrun the pill.
    if m.captionLimit <> invalid
        if m.caption.localBoundingRect().width > m.captionLimit then m.caption.width = m.captionLimit
    end if
end sub

sub styleAction()
    if m.contents = invalid then return
    variant = m.top.variant
    span = 216
    if variant = "compact"
        span = 176
    else if variant = "wide"
        span = 256
    else
        variant = "regular"
    end if
    ' Relax the lower bound before shrinking a button (Next episode -> Play).
    m.top.minWidth = 0
    m.top.maxWidth = span
    m.top.minWidth = span
    asset = "pkg:/images/action-" + variant
    m.top.focusBitmapUri = asset + "-focus.png"
    m.top.focusFootprintBitmapUri = asset + ".png"
    if m.top.active then m.top.focusFootprintBitmapUri = m.top.focusBitmapUri
    m.top.showFocusFootprint = m.top.focusable
    m.surface.visible = not m.top.focusable
    if m.surface.visible
        m.surface.width = span
        m.surface.uri = m.top.focusFootprintBitmapUri
    end if
    m.contents.translation = [span / 2,26]
    m.glyph.visible = m.top.icon <> ""
    if m.glyph.visible then m.glyph.uri = "pkg:/images/icon-" + m.top.icon + ".png"
    m.captionLimit = span - 32
    if m.glyph.visible then m.captionLimit -= 34
    updateCaption()
    updateActionFocus()
end sub

sub updateActionFocus()
    color = "0xFFF9F3FF"
    if m.top.HasFocus() or m.top.active then color = "0x101218FF"
    m.caption.color = color
    m.glyph.blendColor = color
end sub
