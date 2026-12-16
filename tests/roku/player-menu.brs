sub Main()
    m.top = {FindNode:menuChild, cursor:0, compact:false}
    init()
    check(not m.sheet.visible and m.rows.Count() = 5, "Waiting for a model keeps the sheet hidden")
    m.top.cursor = 50
    paintMenu()
    tracks = []
    for i = 1 to 12
        tracks.Push({label:"Track " + i.ToStr(), detail:"Details " + i.ToStr(), checked:i = 11, more:i = 12, value:"private-id"})
    end for
    tracks[10].label = "Русский"
    tracks[10].detail = "Русские субтитры"
    m.top.model = {title:"Subtitles", context:"Путешествие", icon:"captions", items:tracks, empty:"No subtitles available."}
    onMenuModel()
    check(m.sheet.visible and m.menuIcon.uri = "pkg:/images/icon-captions.png", "Caption sheet opens")
    check(m.context.font.uri = "pkg:/fonts/DejaVuSans.ttf", "Context uses the wide font when needed")
    check(m.top.cursor = 50 and m.position.text = "12 of 12" and m.highlight.translation[1] = 256, "Clamp the display without writing back to the controller")
    check(m.rows[0].caption.text = "Track 8" and m.rows[4].caption.text = "Track 12", "Last page shows the five final labels")
    check(m.rows[4].arrow.visible and not m.rows[4].tick.visible and m.action.text = "Open", "Submenu affordance is independent of the current track")
    check(m.rows[3].tick.visible and not m.rows[3].arrow.visible, "The checked track stays marked outside the highlight")
    check(m.rows[3].caption.translation[0] = m.rows[4].caption.translation[0] and m.rows[3].caption.width > m.rows[4].caption.width, "Labels stay aligned and use available space")
    m.top.cursor = 10
    paintMenu()
    check(m.position.text = "11 of 12" and m.highlight.translation[1] = 192 and m.action.text = "Select", "In-window movement changes the focused action")
    check(m.rows[3].caption.font.uri = "pkg:/fonts/DejaVuSans-Bold.ttf" and m.detail.font.uri = "pkg:/fonts/DejaVuSans.ttf", "Selected rows and descriptions support Cyrillic")
    check(m.detail.text = tracks[10].detail and m.description.visible, "Details follow the cursor")
    m.guide = {Say:recordMenuSpeech,calls:0}
    m.guideDelay = {control:""}
    m.top.visible = true
    scheduleChoice()
    check(m.guideDelay.control = "start", "Announce only the settled choice")
    announceChoice()
    announceChoice()
    check(m.guide.calls = 1 and Instr(1, m.guide.message, "Русский. Selected. 11 of 12.") > 0, "Announce label, checkmark and position once")
    check(Instr(1, m.guide.message, "private-id") = 0, "Never speak a private track identifier")
    m.top.visible = false
    scheduleChoice()
    announceChoice()
    check(m.guideDelay.control = "stop" and m.guide.calls = 1, "No speech from a closed menu")
    m.top.cursor = -9
    paintMenu()
    check(m.position.text = "1 of 12" and m.highlight.translation[1] = 0 and m.rows[0].caption.text = "Track 1", "Negative cursors clamp to the start")
    check(not m.rows[3].tick.visible and not m.rows[4].arrow.visible and m.rows[3].caption.font.uri = "pkg:/fonts/DM-Sans.ttf", "Reused rows reset marks and typefaces")
    m.top.cursor = 5
    paintMenu()
    check(m.rows[0].caption.text = "Track 2" and m.rows[4].caption.text = "Track 6", "Scrolling shifts only enough to reveal the new selection")
    check(m.choices.GetChildCount() = 5 and m.rows[4].group.translation[1] = 256, "All cursor changes reuse five fixed row nodes")
    m.top.model = {title:"Playback mode", context:"The Sounding", icon:"options", items:[{label:"Automatic", checked:true, value:"internal-only"}]}
    onMenuModel()
    check(m.menuIcon.uri = "pkg:/images/icon-options.png" and not m.position.visible and m.heading.width = 464, "Short menus reclaim the position indicator")
    check(m.rows[0].caption.text = "Automatic" and not m.rows[1].group.visible and not m.moveHint.visible, "The single choice is shown without movement hints")
    check(m.selectHint.visible and not m.description.visible and m.detail.text = "", "Omitted detail never falls back to the internal value")
    m.top.model = {title:"Subtitles", context:"The Sounding", icon:"captions", items:[], empty:"No subtitles available."}
    onMenuModel()
    check(m.empty.visible and m.empty.text = "No subtitles available." and not m.choices.visible, "No choices show the supplied empty message")
    check(not m.selectHint.visible and not m.moveHint.visible and m.backHint.translation[0] = 0, "Empty menu only offers Back")
    check(m.inset.translation[1] = 222 and m.footer.translation[1] = 246, "The empty state centers the message with its Back hint")
    m.top.model = {title:"Caption mode", icon:"captions", items:[tracks[0],tracks[1],tracks[2],tracks[3],tracks[4]]}
    onMenuModel()
    check(m.moveHint.visible and not m.position.visible and m.backHint.translation[0] = 380, "Exactly five choices restore the normal controls without a count")
    check(m.choices.visible and not m.empty.visible and m.context.text = "" and m.detail.text = "Details 5", "Reopening clears old text and clamps the old index")
    m.top.compact = true
    layoutMenu()
    check(m.panel.uri = "pkg:/images/player-panel-live.png" and m.panel.height = 512 and m.sheet.clippingRect[3] = 508, "The live panel cannot cover captions")
    check(m.position.visible and m.position.text = "5 of 5" and m.heading.font.size = 34 and m.heading.text = "Caption mode" and m.heading.width = 320, "Compact mode reflows the existing title beside the position")
    check(m.rows[0].caption.text = "Track 3" and m.rows[2].caption.text = "Track 5" and m.highlight.translation[1] = 128, "Live mode keeps the selected track in its three-row window")
    check(not m.rows[3].group.visible and not m.rows[4].group.visible and m.choices.GetChildCount() = 5, "Unused rows stay mounted and hidden")
    check(m.inset.translation[1] + m.footer.translation[1] + 30 <= 460, "All remote hints stay above the live gradient")
    check(m.choices.translation[1] + 128 + 56 < m.description.translation[1] and m.description.translation[1] + 17 + 68 < m.footer.translation[1], "The two-line explanation fits between the choices and hints")
    m.top.cursor = 0
    paintMenu()
    check(m.rows[0].caption.text = "Track 1" and not m.rows[3].group.visible and m.position.text = "1 of 5", "Scrolling to the first item cannot expose a fourth row")
    m.top.cursor = 3
    paintMenu()
    check(m.rows[2].caption.text = "Track 4" and m.position.text = "4 of 5", "Live scrolling advances the window one row at a time")
    m.top.compact = false
    layoutMenu()
    check(m.panel.uri = "pkg:/images/player-panel.png" and m.panel.height = 720 and m.sheet.clippingRect[3] = 720, "Paused playback restores the full sheet")
    check(m.heading.font.size = 42 and m.heading.width = 464 and m.heading.text = "Caption mode" and m.inset.translation[1] = 54 and m.footer.translation[1] = 580, "Full sheet restores its original title, typography and offsets")
    check(not m.position.visible and m.rows[4].group.visible and m.highlight.translation[1] = 192 and m.top.cursor = 3, "Switching layouts keeps the same choice and restores all five rows")
    m.top.compact = true
    layoutMenu()
    explanation = "This changes the caption setting for every app on this Roku."
    m.top.model = {title:"Caption mode", context:"Roku settings", icon:"captions", items:[tracks[0],tracks[1],{label:"On instant replay", checked:true, detail:explanation}]}
    onMenuModel()
    check(not m.position.visible and m.rows[2].tick.visible and m.detail.text = explanation and m.context.text = "Roku settings", "Three modes keep context, checkmark and the complete device-wide explanation")
    m.top.compact = false
    layoutMenu()
    check(m.inset.translation[1] = 118 and m.description.translation[1] = 333 and m.footer.translation[1] = 452, "A three-choice menu centers the explanation and footer with its choices")
    m.top.compact = true
    layoutMenu()
    m.top.model = {title:"Subtitles", items:[], empty:"No subtitles available."}
    onMenuModel()
    check(m.empty.visible and not m.choices.visible and not m.description.visible and m.empty.translation[1] + m.empty.height < m.footer.translation[1], "The live empty state leaves Back unobstructed")
    m.top.visible = true
    announceChoice()
    check(Instr(1, m.guide.message, "No subtitles available. Back to close.") > 0, "The empty state explains how to return")
    m.top.model.title = "Субтитры"
    onMenuModel()
    check(m.heading.font.uri = "pkg:/fonts/DejaVuSans-Bold.ttf" and m.heading.font.size = 34, "Compact headings retain their size when the script changes")
    m.top.compact = false
    layoutMenu()
    check(m.heading.text = "Субтитры" and m.heading.font.uri = "pkg:/fonts/DejaVuSans-Bold.ttf" and m.heading.font.size = 42, "Resizing an unchanged heading preserves its script")
    print "PASS: Player menu"
end sub

sub recordMenuSpeech(message as string, interrupt as boolean, preventRepeat as boolean)
    m.calls++
    m.message = message
end sub

function menuChild(id as string) as object
    if id = "choices" then return CreateObject("roSGNode", "Group")
    if id = "empty" then return {font:{},height:92}
    return {font:{}}
end function

sub check(condition as boolean, message as string)
    if not condition then print "FAIL: "; message : stop
end sub
