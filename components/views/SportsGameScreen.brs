' Game drawer. The score band and tab strip sit above a recycled content pool.

sub init()
    m.wide = 1018
    m.tall = 658
    m.white = Mui_Color("white")
    m.soft = "0xB9B9B9FF"
    m.zone = "tabs"
    m.tab = "channels"
    m.tabAt = 0
    m.sel = 0
    m.first = 0
    m.buttonFirst = 0
    m.id = ""
    m.rows = []
    m.slots = []
    m.cards = []
    m.btns = []
    m.bar = m.top.findNode("bar")
    m.slotsNode = m.top.findNode("rows")
    m.cardsNode = m.top.findNode("cards")
    Game_Head()
    tabs = m.top.findNode("tabs")
    m.tabDefs = [["channels", L("Canales")], ["overview", L("Vista general")], ["form", L("Forma")], ["table", L("Tabla")], ["info", L("Información")], ["replays", L("Repeticiones")]]
    m.tabNodes = []
    for i = 0 to m.tabDefs.Count() - 1
        chip = Sa_Chip(tabs, 156, 59, 24)
        chip.g.translation = [i * 171, 0]
        m.tabNodes.Push(chip)
    end for
    parent = m.top.findNode("buttons")
    for i = 0 to 6
        b = Mui_Box(parent, "pkg:/images/card.9.png")
        Mui_SizeBox(b, m.wide, 83)
        b.g.translation = [0, i * 94]
        b.label = Sa_Label(b.g, 24, 5, 962, 38, 27, true)
        b.note = Sa_Label(b.g, 24, 43, 962, 34, 22)
        m.btns.Push(b)
    end for
    m.none = Sa_Label(parent, 4, 8, 1008, 120, 26)
    m.none.wrap = true
    m.none.maxLines = 4
    m.none.vertAlign = "top"
    m.none.color = m.soft
    m.top.observeField("focusedChild", "Game_Paint")
end sub

sub Game_Head()
    h = m.top.findNode("head")
    m.logoA = Sa_Crest(h, 44, 20, 113)
    m.logoB = Sa_Crest(h, 861, 20, 113)
    m.nameA = Sa_Label(h, 169, 26, 205, 80, 26, true)
    m.nameB = Sa_Label(h, 644, 26, 205, 80, 26, true, "right")
    m.nameA.wrap = true
    m.nameB.wrap = true
    m.nameA.maxLines = 2
    m.nameB.maxLines = 2
    m.recA = Sa_Label(h, 169, 111, 205, 32, 21)
    m.recB = Sa_Label(h, 644, 111, 205, 32, 21, false, "right")
    m.recA.color = m.soft
    m.recB.color = m.soft
    m.big = Sa_Label(h, 371, 10, 276, 36, 24, true, "center")
    m.score = Sa_Label(h, 320, 43, 378, 76, 58, true, "center")
    m.league = Sa_Label(h, 333, 124, 352, 35, 23, false, "center")
    m.league.color = m.soft
    m.title = Sa_Label(h, 0, 178, 1018, 42, 31, true)
    m.sub = Sa_Label(h, 0, 218, 1018, 32, 22)
    m.sub.color = m.soft
end sub

sub onView()
    v = m.top.view
    if v = invalid then return
    fresh = v.id <> m.id
    focusedTab = ""
    if not fresh and m.tabs.Count() > 0 then focusedTab = m.tabs[m.tabAt][0]
    keep = v.picked
    if not fresh and m.zone = "body" and m.sel < m.buttons.Count() then keep = Game_ButtonKey(m.buttons[m.sel])
    m.view = v
    m.id = v.id
    m.tabs = []
    for each def in m.tabDefs
        id = def[0]
        if id = "channels" or id = "info" or Game_TabHasData(id) then m.tabs.Push(def)
    end for
    if fresh
        m.tab = "channels"
        if v.state = "post" and Game_TabHasData("replays") then m.tab = "replays"
        if Sl_IsReplay(keep) and Game_TabHasData("replays") then m.tab = "replays"
        m.zone = "tabs"
        m.first = 0
        m.buttonFirst = 0
    end if
    if Game_TabIndex(m.tab) < 0 then m.tab = "channels"
    m.tabAt = Game_TabIndex(focusedTab)
    if m.tabAt < 0 or m.zone <> "tabs" then m.tabAt = Game_TabIndex(m.tab)
    m.tabAt = Sl_Index(m.tabAt, m.tabs.Count())
    Game_HeadView()
    Game_Content(keep)
    Game_Paint()
end sub

function Game_TabIndex(id as string) as integer
    for i = 0 to m.tabs.Count() - 1
        if m.tabs[i][0] = id then return i
    end for
    return -1
end function

function Game_TabHasData(id as string) as boolean
    if id = "replays"
        for each b in m.view.buttons
            if Sl_IsReplay(b.id) then return true
        end for
    else
        if id = "overview" and m.view.heads.Count() > 0 and not m.view.hidden then return true
        for each s in m.view.sections
            if Game_TabOf(s) = id then return true
        end for
    end if
    return false
end function

function Game_TabOf(s as object) as string
    return Sl_SectionTab(s.kind, Str_Of(s.tab))
end function

sub Game_Content(keep as string)
    m.buttons = []
    m.sel = 0
    for each b in m.view.buttons
        replay = Sl_IsReplay(b.id)
        if (m.tab = "channels" and not replay) or (m.tab = "replays" and replay)
            if Game_ButtonKey(b) = keep or b.id = keep then m.sel = m.buttons.Count()
            m.buttons.Push(b)
        end if
    end for
    Game_Rows()
end sub

function Game_ButtonKey(button as object) as string
    if Str_Of(button.focusKey) <> "" then return button.focusKey
    return button.id
end function

sub Game_HeadView()
    v = m.view
    a = v.a
    b = v.b
    Sa_PaintCrest(m.logoA, a)
    Sa_PaintCrest(m.logoB, b)
    for each n in [m.nameA, m.nameB, m.recA, m.recB]
        n.visible = a <> invalid and b <> invalid
    end for
    m.big.text = v.big
    if v.state = "live" then m.big.color = Mui_Color("live") else m.big.color = m.white
    m.league.text = v.league
    m.title.text = v.title
    m.sub.text = v.small
    if v.note <> "" then m.sub.text = v.small + "  ·  " + v.note
    m.score.text = ""
    if a = invalid or b = invalid then return
    m.nameA.text = a.name
    m.nameB.text = b.name
    m.recA.text = ""
    m.recB.text = ""
    if not v.hidden
        m.recA.text = a.record
        m.recB.text = b.record
    end if
    m.score.text = L("vs")
    m.score.font.size = 48
    if a.score <> "" and b.score <> "" and not v.hidden
        m.score.text = a.score + " - " + b.score
        if Len(m.score.text) < 9 then m.score.font.size = 58 else m.score.font.size = 29
    end if
end sub

' ---- rows -------------------------------------------------------------------

' A row: { h, y, pad (space under the last one), head, card, cells: [[x, w, text, size, color, bold, align, y, h]], bars: [[x, y, w, h, color]] }
sub Game_Add(h as integer, cells as object, bars = [] as object)
    m.rows.Push({ h: h, y: m.y, card: m.card, cells: cells, bars: bars, pad: 0, head: false })
    m.y = m.y + h
end sub

function Game_Cell(x as integer, w as integer, text as string, size as integer, color as string, bold = false as boolean, align = "left" as string, y = 0 as integer, h = 0 as integer) as object
    return [x, w, text, size, color, bold, align, y, h]
end function

sub Game_Card(title as string)
    if m.rows.Count() > 0
        last = m.rows[m.rows.Count() - 1]
        last.h = last.h + 14
        last.pad = 14
        m.y = m.y + 14 + 20
    end if
    m.card = m.card + 1
    if title <> "" then Game_Add(66, [Game_Cell(28, 1092, title, 28, m.white, true)])
    if title <> "" then m.rows[m.rows.Count() - 1].head = true
end sub

sub Game_Rows()
    v = m.view
    m.rows = []
    m.y = 0
    m.card = 0
    if m.tab = "channels" or m.tab = "replays" then return
    if m.tab = "overview" and v.a <> invalid and v.heads.Count() > 0 and not v.hidden then Game_LineRows(v)
    if m.tab = "info"
        Game_Card("")
        Game_Add(56, [Game_Cell(28, 270, L("Comienza"), 25, m.soft), Game_Cell(310, 810, v.small + "  ·  " + v.startTime, 26, m.white)])
    end if
    if m.tab = "info" and v.message <> ""
        Game_Card("")
        Game_Add(110, [Game_Cell(28, 1092, v.message, 28, m.soft, false, "left", 10)])
    end if
    for each s in v.sections
        if Game_TabOf(s) <> m.tab then goto nextSection
        Game_Card(s.title)
        if s.kind = "table" then Game_TableRows(s)
        for i = 0 to s.rows.Count() - 1
            r = s.rows[i]
            if s.kind = "plays"
                Game_PlayRow(r)
            else if s.kind = "stats"
                Game_StatRow(r)
            else if s.kind = "leaders"
                Game_Add(82, [
                    Game_Cell(28, 400, r.an, 26, m.white, true, "left", 6, 36)
                    Game_Cell(28, 400, r.al, 23, m.soft, false, "left", 40, 34)
                    Game_Cell(434, 280, r.label, 23, m.soft, false, "center")
                    Game_Cell(720, 400, r.bn, 26, m.white, true, "right", 6, 36)
                    Game_Cell(720, 400, r.bl, 23, m.soft, false, "right", 40, 34)
                ])
            else if s.kind = "pairs"
                strong = Bool_Of(r.strong, false)
                Game_Add(44, [Game_Cell(28, 530, r.a, 25, m.white, strong), Game_Cell(590, 530, r.b, 25, m.white, strong, "right")])
            else if s.kind = "form"
                cells = [Game_Cell(28, 700, r.team, 26, m.white)]
                for n = 0 to r.r.Count() - 1
                    color = m.soft
                    if r.r[n] = "W" then color = "0x4CAF50FF"
                    if r.r[n] = "L" then color = "0xE57373FF"
                    cells.Push(Game_Cell(1134 - (r.r.Count() - n) * 56, 56, r.r[n], 27, color, true, "center"))
                end for
                Game_Add(50, cells)
            else if s.kind = "list"
                if r.label = ""
                    Game_Add(50, [Game_Cell(28, 1092, r.text, 26, m.white)])
                else
                    Game_Add(50, [Game_Cell(28, 270, r.label, 25, m.soft), Game_Cell(310, 610, r.text, 26, m.white), Game_Cell(930, 190, r.extra, 26, m.white, true, "right")])
                end if
            end if
        end for
        nextSection:
    end for
    if m.rows.Count() > 0
        m.rows[m.rows.Count() - 1].h = m.rows[m.rows.Count() - 1].h + 14
        m.rows[m.rows.Count() - 1].pad = 14
    end if
end sub

sub Game_LineRows(v as object)
    Game_Card("")
    n = v.heads.Count()
    w = 84
    if n * w > 800 then w = Int(800 / n)
    x = 1120 - n * w
    cells = []
    for i = 0 to n - 1
        cells.Push(Game_Cell(x + i * w, w, v.heads[i], 23, m.soft, false, "right"))
    end for
    Game_Add(48, cells)
    for each t in [v.a, v.b]
        cells = [Game_Cell(28, x - 40, t.short, 27, m.white, true)]
        for i = 0 to n - 1
            text = ""
            if i < t.line.Count() then text = t.line[i]
            total = v.heads[i] = "T" or v.heads[i] = "R"
            cells.Push(Game_Cell(x + i * w, w, text, 26, m.white, total, "right"))
        end for
        Game_Add(48, cells)
    end for
end sub

sub Game_PlayRow(r as object)
    ' About how much fits on a line at this size.
    h = 48
    if Len(r.text) > 54 then h = 78
    bars = []
    colors = { goal: "0x4CAF50FF", yellow: "0xFFC107FF", red: "0xE53935FF", sub: "0x5C6BC0FF" }
    if colors.DoesExist(r.mark) then bars.Push([266, Int(h / 2) - 11, 8, 22, colors[r.mark]])
    Game_Add(h, [
        Game_Cell(28, 148, r.t, 24, m.soft)
        Game_Cell(184, 80, r.who, 24, m.white, true)
        Game_Cell(290, 700, r.text, 25, m.white)
        Game_Cell(1000, 120, r.score, 26, m.white, true, "right")
    ], bars)
end sub

sub Game_StatRow(r as object)
    bars = []
    if r.x >= 0 and r.y >= 0 and r.x + r.y > 0
        a = Int(1084 * r.x / (r.x + r.y))
        b = 1084 - a
        colorA = "0x55555FFF"
        colorB = colorA
        if r.x >= r.y then colorA = m.white
        if r.y >= r.x then colorB = m.white
        if a > 0 then bars.Push([28, 46, a, 6, colorA])
        if b > 0 then bars.Push([28 + a + 8, 46, b, 6, colorB])
    end if
    Game_Add(64, [
        Game_Cell(28, 240, r.a, 26, m.white, true, "left", 4, 40)
        Game_Cell(274, 600, r.label, 24, m.soft, false, "center", 4, 40)
        Game_Cell(880, 240, r.b, 26, m.white, true, "right", 4, 40)
    ], bars)
end sub

sub Game_TableRows(s as object)
    n = s.heads.Count()
    w = 96
    x = 1120 - n * w
    cells = []
    for i = 0 to n - 1
        cells.Push(Game_Cell(x + i * w, w, s.heads[i], 23, m.soft, false, "right"))
    end for
    Game_Add(40, cells)
    m.rows[m.rows.Count() - 1].head = true
    for each r in s.rows
        color = m.soft
        if r.mine then color = m.white
        cells = [Game_Cell(28, 50, r.n, 25, color, r.mine), Game_Cell(84, x - 100, r.team, 26, color, r.mine)]
        for i = 0 to n - 1
            cells.Push(Game_Cell(x + i * w, w, r.v[i], 25, color, r.mine, "right"))
        end for
        Game_Add(46, cells)
    end for
end sub

' ---- drawing ----------------------------------------------------------------

function Game_Last() as integer
    total = 0
    if m.rows.Count() > 0 then total = m.rows[m.rows.Count() - 1].y + m.rows[m.rows.Count() - 1].h
    for i = 0 to m.rows.Count() - 1
        if total - m.rows[i].y <= m.tall then return i
    end for
    return 0
end function

sub Game_Paint()
    if m.view = invalid then return
    focused = m.top.hasFocus()
    Game_Tabs(focused and m.zone = "tabs")
    Game_Buttons(focused and m.zone = "body")
    m.last = Game_Last()
    if m.first > m.last then m.first = m.last
    top = 0
    if m.rows.Count() > 0 then top = m.rows[m.first].y
    used = 0
    cards = []
    for i = m.first to m.rows.Count() - 1
        r = m.rows[i]
        bottom = r.y - top + r.h
        ' A heading waits until there is room for something under it.
        if r.head and i < m.rows.Count() - 1 then bottom = bottom + m.rows[i + 1].h
        if bottom > m.tall then exit for
        Game_Slot(used, r, r.y - top)
        used = used + 1
        if cards.Count() = 0 or cards[cards.Count() - 1].id <> r.card then cards.Push({ id: r.card, y: r.y - top, h: 0 })
        c = cards[cards.Count() - 1]
        c.h = r.y - top + r.h - c.y
    end for
    for i = used to m.slots.Count() - 1
        m.slots[i].g.visible = false
    end for
    on = focused and m.zone = "body"
    for i = 0 to cards.Count() - 1
        if i >= m.cards.Count()
            p = m.cardsNode.createChild("Poster")
            p.uri = "pkg:/images/card.9.png"
            p.width = m.wide
            m.cards.Push(p)
        end if
        p = m.cards[i]
        p.visible = true
        p.translation = [0, cards[i].y]
        p.height = cards[i].h
        if on then p.blendColor = Mui_Color("raised") else p.blendColor = Mui_Color("sheer")
    end for
    for i = cards.Count() to m.cards.Count() - 1
        m.cards[i].visible = false
    end for
    m.bar.visible = m.last > 0
    if m.last > 0
        total = m.rows[m.rows.Count() - 1].y + m.rows[m.rows.Count() - 1].h
        size = Int(m.tall * m.tall / total)
        m.bar.height = size
        m.bar.translation = [1074, 385 + Int((m.tall - size) * m.first / m.last)]
        if on then m.bar.color = m.white else m.bar.color = "0x3A3A46FF"
    end if
end sub

sub Game_Slot(at as integer, r as object, y as integer)
    if at >= m.slots.Count() then m.slots.Push({ g: m.slotsNode.createChild("Group"), labels: [], looks: [], bars: [] })
    s = m.slots[at]
    s.g.visible = true
    s.g.translation = [0, y]
    for i = 0 to r.cells.Count() - 1
        c = r.cells[i]
        if i >= s.labels.Count()
            s.labels.Push(Sa_Label(s.g, 0, 0, 10, 10, 24))
            s.looks.Push("")
        end if
        lb = s.labels[i]
        look = c[3].ToStr() + c[5].ToStr()
        if s.looks[i] <> look
            s.looks[i] = look
            if c[5] then lb.font = "font:MediumBoldSystemFont" else lb.font = "font:MediumSystemFont"
            lb.font.size = c[3]
        end if
        h = c[8]
        if h = 0 then h = r.h - r.pad - c[7]
        lb.translation = [Int(c[0] * 0.885), c[7]]
        lb.width = Int(c[1] * 0.885)
        lb.height = h
        lb.wrap = h > 70
        if h > 70 then lb.maxLines = 2 else lb.maxLines = 1
        lb.horizAlign = c[6]
        lb.color = c[4]
        lb.text = c[2]
        lb.visible = true
    end for
    for i = r.cells.Count() to s.labels.Count() - 1
        s.labels[i].visible = false
    end for
    for i = 0 to r.bars.Count() - 1
        b = r.bars[i]
        if i >= s.bars.Count() then s.bars.Push(s.g.createChild("Rectangle"))
        s.bars[i].visible = true
        s.bars[i].translation = [Int(b[0] * 0.885), b[1]]
        s.bars[i].width = Int(b[2] * 0.885)
        s.bars[i].height = b[3]
        s.bars[i].color = b[4]
    end for
    for i = r.bars.Count() to s.bars.Count() - 1
        s.bars[i].visible = false
    end for
end sub

sub Game_Tabs(focused as boolean)
    for i = 0 to m.tabNodes.Count() - 1
        b = m.tabNodes[i]
        b.g.visible = i < m.tabs.Count()
        if b.g.visible
            d = m.tabs[i]
            b.lb.text = d[1]
            fill = Mui_Color("raised")
            b.lb.color = m.white
            if d[0] = m.tab
                fill = Mui_Color("accent")
                b.lb.color = Ui_Ink(fill)
            end if
            Mui_PaintBox(b, fill, focused and m.tabAt = i)
        end if
    end for
end sub

sub Game_Buttons(on as boolean)
    list = m.buttons
    m.buttonFirst = Sl_First(m.buttonFirst, m.sel, list.Count(), m.btns.Count())
    m.none.text = m.view.none
    m.none.visible = m.tab = "channels" and m.none.text <> "" and list.Count() <= 5
    m.none.translation = [4, 8 + list.Count() * 94]
    for i = 0 to m.btns.Count() - 1
        b = m.btns[i]
        at = m.buttonFirst + i
        b.g.visible = at < list.Count()
        if b.g.visible
            item = list[at]
            b.label.text = Str_Shown(Str_Of(item.label))
            b.note.text = Str_Shown(Str_Of(item.note))
            b.label.height = 38
            if b.note.text = "" then b.label.height = 71
            fill = Mui_Color("raised")
            if on and at = m.sel then fill = Mui_Color("focus")
            Mui_PaintBox(b, fill, on and at = m.sel)
            b.label.color = m.white
            b.note.color = m.soft
        end if
    end for
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    m.global.setField("uiAct", "SportsGameScreen.onKeyEvent")
    if not press or m.view = invalid then return false
    if m.global.hasField("activity") then m.global.activity = true
    if key = "back"
        m.top.event = { action: "back" }
        return true
    else if key = "options"
        m.top.event = { action: "options" }
        return true
    end if
    if m.zone = "tabs"
        if key = "left" then m.tabAt = Sl_Index(m.tabAt - 1, m.tabs.Count())
        if key = "right" then m.tabAt = Sl_Index(m.tabAt + 1, m.tabs.Count())
        if key = "OK"
            m.tab = m.tabs[m.tabAt][0]
            m.first = 0
            m.buttonFirst = 0
            Game_Content("")
        else if key = "down"
            m.zone = "body"
            m.tabAt = Game_TabIndex(m.tab)
        end if
    else if m.tab = "channels" or m.tab = "replays"
        if key = "up" and m.sel = 0
            m.zone = "tabs"
        else if key = "up"
            m.sel = Sl_Index(m.sel - 1, m.buttons.Count())
        else if key = "down"
            m.sel = Sl_Index(m.sel + 1, m.buttons.Count())
        else if key = "fastforward"
            m.sel = Sl_Index(m.sel + 6, m.buttons.Count())
        else if key = "rewind"
            m.sel = Sl_Index(m.sel - 6, m.buttons.Count())
        else if (key = "OK" or key = "play") and m.buttons.Count() > 0
            b = m.buttons[m.sel]
            m.top.event = { action: "go", id: b.id, picked: Game_ButtonKey(b) }
            return true
        end if
    else if key = "down" or key = "fastforward"
        by = 3
        if key = "fastforward" then by = 9
        m.first = Sl_Index(m.first + by, m.last + 1)
    else if key = "up" and m.first = 0
        m.zone = "tabs"
    else if key = "up" or key = "rewind"
        by = 3
        if key = "rewind" then by = 9
        m.first = Sl_Index(m.first - by, m.last + 1)
    else if key = "OK" and m.tab = "info" and m.view.retry
        m.top.event = { action: "retry" }
        return true
    end if
    Game_Paint()
    return true
end function
