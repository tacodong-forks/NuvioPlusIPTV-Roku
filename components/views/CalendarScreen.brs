function Cal_Label(parent as object, x as integer, y as integer, w as integer, h as integer, size as integer, bold as boolean) as object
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

sub Cal_Row(s as object, e as object, on as boolean)
    main = "0xFFFFFFFF"
    soft = "0xB0B0B0FF"
    fill = Mui_Color("card")
    if on then fill = Mui_Color("focus")
    Mui_PaintBox(s.frame, fill, on)
    pic = Img_Sized(e.poster, "w154")
    if s.pic.uri <> pic then s.pic.uri = pic
    Cjk_Text(s.name, e.name)
    s.name.color = main
    s.what.color = soft
    s.time.color = main
    s.more.color = soft
    s.time.text = ""
    s.more.text = ""
    if e.kind = "movie"
        Cjk_Text(s.what, L("Película"))
        tags = { t: L("En cines"), h: L("Para ver en casa"), b: L("En disco"), r: L("Estreno") }
        if tags.DoesExist(e.g) then s.more.text = tags[e.g]
        return
    end if
    code = L("T{s} E{e}").Replace("{s}", e.s.ToStr()).Replace("{e}", e.e.ToStr())
    if e.to > e.e
        Cjk_Text(s.what, code + "-" + e.to.ToStr() + "  ·  " + L("{n} episodios").Replace("{n}", (e.to - e.e + 1).ToStr()))
    else if e.t <> ""
        Cjk_Text(s.what, code + "  ·  " + e.t)
    else
        Cjk_Text(s.what, code)
    end if
    if e.at > 0
        dt = CreateObject("roDateTime")
        dt.FromSeconds(e.at)
        dt.ToLocalTime()
        s.time.text = Fmt_Clock(dt)
    end if
    if e.seen
        s.more.text = L("Visto")
    else if e.e = 1 and e.s = 1
        s.more.text = L("Estreno")
    else if e.e = 1 and e.s > 1
        s.more.text = L("Nueva temporada")
    end if
end sub

sub init()
    m.title = m.top.findNode("title")
    m.note = m.top.findNode("note")
    m.rows = m.top.findNode("rows")
    m.days = m.top.findNode("days")
    m.panel = m.top.findNode("panel")
    m.chrome = m.top.findNode("monthChrome")
    m.title.font.size = 40
    m.note.font.size = 23
    m.title.text = L("Calendario")
    m.note.text = L("Cargando...")
    dt = CreateObject("roDateTime")
    m.today = Cal_LocalDay(dt.AsSeconds())
    m.day = m.today
    m.month = BrowseMonth_Start(m.today, 0)
    m.mode = 1
    m.zone = "header"
    m.modeCursor = 1
    m.navCursor = 1
    m.panelSel = 0
    m.sel = 0
    m.first = 0
    m.list = []
    m.byDay = {}
    m.selKey = ""
    m.firstWeekday = 1
    locale = CreateObject("roDeviceInfo").GetCurrentLocale()
    if locale = "en_US" or locale = "pt_BR" or locale = "es_MX" then m.firstWeekday = 0
    bar = m.top.findNode("modeBar")
    m.modeButtons = [Mui_Button(bar, "pkg:/images/ic_calendar.png", L("Mes")), Mui_Button(bar, "pkg:/images/ic_episodes.png", L("Agenda")), Mui_Button(bar, "pkg:/images/ic_tools.png", L("Actualizar"))]
    m.previous = Cal_Chip(m.chrome, 0, 0, 51, 51, "‹")
    m.monthLabel = Cal_Label(m.chrome, 64, 0, 252, 51, 30, true)
    m.monthLabel.horizAlign = "center"
    m.next = Cal_Chip(m.chrome, 329, 0, 51, 51, "›")
    m.todayChip = Cal_Chip(m.chrome, 398, 0, 150, 51, L("Hoy"))
    weekdays = [L("domingo"), L("lunes"), L("martes"), L("miércoles"), L("jueves"), L("viernes"), L("sábado")]
    for i = 0 to 6
        lb = Cal_Label(m.chrome, i * 182, 75, 173, 39, 23, true)
        lb.color = "0xB0B0B0FF"
        lb.text = weekdays[(i + m.firstWeekday) mod 7]
        lb.horizAlign = "center"
    end for
    m.cells = []
    for i = 0 to 41
        c = Mui_Box(m.days, "pkg:/images/card.9.png")
        c.g.translation = [(i mod 7) * 182, Int(i / 7) * 123]
        Mui_SizeBox(c, 173, 114)
        c.dot = Cal_Chip(c.g, 10, 8, 32, 32, "")
        c.dot.label.font.size = 21
        c.arts = []
        for j = 0 to 2
            p = c.g.createChild("Poster")
            p.translation = [58 + j * 16, 44]
            p.width = 23
            p.height = 34
            p.loadWidth = 23
            p.loadHeight = 34
            p.loadDisplayMode = "scaleToZoom"
            c.arts.Push(p)
        end for
        m.cells.Push(c)
    end for
    m.panelTitle = Cal_Label(m.panel, 0, 0, 453, 51, 28, true)
    m.panelStatus = Cal_Label(m.panel, 0, 80, 453, 56, 24, false)
    m.panelStatus.color = "0xB0B0B0FF"
    m.jump = Cal_Chip(m.panel, 0, 146, 440, 51, "")
    m.panelRows = []
    m.agendaRows = []
    for i = 0 to 6
        m.panelRows.Push(Cal_MakeRow(m.panel, i, true))
    end for
    for i = 0 to 7
        m.agendaRows.Push(Cal_MakeRow(m.rows, i, false))
    end for
    m.agendaStatus = Cal_Label(m.rows, 0, 72, 1732, 110, 27, false)
    m.agendaStatus.wrap = true
    m.agendaStatus.maxLines = 3
    m.agendaStatus.color = "0xB0B0B0FF"
    m.top.observeField("focusedChild", "Cal_Paint")
    Cal_Paint()
end sub

function Cal_Chip(parent as object, x as integer, y as integer, w as integer, h as integer, text as string) as object
    btn = Mui_Box(parent, "pkg:/images/pill60.9.png")
    btn.g.translation = [x, y]
    Mui_SizeBox(btn, w, h)
    btn.label = Cal_Label(btn.g, 0, 0, w, h, 24, true)
    btn.label.horizAlign = "center"
    btn.label.text = text
    return btn
end function

function Cal_MakeRow(parent as object, index as integer, panel as boolean) as object
    g = parent.createChild("Group")
    x = 118
    w = 1610
    textWidth = 1040
    if panel
        x = 0
        w = 449
        textWidth = 346
    end if
    g.translation = [0, index * 110 + 6]
    if panel then g.translation = [0, index * 110 + 66]
    s = { g: g, frame: Mui_Box(g, "pkg:/images/card.9.png") }
    s.frame.g.translation = [x, 0]
    Mui_SizeBox(s.frame, w, 102)
    s.day = Cal_Label(g, 0, 10, 112, 36, 25, true)
    s.date = Cal_Label(g, 0, 49, 112, 32, 21, false)
    s.date.color = "0xB0B0B0FF"
    p = g.createChild("Poster")
    p.translation = [x + 14, 11]
    p.width = 57
    p.height = 79
    p.loadWidth = 57
    p.loadHeight = 79
    p.loadDisplayMode = "scaleToZoom"
    s.pic = p
    s.name = Cal_Label(g, x + 89, 7, textWidth, 39, 26, true)
    s.what = Cal_Label(g, x + 89, 46, textWidth, 32, 22, false)
    s.time = Cal_Label(g, x + w - 285, 7, 267, 39, 24, true)
    s.more = Cal_Label(g, x + w - 285, 49, 267, 32, 22, false)
    s.time.horizAlign = "right"
    s.more.horizAlign = "right"
    if panel
        s.time.visible = false
        s.more.horizAlign = "left"
        s.more.translation = [x + 89, 73]
        s.more.height = 26
        s.more.font.size = 18
    end if
    return s
end function

function Cal_Key(e as object) as string
    return e.id + "|" + e.day.ToStr() + "|" + e.s.ToStr() + "|" + e.e.ToStr() + e.g
end function

sub onView()
    v = m.top.view
    if v = invalid then return
    m.view = v
    m.list = v.entries
    if v.today > 0 and v.today <> m.today
        m.today = v.today
        m.day = m.today
        m.month = BrowseMonth_Start(m.today, 0)
    end if
    m.sel = 0
    m.byDay = {}
    for i = 0 to m.list.Count() - 1
        e = m.list[i]
        k = e.day.ToStr()
        if not m.byDay.DoesExist(k) then m.byDay[k] = []
        m.byDay[k].Push(e)
        if Cal_Key(e) = m.selKey then m.sel = i
    end for
    Cal_Paint()
end sub

function Cal_Status() as string
    if m.view = invalid then return L("Cargando...")
    if m.view.left > 0 then return L("Buscando fechas... Faltan {n}").Replace("{n}", m.view.left.ToStr())
    if m.view.failed > 0 and m.list.Count() = 0 then return L("No se pudieron cargar las fechas. Presiona * para reintentar.")
    return ""
end function

sub Cal_Paint()
    if m.modeButtons = invalid then return
    status = Cal_Status()
    m.note.text = status
    focused = m.top.hasFocus()
    x = 0
    for i = 0 to m.modeButtons.Count() - 1
        b = m.modeButtons[i]
        b.g.translation = [x, 0]
        x = x + Mui_PaintButton(b, m.mode = i, focused and m.zone = "header" and m.modeCursor = i) + 14
    end for
    m.rows.visible = m.mode = 1
    m.chrome.visible = m.mode = 0
    m.days.visible = m.mode = 0
    m.panel.visible = m.mode = 0
    if m.mode = 0 then Cal_PaintMonth(focused) else Cal_PaintAgenda(focused, status)
end sub

sub Cal_PaintAgenda(focused as boolean, status as string)
    m.agendaStatus.visible = m.list.Count() = 0
    if status = ""
        status = L("No hay estrenos próximos de tus series y películas.") + Chr(10) + L("Agrega series y películas a Mi lista, o empieza a ver una serie, y aquí verás cuándo salen.")
    end if
    m.agendaStatus.text = status
    n = m.agendaRows.Count()
    if m.sel < m.first then m.first = m.sel
    if m.sel >= m.first + n then m.first = m.sel - n + 1
    for i = 0 to n - 1
        s = m.agendaRows[i]
        at = m.first + i
        s.g.visible = at < m.list.Count()
        if not s.g.visible then exit for
        e = m.list[at]
        firstDay = true
        if i > 0 then firstDay = e.day <> m.list[at - 1].day
        s.day.visible = firstDay
        s.date.visible = firstDay
        if firstDay
            parts = Fmt_Date(Cal_DayIso(e.day)).Split(" ")
            s.day.text = parts[0] + " " + parts[1]
            s.date.text = parts[2]
        end if
        Cal_Row(s, e, focused and m.zone = "agenda" and i + m.first = m.sel)
    end for
    for j = i + 1 to n - 1
        m.agendaRows[j].g.visible = false
    end for
end sub

sub Cal_PaintMonth(focused as boolean)
    m.grid = BrowseMonth_Grid(m.month, m.firstWeekday)
    bounds = BrowseMonth_Bounds(m.today, m.list)
    p = Fmt_Date(Cal_DayIso(m.month)).Split(" ")
    m.monthLabel.text = p[1] + " " + p[2]
    m.previous.g.opacity = 1.0
    m.next.g.opacity = 1.0
    if m.month <= bounds.first then m.previous.g.opacity = 0.35
    if m.month >= bounds.last then m.next.g.opacity = 0.35
    navButtons = [m.previous, m.next, m.todayChip]
    for i = 0 to 2
        b = navButtons[i]
        Mui_PaintBox(b, Mui_Color("card"), focused and m.zone = "nav" and m.navCursor = i)
    end for
    for i = 0 to m.cells.Count() - 1
        c = m.cells[i]
        c.g.visible = i < m.grid.count
        if c.g.visible
            day = m.grid.start + i
            fill = Mui_Color("card")
            if day = m.day then fill = Mui_Color("focus")
            Mui_PaintBox(c, fill, focused and m.zone = "days" and day = m.day)
            p = Cal_DayParts(day)
            c.dot.label.text = p.d.ToStr()
            c.dot.label.color = "0xFFFFFFFF"
            dot = fill
            if day = m.today
                dot = Mui_Color("accent")
                c.dot.label.color = Ui_Ink(dot)
            else if day < m.month or day >= m.grid.ending
                c.dot.label.color = "0x909090FF"
            end if
            Mui_PaintBox(c.dot, dot, false)
            entries = m.byDay[day.ToStr()]
            for j = 0 to 2
                pic = c.arts[j]
                pic.visible = entries <> invalid and j < entries.Count()
                if pic.visible
                    uri = Img_Sized(entries[j].poster, "w92")
                    if pic.uri <> uri then pic.uri = uri
                else if pic.uri <> ""
                    pic.uri = ""
                end if
            end for
        end if
    end for
    Cal_PaintPanel(focused)
end sub

sub Cal_PaintPanel(focused as boolean)
    m.panelTitle.text = Fmt_Date(Cal_DayIso(m.day))
    entries = m.byDay[m.day.ToStr()]
    if entries = invalid then entries = []
    m.panelStatus.visible = entries.Count() = 0
    m.panelStatus.text = L("No hay estrenos este día")
    if m.view = invalid or m.view.left > 0 then m.panelStatus.text = L("Cargando...")
    m.nextAiring = invalid
    if entries.Count() = 0
        for each entry in m.list
            if entry.day > m.day
                m.nextAiring = entry.day
                exit for
            end if
        end for
    end if
    m.jump.g.visible = m.nextAiring <> invalid
    if m.jump.g.visible then m.jump.label.text = L("Próximo: {date}").Replace("{date}", Fmt_Date(Cal_DayIso(m.nextAiring)))
    Mui_PaintBox(m.jump, Mui_Color("card"), focused and m.zone = "panel" and m.jump.g.visible)
    n = m.panelRows.Count()
    first = m.panelSel - n + 1
    if first < 0 then first = 0
    for i = 0 to n - 1
        s = m.panelRows[i]
        at = first + i
        s.g.visible = at < entries.Count()
        s.day.visible = false
        s.date.visible = false
        if s.g.visible then Cal_Row(s, entries[at], focused and m.zone = "panel" and at = m.panelSel)
    end for
end sub

sub Cal_Open(e as object)
    m.selKey = Cal_Key(e)
    m.top.event = { action: "open", id: e.id, kind: e.kind, name: e.name, poster: e.poster }
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    if m.global.hasField("activity") then m.global.activity = true
    if key = "options"
        item = invalid
        if m.zone = "agenda" and m.sel < m.list.Count() then item = m.list[m.sel]
        if m.zone = "panel"
            entries = m.byDay[m.day.ToStr()]
            if entries <> invalid and m.panelSel < entries.Count() then item = entries[m.panelSel]
        end if
        m.top.event = { action: "options", item: item }
    else if key = "back"
        if m.zone = "header"
            m.top.event = { action: "nav" }
        else
            m.zone = "header"
            m.modeCursor = m.mode
        end if
    else if m.zone = "header"
        if key = "left" and m.modeCursor = 0
            m.top.event = { action: "nav" }
        else if key = "left"
            m.modeCursor = m.modeCursor - 1
        else if key = "right" and m.modeCursor < 2
            m.modeCursor = m.modeCursor + 1
        else if key = "OK" and m.modeCursor = 2
            m.top.event = { action: "refresh" }
        else if key = "OK" or key = "down"
            if key = "OK" then m.mode = m.modeCursor
            if m.mode = 0 then m.zone = "days" else if m.list.Count() > 0 then m.zone = "agenda"
        else
            return false
        end if
    else if m.zone = "agenda"
        if key = "OK" or key = "play"
            if m.sel < m.list.Count() then Cal_Open(m.list[m.sel])
        else if key = "up" and m.sel = 0
            m.zone = "header"
        else if key = "left"
            m.zone = "header"
        else if key = "up" or key = "down" or key = "rewind" or key = "fastforward"
            delta = 1
            if key = "up" then delta = -1
            if key = "rewind" then delta = -8
            if key = "fastforward" then delta = 8
            m.sel = m.sel + delta
            if m.sel >= m.list.Count() then m.sel = m.list.Count() - 1
            if m.sel < 0 then m.sel = 0
        else
            return false
        end if
    else
        if not Cal_MonthKey(key) then return false
    end if
    Cal_Paint()
    return true
end function

function Cal_MonthKey(key as string) as boolean
    if m.zone = "nav"
        if key = "up"
            m.zone = "header"
        else if key = "down"
            m.zone = "days"
        else if key = "left" and m.navCursor > 0
            m.navCursor = m.navCursor - 1
        else if key = "right" and m.navCursor < 2
            m.navCursor = m.navCursor + 1
        else if key = "OK"
            if m.navCursor = 2
                m.day = m.today
                m.month = BrowseMonth_Start(m.today, 0)
                m.zone = "days"
            else
                delta = -1
                if m.navCursor = 1 then delta = 1
                month = BrowseMonth_Start(m.month, delta)
                bounds = BrowseMonth_Bounds(m.today, m.list)
                if month >= bounds.first and month <= bounds.last
                    m.month = month
                    m.day = month
                    if month = BrowseMonth_Start(m.today, 0) then m.day = m.today
                end if
            end if
        else
            return false
        end if
    else if m.zone = "days"
        at = m.day - m.grid.start
        entries = m.byDay[m.day.ToStr()]
        if key = "up" and at < 7
            m.zone = "nav"
        else if key = "up"
            m.day = m.day - 7
        else if key = "down" and at + 7 < m.grid.count
            m.day = m.day + 7
        else if key = "left" and at mod 7 > 0
            m.day = m.day - 1
        else if key = "right" and at mod 7 < 6
            m.day = m.day + 1
        else if key = "OK" or key = "right"
            if entries <> invalid or m.nextAiring <> invalid
                m.panelSel = 0
                m.zone = "panel"
            end if
        else if key = "left"
            m.zone = "nav"
        else
            return false
        end if
    else if m.zone = "panel"
        entries = m.byDay[m.day.ToStr()]
        if key = "left"
            m.zone = "days"
        else if key = "up" and m.panelSel > 0
            m.panelSel = m.panelSel - 1
        else if key = "down" and entries <> invalid and m.panelSel < entries.Count() - 1
            m.panelSel = m.panelSel + 1
        else if key = "OK" or key = "play"
            if entries <> invalid and m.panelSel < entries.Count()
                Cal_Open(entries[m.panelSel])
            else if m.nextAiring <> invalid
                m.day = m.nextAiring
                m.month = BrowseMonth_Start(m.day, 0)
                m.zone = "days"
            end if
        else
            return false
        end if
    end if
    return true
end function
