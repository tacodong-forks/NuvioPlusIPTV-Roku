' Leagues on the left, the teams of the chosen one on the right. Only the rows
' and tiles on screen exist, so a league with hundreds of teams stays light.
sub init()
    m.title = m.top.findNode("title")
    m.note = m.top.findNode("note")
    m.sideBox = m.top.findNode("side")
    m.grid = m.top.findNode("grid")
    m.status = m.top.findNode("status")
    m.wait = m.top.findNode("wait")
    m.title.font.size = 38
    m.note.font.size = 26
    m.status.font.size = 30
    m.title.text = L("Equipos, ligas y nombres que sigo")
    m.note.text = L("OK para seguir o dejar de seguir")
    m.zone = "side"
    m.row = 0
    m.rowFirst = 0
    m.nRows = 12
    m.cols = 3
    m.lines = 6
    m.sel = 0
    m.first = 0
    m.list = []
    m.items = []
    m.marks = {}
    m.wait.observeField("fire", "onWait")
    m.top.observeField("focusedChild", "Follow_Paint")
    m.rowNodes = []
    for i = 0 to m.nRows - 1
        g = m.sideBox.createChild("Group")
        g.translation = [0, i * 74]
        bg = Follow_Box(g, 0, 0, 436, 66, "pkg:/images/card.9.png")
        lb = Follow_Label(g, 24, 0, 392, 66, 26, true)
        m.rowNodes.Push({ g: g, bg: bg, lb: lb })
    end for
    m.tiles = []
    for i = 0 to m.cols * m.lines - 1
        g = m.grid.createChild("Group")
        g.translation = [(i MOD m.cols) * 404, Int(i / m.cols) * 148]
        t = { g: g, bg: Follow_Box(g, 0, 0, 392, 136, "pkg:/images/card.9.png") }
        t.strip = g.createChild("Rectangle")
        t.strip.translation = [0, 18]
        t.strip.width = 10
        t.strip.height = 100
        t.logo = Follow_Box(g, 26, 28, 80, 80, "")
        t.logo.loadWidth = 80
        t.logo.loadHeight = 80
        t.logo.loadDisplayMode = "scaleToFit"
        t.name = Follow_Label(g, 122, 14, 214, 72, 25, true)
        t.name.wrap = true
        t.name.maxLines = 2
        t.sub = Follow_Label(g, 122, 88, 214, 34, 21, false)
        t.check = Follow_Box(g, 342, 48, 40, 40, "pkg:/images/ic_check_s.png")
        m.tiles.Push(t)
    end for
end sub

function Follow_Box(parent as object, x as integer, y as integer, w as integer, h as integer, uri as string) as object
    p = parent.createChild("Poster")
    p.translation = [x, y]
    p.width = w
    p.height = h
    p.uri = uri
    return p
end function

function Follow_Label(parent as object, x as integer, y as integer, w as integer, h as integer, size as integer, bold as boolean) as object
    lb = parent.createChild("Label")
    if bold then lb.font = "font:MediumBoldSystemFont" else lb.font = "font:MediumSystemFont"
    lb.font.size = size
    lb.translation = [x, y]
    lb.width = w
    lb.height = h
    lb.vertAlign = "center"
    lb.maxLines = 1
    return lb
end function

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
            n.lb.text = m.list[at].label
            n.bg.blendColor = "0x17171DFF"
            n.lb.color = "0xC9C9D4FF"
            if m.marks.DoesExist("l:" + m.list[at].id) then n.lb.color = "0xFFC94DFF"
            if at = m.row
                n.bg.blendColor = "0x34343FFF"
                n.lb.color = "0xFFFFFFFF"
                if focused and m.zone = "side"
                    n.bg.blendColor = "0xFFFFFFFF"
                    n.lb.color = "0x0C0C0FFF"
                end if
            end if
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
    main = "0xFFFFFFFF"
    soft = "0xA9A9B8FF"
    t.bg.blendColor = "0x17171DFF"
    if on
        main = "0x0C0C0FFF"
        soft = "0x4A4A55FF"
        t.bg.blendColor = "0xFFFFFFFF"
    end if
    t.strip.visible = Len(it.color) = 6
    if t.strip.visible then t.strip.color = "0x" + it.color + "FF"
    t.logo.visible = it.logo <> ""
    x = 122
    if it.logo = "" then x = 28
    if it.logo <> "" then t.logo.uri = Follow_Logo(it.logo, on)
    t.name.translation = [x, 14]
    t.sub.translation = [x, 88]
    t.name.width = 336 - x
    t.sub.width = 336 - x
    t.name.text = it.name
    t.sub.text = it.sub
    t.name.color = main
    t.sub.color = soft
    t.check.visible = m.marks.DoesExist(it.k)
    t.check.blendColor = "0x2E9E5BFF"
end sub

' ESPN's small copies, and the ones for dark backgrounds when there is one.
function Follow_Logo(uri as string, light as boolean) as string
    at = Instr(1, uri, "a.espncdn.com/i/")
    if at = 0 then return uri
    if not light and Sp_Rx("/teamlogos/(nfl|nba|wnba|mlb|nhl|ncaa)/500/").IsMatch(uri) then uri = uri.Replace("/500/", "/500-dark/")
    return "https://a.espncdn.com/combiner/i?img=/i/" + Mid(uri, at + 16) + "&w=80&h=80"
end function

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
