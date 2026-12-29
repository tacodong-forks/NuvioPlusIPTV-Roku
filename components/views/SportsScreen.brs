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
    m.top.observeField("focusedChild", "Sports_Paint")
end sub

sub Sports_Build()
    m.fixed = [Mui_Button(m.toolbar, "pkg:/images/ic_star.png", L("Mis deportes"), 66), Mui_Button(m.toolbar, "pkg:/images/ic_calendar.png", L("Todos los eventos"), 66)]
    m.sportButtons = []
    for i = 0 to 5
        m.sportButtons.Push(Mui_Button(m.toolbar, "pkg:/images/ic_sports.png", "", 66))
    end for
    m.utils = [Mui_Button(m.toolbar, "pkg:/images/ic_unwatched.png", L("Ocultar marcadores"), 66), Mui_Button(m.toolbar, "pkg:/images/ic_add.png", L("Seguir"), 66), Mui_Button(m.toolbar, "pkg:/images/ic_tools.png", L("Ajustes de deportes"), 66)]
    m.clock = Sa_Label(m.toolbar, 1590, 0, 142, 66, 28, true, "right")
    m.notice = Sa_Label(m.toolbar, 1090, 67, 642, 32, 20, false, "right")
    m.notice.color = Mui_Color("dim")
    m.dateNodes = []
    for i = 0 to 5
        p = Sa_Chip(m.dates, 174, 60, 23)
        p.g.translation = [i * 188, 0]
        m.dateNodes.Push(p)
    end for
    m.pool = []
    for j = 0 to 2
        g = m.rows.createChild("Group")
        shelf = { g: g, title: Sa_Label(g, 0, 0, 1050, 48, 35, true), cards: [] }
        for i = 0 to 4
            c = Sports_Card(g)
            c.g.translation = [i * 329, 52]
            shelf.cards.Push(c)
        end for
        m.pool.Push(shelf)
    end for
    m.status = Sa_Label(m.rows, 0, 50, 1100, 90, 27, false, "center")
    m.status.wrap = true
    m.sideScore = Sports_Band(m.preview, 499, 157, 86, false)
    m.sideTitle = Sa_Label(m.preview, 0, 173, 499, 66, 29, true, "center")
    m.sideTitle.wrap = true
    m.sideHint = Sa_Label(m.preview, 10, 246, 479, 84, 23, false, "center")
    m.sideHint.wrap = true
    m.spotlight = Sports_Band(m.hero, 1732, 242, 100, true)
    m.followMore = Sa_Chip(m.rows, 302, 60, 26)
    m.followMore.lb.text = L("Seguir más")
    tick = m.top.findNode("clockTick")
    tick.observeField("fire", "Sports_Tick")
    m.top.observeField("visible", "Sports_Visible")
    Sports_Visible()
end sub

sub Sports_Visible()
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
    badge = Sa_Chip(art.g, 113, 29, 18)
    badge.g.translation = [10, 10]
    league = Sa_Label(art.g, 122, 10, 169, 29, 18, true, "right")
    paintA = art.g.createChild("Poster")
    paintB = art.g.createChild("Poster")
    for each tint in [paintA, paintB]
        tint.uri = "pkg:/images/card.9.png"
        tint.width = 141
        tint.height = 120
        tint.opacity = 0.44
    end for
    paintA.translation = [7, 40]
    paintB.translation = [154, 40]
    a = Sa_Crest(art.g, 34, 44, 96)
    b = Sa_Crest(art.g, 172, 44, 96)
    title = Sa_Label(g, 0, 176, 302, 33, 24, true, "center")
    note = Sa_Label(g, 0, 211, 302, 29, 20, false, "center")
    note.color = "0xB9B9B9FF"
    body = Sa_Label(art.g, 16, 48, 270, 98, 25, true, "center")
    body.wrap = true
    return { g: g, art: art, badge: badge, league: league, a: a, b: b, paintA: paintA, paintB: paintB, title: title, note: note, body: body, id: "", rev: -1 }
end function

function Sports_Band(parent as object, w as integer, h as integer, crest as integer, hero as boolean) as object
    plate = Mui_Box(parent, "pkg:/images/card.9.png")
    Mui_SizeBox(plate, w, h)
    Mui_PaintBox(plate, Mui_Color("card"), false)
    g = plate.g
    bw = w
    if hero then bw = 590
    a = Sa_Crest(g, 30, Int((h - crest) / 2), crest)
    b = Sa_Crest(g, bw - 30 - crest, Int((h - crest) / 2), crest)
    score = Sa_Label(g, crest + 32, Int(h / 2) - 34, bw - 2 * (crest + 32), 68, 46, true, "center")
    state = Sa_Label(g, crest + 32, Int(h / 2) - 60, bw - 2 * (crest + 32), 29, 20, true, "center")
    league = Sa_Label(g, crest + 32, Int(h / 2) + 31, bw - 2 * (crest + 32), 29, 19, true, "center")
    name = Sa_Label(g, 606, 78, 1086, 55, 34, true)
    hint = Sa_Label(g, 606, 136, 1086, 44, 24)
    name.visible = hero
    hint.visible = hero
    return { a: a, b: b, score: score, state: state, league: league, name: name, hint: hint }
end function

sub onView()
    v = m.top.view
    if v = invalid then return
    if m.pool = invalid then Sports_Build()
    oldOffset = v.offset
    if m.view <> invalid then oldOffset = m.view.offset
    m.view = v
    m.rev = ToInt(m.rev, 0) + 1
    if m.mode = ""
        m.mode = "all"
        if v.hasFollows then m.mode = "my"
        if m.mode = "all" then m.barAt = 1
    end if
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
            m.barAt = 2 + Sports_SportAt(m.sport)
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
    m.shelves.Push({ id: id, title: title, events: events, at: anchor, first: 0, anchor: anchor })
end sub

sub Sports_Shelves(keep as boolean)
    old = m.shelves
    oldRow = m.rowAt
    active = ""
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
        Sports_Add("today", L("En vivo y hoy"), today)
        Sports_Add("soon", L("Próximos eventos"), soon)
        for each t in m.view.follow.teams
            list = Sl_Followed(m.view.mine, t.lg, t.id)
            Sports_Add("team:" + Sf_TeamKey(t.lg, t.id), t.name, list, Sl_Anchor(list))
        end for
        for each lg in m.view.followedLeagues
            list = Sl_Followed(m.view.mine, lg.id)
            Sports_Add("league:" + lg.id, lg.name, list, Sl_Anchor(list))
        end for
        ' Following a name can yield completed events without a team or league row.
        if m.view.follow.names.Count() > 0 then Sports_Add("past", L("Finalizados"), groups[2])
    else
        sport = ""
        if m.mode = "sport" then sport = m.sport
        groups = Sl_Sections(m.view.events, sport, now)
        Sports_Add("live", L("Partidos en vivo"), groups[0])
        Sports_Add("pre", L("Próximos eventos"), groups[1])
        Sports_Add("post", L("Finalizados"), groups[2])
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

function Sports_HasFollowRow() as integer
    if m.mode = "my" then return 1
    return 0
end function

function Sports_At() as dynamic
    if m.rowAt >= m.shelves.Count() then return invalid
    r = m.shelves[m.rowAt]
    return r.events[r.at]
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
    m.barAt = Sl_Index(m.barAt, total + 5)
    x = 0
    for i = 0 to 1
        b = m.fixed[i]
        b.g.translation = [x, 0]
        selected = (i = 0 and m.mode = "my") or (i = 1 and m.mode = "all")
        x = x + Mui_PaintButton(b, selected, focused and m.barAt = i) + 14
    end for
    right = 1570
    for i = 2 to 0 step -1
        b = m.utils[i]
        if i = 0
            text = L("Ocultar marcadores")
            icon = "pkg:/images/ic_unwatched.png"
            if m.view.hide
                text = L("Mostrar marcadores")
                icon = "pkg:/images/ic_watched.png"
            end if
            Sports_ButtonText(b, text)
            b.icon.uri = icon
        end if
        right = right - Mui_PaintButton(b, false, focused and m.barAt = total + 2 + i)
        b.g.translation = [right, 0]
        right = right - 15
    end for
    sportAt = m.barAt - 2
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
            w = Mui_PaintButton(b, m.mode = "sport" and m.sport = item.id, focused and at + 2 = m.barAt)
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
    Sports_PaintBar(focus and m.zone = "bar")
    m.notice.text = m.view.note
    m.dates.visible = not my
    m.preview.visible = not my
    m.rows.translation = [148, 226]
    if my then m.rows.translation = [148, 417]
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
    visibleRows = 2
    if not my then visibleRows = 3
    m.rowFirst = Sl_First(m.rowFirst, m.rowAt, count + Sports_HasFollowRow(), visibleRows)
    window = 3
    if my then window = 5
    for i = 0 to m.pool.Count() - 1
        slot = m.pool[i]
        r = m.rowFirst + i
        slot.g.visible = r < count and i < visibleRows
        if slot.g.visible
            shelf = m.shelves[r]
            slot.g.translation = [0, i * 276]
            slot.title.text = shelf.title
            shelf.first = Sl_First(shelf.first, shelf.at, shelf.events.Count(), window)
            for j = 0 to slot.cards.Count() - 1
                c = slot.cards[j]
                k = shelf.first + j
                c.g.visible = j < window and k < shelf.events.Count()
                if c.g.visible
                    ev = shelf.events[k]
                    if c.id <> ev.id or c.rev <> m.rev then Sports_PaintCard(c, ev)
                    Mui_PaintBox(c.art, Mui_Color("card"), focus and m.zone = "rows" and m.rowAt = r and shelf.at = k)
                end if
            end for
        end if
    end for
    m.followMore.g.visible = my and count >= m.rowFirst and count < m.rowFirst + visibleRows
    m.followMore.g.translation = [0, (count - m.rowFirst) * 276 + 50]
    Mui_PaintBox(m.followMore, Mui_Color("raised"), focus and m.zone = "rows" and m.rowAt = count)
    m.status.visible = count = 0
    m.status.translation = [0, 118]
    m.status.text = m.view.message
    if my and not m.view.hasFollows then m.status.text = L("Sigue equipos y ligas para crear Mis deportes")
    Sports_PaintPreview()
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
    c.league.text = ev.short
    c.badge.lb.text = Sports_StatusOf(ev, false)
    fill = Mui_Color("sheer")
    if ev.state = "live" then fill = Mui_Color("liveBg")
    Mui_PaintBox(c.badge, fill, false)
    a = ev.away
    b = ev.home
    if Sp_HomeFirst(ev.sport)
        a = ev.home
        b = ev.away
    end if
    Sa_TeamTint(c.paintA, a)
    Sa_TeamTint(c.paintB, b)
    Sa_PaintCrest(c.a, a)
    Sa_PaintCrest(c.b, b)
    c.body.visible = a = invalid and b = invalid
    if c.body.visible then c.body.text = ev.title
    hint = Sports_ChannelHint(ev, false)
    if ev.a < m.view.dayStart or ev.a >= m.view.dayEnd
        d = CreateObject("roDateTime")
        d.FromSeconds(ev.a)
        d.ToLocalTime()
        parts = Fmt_Date(d.GetYear().ToStr() + "-" + d.GetMonth().ToStr() + "-" + d.GetDayOfMonth().ToStr()).Split(" ")
        dateText = parts[0] + " " + parts[1]
        if hint <> "" then hint = dateText + "  ·  " + hint else hint = dateText
    end if
    c.note.text = hint
end sub

sub Sports_PaintPreview()
    ev = Sports_At()
    if ev = invalid and m.shelves.Count() > 0 then ev = m.shelves[0].events[m.shelves[0].at]
    id = ""
    if ev <> invalid then id = ev.id
    m.hero.visible = m.mode = "my" and ev <> invalid
    m.sideScore.score.getParent().visible = ev <> invalid
    if m.previewRev = m.rev and m.previewId = id and m.previewMode = m.mode then return
    m.previewMode = m.mode
    m.previewRev = m.rev
    m.previewId = id
    if ev = invalid
        m.sideTitle.text = ""
        m.sideHint.text = ""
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
    if m.mode = "my" then band = m.spotlight else band = m.sideScore
    Sa_PaintCrest(band.a, a)
    Sa_PaintCrest(band.b, b)
    band.score.text = score
    band.state.text = Sports_StatusOf(ev, true)
    if ev.state = "pre" then band.state.text = ""
    if ev.state = "post" then band.state.text = L("Final")
    band.league.text = ev.short
    band.name.text = Sports_TitleOf(ev)
    band.hint.text = Sports_ChannelHint(ev, true)
    m.sideTitle.text = band.name.text
    m.sideHint.text = band.hint.text
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press or m.view = invalid then return false
    m.global.setField("uiAct", "SportsScreen.onKeyEvent")
    if m.global.hasField("activity") then m.global.activity = true
    if key = "options"
        id = ""
        ev = Sports_At()
        if m.zone = "rows" and ev <> invalid then id = ev.id
        m.top.event = { action: "options", id: id }
        return true
    else if key = "back"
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
    if key = "replay" and m.mode <> "my"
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
        m.barAt = Sl_Index(m.barAt + 1, total + 5)
    else if key = "down"
        if m.mode <> "my"
            m.zone = "dates"
        else
            m.zone = "rows"
        end if
    else if key = "OK"
        if m.barAt >= total + 2
            actions = ["hide", "follow", "options"]
            m.top.event = { action: actions[m.barAt - total - 2] }
            return
        end if
        if m.barAt = 0
            m.mode = "my"
        else if m.barAt = 1
            m.mode = "all"
        else
            m.mode = "sport"
            m.sport = m.view.sports[m.barAt - 2].id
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
        if key = "OK" or key = "play" then m.top.event = { action: "game", id: s.events[s.at].id }
    else if key = "OK" and m.mode = "my"
        m.top.event = { action: "follow" }
    end if
end sub
