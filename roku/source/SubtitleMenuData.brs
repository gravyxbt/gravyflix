' Video already includes the supplied tracks once it has read the content.
' TrackName is an opaque selector, often a case-sensitive URL. Never display it.
function SubtitleMenuTracks(available as dynamic, supplied as dynamic) as object
    result = []
    seen = {}
    seen.SetModeCaseSensitive()
    counts = {}
    rules = invalid
    for each source in [available, supplied]
        if Type(source) = "roArray" or Type(source) = "Array"
            for each track in source
                id = SubtitleMenuId(track)
                if id <> "" and not seen.DoesExist("#" + id)
                    if rules = invalid then rules = SubtitleMenuRules()
                    seen["#" + id] = true
                    label = SubtitleMenuLabel(track, rules)
                    key = "#" + label
                    if not counts.DoesExist(key) then counts[key] = 0
                    counts[key]++
                    result.Push({id:id, label:label})
                end if
            end for
        end if
        if result.Count() > 0 then exit for
    end for
    ' Keep the source order and distinguish even otherwise identical tracks.
    ordinal = {}
    for each item in result
        key = "#" + item.label
        if counts[key] > 1
            if not ordinal.DoesExist(key) then ordinal[key] = 0
            label = item.label
            while counts.DoesExist("#" + label)
                ordinal[key]++
                label = item.label + " · Track " + ordinal[key].ToStr()
            end while
            item.label = label
        end if
    end for
    return result
end function

function SubtitleMenuFlag(value as dynamic) as boolean
    if Type(value) = "Boolean" or Type(value) = "roBoolean" then return value
    return false
end function

function SubtitleMenuId(track as dynamic) as string
    if Type(track) <> "roAssociativeArray" then return ""
    if GetInterface(track.TrackName, "ifString") = invalid then return ""
    id = LCase(track.TrackName.Trim())
    if id = "" or id = "off" or id = "none" then return ""
    return track.TrackName
end function

function SubtitleMenuRules() as object
    return {
        names: {
            en:"English", eng:"English", es:"Spanish", spa:"Spanish", fr:"French", fre:"French", fra:"French"
            de:"German", ger:"German", deu:"German", it:"Italian", ita:"Italian", pt:"Portuguese", por:"Portuguese"
            ja:"Japanese", jpn:"Japanese", zh:"Chinese", chi:"Chinese", zho:"Chinese", ko:"Korean", kor:"Korean"
            ru:"Russian", rus:"Russian", hi:"Hindi", hin:"Hindi", ar:"Arabic", ara:"Arabic", he:"Hebrew", heb:"Hebrew"
            nl:"Dutch", dut:"Dutch", nld:"Dutch", pl:"Polish", pol:"Polish", sv:"Swedish", swe:"Swedish"
            da:"Danish", dan:"Danish", no:"Norwegian", nor:"Norwegian", fi:"Finnish", fin:"Finnish", tr:"Turkish", tur:"Turkish"
        }
        language: CreateObject("roRegex", "^([a-z]{2,3})([-_][a-z0-9]{2,8})*$", "i")
        dvb: CreateObject("roRegex", "^dvb/([a-z]{3})(_sdh)?$", "i")
        channel: CreateObject("roRegex", "^eia608/([1-4])$", "i")
        unsafe: CreateObject("roRegex", "[./\\:#?%=_@\x00-\x1f]|[a-z0-9]{20,}", "i")
        forced: CreateObject("roRegex", "\bforced\b", "i")
        sdh: CreateObject("roRegex", "\b(sdh|hearing[ -]impaired)\b", "i")
        captions: CreateObject("roRegex", "\b(cc|closed captions?)\b", "i")
        commentary: CreateObject("roRegex", "\bcommentary\b", "i")
    }
end function

function SubtitleMenuLabel(track as object, rules as object) as string
    code = ""
    if GetInterface(track.Language, "ifString") <> invalid
        parts = rules.language.Match(track.Language.Trim())
        if parts.Count() > 0 then code = LCase(parts[1])
    end if
    dvb = rules.dvb.Match(track.TrackName)
    if dvb.Count() > 0 then code = LCase(dvb[1])
    label = ""
    if rules.names.DoesExist(code) then label = rules.names[code]

    ' Embedded stream titles can be file paths or copies of the selector.
    description = ""
    if GetInterface(track.Description, "ifString") <> invalid then description = track.Description.Trim()
    if LCase(description) = "off" or LCase(description) = "und" then description = ""
    if rules.unsafe.IsMatch(description) or description = track.TrackName or Len(description) > 48
        ' The server can append a qualifier even when the title is a filename.
        suffix = UCase(Right(description, 9))
        description = ""
        if suffix = " (FORCED)" then description = "Forced"
        if Right(suffix, 6) = " (SDH)" then description = "SDH"
    else if label = "" and description <> ""
        label = description
    else if LCase(Left(description, Len(label) + 2)) = LCase(label) + " ("
        ' Preserve named regional variants such as Portuguese (Brazil).
        if not rules.forced.IsMatch(description) and not rules.sdh.IsMatch(description) and not rules.captions.IsMatch(description) then label = description
    end if
    if label = "" and code <> "und" then label = UCase(code)
    if label = ""
        channel = rules.channel.Match(track.TrackName)
        if channel.Count() > 0 then label = "Closed captions " + channel[1]
    end if
    if label = "" then label = "Unknown language"
    if rules.commentary.IsMatch(description) and not rules.commentary.IsMatch(label) then label += " · Commentary"
    if rules.forced.IsMatch(description) and not rules.forced.IsMatch(label) then label += " · Forced"
    sdh = rules.sdh.IsMatch(description) or SubtitleMenuFlag(track.HasAccessibilityDescription)
    if dvb.Count() > 0 and Right(LCase(track.TrackName), 4) = "_sdh" then sdh = true
    if sdh
        if not rules.sdh.IsMatch(label) then label += " · SDH"
    else if rules.captions.IsMatch(description) or SubtitleMenuFlag(track.HasAccessibilityCaption)
        if not rules.captions.IsMatch(label) then label += " · CC"
    end if
    if SubtitleMenuFlag(track.HasAccessibilitySign) then label += " · Sign language"
    return label
end function
