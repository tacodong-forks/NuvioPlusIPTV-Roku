sub init()
    m.heading = m.top.findNode("heading")
    clear = m.top.findNode("clear")
    m.clear = Mui_Box(clear, "pkg:/images/pill60.9.png")
    Mui_SizeBox(m.clear, 300, 62)
    m.clearText = clear.createChild("Label")
    m.clearText.font = "font:SmallSystemFont"
    m.clearText.width = 300
    m.clearText.height = 62
    m.clearText.horizAlign = "center"
    m.clearText.vertAlign = "center"
    m.list = m.top.findNode("list")
    m.heading.font.size = 36
    m.clearText.font.size = 26
    m.heading.text = L("Búsquedas recientes")
    m.clearText.text = L("Borrar historial")
    m.rowIndex = 0
    m.col = 0
    m.rows = []
    m.top.observeField("focusedChild", "paint")
end sub

sub build()
    m.global.setField("uiAct", "RecentSearches.build")
    m.list.removeChildrenIndex(m.list.getChildCount(), 0)
    m.rows = []
    items = m.top.items
    if items = invalid then items = []
    y = 0
    for each q in items
        g = m.list.createChild("Group")
        g.translation = [0, y]
        frame = Mui_Box(g, "pkg:/images/card.9.png")
        Mui_SizeBox(frame, 1536, 72)
        icon = g.createChild("Poster")
        icon.uri = "pkg:/images/s/ic_history_32.png"
        icon.width = 32
        icon.height = 32
        icon.translation = [24, 20]
        text = g.createChild("Label")
        text.translation = [76, 0]
        text.width = 1432
        text.height = 72
        text.vertAlign = "center"
        text.font = "font:SmallSystemFont"
        text.font.size = 28
        Cjk_Text(text, q)
        remove = Mui_Box(g, "pkg:/images/pill60.9.png")
        remove.g.translation = [1556, 0]
        Mui_SizeBox(remove, 72, 72)
        x = g.createChild("Poster")
        x.uri = "pkg:/images/s/ic_close_26.png"
        x.width = 36
        x.height = 36
        x.translation = [1574, 18]
        m.rows.Push({ query: q, frame: frame, icon: icon, text: text, remove: remove, x: x })
        y = y + 92
    end for
    if m.rowIndex >= m.rows.Count() then m.rowIndex = m.rows.Count() - 1
    if m.rows.Count() = 0 then m.rowIndex = -1
    paint()
end sub

sub paint()
    m.global.setField("uiAct", "RecentSearches.paint")
    focused = m.top.isInFocusChain()
    on = focused and m.rowIndex = -1
    fill = Mui_Color("card")
    if on then fill = Mui_Color("focus")
    Mui_PaintBox(m.clear, fill, on)
    for i = 0 to m.rows.Count() - 1
        r = m.rows[i]
        rowOn = focused and i = m.rowIndex
        mainOn = rowOn and m.col = 0
        removeOn = rowOn and m.col = 1
        fill = Mui_Color("card")
        if mainOn then fill = Mui_Color("focus")
        Mui_PaintBox(r.frame, fill, mainOn)
        fill = Mui_Color("card")
        if removeOn then fill = Mui_Color("focus")
        Mui_PaintBox(r.remove, fill, removeOn)
        r.icon.blendColor = "0xB0B0B0FF"
        r.x.blendColor = "0xB0B0B0FF"
    end for
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    m.global.setField("uiAct", "RecentSearches.onKeyEvent")
    if not press then return false
    if m.global.hasField("activity") then m.global.activity = true
    if key = "up"
        if m.rowIndex < 0 then return false
        if m.rowIndex >= 0
            m.rowIndex = m.rowIndex - 1
            if m.rowIndex = -1 then m.col = 0
        end if
        paint()
        return true
    else if key = "down"
        if m.rowIndex < m.rows.Count() - 1 then m.rowIndex = m.rowIndex + 1
        paint()
        return true
    else if key = "right"
        if m.rowIndex >= 0 then m.col = 1
        paint()
        return true
    else if key = "left"
        if m.col = 1 and m.rowIndex >= 0
            m.col = 0
            paint()
        else
            return false
        end if
        return true
    else if key = "OK"
        if m.rowIndex = -1
            m.top.event = { type: "clear" }
        else if m.rowIndex < m.rows.Count()
            q = m.rows[m.rowIndex].query
            if m.col = 1
                m.top.event = { type: "remove", query: q }
            else
                m.top.event = { type: "search", query: q }
            end if
        end if
        return true
    end if
    return false
end function
