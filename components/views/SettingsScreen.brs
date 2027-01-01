sub init()
    m.nav = m.top.findNode("nav")
    m.rows = m.top.findNode("rows")
    m.cards = m.top.findNode("cards")
    m.cardNodes = []
    m.sectionTitle = m.top.findNode("sectionTitle")
    m.sectionSubtitle = m.top.findNode("sectionSubtitle")
    m.moreUp = m.top.findNode("moreUp")
    m.moreDown = m.top.findNode("moreDown")
    m.navUp = m.top.findNode("navUp")
    m.navDown = m.top.findNode("navDown")
    m.sectionTitle.font.size = 56
    m.sectionSubtitle.font.size = 30
    m.sectionIndex = 1
    m.query = ""
    m.searchJump = false
    m.rowIndex = 0
    m.offset = 0
    m.navOffset = 0
    m.groupId = ""
    m.zone = "nav"
    m.listHeight = 768
    m.navVisible = 7
    m.navNodes = []
    m.rowNodes = []
    m.icons = { search: "ic_search", account: "set_account", profiles: "set_profiles", party: "set_party", appearance: "set_appearance", layout: "set_layout", content: "set_content", integration: "set_integration", debrid: "set_debrid", servers: "set_servers", live: "set_live", nutube: "set_live", fusion: "set_fusion", playback: "set_playback", tracking: "set_tracking", advanced: "set_advanced", about: "set_about" }
    m.rowsTimer = m.top.createChild("Timer")
    m.rowsTimer.duration = 0.14
    m.rowsTimer.repeat = false
    m.rowsTimer.observeField("fire", "onRowsTimer")
    m.top.observeField("focusedChild", "paint")
end sub

sub onRowsTimer()
    m.global.setField("uiAct", "SettingsScreen.onRowsTimer")
    renderRows()
end sub

sub Set_QueueRows()
    m.rowsTimer.control = "stop"
    m.rowsTimer.control = "start"
end sub

sub onReset()
    m.global.setField("uiAct", "SettingsScreen.onReset")
    m.searchJump = false
    m.rowIndex = 0
    m.offset = 0
    m.navOffset = 0
    m.groupId = ""
    m.zone = "nav"
    render()
end sub

' Opens at one section, for shortcuts from other pages.
sub onSection()
    for i = 0 to m.sectionList.Count() - 1
        if m.sectionList[i].id = m.top.section
            m.sectionIndex = i
            m.rowIndex = 0
            m.offset = 0
            m.groupId = ""
        end if
    end for
    render()
end sub

sub onSetupRow()
    list = sections()
    if m.sectionIndex >= list.Count() then return
    section = list[m.sectionIndex]
    target = m.top.setupRow
    for each row in section.rows
        if row.id = target
            Set_Jump({ section: section.id, group: "", row: target })
            m.searchJump = false
            return
        end if
        if row.kind = "group"
            for each child in row.rows
                if child.id = target
                    Set_Jump({ section: section.id, group: row.id, row: target })
                    m.searchJump = false
                    return
                end if
            end for
        end if
    end for
end sub

sub onModel()
    m.global.setField("uiAct", "SettingsScreen.onModel")
    model = m.top.model
    m.sectionList = []
    if model <> invalid and type(model.sections) = "roArray" then m.sectionList = model.sections
    Set_BuildSearch()
    render()
end sub

function sections() as object
    if m.sectionList = invalid then return []
    return m.sectionList
end function

sub render()
    try
        drawAll()
    catch e
        showError(e)
    end try
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    m.global.setField("uiAct", "SettingsScreen.onKeyEvent")
    handled = false
    try
        handled = Settings_Key(key, press)
    catch e
        showError(e)
        handled = true
    end try
    return handled
end function

sub drawAll()
    list = sections()
    if list.Count() = 0 then return
    if m.sectionIndex >= list.Count() then m.sectionIndex = list.Count() - 1
    drawNav()
    renderRows()
end sub

sub drawNav()
    list = sections()
    if m.sectionIndex < m.navOffset then m.navOffset = m.sectionIndex
    if m.sectionIndex >= m.navOffset + m.navVisible then m.navOffset = m.sectionIndex - m.navVisible + 1
    if m.navOffset > 0 and list.Count() - m.navOffset < m.navVisible then m.navOffset = list.Count() - m.navVisible
    if m.navOffset < 0 then m.navOffset = 0
    for slot = 0 to m.navVisible - 1
        if slot >= m.navNodes.Count()
            pill = Mui_Box(m.nav, "pkg:/images/navpill.9.png")
            Mui_SizeBox(pill, 440, 112)
            pill.selected = pill.g.createChild("Poster")
            pill.selected.setFields({ uri: "pkg:/images/navpill_ring.9.png", width: 440, height: 112 })
            pill.divider = pill.g.createChild("Rectangle")
            pill.divider.setFields({ translation: [36, -11], width: 368, height: 2, color: Mui_Color("line") })
            pill.icon = pill.g.createChild("Poster")
            pill.icon.setFields({ width: 40, height: 40, translation: [36, 36] })
            pill.label = Set_Label(pill.g, 32, false)
            pill.label.setFields({ translation: [96, 0], width: 308, height: 112, vertAlign: "center" })
            m.navNodes.Push(pill)
        end if
        n = m.navNodes[slot]
        index = m.navOffset + slot
        n.index = index
        n.g.visible = index < list.Count()
        if n.g.visible
            section = list[index]
            n.g.translation = [0, slot * 132]
            name = m.icons[Str_Of(section.id)]
            if name = invalid then name = "set_advanced"
            n.icon.uri = "pkg:/images/s/" + name + "_40.png"
            n.label.text = section.label
            n.divider.visible = slot > 0 and Bool_Of(section.divider, false)
        end if
    end for
    m.navUp.visible = m.navOffset > 0
    m.navDown.visible = m.navOffset + m.navVisible < list.Count()
    paint()
end sub

function Set_Label(parent as object, size as integer, strong as boolean) as object
    label = parent.createChild("Label")
    Set_Font(label, size, strong)
    return label
end function

sub renderRows()
    try
        drawRows()
    catch e
        showError(e)
    end try
end sub

function rowHeightOf(r as object) as integer
    if r.kind = "header" then return 46
    if r.kind = "logo" then return 250
    return 124
end function

function isFocusable(r as object) as boolean
    return r.kind <> "header" and r.kind <> "logo" and r.kind <> "info" and not Bool_Of(r.disabled, false)
end function

' Heights include each card's 28 px upper/lower inset and 20 px between rows/cards.
function Set_RowBottom(rows as object, first as integer, last as integer) as integer
    used = 56
    for i = first to last
        used = used + rowHeightOf(rows[i])
        if i > first
            used = used + 20
            if rows[i].kind = "header" then used = used + 56
        end if
    end for
    return used
end function

sub drawRows()
    list = sections()
    if list.Count() = 0 then return
    section = list[m.sectionIndex]
    group = Set_CurrentGroup()
    m.sectionTitle.text = section.label
    if group <> invalid then m.sectionTitle.text = group.label
    m.sectionSubtitle.text = Str_Of(section.subtitle)
    if group <> invalid then m.sectionSubtitle.text = section.label
    rows = currentRows()
    if m.rowIndex >= rows.Count() then m.rowIndex = rows.Count() - 1
    if m.rowIndex >= 0 and not isFocusable(rows[m.rowIndex]) then m.rowIndex = nextFocusable(rows, m.rowIndex, 1)
    if m.rowIndex < 0 then m.rowIndex = nextFocusable(rows, 0, 1)
    if m.rowIndex >= 0 and m.rowIndex < m.offset then m.offset = m.rowIndex
    while m.offset < m.rowIndex and Set_RowBottom(rows, m.offset, m.rowIndex) > m.listHeight
        m.offset = m.offset + 1
    end while
    if m.offset > 0 and rows[m.offset - 1].kind = "header" and Set_RowBottom(rows, m.offset - 1, m.rowIndex) <= m.listHeight then m.offset = m.offset - 1
    for each n in m.rowNodes
        n.g.visible = false
    end for
    for each card in m.cardNodes
        card.visible = false
    end for
    first = m.offset
    last = first - 1
    while last + 1 < rows.Count() and Set_RowBottom(rows, first, last + 1) <= m.listHeight
        last = last + 1
    end while
    ' Don't show the next heading without at least the first option beneath it.
    if last > first and last < rows.Count() - 1 and rows[last].kind = "header" then last = last - 1
    y = 0
    slot = 0
    cardIndex = 0
    while first <= last
        finish = first
        while finish < last and rows[finish + 1].kind <> "header"
            finish = finish + 1
        end while
        h = Set_RowBottom(rows, first, finish)
        if cardIndex = m.cardNodes.Count()
            card = m.cards.createChild("Poster")
            card.setFields({ uri: "pkg:/images/pill72.9.png", width: 1172, blendColor: Mui_Color("card") })
            m.cardNodes.Push(card)
        end if
        card = m.cardNodes[cardIndex]
        card.setFields({ translation: [0, y], height: h, visible: true })
        cardIndex = cardIndex + 1
        rowY = y + 28
        for i = first to finish
            drawRow(rows[i], i, slot, rowY)
            rowY = rowY + rowHeightOf(rows[i]) + 20
            slot = slot + 1
        end for
        y = y + h + 20
        first = finish + 1
    end while
    m.moreUp.visible = m.offset > 0
    m.moreDown.visible = last < rows.Count() - 1
    paint()
end sub

function Set_NewRow() as object
    n = Mui_Box(m.rows, "pkg:/images/setrow.9.png")
    Mui_SizeBox(n, 1116, 124)
    n.title = Set_Label(n.g, 30, false)
    n.desc = Set_Label(n.g, 22, false)
    n.desc.setFields({ wrap: true, maxLines: 2, color: "0xB3B3B3FF" })
    n.value = Set_Label(n.g, 26, false)
    n.value.setFields({ width: 310, height: 124, horizAlign: "right", vertAlign: "center", color: "0xD0D0D0FF" })
    n.chev = n.g.createChild("Poster")
    n.chev.setFields({ uri: "pkg:/images/s/chevron_36.png", width: 36, height: 36, translation: [1042, 44] })
    n.track = n.g.createChild("Poster")
    n.track.setFields({ uri: "pkg:/images/toggle_track.png", width: 76, height: 42, translation: [1004, 41] })
    n.knob = n.g.createChild("Poster")
    n.knob.setFields({ uri: "pkg:/images/c/d32.png", width: 32, height: 32 })
    n.logo = n.g.createChild("Poster")
    n.logo.setFields({ uri: "pkg:/images/wordmark.png", width: 315, height: 100, translation: [400, 20] })
    n.heading = Set_Label(n.g, 30, true)
    n.heading.setFields({ translation: [12, 0], width: 1092, height: 46, vertAlign: "center" })
    return n
end function

sub drawRow(r as object, index as integer, slot as integer, y as integer)
    if slot = m.rowNodes.Count() then m.rowNodes.Push(Set_NewRow())
    n = m.rowNodes[slot]
    n.index = index
    n.kind = r.kind
    n.canFocus = isFocusable(r)
    n.on = Bool_Of(r.on, false)
    n.g.setFields({ translation: [28, y], visible: true })
    n.heading.visible = r.kind = "header"
    n.logo.visible = r.kind = "logo"
    n.bg.visible = not n.heading.visible and not n.logo.visible
    n.ring.visible = false
    n.title.visible = not n.heading.visible
    n.desc.visible = n.title.visible and Str_Of(r.desc) <> ""
    n.track.visible = r.kind = "toggle"
    n.knob.visible = n.track.visible
    n.chev.visible = n.bg.visible and n.canFocus and not n.track.visible
    n.value.visible = n.bg.visible and not n.track.visible
    n.g.opacity = 1.0
    if Bool_Of(r.disabled, false) then n.g.opacity = 0.4
    n.heading.text = Str_Of(r.label)
    n.title.setFields({ text: Str_Of(r.label), horizAlign: "left", translation: [36, 0], height: 124, vertAlign: "center", width: 678 })
    ' Beside a switch or nothing there is room for longer lines.
    w = 678
    if n.track.visible or Str_Of(r.value) = "" then w = 930
    n.desc.setFields({ text: Str_Of(r.desc), translation: [36, 58], width: w, horizAlign: "left" })
    if n.desc.visible then n.title.setFields({ translation: [36, 14], height: 44 })
    if n.logo.visible
        n.title.setFields({ translation: [0, 132], width: 1116, height: 42, horizAlign: "center" })
        n.desc.setFields({ translation: [28, 178], width: 1060, horizAlign: "center" })
    end if
    n.value.text = Str_Of(r.value)
    n.value.translation = [722, 0]
    if not n.chev.visible then n.value.translation = [770, 0]
    knobX = 1009
    if n.on then knobX = 1043
    n.knob.translation = [knobX, 46]
end sub

sub paint()
    if m.navNodes = invalid then return
    focused = m.top.isInFocusChain()
    accent = m.top.accent
    for each n in m.navNodes
        if n.g.visible
            active = n.index = m.sectionIndex
            hasFocus = active and focused and m.zone = "nav"
            fill = Mui_Color("sheer")
            ink = "0xB3B3B3FF"
            if active
                fill = Mui_Color("card")
                ink = Mui_Color("text")
            end if
            if hasFocus then fill = Mui_Color("focus")
            Mui_PaintBox(n, fill, hasFocus)
            n.selected.visible = active and not hasFocus
            n.selected.blendColor = accent
            n.label.color = ink
            n.icon.blendColor = ink
        end if
    end for
    for each n in m.rowNodes
        if n.g.visible and n.bg.visible
            active = n.canFocus and focused and m.zone = "rows" and n.index = m.rowIndex
            fill = Mui_Color("bg")
            if active then fill = Mui_Color("focus")
            Mui_PaintBox(n, fill, active)
            if n.on
                n.track.blendColor = accent
                n.knob.blendColor = Ui_Ink(accent)
            else
                n.track.blendColor = Mui_Color("track")
                n.knob.blendColor = Mui_Color("text")
            end if
        end if
    end for
end sub

function Set_CurrentGroup() as dynamic
    list = sections()
    if m.groupId = "" or m.sectionIndex >= list.Count() then return invalid
    for each row in list[m.sectionIndex].rows
        if row.id = m.groupId and row.kind = "group" then return row
    end for
    return invalid
end function

sub Set_CloseGroup()
    id = m.groupId
    m.groupId = ""
    m.offset = 0
    rows = currentRows()
    for i = 0 to rows.Count() - 1
        if rows[i].id = id then m.rowIndex = i
    end for
    renderRows()
end sub

function currentRows() as object
    list = sections()
    if list.Count() = 0 then return []
    if list[m.sectionIndex].id = "search" then return m.searchRows
    group = Set_CurrentGroup()
    if group <> invalid then return group.rows
    rows = list[m.sectionIndex].rows
    if type(rows) <> "roArray" then return []
    return rows
end function

function nextFocusable(rows as object, start as integer, dir as integer) as integer
    i = start
    while i >= 0 and i < rows.Count()
        if isFocusable(rows[i]) then return i
        i = i + dir
    end while
    return -1
end function

function hasFocusable(rows as object) as boolean
    return nextFocusable(rows, 0, 1) >= 0
end function

function Settings_Key(key as string, press as boolean) as boolean
    if not press then return false
    ' For the music, which the main scene looks after.
    if key = "play" then return false
    list = sections()
    if key = "back"
        if m.searchJump
            Set_BackToSearch()
        else if m.groupId <> ""
            Set_CloseGroup()
        else if m.zone = "rows"
            m.zone = "nav"
            paint()
        else
            m.top.back = true
        end if
        return true
    end if
    if m.zone = "nav"
        if key = "up" and m.sectionIndex > 0
            m.searchJump = false
            m.sectionIndex = m.sectionIndex - 1
            m.rowIndex = 0
            m.offset = 0
            drawNav()
            Set_QueueRows()
        else if key = "down" and m.sectionIndex < list.Count() - 1
            m.searchJump = false
            m.sectionIndex = m.sectionIndex + 1
            m.rowIndex = 0
            m.offset = 0
            drawNav()
            Set_QueueRows()
        else if (key = "right" or key = "OK") and hasFocusable(currentRows())
            m.rowsTimer.control = "stop"
            m.zone = "rows"
            m.rowIndex = nextFocusable(currentRows(), 0, 1)
            m.offset = 0
            renderRows()
        else if key = "left"
            m.top.leave = true
        end if
        return true
    end if
    rows = currentRows()
    if key = "up"
        target = nextFocusable(rows, m.rowIndex - 1, -1)
        if target >= 0
            m.rowIndex = target
            if m.rowIndex < m.offset then m.offset = m.rowIndex
            renderRows()
        end if
    else if key = "down"
        target = nextFocusable(rows, m.rowIndex + 1, 1)
        if target >= 0
            m.rowIndex = target
            renderRows()
        end if
    else if key = "left"
        if m.groupId <> ""
            Set_CloseGroup()
        else
            m.zone = "nav"
            paint()
        end if
    else if key = "OK"
        if m.rowIndex >= 0 and m.rowIndex < rows.Count()
            r = rows[m.rowIndex]
            if r.kind = "search"
                Set_SearchDialog()
            else if r.kind = "result"
                Set_Jump(r.target)
            else if r.kind = "group"
                m.groupId = r.id
                m.rowIndex = 0
                m.offset = 0
                renderRows()
            else if isFocusable(r)
                m.top.event = { section: list[m.sectionIndex].id, row: r.id }
            end if
        end if
    end if
    return true
end function

function Str_Of(v as dynamic) as string
    if v = invalid then return ""
    if GetInterface(v, "ifString") <> invalid then return v
    return ""
end function

function Bool_Of(v as dynamic, fallback as boolean) as boolean
    if v = invalid then return fallback
    if GetInterface(v, "ifBoolean") <> invalid then return v
    return fallback
end function

sub showError(e as object)
    text = Str_Of(e.message)
    if type(e.backtrace) = "roArray" and e.backtrace.Count() > 0
        b = e.backtrace[0]
        if type(b) = "roAssociativeArray" then text = text + "  " + Str_Of(b.function) + " " + Str(b.line_number).Trim()
    end if
    m.sectionSubtitle.text = text
    print "SettingsScreen: "; text
end sub

' Mui's button helper shares this signature with the IPTV components.
sub Iptv_SetFont(label as object, size as integer, strong as boolean)
    Set_Font(label, size, strong)
end sub

sub Set_Font(label as object, size as integer, strong as boolean)
    label.font = "font:MediumSystemFont"
    if strong then label.font = "font:MediumBoldSystemFont"
    label.font.size = size
end sub

sub Set_SearchDialog()
    scene = m.top.getScene()
    if scene = invalid or scene.dialog <> invalid then return
    dlg = CreateObject("roSGNode", "StandardKeyboardDialog")
    dlg.title = L("Buscar ajustes")
    dlg.buttons = [L("Buscar"), L("Cancelar")]
    dlg.observeFieldScoped("buttonSelected", "Set_SearchButton")
    dlg.observeFieldScoped("wasClosed", "Set_SearchClosed")
    scene.dialog = dlg
    dlg.text = m.query
    editField = dlg.textEditBox
    if editField <> invalid
        editField.hintText = L("Escribe un ajuste o una palabra clave")
        editField.maxTextLength = 100
        editField.cursorPosition = Len(m.query)
    end if
end sub

sub Set_SearchButton(event as object)
    dlg = event.getRoSGNode()
    if dlg.buttonSelected = 0
        m.query = Str_Of(dlg.text).Trim()
        if m.query = "" and dlg.hasField("keyboard") and dlg.keyboard <> invalid then m.query = Str_Of(dlg.keyboard.text).Trim()
        Set_BuildSearch()
        m.rowIndex = 0
        m.offset = 0
        renderRows()
    end if
    dlg.close = true
end sub

sub Set_SearchClosed(event as object)
    scene = m.top.getScene()
    if scene = invalid then return
    dlg = scene.dialog
    if dlg <> invalid and dlg.isSameNode(event.getRoSGNode()) then scene.dialog = invalid
    if m.top.visible then m.top.setFocus(true)
end sub

sub Set_BuildSearch()
    hint = L("Escribe un ajuste o una palabra clave")
    if m.query <> "" then hint = m.query
    m.searchRows = [{ kind: "search", id: "search", label: L("Buscar ajustes"), desc: hint }]
    if m.query = "" then return
    hits = Set_Find(sections(), m.query)
    for each hit in hits
        m.searchRows.Push({ id: "result", kind: "result", label: hit.label, desc: hit.path, target: hit })
    end for
    if hits.Count() = 0 then m.searchRows.Push({ id: "empty", kind: "info", label: L("No se encontraron ajustes.") })
end sub

sub Set_Jump(hit as object)
    list = sections()
    for i = 0 to list.Count() - 1
        if list[i].id = hit.section then m.sectionIndex = i
    end for
    m.searchJump = true
    m.groupId = hit.group
    m.offset = 0
    m.rowIndex = 0
    rows = currentRows()
    for i = 0 to rows.Count() - 1
        if rows[i].id = hit.row and isFocusable(rows[i]) then m.rowIndex = i
    end for
    m.zone = "rows"
    if not hasFocusable(rows) then m.zone = "nav"
    render()
end sub

sub Set_BackToSearch()
    m.searchJump = false
    m.sectionIndex = 0
    m.groupId = ""
    m.zone = "rows"
    m.rowIndex = 0
    m.offset = 0
    render()
end sub

' Index current labels, descriptions and breadcrumbs. Destinations use the same
' stable row IDs as the normal pane; no duplicate settings handlers are needed.
function Set_Find(list as object, text as string) as object
    query = LCase(text.Trim())
    if query = "" then return []
    found = []
    for each section in list
        if section.id <> "search"
            Set_Match(found, query, section.label, "", Str_Of(section.subtitle), section.id, "", "")
            Set_MatchRows(found, query, section.rows, section.label, section.id, "")
        end if
    end for
    return found
end function

sub Set_MatchRows(found as object, query as string, rows as object, path as string, section as string, group as string)
    breadcrumb = path
    for each row in rows
        if row.kind = "header"
            breadcrumb = path + "  /  " + row.label
        else if row.kind = "group"
            Set_Match(found, query, row.label, breadcrumb, "", section, row.id, "")
            Set_MatchRows(found, query, row.rows, breadcrumb + "  /  " + row.label, section, row.id)
        else if isFocusable(row)
            Set_Match(found, query, row.label, breadcrumb, Str_Of(row.desc), section, group, row.id)
        end if
    end for
end sub

sub Set_Match(found as object, query as string, label as string, path as string, desc as string, section as string, group as string, row as string)
    title = LCase(label)
    context = title + " " + LCase(path + " " + desc)
    rank = 4
    if query = title
        rank = 1
    else if Left(title, Len(query)) = query
        rank = 2
    else
        titleMatch = true
        for each word in query.Tokenize(" ")
            if Instr(1, context, word) = 0 then return
            if Instr(1, title, word) = 0 then titleMatch = false
        end for
        if titleMatch then rank = 3
    end if
    sortKey = rank.ToStr() + ":" + title + ":" + LCase(path)
    lo = 0
    hi = found.Count()
    while lo < hi
        midIndex = Int((lo + hi) / 2)
        if found[midIndex].sortKey <= sortKey then lo = midIndex + 1 else hi = midIndex
    end while
    found.Push(invalid)
    for i = found.Count() - 1 to lo + 1 step -1
        found[i] = found[i - 1]
    end for
    found[lo] = { sortKey: sortKey, label: label, path: path, section: section, group: group, row: row }
end sub

sub onBlackTheme()
    bg = m.top.findNode("settingsBg")
    panel = m.top.findNode("settingsPanel")
    if m.top.amoled then bg.color = "0x000000FF" else bg.color = "0x0D0D0DFF"
    if m.top.amoled and m.top.blackSurfaces then panel.blendColor = "0x000000FF" else panel.blendColor = "0x1A1A1AFF"
end sub
