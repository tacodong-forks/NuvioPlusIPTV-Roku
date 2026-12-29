' Leagues on the left, the teams of the chosen one on the right. Only the rows
' and tiles on screen exist, so a league with hundreds of teams stays light.
sub init()
    m.sportOf = {}
    for each lg in Sp_Data().leagues
        m.sportOf[lg.id] = lg.sport
    end for
    m.title = m.top.findNode("title")
    m.note = m.top.findNode("note")
    m.sideBox = m.top.findNode("side")
    m.grid = m.top.findNode("grid")
    m.status = m.top.findNode("status")
    m.wait = m.top.findNode("wait")
    m.title.font.size = 38
    m.note.font.size = 26
    m.status.font.size = 22
    m.title.text = L("Equipos, ligas y nombres que sigo")
    m.note.text = L("OK para seguir o dejar de seguir")
    m.zone = "side"
    m.row = 0
    m.rowFirst = 0
    m.nRows = 10
    m.cols = 4
    m.lines = 8
    m.sel = 0
    m.first = 0
    m.list = []
    m.items = []
    m.marks = {}
    m.wait.observeField("fire", "onWait")
    m.top.observeField("focusedChild", "Follow_Paint")
    m.rowNodes = []
    for i = 0 to m.nRows - 1
        row = Mui_Box(m.sideBox, "pkg:/images/card.9.png")
        Mui_SizeBox(row, 378, 81)
        row.g.translation = [0, i * 87]
        row.lb = Sa_Label(row.g, 65, 0, 298, 81, 26, true)
        row.icon = row.g.createChild("Poster")
        row.icon.translation = [22, 26]
        row.icon.width = 29
        row.icon.height = 29
        row.marker = row.g.createChild("Rectangle")
        row.marker.translation = [0, 18]
        row.marker.width = 6
        row.marker.height = 45
        m.rowNodes.Push(row)
    end for
    m.tiles = []
    for i = 0 to m.cols * m.lines - 1
        t = Mui_Box(m.grid, "pkg:/images/card.9.png")
        Mui_SizeBox(t, 314, 96)
        t.g.translation = [(i MOD m.cols) * 333, Int(i / m.cols) * 111]
        t.logo = Sa_Crest(t.g, 16, 18, 60)
        t.name = Sa_Label(t.g, 88, 6, 180, 58, 23, true)
        t.name.wrap = true
        t.name.maxLines = 2
        t.sub = Sa_Label(t.g, 88, 64, 180, 25, 18)
        t.sub.color = "0xB9B9B9FF"
        t.check = t.g.createChild("Poster")
        t.check.translation = [272, 33]
        t.check.width = 29
        t.check.height = 29
        m.tiles.Push(t)
    end for
end sub

sub onStart()
    m.list = m.top.side
    m.row = 0
    for i = 0 to m.list.Count() - 1
        if m.list[i].id = m.top.start then m.row = i
    end for
    Follow_Paint()
    onWait()
end sub

sub onView()
    v = m.top.view
    if v = invalid then return
    ' The same place while a league's teams arrive.
    if m.shown <> v.id then m.sel = 0
    if m.shown <> v.id then m.first = 0
    m.shown = v.id
    m.items = v.items
    if m.items.Count() = 0 then m.zone = "side"
    Follow_Paint()
end sub

sub onMarks()
    if m.top.marks <> invalid then m.marks = m.top.marks
    Follow_Paint()
end sub

sub onWait()
    if m.list.Count() = 0 then return
    m.top.event = { action: "league", id: m.list[m.row].id }
end sub

sub Follow_Paint()
    focused = m.top.hasFocus()
    if m.row < m.rowFirst then m.rowFirst = m.row
    if m.row > m.rowFirst + m.nRows - 1 then m.rowFirst = m.row - m.nRows + 1
    for i = 0 to m.nRows - 1
        n = m.rowNodes[i]
        at = m.rowFirst + i
        n.g.visible = at < m.list.Count()
        if n.g.visible
            item = m.list[at]
            n.lb.text = item.label
            n.lb.color = Mui_Color("white")
            icon = "pkg:/images/ic_sports.png"
            if m.sportOf.DoesExist(item.id) then icon = Sp_Icon(m.sportOf[item.id])
            n.icon.uri = icon
            if item.id = "mine" then n.icon.uri = "pkg:/images/ic_star.png"
            if item.id = "people" then n.icon.uri = "pkg:/images/ic_search.png"
            fill = Mui_Color("sheer")
            if at = m.row then fill = Mui_Color("raised")
            if focused and at = m.row and m.zone = "side" then fill = Mui_Color("focus")
            n.marker.visible = at = m.row
            n.marker.color = Mui_Color("accent")
            n.icon.blendColor = Mui_Color("white")
            if m.marks.DoesExist("l:" + item.id) then n.icon.blendColor = Mui_Color("star")
            Mui_PaintBox(n, fill, focused and at = m.row and m.zone = "side")
        end if
    end for
    if m.sel > m.items.Count() - 1 then m.sel = m.items.Count() - 1
    if m.sel < 0 then m.sel = 0
    line = Int(m.sel / m.cols)
    if line < m.first then m.first = line
    if line > m.first + m.lines - 1 then m.first = line - m.lines + 1
    for i = 0 to m.tiles.Count() - 1
        at = m.first * m.cols + i
        t = m.tiles[i]
        t.g.visible = at < m.items.Count()
        if t.g.visible then Follow_Tile(t, m.items[at], focused and m.zone = "grid" and at = m.sel)
    end for
    m.status.text = ""
    if m.top.view <> invalid then m.status.text = m.top.view.message
end sub

sub Follow_Tile(t as object, it as object, on as boolean)
    followed = m.marks.DoesExist(it.k)
    fill = Mui_Color("card")
    if followed then fill = Mui_Color("raised")
    if on then fill = Mui_Color("focus")
    Mui_PaintBox(t, fill, on)
    Sa_PaintCrest(t.logo, it)
    t.name.text = it.name
    t.sub.text = it.sub
    t.check.uri = "pkg:/images/ic_add.png"
    t.check.blendColor = "0xB9B9B9FF"
    if followed
        t.check.uri = "pkg:/images/ic_star.png"
        t.check.blendColor = Mui_Color("star")
    else if it.k = "ask"
        t.check.uri = "pkg:/images/ic_search.png"
    end if
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    m.global.setField("uiAct", "SportsFollowScreen.onKeyEvent")
    if not press then return false
    if m.global.hasField("activity") then m.global.activity = true
    if key = "back"
        m.top.event = { action: "back" }
        return true
    end if
    if key = "options" then return true
    if m.zone = "side" then Follow_SideKey(key) else Follow_GridKey(key)
    Follow_Paint()
    return true
end function

sub Follow_SideKey(key as string)
    if key = "left"
        m.top.event = { action: "nav" }
    else if (key = "right" or key = "OK") and m.items.Count() > 0
        ' Not into the last league's teams while the next one is on its way.
        if m.shown = m.list[m.row].id then m.zone = "grid"
    else
        by = 0
        if key = "up" then by = -1
        if key = "down" then by = 1
        if key = "rewind" then by = -m.nRows
        if key = "fastforward" then by = m.nRows
        was = m.row
        m.row = m.row + by
        if m.row > m.list.Count() - 1 then m.row = m.list.Count() - 1
        if m.row < 0 then m.row = 0
        if m.row <> was
            m.wait.control = "stop"
            m.wait.control = "start"
        end if
    end if
end sub

sub Follow_GridKey(key as string)
    last = m.items.Count() - 1
    if key = "left"
        if m.sel MOD m.cols = 0 then m.zone = "side" else m.sel = m.sel - 1
    else if key = "right"
        if m.sel MOD m.cols < m.cols - 1 and m.sel < last then m.sel = m.sel + 1
    else if key = "up"
        if m.sel >= m.cols then m.sel = m.sel - m.cols
    else if key = "down"
        if m.sel + m.cols <= last
            m.sel = m.sel + m.cols
        else if Int(m.sel / m.cols) < Int(last / m.cols)
            m.sel = last
        end if
    else if key = "rewind"
        m.sel = m.sel - m.cols * m.lines
        if m.sel < 0 then m.sel = 0
    else if key = "fastforward"
        m.sel = m.sel + m.cols * m.lines
        if m.sel > last then m.sel = last
    else if key = "OK"
        m.top.event = { action: "pick", k: m.items[m.sel].k }
    end if
end sub
