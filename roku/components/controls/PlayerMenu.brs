sub init()
    for each id in [
        "sheet", "panel", "inset", "menuIcon", "context", "heading", "position", "headerRule",
        "choices", "highlight", "empty", "description", "detail", "footer", "selectHint", "moveHint", "backHint", "action"
    ]
        m[id] = m.top.FindNode(id)
    end for
    m.rows = []
    for slot = 0 to 4
        m.rows.Push(createChoice(slot))
    end for
    if Type(m.top) = "roSGNode"
        m.guide = CreateObject("roAudioGuide")
        m.guideDelay = m.top.FindNode("guideDelay")
        m.guideDelay.ObserveField("fire", "announceChoice")
        m.top.ObserveField("visible", "scheduleChoice")
    end if
    layoutMenu()
    onMenuModel()
end sub

' Protect the live caption area even while the panel texture is changing.
sub layoutMenu()
    if m.rows = invalid then return
    if m.top.compact = true
        m.pageSize = 3
        m.sheet.clippingRect = [0,0,1280,508]
        m.panel.height = 512
        m.panel.uri = "pkg:/images/player-panel-live.png"
        m.heading.translation = [0,26]
        m.heading.height = 48
        m.headingSize = 34
        m.position.translation = [328,33]
        m.headerRule.translation = [0,80]
        m.choices.translation = [0,92]
        m.empty.translation = [0,103]
        m.description.translation = [0,290]
    else
        m.pageSize = m.rows.Count()
        m.sheet.clippingRect = [0,0,1280,720]
        m.panel.height = 720
        m.panel.uri = "pkg:/images/player-panel.png"
        m.heading.translation = [0,35]
        m.heading.height = 60
        m.headingSize = 42
        m.position.translation = [328,50]
        m.headerRule.translation = [0,109]
        m.choices.translation = [0,130]
        m.empty.translation = [0,141]
    end if
    resetMenuWindow()
end sub

' One fixed pool sits above the movable focus texture, even for large track lists.
function createChoice(slot as integer) as object
    row = m.choices.CreateChild("Group")
    row.translation = [0, slot * 64]
    tick = row.CreateChild("Poster")
    tick.translation = [16,16]
    tick.width = 24
    tick.height = 24
    tick.uri = "pkg:/images/icon-done.png"
    caption = row.CreateChild("Label")
    caption.translation = [54,0]
    caption.height = 56
    caption.vertAlign = "center"
    face = CreateObject("roSGNode", "Font")
    face.uri = "pkg:/fonts/DM-Sans.ttf"
    face.size = 22
    caption.font = face
    arrow = row.CreateChild("Poster")
    arrow.translation = [424,16]
    arrow.width = 24
    arrow.height = 24
    arrow.uri = "pkg:/images/icon-more.png"
    return {group:row, tick:tick, caption:caption, arrow:arrow}
end function

function menuText(value as dynamic) as string
    if value = invalid then return ""
    return value
end function

sub onMenuModel()
    if m.rows = invalid then return
    ' Read the assocarray only on replacement, never once per remote press.
    model = m.top.model
    m.menuItems = []
    m.sheet.visible = model <> invalid
    if model = invalid then return
    if model.DoesExist("items") and model.items <> invalid then m.menuItems = model.items
    CinemaLabel(m.context, menuText(model.context))
    m.menuTitle = model.title
    m.menuIcon.uri = "pkg:/images/icon-options.png"
    if model.icon = "captions" then m.menuIcon.uri = "pkg:/images/icon-captions.png"
    count = m.menuItems.Count()
    m.empty.visible = count = 0
    CinemaLabel(m.empty, menuText(model.empty))
    m.choices.visible = count > 0
    m.selectHint.visible = count > 0
    m.moveHint.visible = count > 1
    m.backHint.translation = [380,0]
    if count = 0 then m.backHint.translation = [0,0]
    resetMenuWindow()
end sub

sub resetMenuWindow()
    if m.menuItems = invalid then return
    if m.menuItems.Count() = 0
        ' Center the message with its only action, even while a decoder
        ' is still discovering the tracks that will replace this state.
        if m.top.compact
            m.inset.translation = [752,124]
            m.footer.translation = [0,208]
        else
            m.inset.translation = [752,222]
            m.footer.translation = [0,246]
        end if
    else if m.top.compact
        m.inset.translation = [752,36]
        m.footer.translation = [0,392]
    else
        ' A short menu is one centered group. Keep the explanation directly
        ' beneath the last choice instead of reserving rows for absent tracks.
        rows = m.menuItems.Count()
        if rows > m.pageSize then rows = m.pageSize
        spare = (m.pageSize - rows) * 64
        m.inset.translation = [752,54 + spare / 2]
        m.description.translation = [0,461 - spare]
        m.footer.translation = [0,580 - spare]
    end if
    m.first = 0
    m.position.visible = m.menuItems.Count() > m.pageSize
    m.position.text = ""
    m.heading.width = 464
    if m.position.visible then m.heading.width = 320
    CinemaSizedLabel(m.heading, menuText(m.menuTitle), m.headingSize, true)
    paintMenu()
end sub

sub paintMenu()
    if m.menuItems = invalid then return
    scheduleChoice()
    count = m.menuItems.Count()
    if count = 0
        m.description.visible = false
        m.detail.text = ""
        return
    end if
    ' A replacement model and its cursor can arrive in either order.
    index = m.top.cursor
    if index < 0 then index = 0
    if index >= count then index = count - 1
    if index < m.first then m.first = index
    if index >= m.first + m.pageSize then m.first = index - m.pageSize + 1
    if m.position.visible then m.position.text = (index + 1).ToStr() + " of " + count.ToStr()
    m.highlight.translation = [0, (index - m.first) * 64]
    for slot = 0 to m.rows.Count() - 1
        row = m.rows[slot]
        offset = m.first + slot
        row.group.visible = slot < m.pageSize and offset < count
        if row.group.visible
            choice = m.menuItems[offset]
            current = offset = index
            row.tick.visible = choice.checked = true
            row.arrow.visible = choice.more = true
            row.caption.width = 392
            if row.arrow.visible then row.caption.width = 358
            CinemaLabel(row.caption, menuText(choice.label), current)
            if current
                row.caption.color = "0x090B10FF"
                row.tick.blendColor = "0xBD3027FF"
                row.arrow.blendColor = "0x383B43FF"
            else
                row.caption.color = "0xFFF9F3FF"
                row.tick.blendColor = "0xFF5448FF"
                row.arrow.blendColor = "0xCCD0D8FF"
            end if
        end if
    end for
    selected = m.menuItems[index]
    CinemaLabel(m.detail, menuText(selected.detail))
    m.description.visible = m.detail.text <> ""
    m.action.text = "Select"
    if selected.more = true then m.action.text = "Open"
end sub

' The model and selection may change in separate notifications. Read the
' settled choice once, including the device-wide scope of caption settings.
sub scheduleChoice()
    if m.guideDelay = invalid or m.guide = invalid then return
    m.guideDelay.control = "stop"
    if not m.top.visible or not m.sheet.visible
        m.lastSpeech = ""
        return
    end if
    m.guideDelay.control = "start"
end sub

sub announceChoice()
    if not m.top.visible or not m.sheet.visible or m.guide = invalid then return
    count = m.menuItems.Count()
    message = m.heading.text + ". "
    if count = 0
        message += m.empty.text + " Back to close."
    else
        index = m.top.cursor
        if index < 0 or index >= count then return
        choice = m.menuItems[index]
        message += choice.label + ". "
        if choice.checked then message += "Selected. "
        message += (index + 1).ToStr() + " of " + count.ToStr() + ". " + m.detail.text
    end if
    if message = m.lastSpeech then return
    m.lastSpeech = message
    m.guide.Say(message, true, false)
end sub
