' The display fonts cover Western European titles. Keep the original wider
' DejaVu glyph set for other scripts, even when cells recycle between titles.
sub CinemaLabel(label as object, text as string, bold = false as boolean)
    CinemaSizedLabel(label, text, 0, bold)
end sub

' A zero size preserves the XML font size. SceneGraph can cache line breaks
' when the same title is reused at a new size, such as a live menu on pause.
sub CinemaSizedLabel(label as object, text as string, size as integer, bold = false as boolean)
    face = label.font
    if face <> invalid
        uri = CinemaFontUri(text, bold)
        resize = size > 0 and face.size <> size
        if face.uri <> uri or resize
            if label.text = text and text <> "" then label.text = ""
            if face.uri <> uri then face.uri = uri
            if resize then face.size = size
        end if
    end if
    label.text = text
end sub

function CinemaFontUri(text as string, bold = false as boolean) as string
    if m.needsWideFont = invalid
        m.needsWideFont = CreateObject("roRegex", "[^ -~\s -¬®-ÿŒœŠšŽžŸ–—‘’“”•…]", "")
    end if
    if m.needsWideFont.IsMatch(text)
        uri = "pkg:/fonts/DejaVuSans.ttf"
        if bold then uri = "pkg:/fonts/DejaVuSans-Bold.ttf"
    else
        uri = "pkg:/fonts/DM-Sans.ttf"
        if bold then uri = "pkg:/fonts/Outfit-Bold.ttf"
    end if
    return uri
end function
