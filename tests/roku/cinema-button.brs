sub Main()
    m.top = {text:"Play",variant:"compact",icon:"play",active:false,focusable:true,focused:false,HasFocus:hasButtonFocus}
    m.surface = {}
    m.caption = {localBoundingRect:buttonTextBounds}
    m.glyph = {}
    m.contents = {}
    updateCaption()
    styleAction()
    check(m.caption.text = m.top.text and m.glyph.uri = "pkg:/images/icon-play.png", "Native and displayed captions agree and glyph is correct")
    check(m.top.minWidth = 176 and m.top.maxWidth = 176 and m.contents.translation[0] = 88, "Compact caption and glyph are centered")
    check(m.top.showFocusFootprint and not m.surface.visible, "An interactive button has a single native focus surface")
    check(m.top.focusFootprintBitmapUri = "pkg:/images/action-compact.png" and m.caption.color = "0xFFF9F3FF", "Unfocused action is translucent with light type")
    m.top.focused = true
    updateActionFocus()
    check(m.glyph.blendColor = "0x101218FF" and m.caption.color = m.glyph.blendColor, "Native focus inverts text and glyph together")
    m.top.focused = false
    m.top.variant = "wide"
    m.top.text = "Browse results"
    m.top.icon = "list"
    m.top.active = true
    m.top.focusable = false
    updateCaption()
    styleAction()
    check(m.caption.text = "Browse results" and m.glyph.uri = "pkg:/images/icon-list.png", "Reused actions replace both caption and icon")
    check(m.top.focusFootprintBitmapUri = m.top.focusBitmapUri and m.caption.color = "0x101218FF", "Parent-held focus uses the native focus appearance")
    check(not m.top.showFocusFootprint and m.surface.visible and m.surface.uri = m.top.focusBitmapUri and m.surface.width = 256, "Key legends render a complete face without focus")
    check(m.top.minWidth = 256 and m.contents.translation[0] = 128, "Wide variant is centered")
    m.top.variant = ""
    m.top.icon = ""
    m.top.active = false
    styleAction()
    check(m.top.minWidth = 216 and not m.glyph.visible and m.caption.color = "0xFFF9F3FF", "Default variant and iconless footprint restore correctly")
    check(m.surface.uri = "pkg:/images/action-regular.png" and m.surface.width = 216, "Passive subtitle legend restores translucent artwork")
    m.top.text = "A very long action name intended for speech"
    updateCaption()
    check(m.caption.width = 184 and m.caption.text = m.top.text, "A long caption stays inside the pill and keeps its spoken text")
    m.top.variant = "compact"
    m.top.icon = "play"
    styleAction()
    check(m.caption.width = 110, "A narrower surface reserves space for its icon")
    m.top.text = "Play"
    updateCaption()
    check(m.caption.width = 0, "A recycled short label and icon center together again")
    print "PASS: Cinema button focus"
end sub
function buttonTextBounds() as object
    return {width:Len(m.text) * 10}
end function
function hasButtonFocus() as boolean
    return m.focused
end function
sub check(condition as boolean, message as string)
    if not condition then print "FAIL: "; message : stop
end sub
