sub init()
    m.title = m.top.findNode("title")
    m.note = m.top.findNode("note")
    m.days = m.top.findNode("days")
    m.rows = m.top.findNode("rows")
    m.status = m.top.findNode("status")
    m.title.font.size = 38
    m.note.font.size = 26
    m.status.font.size = 30
    m.title.text = L("Deportes")
    m.zone = "list"
    m.sel = 0
    m.first = 0
    m.nRows = 7
    m.events = []
    m.found = {}
    m.selId = ""
    m.top.observeField("focusedChild", "Sports_Paint")
end sub

function Sports_Label(parent as object, x as integer, y as integer, w as integer, h as integer, size as integer, bold as boolean) as object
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

function Sports_Logo(parent as object, y as integer) as object
    p = parent.createChild("Poster")
    p.translation = [300, y]
    p.width = 40
    p.height = 40
    p.loadWidth = 80
    p.loadHeight = 80
    p.loadDisplayMode = "scaleToFit"
    return p
end function

sub Sports_Build()
    m.slots = []
    for i = 0 to m.nRows - 1
        g = m.rows.createChild("Group")
        g.translation = [0, i * 122]
        bg = g.createChild("Poster")
        bg.uri = "pkg:/images/card.9.png"
        bg.width = 1660
        bg.height = 112
        s = { g: g, bg: bg }
        s.league = Sports_Label(g, 28, 14, 250, 40, 27, true)
        s.time = Sports_Label(g, 28, 56, 262, 40, 25, false)
        s.star = g.createChild("Poster")
        s.star.uri = "pkg:/images/ic_star.png"
        s.star.blendColor = "0xFFC94DFF"
        s.star.translation = [226, 20]
        s.star.width = 28
        s.star.height = 28
        s.logo1 = Sports_Logo(g, 12)
        s.logo2 = Sports_Logo(g, 60)
        s.name1 = Sports_Label(g, 356, 10, 560, 44, 30, true)
        s.name2 = Sports_Label(g, 356, 58, 560, 44, 30, true)
        s.score1 = Sports_Label(g, 930, 10, 130, 44, 32, true)
        s.score2 = Sports_Label(g, 930, 58, 130, 44, 32, true)
        s.score1.horizAlign = "right"
        s.score2.horizAlign = "right"
        s.chan = Sports_Label(g, 1110, 14, 520, 40, 27, true)
        s.more = Sports_Label(g, 1110, 56, 520, 40, 25, false)
        m.slots.Push(s)
    end for
    m.dayNodes = []
    for i = 0 to 5
        g = m.days.createChild("Group")
        g.translation = [i * 210, 0]
        bg = g.createChild("Poster")
        bg.uri = "pkg:/images/pill.9.png"
        bg.width = 198
        bg.height = 56
        lb = Sports_Label(g, 0, 0, 198, 56, 26, true)
        lb.horizAlign = "center"
        m.dayNodes.Push({ bg: bg, lb: lb })
    end for
end sub

sub onView()
    v = m.top.view
    if v = invalid then return
    if m.slots = invalid then Sports_Build()
    m.view = v
    m.events = v.events
    m.found = v.found
    m.sel = 0
    for i = 0 to m.events.Count() - 1
        if m.events[i].id = m.selId then m.sel = i
    end for
    Sports_Paint()
end sub

function Sports_Clock(t as integer) as string
    d = CreateObject("roDateTime")
    d.FromSeconds(t)
    d.ToLocalTime()
    return Fmt_Clock(d)
end function

function Sports_DayOf(t as integer) as string
    d = CreateObject("roDateTime")
    d.FromSeconds(t)
    d.ToLocalTime()
    parts = Fmt_Date(d.GetYear().ToStr() + "-" + d.GetMonth().ToStr() + "-" + d.GetDayOfMonth().ToStr()).Split(" ")
    return parts[0] + " " + parts[1]
end function

' The game chosen in the list, "" while on the days.
function Sports_At() as string
    if m.zone = "days" or m.events.Count() = 0 then return ""
    return m.events[m.sel].id
end function

sub Sports_Paint()
    if m.view = invalid then return
    focused = m.top.hasFocus()
    onDays = m.zone = "days" or m.events.Count() = 0
    for i = 0 to m.dayNodes.Count() - 1
        n = m.dayNodes[i]
        d = m.view.days[i]
        n.lb.text = d.label
        on = d.offset = m.view.offset
        if on and focused and onDays
            n.bg.blendColor = "0xFFFFFFFF"
            n.lb.color = "0x0C0C0FFF"
        else if on
            n.bg.blendColor = "0x34343FFF"
            n.lb.color = "0xFFFFFFFF"
        else
            n.bg.blendColor = "0x17171DFF"
            n.lb.color = "0xA9A9B8FF"
        end if
    end for
    m.note.text = m.view.note
    m.status.text = m.view.message
    if m.sel > m.events.Count() - 1 then m.sel = m.events.Count() - 1
    if m.sel < 0 then m.sel = 0
    if m.sel < m.first then m.first = m.sel
    if m.sel > m.first + m.nRows - 1 then m.first = m.sel - m.nRows + 1
    if m.first > 0 and m.first + m.nRows > m.events.Count() then m.first = m.events.Count() - m.nRows
    if m.first < 0 then m.first = 0
    for i = 0 to m.nRows - 1
        s = m.slots[i]
        at = m.first + i
        s.g.visible = at < m.events.Count()
        if s.g.visible then Sports_Row(s, m.events[at], focused and not onDays and at = m.sel)
    end for
end sub

sub Sports_Row(s as object, ev as object, on as boolean)
    main = "0xFFFFFFFF"
    soft = "0xA9A9B8FF"
    s.bg.blendColor = "0x17171DFF"
    if on
        main = "0x0C0C0FFF"
        soft = "0x4A4A55FF"
        s.bg.blendColor = "0xFFFFFFFF"
    end if
    s.league.text = ev.short
    s.league.color = main
    s.star.visible = Bool_Of(ev.mine, false)
    s.time.color = soft
    if ev.state = "live"
        s.time.text = L("EN VIVO")
        if ev.status <> "" and not m.view.hide then s.time.text = ev.status
        s.time.color = "0xE53935FF"
    else if ev.state = "pre"
        s.time.text = Sports_Clock(ev.a)
        if Bool_Of(ev.later, false) then s.time.text = Sports_DayOf(ev.a) + "  ·  " + s.time.text
    else
        s.time.text = ev.status
        if s.time.text = "" or (m.view.hide and ev.state = "post") then s.time.text = L("Final")
    end if
    two = ev.away <> invalid and ev.home <> invalid
    s.logo1.visible = two
    s.logo2.visible = two
    s.score1.text = ""
    s.score2.text = ""
    x = 300
    if two
        x = 356
        a = ev.away
        b = ev.home
        if Sp_HomeFirst(ev.sport)
            a = ev.home
            b = ev.away
        end if
        s.logo1.uri = Sports_Small(a.logo, on)
        s.logo2.uri = Sports_Small(b.logo, on)
        s.name1.text = a.name
        s.name2.text = b.name
        s.name1.color = main
        s.name2.color = main
        if not m.view.hide
            s.score1.text = a.score
            s.score2.text = b.score
            if ev.state = "post" and (a.win or b.win)
                if not a.win then s.name1.color = soft
                if not b.win then s.name2.color = soft
            end if
        end if
        s.score1.color = s.name1.color
        s.score2.color = s.name2.color
    else
        s.name1.text = ev.title
        s.name2.text = ev.note
        s.name1.color = main
        s.name2.color = soft
    end if
    s.name1.translation = [x, 10]
    s.name2.translation = [x, 58]
    list = m.found[ev.id]
    s.chan.color = main
    s.more.color = soft
    s.chan.text = ""
    s.more.text = ""
    if list <> invalid and list.Count() > 0
        s.chan.text = Str_Shown(list[0].n)
        if list.Count() > 1 then s.more.text = L("y {n} más").Replace("{n}", (list.Count() - 1).ToStr())
    else if ev.tv.Count() > 0
        s.chan.text = ev.tv[0]
        s.chan.color = soft
        if ev.state <> "post" and m.view.matched and not Bool_Of(ev.later, false) then s.more.text = L("No está en tus canales")
    end if
end sub

' ESPN can send a small copy of a logo, which saves memory. The big American
' leagues also have logos drawn for dark backgrounds.
function Sports_Small(uri as string, light as boolean) as string
    at = Instr(1, uri, "a.espncdn.com/i/")
    if at = 0 then return uri
    if not light and Sp_Rx("/teamlogos/(nfl|nba|wnba|mlb|nhl|ncaa)/500/").IsMatch(uri) then uri = uri.Replace("/500/", "/500-dark/")
    return "https://a.espncdn.com/combiner/i?img=/i/" + Mid(uri, at + 16) + "&w=80&h=80"
end function

function onKeyEvent(key as string, press as boolean) as boolean
    m.global.setField("uiAct", "SportsScreen.onKeyEvent")
    if not press or m.view = invalid then return false
    if m.global.hasField("activity") then m.global.activity = true
    if key = "options"
        m.top.event = { action: "options", id: Sports_At() }
        return true
    end if
    if key = "back"
        m.top.event = { action: "nav" }
        return true
    end if
    if m.zone = "days" or m.events.Count() = 0
        if key = "left" or key = "right" or key = "rewind" or key = "fastforward"
            by = 1
            if key = "left" then by = -1
            if key = "rewind" then by = -7
            if key = "fastforward" then by = 7
            offset = m.view.offset + by
            if key = "rewind" and offset < m.view.from then offset = m.view.from
            if offset > m.view.upto then offset = m.view.upto
            if offset < m.view.from
                m.top.event = { action: "nav" }
            else if offset <> m.view.offset
                m.selId = ""
                m.top.event = { action: "day", offset: offset }
            end if
        else if key = "down" and m.events.Count() > 0
            m.zone = "list"
            Sports_Paint()
        else if key = "OK"
            m.top.event = { action: "refresh" }
        end if
        return key <> "up"
    end if
    if key = "left"
        m.top.event = { action: "nav" }
    else if key = "up" and m.sel = 0
        m.zone = "days"
        Sports_Paint()
    else if key = "up" or key = "down" or key = "rewind" or key = "fastforward"
        by = 1
        if key = "up" then by = -1
        if key = "rewind" then by = -m.nRows
        if key = "fastforward" then by = m.nRows
        m.sel = m.sel + by
        if m.sel > m.events.Count() - 1 then m.sel = m.events.Count() - 1
        if m.sel < 0 then m.sel = 0
        m.selId = m.events[m.sel].id
        Sports_Paint()
    else if (key = "OK" or key = "play") and m.events.Count() > 0
        m.selId = m.events[m.sel].id
        m.top.event = { action: "game", id: m.selId }
    else
        return false
    end if
    return true
end function
