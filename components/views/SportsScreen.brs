sub init()
    m.toolbar = m.top.findNode("toolbar")
    m.dates = m.top.findNode("dates")
    m.rows = m.top.findNode("rows")
    m.preview = m.top.findNode("preview")
    m.hero = m.top.findNode("hero")
    m.mode = ""
    m.sport = ""
    m.zone = "bar"
    m.barAt = 0
    m.sportFirst = 0
    m.rowAt = 0
    m.rowFirst = 0
    m.shelves = []
    m.league = ""
    m.back = "all"
    m.holding = false
    m.hold = m.top.findNode("hold")
    m.hold.observeField("fire", "Sports_Held")
    m.settle = m.top.findNode("settle")
    m.settle.observeField("fire", "Sports_Settled")
    m.tables = m.top.findNode("tables")
    m.nets = m.top.findNode("nets")
    m.tables.observeField("event", "Sports_ChildEvent")
    m.nets.observeField("event", "Sports_ChildEvent")
    m.top.observeField("focusedChild", "Sports_Paint")
    m.buildTimer = m.top.findNode("buildTick")
    m.buildTimer.observeField("fire", "Sports_BuildStep")
    m.buildLabel = m.top.findNode("buildLabel")
    m.buildLabel.text = L("Cargando...")
    m.buildStage = 0
    m.buildReady = false
    m.top.observeField("visible", "Sports_Visible")
end sub

sub Sports_ChildEvent(event as object)
    m.top.event = event.getData()
end sub

sub onTables()
    m.tables.data = m.top.tables
    m.previewId = ""
    if m.view <> invalid then Sports_PaintPreview()
end sub

sub onNets()
    m.nets.data = m.top.nets
end sub

sub Sports_BuildToolbar()
    m.fixed = [Mui_Button(m.toolbar, "pkg:/images/ic_star.png", L("Mis deportes"), 66), Mui_Button(m.toolbar, "pkg:/images/ic_calendar.png", L("Todos los eventos"), 66), Mui_Button(m.toolbar, "pkg:/images/ic_live.png", L("Canales de ligas"), 66)]
    m.sportButtons = []
    for i = 0 to 5
        m.sportButtons.Push(Mui_Button(m.toolbar, "pkg:/images/ic_sports.png", "", 66))
    end for
    m.utils = [Mui_Button(m.toolbar, "pkg:/images/ic_sports.png", L("Tablas"), 66), Mui_Button(m.toolbar, "pkg:/images/ic_unwatched.png", L("Ocultar marcadores"), 66), Mui_Button(m.toolbar, "pkg:/images/ic_add.png", L("Seguir"), 66), Mui_Button(m.toolbar, "pkg:/images/ic_tools.png", L("Ajustes de deportes"), 66)]
    m.clock = Sa_Label(m.toolbar, 1590, 0, 142, 66, 28, true, "right")
    m.notice = Sa_Label(m.toolbar, 1090, 67, 642, 32, 20, false, "right")
    m.notice.color = Mui_Color("dim")
    m.dateNodes = []
    for i = 0 to 5
        p = Sa_Chip(m.dates, 180, 60, 24)
        p.g.translation = [i * 194, 0]
        m.dateNodes.Push(p)
    end for
end sub

' SceneGraph UI nodes are owned by the render thread. Build a few at a
' time and keep the finished pool for re-entry, not on the opening key.
sub Sports_BuildStep()
    if not m.top.visible or m.buildReady then return
    clock = CreateObject("roTimespan")
    if m.buildStage = 0
        Sports_BuildToolbar()
        m.pool = []
        m.buildMany = 6
        if App_Lite() then m.buildMany = 5
        m.buildStage = 1
    else if m.buildStage = 1
        shelf = invalid
        if m.pool.Count() > 0 then shelf = m.pool.Peek()
        newShelf = shelf = invalid
        if not newShelf then newShelf = shelf.cards.Count() >= m.buildMany
        if newShelf
            g = m.rows.createChild("Group")
            shelf = { g: g, title: Sa_Label(g, 6, 0, 700, 48, 34, true), cards: [], tiles: [] }
            shelf.last = Sa_Chip(g, 220, 36, 21)
            shelf.last.lb.color = Mui_Color("dim")
            m.pool.Push(shelf)
        end if
        card = Sports_Card(shelf.g)
        card.g.translation = [shelf.cards.Count() * 329, 52]
        shelf.cards.Push(card)
        if m.pool.Count() = 3 and shelf.cards.Count() = m.buildMany
            m.tiles = { g: m.rows.createChild("Group"), list: [] }
            m.tiles.title = Sa_Label(m.tiles.g, 6, 0, 700, 48, 34, true)
            m.buildStage = 2
        end if
    else if m.buildStage = 2
        for i = m.tiles.list.Count() to m.tiles.list.Count() + 1
            if i < 7 then m.tiles.list.Push(Sports_Tile(m.tiles.g, i * 299))
        end for
        if m.tiles.list.Count() = 7 then m.buildStage = 3
    else
        Sports_BuildPreview()
        m.buildReady = true
        m.buildLabel.visible = false
        m.toolbar.visible = true
        onView()
        Sports_Visible()
        Perf_Log("Sports first view paint", clock)
        return
    end if
    Perf_Log("Sports build slice " + m.buildStage.ToStr(), clock)
    m.buildTimer.control = "start"
end sub

sub Sports_BuildPreview()
    m.status = Sa_Label(m.rows, 0, 50, 1100, 90, 27, false, "center")
    m.status.wrap = true
    m.sideScore = Sports_Band(m.preview, 499, 157, 86, false)
    m.sideTitle = Sa_Label(m.preview, 0, 168, 499, 40, 27, true, "center")
    m.sideHint = Sa_Label(m.preview, 0, 208, 499, 34, 21, false, "center")
    m.sideMini = Sports_Mini(m.preview, 499)
    m.sideMini.g.translation = [0, 256]
    m.spotlight = Sports_Band(m.hero, 1128, 242, 130, true)
    m.heroMini = Sports_Mini(m.hero, 544)
    m.heroMini.g.translation = [1156, 0]
    m.foot = m.top.findNode("foot")
    Iptv_SetFont(m.foot, 20, false)
    m.foot.color = Mui_Color("dim")
    m.foot.text = L("OK: información  ·  Mantén OK: ver")
    m.followMore = Sa_Chip(m.rows, 302, 60, 26)
    m.followMore.lb.text = L("Seguir más")
    tick = m.top.findNode("clockTick")
    tick.observeField("fire", "Sports_Tick")
end sub

sub Sports_Visible()
    if not m.buildReady
        if m.top.visible and m.top.view <> invalid
            m.buildTimer.control = "start"
        else
            m.buildTimer.control = "stop"
        end if
        return
    end if
    tick = m.top.findNode("clockTick")
    if m.top.visible
        Sports_Tick()
        tick.control = "start"
    else
        tick.control = "stop"
    end if
end sub

sub Sports_Tick()
    m.clock.text = Sa_Time(CreateObject("roDateTime").AsSeconds())
end sub

function Sports_Card(parent as object) as object
    g = parent.createChild("Group")
    art = Mui_Box(g, "pkg:/images/card.9.png")
    Mui_SizeBox(art, 302, 166)
    duo = Sa_Duo(art, "card", 302, 166)
    a = Sa_Crest(art.g, 34, 46, 96)
    b = Sa_Crest(art.g, 172, 46, 96)
    badge = Sa_Chip(art.g, 113, 30, 19)
    badge.g.translation = [12, 12]
    mark = art.g.createChild("Poster")
    mark.translation = [135, 12]
    mark.width = 32
    mark.height = 32
    mark.loadWidth = 32
    mark.loadHeight = 32
    mark.loadDisplayMode = "scaleToFit"
    league = Sa_Label(art.g, 176, 12, 114, 30, 18, true, "right")
    title = Sa_Label(g, 0, 178, 302, 33, 24, true, "center")
    date = Sa_Label(g, 0, 214, 302, 30, 20)
    date.color = Mui_Color("dim")
    pill = Sa_Chip(g, 100, 30, 18)
    more = Sa_Label(g, 0, 214, 60, 30, 20)
    more.color = Mui_Color("dim")
    body = Sa_Label(art.g, 16, 48, 270, 98, 25, true, "center")
    body.wrap = true
    return { g: g, art: art, duo: duo, badge: badge, mark: mark, league: league, a: a, b: b, title: title, date: date, pill: pill, more: more, body: body, id: "", rev: -1 }
end function

function Sports_Tile(parent as object, x as integer) as object
    t = Mui_Box(parent, "pkg:/images/card.9.png")
    t.g.translation = [x, 56]
    Mui_SizeBox(t, 275, 112)
    t.logo = t.g.createChild("Poster")
    t.logo.translation = [87, 14]
    t.logo.width = 100
    t.logo.height = 84
    t.logo.loadWidth = 100
    t.logo.loadHeight = 84
    t.logo.loadDisplayMode = "scaleToFit"
    t.text = Sa_Label(t.g, 14, 6, 247, 100, 27, true, "center")
    t.text.wrap = true
    return t
end function

function Sports_Mini(parent as object, w as integer) as object
    bx = Mui_Box(parent, "pkg:/images/card.9.png")
    Mui_SizeBox(bx, w, 242)
    Mui_PaintBox(bx, "0x1C1C26FF", false)
    bx.title = Sa_Label(bx.g, 24, 10, w - 48, 30, 18, true)
    bx.title.color = "0x8F98A8FF"
    bx.rows = []
    for i = 0 to 4
        y = 44 + i * 37
        shade = bx.g.createChild("Poster")
        shade.uri = "pkg:/images/card.9.png"
        shade.translation = [14, y]
        shade.width = w - 28
        shade.height = 35
        shade.blendColor = "0x3C3C4AFF"
        n = Sa_Label(bx.g, 24, y, 40, 35, 21)
        n.color = Mui_Color("dim")
        name = Sa_Label(bx.g, 68, y, w - 180, 35, 21)
        key = Sa_Label(bx.g, w - 116, y, 90, 35, 21, true, "right")
        bx.rows.Push({ shade: shade, n: n, name: name, key: key })
    end for
    bx.g.visible = false
    return bx
end function

sub Sports_PaintMini(bx as object, mini as dynamic)
    bx.g.visible = mini <> invalid
    if mini = invalid then return
    bx.title.text = UCase(L("Tabla de {g}").Replace("{g}", mini.name))
    for i = 0 to 4
        r = bx.rows[i]
        on = i < mini.rows.Count()
        r.shade.visible = on and mini.rows[i].on
        r.n.visible = on
        r.name.visible = on
        r.key.visible = on
        if on
            r.n.text = mini.rows[i].n
            r.name.text = mini.rows[i].name
            r.key.text = mini.rows[i].key
        end if
    end for
end sub

function Sports_Band(parent as object, w as integer, h as integer, crest as integer, hero as boolean) as object
    plate = Mui_Box(parent, "pkg:/images/card.9.png")
    Mui_SizeBox(plate, w, h)
    size = "band"
    if hero then size = "hero"
    duo = Sa_Duo(plate, size, w, h)
    g = plate.g
    bw = w
    if hero then bw = 500
    a = Sa_Crest(g, 26, Int((h - crest) / 2), crest)
    b = Sa_Crest(g, bw - 26 - crest, Int((h - crest) / 2), crest)
    inner = bw - 2 * (crest + 30)
    if hero
        score = Sa_Label(g, crest + 30, Int(h / 2) - 40, inner, 80, 44, false, "center")
        state = Sa_Label(g, 524, 34, 250, 32, 22, true)
        league = Sa_Chip(g, 200, 32, 20)
        name = Sa_Label(g, 524, 80, w - 548, 48, 34, true)
        note = Sa_Label(g, 524, 132, w - 548, 34, 22)
        hint = Sa_Label(g, 524, 170, w - 548, 34, 22)
        note.color = "0xCFD5DFFF"
        hint.color = "0xCFD5DFFF"
        return { plate: plate, duo: duo, a: a, b: b, score: score, state: state, league: league, name: name, note: note, hint: hint, hero: true, w: w }
    end if
    state = Sa_Label(g, crest + 30, 14, inner, 28, 19, true, "center")
    score = Sa_Label(g, crest + 20, 44, inner + 20, 62, 42, false, "center")
    league = Sa_Chip(g, 90, 32, 19)
    return { plate: plate, duo: duo, a: a, b: b, score: score, state: state, league: league, hero: false, w: w }
end function

' The game to show while none has the highlight: in My Sports the live one, else
' the next, else the last. Elsewhere the first card.
function Sports_Lead() as dynamic
    if m.shelves.Count() = 0 or m.shelves[0].kind <> "" then return invalid
    if m.mode <> "my" then return m.shelves[0].events[m.shelves[0].at]
    best = invalid
    rank = 0
    for each shelf in m.shelves
        for each ev in shelf.events
            r = 1
            if ev.state = "pre" then r = 2 else if ev.state = "live" then r = 3
            if best = invalid or r > rank or (r = rank and ((r = 1 and ev.a > best.a) or (r > 1 and ev.a < best.a)))
                best = ev
                rank = r
            end if
        end for
    end for
    return best
end function

' A chip as wide as its text.
function Sports_FitChip(p as object, text as string, most as integer) as integer
    p.lb.width = 0
    p.lb.text = text
    w = Int(p.lb.boundingRect().width) + 26
    if w > most then w = most
    p.lb.width = w - 16
    p.lb.translation = [8, 0]
    Mui_SizeBox(p, w, p.lb.height)
    return w
end function

sub onView()
    v = m.top.view
    if v = invalid then return
    if not m.buildReady
        if m.top.visible then m.buildTimer.control = "start"
        return
    end if
    oldOffset = v.offset
    if m.view <> invalid then oldOffset = m.view.offset
    m.view = v
    m.rev = ToInt(m.rev, 0) + 1
    if m.mode = ""
        m.mode = "all"
        if v.hasFollows then m.mode = "my"
        if m.mode = "all" then m.barAt = 1
    end if
    if m.mode = "league" and v.leagues.Count() = 0 then m.mode = "all"
    if oldOffset <> v.offset or m.dateOffset = invalid then m.dateOffset = v.offset
    if m.dateOffset < v.days[0].offset or m.dateOffset > v.days[5].offset then m.dateOffset = v.days[0].offset
    if not v.hasFollows and m.mode = "my" and m.hadFollows
        m.mode = "all"
        m.barAt = 1
    end if
    m.hadFollows = v.hasFollows
    if m.mode = "sport"
        if Sports_SportAt(m.sport) < 0
            m.mode = "all"
            m.barAt = 1
        else if m.zone <> "bar"
            m.barAt = 3 + Sports_SportAt(m.sport)
        end if
    end if
    Sports_Shelves(oldOffset = v.offset or m.mode = "my")
    Sports_Paint()
end sub

function Sports_SportAt(id as string) as integer
    for i = 0 to m.view.sports.Count() - 1
        if m.view.sports[i].id = id then return i
    end for
    return -1
end function

sub Sports_Add(id as string, title as string, events as object, anchor = 0 as integer)
    if events.Count() = 0 then return
    first = 0
    if anchor > 0 then first = anchor
    m.shelves.Push({ id: id, title: title, events: events, at: anchor, first: first, anchor: anchor, kind: "" })
end sub

sub Sports_AddTiles(title as string, tiles as object)
    m.shelves.Push({ id: "tiles", title: title, events: tiles, at: 0, first: 0, anchor: 0, kind: "tiles" })
end sub

function Sports_LeagueName(id as string) as string
    for each lg in m.view.leagues
        if lg.id = id then return lg.name
    end for
    lg = Sp_League(id)
    if lg <> invalid then return lg.name
    return ""
end function

sub Sports_Shelves(keep as boolean)
    old = m.shelves
    oldRow = m.rowAt
    active = ""
    ' While the games load there's only the leagues' row: don't stay on it.
    if m.zone <> "rows" and oldRow < old.Count() and old[oldRow].kind = "tiles" then keep = false
    if keep and oldRow < old.Count() then active = old[oldRow].events[old[oldRow].at].id
    m.shelves = []
    now = CreateObject("roDateTime").AsSeconds()
    if m.mode = "my"
        groups = Sl_Sections(m.view.mine, "", now)
        today = groups[0]
        soon = []
        for each ev in groups[1]
            if ev.a < m.view.dayEnd then today.Push(ev) else soon.Push(ev)
        end for
        ' Each team and league has its own row. These two are for followed names,
        ' which have none.
        if m.view.follow.names.Count() > 0
            Sports_Add("today", L("En vivo y hoy"), today)
            Sports_Add("soon", L("Próximos eventos"), soon)
        end if
        lead = m.shelves
        m.shelves = []
        for each t in m.view.follow.teams
            list = Sl_Followed(m.view.mine, t.lg, t.id)
            Sports_Add("team:" + Sf_TeamKey(t.lg, t.id), t.name, list, Sl_Anchor(list))
        end for
        for each lg in m.view.followedLeagues
            list = Sl_Followed(m.view.mine, lg.id)
            Sports_Add("league:" + lg.id, lg.name, list, Sl_Anchor(list))
        end for
        lead.Append(Sl_RowOrder(m.shelves, m.view.myOrder))
        m.shelves = lead
        ' Following a name can yield completed events without a team or league row.
        if m.view.follow.names.Count() > 0 then Sports_Add("past", L("Finalizados"), groups[2])
    else
        sport = ""
        head = ""
        events = m.view.events
        if m.mode = "sport" then sport = m.sport
        if m.mode = "league"
            events = Sl_Followed(events, m.league)
            head = Sports_LeagueName(m.league) + "  ·  "
        end if
        groups = Sl_Sections(events, sport, now)
        Sports_Add("live", head + L("Partidos en vivo"), groups[0])
        Sports_Add("pre", head + L("Próximos eventos"), groups[1])
        Sports_Add("post", head + L("Finalizados"), groups[2])
        tiles = []
        if m.mode = "league"
            if Bool_Of(Sports_HasTable(m.league), false) then tiles.Push({ id: "__table__", name: L("Tabla") })
            tiles.Push({ id: "__back__", name: L("Todos los eventos") })
            Sports_AddTiles(Sports_LeagueName(m.league), tiles)
        else
            for each lg in m.view.leagues
                if sport = "" or lg.sport = sport then tiles.Push(lg)
            end for
            tiles.Push({ id: "__all__", name: L("Todas las ligas") })
            Sports_AddTiles(L("Ligas"), tiles)
        end if
    end if
    m.rowAt = 0
    m.rowFirst = 0
    if not keep then return
    m.rowAt = Sl_Index(oldRow, m.shelves.Count() + Sports_HasFollowRow())
    found = -1
    preferred = -1
    for i = 0 to m.shelves.Count() - 1
        current = m.shelves[i]
        for each prior in old
            if current.id = prior.id
                current.first = prior.first
                prev = prior.events[prior.at].id
                for k = 0 to current.events.Count() - 1
                    if current.events[k].id = prev then current.at = k
                end for
                exit for
            end if
        end for
        if active <> ""
            for k = 0 to current.events.Count() - 1
                if current.events[k].id = active
                    if found < 0 then found = i
                    if old[oldRow].id = current.id then preferred = i
                    if found = i or preferred = i then current.at = k
                    exit for
                end if
            end for
        end if
    end for
    if oldRow = old.Count() and m.mode = "my" and m.zone = "rows"
        m.rowAt = m.shelves.Count()
    else if preferred >= 0
        m.rowAt = preferred
    else if found >= 0
        m.rowAt = found
    end if
end sub

function Sports_HasTable(id as string) as boolean
    for each lg in m.view.leagues
        if lg.id = id then return lg.table
    end for
    return false
end function

function Sports_HasFollowRow() as integer
    if m.mode = "my" then return 1
    return 0
end function

function Sports_At() as dynamic
    if m.rowAt >= m.shelves.Count() then return invalid
    r = m.shelves[m.rowAt]
    if r.kind = "tiles" then return invalid
    return r.events[r.at]
end function

function Sports_IsPage() as boolean
    return m.mode = "tables" or m.mode = "nets"
end function

sub Sports_ButtonText(b as object, text as string)
    if b.label.text = text then return
    b.label.text = text
    b.tw = Int(b.label.boundingRect().width)
    if b.tw < 10 then b.tw = Len(text) * 13
    if b.tw > 310 then b.tw = 310
    b.label.width = b.tw
end sub

sub Sports_PaintBar(focused as boolean)
    total = m.view.sports.Count()
    m.barAt = Sl_Index(m.barAt, total + 7)
    modes = ["my", "all", "nets"]
    x = 0
    ' Every name shows if there's room; sports need at least four discs.
    named = m.fixed[0].tw + m.fixed[1].tw + m.fixed[2].tw < 640
    for i = 0 to 2
        b = m.fixed[i]
        b.g.translation = [x, 0]
        x = x + Mui_PaintButton(b, m.mode = modes[i], focused and m.barAt = i, named) + 14
    end for
    right = 1556
    for i = 3 to 0 step -1
        b = m.utils[i]
        if i = 1
            text = L("Ocultar marcadores")
            icon = "pkg:/images/ic_unwatched.png"
            if m.view.hide
                text = L("Mostrar marcadores")
                icon = "pkg:/images/ic_watched.png"
            end if
            Sports_ButtonText(b, text)
            b.icon.uri = icon
        end if
        right = right - Mui_PaintButton(b, i = 0 and m.mode = "tables", focused and m.barAt = total + 3 + i)
        b.g.translation = [right, 0]
        right = right - 15
    end for
    sportAt = m.barAt - 3
    if not focused or sportAt < 0 or sportAt >= total
        sportAt = Sports_SportAt(m.sport)
        if sportAt < 0 then sportAt = m.sportFirst
    end if
    ' Reserve room for a named button plus four discs; narrow locales can fit six.
    m.sportFirst = Sl_First(m.sportFirst, sportAt, total, 5)
    count = 0
    for i = 0 to m.sportButtons.Count() - 1
        b = m.sportButtons[i]
        b.g.visible = false
        at = m.sportFirst + i
        if at < total and count = i
            item = m.view.sports[at]
            Sports_ButtonText(b, item.label)
            b.icon.uri = item.icon
            w = Mui_PaintButton(b, m.mode = "sport" and m.sport = item.id, focused and at + 3 = m.barAt)
            if x + w <= right
                b.g.translation = [x, 0]
                b.g.visible = true
                count = count + 1
                x = x + w + 14
            end if
        end if
    end for
end sub

sub Sports_Paint()
    if m.view = invalid then return
    focus = m.top.hasFocus()
    my = m.mode = "my"
    page = Sports_IsPage()
    Sports_PaintBar(focus and m.zone = "bar")
    m.notice.text = m.view.note
    m.dates.visible = not my and not page
    m.preview.visible = not my and not page
    m.rows.visible = not page
    m.foot.visible = not page
    m.tables.visible = m.mode = "tables"
    m.nets.visible = m.mode = "nets"
    m.tables.active = focus and m.zone = "page" and m.mode = "tables"
    m.nets.active = focus and m.zone = "page" and m.mode = "nets"
    if page
        m.hero.visible = false
        return
    end if
    step0 = 358
    m.rows.translation = [148, 226]
    m.rows.clippingRect = [-8, -4, 1186, 808]
    if my
        step0 = 312
        m.rows.translation = [148, 412]
        m.rows.clippingRect = [-8, -4, 1780, 622]
    end if
    for i = 0 to 5
        p = m.dateNodes[i]
        day = m.view.days[i]
        p.lb.text = day.label
        fill = Mui_Color("card")
        p.lb.color = Mui_Color("white")
        if day.offset = m.view.offset
            fill = Mui_Color("accent")
            p.lb.color = Ui_Ink(fill)
        end if
        Mui_PaintBox(p, fill, focus and m.zone = "dates" and day.offset = m.dateOffset)
    end for
    count = m.shelves.Count()
    m.rowFirst = Sl_First(m.rowFirst, m.rowAt, count + Sports_HasFollowRow(), 2)
    window = 3
    shown = 4
    if my
        window = 5
        shown = m.pool[0].cards.Count()
    end if
    m.tiles.g.visible = false
    for i = 0 to m.pool.Count() - 1
        slot = m.pool[i]
        r = m.rowFirst + i
        slot.g.visible = r < count
        if slot.g.visible and m.shelves[r].kind = "tiles"
            slot.g.visible = false
            Sports_PaintTiles(m.shelves[r], i * step0, focus and m.zone = "rows" and m.rowAt = r)
        else if slot.g.visible
            shelf = m.shelves[r]
            slot.g.translation = [0, i * step0]
            slot.title.text = shelf.title
            Sports_PaintLast(slot, shelf)
            shelf.first = Sl_First(shelf.first, shelf.at, shelf.events.Count(), window)
            for j = 0 to slot.cards.Count() - 1
                c = slot.cards[j]
                k = shelf.first + j
                c.g.visible = j < shown and k < shelf.events.Count()
                if c.g.visible
                    ev = shelf.events[k]
                    if c.id <> ev.id or c.rev <> m.rev then Sports_PaintCard(c, ev)
                    Mui_PaintBox(c.art, c.fill, focus and m.zone = "rows" and m.rowAt = r and shelf.at = k)
                end if
            end for
        end if
    end for
    m.followMore.g.visible = my and count >= m.rowFirst and count < m.rowFirst + 3
    m.followMore.g.translation = [6, (count - m.rowFirst) * step0 + 20]
    Mui_PaintBox(m.followMore, Mui_Color("raised"), focus and m.zone = "rows" and m.rowAt = count)
    none = count = 0 or m.shelves[0].kind = "tiles"
    m.status.visible = none
    m.status.translation = [0, 200]
    if none and count > 0 then m.status.translation = [0, 190]
    m.status.text = m.view.message
    if none and m.status.text = "" then m.status.text = L("No hay partidos este día en tus ligas.")
    if my and not m.view.hasFollows then m.status.text = L("Sigue equipos y ligas para crear Mis deportes")
    Sports_PaintPreview()
end sub

' The last result, beside a followed team's name.
sub Sports_PaintLast(slot as object, shelf as object)
    slot.last.g.visible = false
    if Left(shelf.id, 5) <> "team:" then return
    last = invalid
    for each ev in shelf.events
        if ev.state = "post" then last = ev
    end for
    if last = invalid or last.away = invalid or last.home = invalid then return
    a = last.away
    b = last.home
    if Sp_HomeFirst(last.sport)
        a = last.home
        b = last.away
    end if
    text = a.abbr + " " + a.score + " - " + b.score + " " + b.abbr
    if m.view.hide or a.score = "" or b.score = "" then text = a.abbr + " - " + b.abbr
    slot.title.width = 0
    x = Int(slot.title.boundingRect().width)
    slot.title.width = 700
    if x > 700 or x < 10 then x = 700
    Sports_FitChip(slot.last, text, 360)
    slot.last.g.translation = [x + 26, 8]
    Mui_PaintBox(slot.last, Mui_Color("raised"), false)
    slot.last.g.visible = true
end sub

sub Sports_PaintTiles(shelf as object, y as integer, focused as boolean)
    m.tiles.g.visible = true
    m.tiles.g.translation = [0, y]
    m.tiles.title.text = shelf.title
    shelf.first = Sl_First(shelf.first, shelf.at, shelf.events.Count(), 4)
    for j = 0 to m.tiles.list.Count() - 1
        t = m.tiles.list[j]
        k = shelf.first + j
        t.g.visible = k < shelf.events.Count() and j < 5
        if t.g.visible
            lg = shelf.events[k]
            fill = Mui_Color("card")
            c = Str_Of(Sa_Look(lg.id).c)
            if Len(c) = 6 then fill = "0x" + UCase(c) + "FF"
            uri = Sa_Mark(lg.id, 100)
            if t.logo.uri <> uri then t.logo.uri = uri
            t.text.visible = uri = ""
            t.text.text = lg.name
            Mui_PaintBox(t, fill, focused and shelf.at = k)
        end if
    end for
end sub

function Sports_TitleOf(ev as object) as string
    if ev.away = invalid or ev.home = invalid then return ev.title
    if Sp_HomeFirst(ev.sport) then return ev.home.name + " " + L("vs") + " " + ev.away.name
    return L("{visitante} en {local}").Replace("{visitante}", ev.away.name).Replace("{local}", ev.home.name)
end function

function Sports_StatusOf(ev as object, detailed as boolean) as string
    if ev.state = "live"
        if detailed and not m.view.hide and ev.status <> "" then return ev.status
        return L("EN VIVO")
    end if
    if ev.state = "pre" then return Sa_Time(ev.a)
    if ev.state = "post"
        if not m.view.hide and ev.away <> invalid and ev.home <> invalid and ev.away.score <> "" and ev.home.score <> ""
            if Sp_HomeFirst(ev.sport) then return ev.home.score + " - " + ev.away.score
            return ev.away.score + " - " + ev.home.score
        end if
        if not detailed then return Sa_Time(ev.a)
        return L("Final")
    end if
    return ev.status
end function

function Sports_ChannelHint(ev as object, broadcast as boolean) as string
    hits = m.view.found[ev.id]
    if hits <> invalid and hits.Count() > 0
        s = Str_Shown(hits[0].n)
        if hits.Count() > 1 then s = s + "  +" + (hits.Count() - 1).ToStr()
        return s
    end if
    if broadcast and ev.tv.Count() > 0 then return ev.tv[0]
    return ""
end function

sub Sports_PaintCard(c as object, ev as object)
    c.id = ev.id
    c.rev = m.rev
    c.title.text = Sports_TitleOf(ev)
    mark = Sa_Mark(ev.lg, 32)
    if c.mark.uri <> mark then c.mark.uri = mark
    c.league.text = ""
    if mark = "" then c.league.text = ev.short
    Sports_FitChip(c.badge, Sports_StatusOf(ev, false), 122)
    c.badge.lb.color = Mui_Color("white")
    if ev.state = "live" then c.badge.lb.color = Mui_Color("live")
    Mui_PaintBox(c.badge, "0x17171BFF", false)
    a = ev.away
    b = ev.home
    if Sp_HomeFirst(ev.sport)
        a = ev.home
        b = ev.away
    end if
    c.fill = Sa_PaintDuo(c.duo, a, b, ev.lg)
    Sa_PaintCrest(c.a, a)
    Sa_PaintCrest(c.b, b)
    c.body.visible = a = invalid and b = invalid
    if c.body.visible then c.body.text = ev.title
    date = ""
    if ev.a < m.view.dayStart or ev.a >= m.view.dayEnd then date = Sports_DateOf(ev.a)
    hits = m.view.found[ev.id]
    channel = ""
    extra = ""
    if hits <> invalid and hits.Count() > 0
        channel = Str_Shown(hits[0].n)
        if hits.Count() > 1 then extra = "+" + (hits.Count() - 1).ToStr()
    end if
    ' Date, channel and count, centered together; the channel is cut first.
    dw = 0
    mw = 0
    c.date.width = 0
    c.date.text = date
    if date <> "" then dw = Int(c.date.boundingRect().width) + 10
    c.more.text = extra
    if extra <> "" then mw = 10 + Len(extra) * 12
    cw = 0
    c.pill.g.visible = channel <> ""
    if channel <> "" then cw = Sports_FitChip(c.pill, channel, 302 - dw - mw)
    x = Int((302 - dw - cw - mw) / 2)
    c.date.translation = [x, 214]
    c.pill.g.translation = [x + dw, 214]
    Mui_PaintBox(c.pill, Mui_Color("raised"), false)
    c.more.translation = [x + dw + cw + 10, 214]
end sub

function Sports_DateOf(t as integer) as string
    d = CreateObject("roDateTime")
    d.FromSeconds(t)
    d.ToLocalTime()
    parts = Fmt_Date(d.GetYear().ToStr() + "-" + d.GetMonth().ToStr() + "-" + d.GetDayOfMonth().ToStr()).Split(" ")
    return Sl_Weekday(d.GetDayOfWeek()) + " " + parts[0] + " " + parts[1]
end function

sub Sports_PaintPreview()
    ev = Sports_At()
    if ev = invalid or (m.mode = "my" and m.zone <> "rows") then ev = Sports_Lead()
    id = ""
    if ev <> invalid then id = ev.id
    my = m.mode = "my"
    m.hero.visible = my and ev <> invalid
    m.sideScore.plate.g.visible = ev <> invalid
    if m.previewRev = m.rev and m.previewId = id and m.previewMode = m.mode then return
    m.previewMode = m.mode
    m.previewRev = m.rev
    m.previewId = id
    if ev = invalid
        m.sideTitle.text = ""
        m.sideHint.text = ""
        m.sideMini.g.visible = false
        return
    end if
    a = ev.away
    b = ev.home
    if Sp_HomeFirst(ev.sport)
        a = ev.home
        b = ev.away
    end if
    score = L("vs")
    if ev.state = "pre"
        score = Sa_Time(ev.a)
    else if not m.view.hide and a <> invalid and b <> invalid and a.score <> "" and b.score <> ""
        score = a.score + " - " + b.score
    end if
    if my then band = m.spotlight else band = m.sideScore
    mini = invalid
    if not m.view.hide and type(m.top.tables) = "roAssociativeArray"
        ids = {}
        for each t in m.view.follow.teams
            if t.lg = ev.lg then ids[t.id] = true
        end for
        mini = Stb_Mini(m.top.tables[ev.lg], ev, ids)
    end if
    if my
        ' No table: the game takes the whole width.
        w = 1700
        size = "wide"
        if mini <> invalid
            w = 1128
            size = "hero"
        end if
        if band.w <> w
            band.w = w
            Mui_SizeBox(band.plate, w, 242)
            for each layer in ["b", "s"]
                band.duo[layer].uri = "pkg:/images/duo_" + size + "_" + layer + ".png"
                band.duo[layer].width = w
            end for
            for each lb in [band.name, band.note, band.hint]
                lb.width = w - 548
            end for
        end if
        Sports_PaintMini(m.heroMini, mini)
    else
        Sports_PaintMini(m.sideMini, mini)
    end if
    Mui_PaintBox(band.plate, Sa_PaintDuo(band.duo, a, b, ev.lg), false)
    Sa_PaintCrest(band.a, a)
    Sa_PaintCrest(band.b, b)
    band.score.text = score
    state = Sports_StatusOf(ev, true)
    if ev.state = "live" and state <> L("EN VIVO") then state = L("EN VIVO") + " · " + state
    if ev.state = "pre"
        state = ""
        if my and (ev.a < m.view.dayStart or ev.a >= m.view.dayEnd) then state = Sports_DateOf(ev.a)
        if my and state = "" then state = L("Hoy")
    end if
    if ev.state = "post" then state = L("Final")
    band.state.color = Mui_Color("white")
    if ev.state = "live" then band.state.color = Mui_Color("live")
    band.state.text = state
    lw = Sports_FitChip(band.league, ev.short, 240)
    Mui_PaintBox(band.league, "0x101014FF", false)
    hits = m.view.found[ev.id]
    hint = ""
    if ev.tv.Count() > 0 then hint = ev.tv.Join(", ")
    if hits <> invalid and hits.Count() > 0
        if my
            hint = L("En {n}").Replace("{n}", Str_Shown(hits[0].n))
            if hits.Count() > 1 then hint = hint + "  ·  " + L("+{n} más").Replace("{n}", (hits.Count() - 1).ToStr())
        else if hits.Count() = 1
            hint = L("En {n}").Replace("{n}", Str_Shown(hits[0].n))
        else
            hint = L("En {n} de tus canales").Replace("{n}", hits.Count().ToStr())
        end if
    end if
    if band.hero
        band.state.width = 0
        sw = Int(band.state.boundingRect().width)
        band.league.g.translation = [524 + sw + 16, 34]
        if sw < 4 then band.league.g.translation = [524, 34]
        band.name.text = Sports_TitleOf(ev)
        band.note.text = Str_Of(ev.note)
        if band.note.text = "" then band.note.text = Sports_LeagueName(ev.lg)
        band.hint.text = hint
    else
        band.league.g.translation = [Int((499 - lw) / 2), 112]
        m.sideTitle.text = Sports_TitleOf(ev)
        m.sideHint.text = hint
    end if
    m.settle.control = "stop"
    m.settle.control = "start"
end sub

' The highlight has rested on a game: get its league's table if it isn't here yet.
sub Sports_Settled()
    if m.view = invalid or m.view.hide or not m.top.visible then return
    ev = Sports_At()
    if ev = invalid or (m.mode = "my" and m.zone <> "rows") then ev = Sports_Lead()
    if ev = invalid or ev.home = invalid then return
    if type(m.top.tables) = "roAssociativeArray" and m.top.tables[ev.lg] <> invalid then return
    m.top.event = { action: "table", id: ev.lg }
end sub

sub Sports_Held()
    m.holding = false
    ev = Sports_At()
    if ev <> invalid and m.zone = "rows" then m.top.event = { action: "watch", id: ev.id }
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not m.buildReady
        if press and (key = "left" or key = "back")
            m.top.event = { action: "nav" }
            return true
        end if
        return false
    end if
    if m.view = invalid then return false
    if not press
        if key <> "OK" or not m.holding then return false
        m.holding = false
        m.hold.control = "stop"
        ev = Sports_At()
        if ev <> invalid then m.top.event = { action: "game", id: ev.id }
        return true
    end if
    m.global.setField("uiAct", "SportsScreen.onKeyEvent")
    if m.global.hasField("activity") then m.global.activity = true
    if key = "options" and not (m.zone = "page" and Sports_IsPage())
        id = ""
        ev = Sports_At()
        if m.zone = "rows" and ev <> invalid then id = ev.id
        m.top.event = { action: "options", id: id }
        return true
    else if key = "back"
        if m.mode = "league"
            m.mode = m.back
            m.rev = m.rev + 1
            Sports_Shelves(false)
            m.zone = "rows"
            m.rowAt = m.shelves.Count() - 1
            for i = 0 to m.shelves[m.rowAt].events.Count() - 1
                if m.shelves[m.rowAt].events[i].id = m.league then m.shelves[m.rowAt].at = i
            end for
            Sports_Paint()
            return true
        end if
        if m.mode = "my" and m.zone = "rows" and m.rowAt < m.shelves.Count()
            s = m.shelves[m.rowAt]
            if s.at < s.anchor
                s.at = s.anchor
                Sports_Paint()
                return true
            end if
        end if
        m.top.event = { action: "nav" }
        return true
    end if
    if m.zone = "page" and Sports_IsPage()
        child = m.nets
        if m.mode = "tables" then child = m.tables
        child.edge = ""
        child.key = key
        if child.edge = "up" then m.zone = "bar"
        if child.edge = "left" then m.top.event = { action: "nav" }
        Sports_Paint()
        return true
    end if
    if key = "replay" and m.mode <> "my" and not Sports_IsPage()
        m.zone = "dates"
    else if m.zone = "bar"
        Sports_BarKey(key)
    else if m.zone = "dates"
        Sports_DateKey(key)
    else
        Sports_RowKey(key)
    end if
    Sports_Paint()
    return true
end function

sub Sports_BarKey(key as string)
    total = m.view.sports.Count()
    if key = "left"
        if m.barAt = 0 then m.top.event = { action: "nav" } else m.barAt = m.barAt - 1
    else if key = "right"
        m.barAt = Sl_Index(m.barAt + 1, total + 7)
    else if key = "down"
        if Sports_IsPage()
            m.zone = "page"
        else if m.mode <> "my"
            m.zone = "dates"
        else
            m.zone = "rows"
        end if
    else if key = "OK"
        if m.barAt > total + 3
            actions = ["hide", "follow", "options"]
            m.top.event = { action: actions[m.barAt - total - 4] }
            return
        end if
        if m.barAt = 0
            m.mode = "my"
        else if m.barAt = 1
            m.mode = "all"
        else if m.barAt = 2
            m.mode = "nets"
            m.top.event = { action: "networks" }
        else if m.barAt = total + 3
            Sports_OpenTables("")
        else
            m.mode = "sport"
            m.sport = m.view.sports[m.barAt - 3].id
        end if
        m.rev = m.rev + 1
        Sports_Shelves(false)
    end if
end sub

sub Sports_DateKey(key as string)
    if key = "up"
        m.zone = "bar"
    else if key = "down" and m.shelves.Count() > 0
        m.zone = "rows"
    else if key = "left" or key = "right" or key = "rewind" or key = "fastforward"
        by = 1
        if key = "left" then by = -1
        if key = "rewind" then by = -6
        if key = "fastforward" then by = 6
        target = m.dateOffset + by
        if target < m.view.from then target = m.view.from
        if target > m.view.upto then target = m.view.upto
        m.dateOffset = target
        if target < m.view.days[0].offset or target > m.view.days[5].offset then m.top.event = { action: "dates", offset: target }
    else if key = "OK"
        if m.dateOffset <> m.view.offset
            m.top.event = { action: "day", offset: m.dateOffset }
        else if m.shelves.Count() > 0
            m.zone = "rows"
        else
            m.top.event = { action: "refresh" }
        end if
    end if
end sub

sub Sports_RowKey(key as string)
    count = m.shelves.Count()
    if key = "up"
        if m.rowAt > 0 then m.rowAt = m.rowAt - 1 else m.zone = "bar"
    else if key = "down"
        m.rowAt = Sl_Index(m.rowAt + 1, count + Sports_HasFollowRow())
    else if m.rowAt < count
        s = m.shelves[m.rowAt]
        if key = "left" then s.at = Sl_Index(s.at - 1, s.events.Count())
        if key = "right" then s.at = Sl_Index(s.at + 1, s.events.Count())
        if key = "rewind" then s.at = Sl_Index(s.at - 5, s.events.Count())
        if key = "fastforward" then s.at = Sl_Index(s.at + 5, s.events.Count())
        if s.kind = "tiles"
            if key = "OK" then Sports_Tiled(s.events[s.at].id)
        else if key = "OK"
            m.holding = true
            m.hold.control = "stop"
            m.hold.control = "start"
        else if key = "play"
            m.top.event = { action: "watch", id: s.events[s.at].id }
        end if
    else if key = "OK" and m.mode = "my"
        m.top.event = { action: "follow" }
    end if
end sub

sub Sports_OpenTables(league as string)
    m.mode = "tables"
    list = []
    seen = {}
    for each t in m.view.follow.teams
        seen[t.lg] = true
    end for
    for each lg in m.view.followedLeagues
        seen[lg.id] = true
    end for
    ' Followed ones first.
    for each wanted in [true, false]
        for each lg in m.view.leagues
            if lg.table and seen.DoesExist(lg.id) = wanted then list.Push(lg)
        end for
    end for
    if league = "" and list.Count() > 0 then league = list[0].id
    m.tables.leagues = { list: list, id: league }
    if league <> "" then m.top.event = { action: "table", id: league }
end sub

sub Sports_Tiled(id as string)
    if id = "__all__"
        m.top.event = { action: "leagues" }
    else if id = "__table__"
        m.zone = "page"
        Sports_OpenTables(m.league)
        m.barAt = m.view.sports.Count() + 3
    else if id = "__back__"
        m.mode = "all"
        m.rev = m.rev + 1
        Sports_Shelves(false)
        m.zone = "dates"
    else
        m.back = m.mode
        m.league = id
        m.mode = "league"
        m.rev = m.rev + 1
        Sports_Shelves(false)
        m.zone = "rows"
    end if
end sub
