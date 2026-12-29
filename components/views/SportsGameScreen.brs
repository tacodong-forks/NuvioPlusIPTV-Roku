' One game: who shows it on the left, everything about it on the right. The
' right side is a list of rows drawn with a few labels that are used again
' while scrolling, so a long game costs no more memory than a short one.

sub init()
    m.wide = 1148
    m.tall = 782
    m.white = "0xFFFFFFFF"
    m.soft = "0xA9A9B8FF"
    m.zone = "buttons"
    m.sel = 0
    m.first = 0
    m.id = ""
    m.rows = []
    m.slots = []
    m.cards = []
    m.btns = []
    m.bar = m.top.findNode("bar")
    m.slotsNode = m.top.findNode("rows")
    m.cardsNode = m.top.findNode("cards")
    Game_Head()
    parent = m.top.findNode("buttons")
    for i = 0 to 7
        g = parent.createChild("Group")
        g.translation = [0, i * 98]
        bg = g.createChild("Poster")
        bg.uri = "pkg:/images/card.9.png"
        bg.width = 488
        bg.height = 88
        m.btns.Push({ g: g, bg: bg, label: Game_Label(g, 24, 10, 440, 38, 27, true), note: Game_Label(g, 24, 46, 440, 32, 23, false) })
    end for
    m.none = Game_Label(parent, 4, 8, 470, 200, 27, false)
    m.none.wrap = true
    m.none.maxLines = 5
    m.none.vertAlign = "top"
    m.none.color = m.soft
    m.top.observeField("focusedChild", "Game_Paint")
end sub

function Game_Label(parent as object, x as float, y as float, w as float, h as float, size as integer, bold as boolean) as object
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

sub Game_Head()
    h = m.top.findNode("head")
    m.logoA = Game_Logo(h, 32)
    m.logoB = Game_Logo(h, 1508)
    m.nameA = Game_Label(h, 172, 36, 390, 96, 36, true)
    m.nameB = Game_Label(h, 1098, 36, 390, 96, 36, true)
    m.nameA.wrap = true
    m.nameB.wrap = true
    m.nameA.maxLines = 2
    m.nameB.maxLines = 2
    m.nameB.horizAlign = "right"
    m.recA = Game_Label(h, 172, 136, 390, 36, 25, false)
    m.recB = Game_Label(h, 1098, 136, 390, 36, 25, false)
    m.recB.horizAlign = "right"
    m.recA.color = m.soft
    m.recB.color = m.soft
    m.scoreA = Game_Label(h, 570, 54, 130, 100, 68, true)
    m.scoreA.horizAlign = "right"
    m.scoreB = Game_Label(h, 960, 54, 130, 100, 68, true)
    m.big = Game_Label(h, 706, 46, 248, 60, 32, true)
    m.small = Game_Label(h, 706, 104, 248, 34, 24, false)
    m.league = Game_Label(h, 706, 138, 248, 34, 24, false)
    for each lb in [m.big, m.small, m.league]
        lb.horizAlign = "center"
    end for
    m.small.color = m.soft
    m.league.color = m.soft
    m.title = Game_Label(h, 40, 36, 1220, 96, 38, true)
    m.title.wrap = true
    m.title.maxLines = 2
    m.sub = Game_Label(h, 40, 136, 1220, 36, 25, false)
    m.sub.color = m.soft
end sub

function Game_Logo(parent as object, x as integer) as object
    p = parent.createChild("Poster")
    p.translation = [x, 44]
    p.width = 120
    p.height = 120
    p.loadWidth = 120
    p.loadHeight = 120
    p.loadDisplayMode = "scaleToFit"
    return p
end function

' ESPN can send a small copy of a logo, and the big American leagues have ones
' drawn for dark backgrounds.
function Game_Small(uri as string) as string
    at = Instr(1, uri, "a.espncdn.com/i/")
    if at = 0 then return uri
    if Sp_Rx("/teamlogos/(nfl|nba|wnba|mlb|nhl|ncaa)/500/").IsMatch(uri) then uri = uri.Replace("/500/", "/500-dark/")
    return "https://a.espncdn.com/combiner/i?img=/i/" + Mid(uri, at + 16) + "&w=120&h=120"
end function

sub onView()
    v = m.top.view
    if v = invalid then return
    fresh = v.id <> m.id
    ' The channel chosen before stays chosen when more are found.
    keep = v.picked
    if not fresh and m.sel < m.view.buttons.Count() and m.userPicked then keep = Game_ButtonKey(m.view.buttons[m.sel])
    m.view = v
    m.id = v.id
    if fresh
        m.userPicked = keep <> ""
        m.zone = "buttons"
        m.first = 0
    end if
    m.sel = 0
    for i = 0 to v.buttons.Count() - 1
        if Game_ButtonKey(v.buttons[i]) = keep or v.buttons[i].id = keep then m.sel = i
    end for
    Game_HeadView()
    Game_Rows()
    Game_Paint()
end sub

function Game_ButtonKey(button as object) as string
    if Str_Of(button.focusKey) <> "" then return button.focusKey
    return button.id
end function

sub Game_HeadView()
    v = m.view
    two = v.a <> invalid
    for each n in [m.logoA, m.logoB, m.nameA, m.nameB, m.recA, m.recB, m.scoreA, m.scoreB]
        n.visible = two
    end for
    m.title.visible = not two
    m.sub.visible = not two
    x = 706
    if not two then x = 1340
    m.big.translation = [x, 46]
    m.small.translation = [x, 104]
    m.league.translation = [x, 138]
    m.big.text = v.big
    m.big.font.size = 34
    if Len(v.big) > 13 then m.big.font.size = 25
    m.small.text = v.small
    m.league.text = v.league
    m.big.color = m.white
    if v.state = "live" then m.big.color = "0xE53935FF"
    if not two
        m.title.text = v.title
        m.sub.text = v.note
        return
    end if
    m.logoA.uri = Game_Small(v.a.logo)
    m.logoB.uri = Game_Small(v.b.logo)
    over = v.state = "post" and not v.hidden and (v.a.win or v.b.win)
    Game_Team(v.a, m.nameA, m.recA, m.scoreA, over and not v.a.win)
    Game_Team(v.b, m.nameB, m.recB, m.scoreB, over and not v.b.win)
end sub

sub Game_Team(t as object, name as object, rec as object, score as object, lost as boolean)
    name.font.size = 36
    if Len(t.name) > 26 then name.font.size = 29
    name.text = t.name
    name.color = m.white
    if lost then name.color = m.soft
    score.color = name.color
    ' Cricket's "185/6 (20 ov)" is no headline.
    long = Len(t.score) > 3
    rec.text = t.record
    score.text = t.score
    rec.color = m.soft
    if long
        rec.text = t.score
        rec.color = m.white
        score.text = ""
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
    if v.a <> invalid and v.heads.Count() > 0 and not v.hidden then Game_LineRows(v)
    if v.message <> ""
        Game_Card("")
        Game_Add(110, [Game_Cell(28, 1092, v.message, 28, m.soft, false, "left", 10)])
    end if
    for each s in v.sections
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
    if m.view.buttons.Count() = 0 then m.zone = "rows"
    Game_Buttons(focused and m.zone = "buttons")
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
    on = focused and m.zone = "rows"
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
        if on then p.blendColor = "0x23232CFF" else p.blendColor = "0x17171DFF"
    end for
    for i = cards.Count() to m.cards.Count() - 1
        m.cards[i].visible = false
    end for
    m.bar.visible = m.last > 0
    if m.last > 0
        total = m.rows[m.rows.Count() - 1].y + m.rows[m.rows.Count() - 1].h
        size = Int(m.tall * m.tall / total)
        m.bar.height = size
        m.bar.translation = [1826, 268 + Int((m.tall - size) * m.first / m.last)]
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
            s.labels.Push(Game_Label(s.g, 0, 0, 10, 10, 24, false))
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
        lb.translation = [c[0], c[7]]
        lb.width = c[1]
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
        s.bars[i].translation = [b[0], b[1]]
        s.bars[i].width = b[2]
        s.bars[i].height = b[3]
        s.bars[i].color = b[4]
    end for
    for i = r.bars.Count() to s.bars.Count() - 1
        s.bars[i].visible = false
    end for
end sub

sub Game_Buttons(on as boolean)
    list = m.view.buttons
    m.none.text = m.view.none
    m.none.visible = m.none.text <> "" and list.Count() <= 6
    m.none.translation = [4, 8 + list.Count() * 98]
    if m.none.visible then m.none.height = m.tall - (8 + list.Count() * 98)
    first = m.sel - m.btns.Count() + 1
    if first < 0 then first = 0
    for i = 0 to m.btns.Count() - 1
        b = m.btns[i]
        b.g.visible = first + i < list.Count()
        if b.g.visible
            item = list[first + i]
            b.label.text = Str_Shown(Str_Of(item.label))
            b.note.text = Str_Shown(Str_Of(item.note))
            ' A name alone may take two lines: many start with the same words.
            alone = item.note = ""
            b.label.wrap = alone
            b.label.maxLines = 1
            b.label.height = 38
            b.label.font.size = 27
            if alone
                b.label.maxLines = 2
                b.label.height = 68
                b.label.font.size = 25
            end if
            if on and first + i = m.sel
                b.bg.blendColor = m.white
                b.label.color = "0x0C0C0FFF"
                b.note.color = "0x4A4A55FF"
            else
                b.bg.blendColor = "0x17171DFF"
                b.label.color = m.white
                b.note.color = m.soft
            end if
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
    end if
    if key = "options"
        m.top.event = { action: "options" }
        return true
    end if
    list = m.view.buttons
    if m.zone = "buttons" and list.Count() > 0
        if key = "left"
            m.top.event = { action: "nav" }
        else if key = "right"
            m.zone = "rows"
        else if key = "up" and m.sel > 0
            m.userPicked = true
            m.sel = m.sel - 1
        else if key = "down" and m.sel < list.Count() - 1
            m.userPicked = true
            m.sel = m.sel + 1
        else if key = "OK" or key = "play"
            m.userPicked = true
            m.top.event = { action: "go", id: list[m.sel].id, picked: Game_ButtonKey(list[m.sel]) }
            return true
        end if
        Game_Paint()
        return true
    end if
    if key = "left"
        if list.Count() = 0
            m.top.event = { action: "nav" }
        else
            m.zone = "buttons"
        end if
    else if key = "down" or key = "fastforward"
        by = 4
        if key = "fastforward" then by = 12
        m.first = m.first + by
        if m.first > m.last then m.first = m.last
    else if key = "up" or key = "rewind"
        by = 4
        if key = "rewind" then by = 12
        m.first = m.first - by
        if m.first < 0 then m.first = 0
    else if key = "OK" and m.view.retry
        m.top.event = { action: "retry" }
        return true
    end if
    Game_Paint()
    return true
end function
