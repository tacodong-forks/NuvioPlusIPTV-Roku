' Upcoming episodes and movies as a list. The day is on the left, once per day.

sub init()
    m.title = m.top.findNode("title")
    m.note = m.top.findNode("note")
    m.rows = m.top.findNode("rows")
    m.status = m.top.findNode("status")
    m.title.font.size = 38
    m.note.font.size = 26
    m.status.font.size = 30
    m.title.text = L("Calendario")
    m.status.text = L("Cargando...")
    m.nRows = 7
    m.sel = 0
    m.first = 0
    m.list = []
    m.selKey = ""
    m.top.observeField("focusedChild", "Cal_Paint")
end sub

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

sub Cal_Build()
    m.slots = []
    for i = 0 to m.nRows - 1
        g = m.rows.createChild("Group")
        g.translation = [0, i * 130]
        s = { g: g }
        s.day = Cal_Label(g, 0, 16, 240, 44, 30, true)
        s.date = Cal_Label(g, 0, 60, 240, 36, 25, false)
        s.date.color = "0xA9A9B8FF"
        bg = g.createChild("Poster")
        bg.uri = "pkg:/images/card.9.png"
        bg.translation = [250, 0]
        bg.width = 1410
        bg.height = 120
        s.bg = bg
        p = g.createChild("Poster")
        p.translation = [264, 9]
        p.width = 68
        p.height = 102
        p.loadWidth = 68
        p.loadHeight = 102
        p.loadDisplayMode = "scaleToZoom"
        s.pic = p
        s.name = Cal_Label(g, 356, 14, 960, 46, 31, true)
        s.what = Cal_Label(g, 356, 62, 960, 40, 26, false)
        s.time = Cal_Label(g, 1330, 14, 300, 46, 28, true)
        s.more = Cal_Label(g, 1330, 62, 300, 40, 25, false)
        s.time.horizAlign = "right"
        s.more.horizAlign = "right"
        m.slots.Push(s)
    end for
end sub

function Cal_Key(e as object) as string
    return e.id + "|" + e.day.ToStr() + "|" + e.s.ToStr() + "|" + e.e.ToStr() + e.g
end function

sub onView()
    v = m.top.view
    if v = invalid then return
    if m.slots = invalid then Cal_Build()
    m.view = v
    m.list = v.entries
    ' More titles can arrive above the chosen one while the page is loading.
    m.sel = 0
    if m.selKey <> ""
        for i = 0 to m.list.Count() - 1
            if Cal_Key(m.list[i]) = m.selKey then m.sel = i
        end for
    end if
    m.note.text = L("* Actualizar")
    if v.left > 0 then m.note.text = L("Buscando fechas... Faltan {n}").Replace("{n}", v.left.ToStr())
    m.status.text = ""
    if m.list.Count() = 0
        if v.left > 0
            m.status.text = L("Cargando...")
        else if v.titles = 0
            m.status.text = L("Agrega series y películas a Mi lista, o empieza a ver una serie, y aquí verás cuándo salen.")
        else if v.failed > 0
            m.status.text = L("No se pudieron cargar las fechas. Presiona * para reintentar.")
        else
            m.status.text = L("No hay estrenos próximos de tus series y películas.")
        end if
    end if
    Cal_Paint()
end sub

function Cal_DayName(day as integer) as string
    names = [L("jueves"), L("viernes"), L("sábado"), L("domingo"), L("lunes"), L("martes"), L("miércoles")]
    if day = m.view.today then return L("Hoy")
    if day = m.view.today + 1 then return L("Mañana")
    name = names[day mod 7]
    return UCase(Left(name, 1)) + Mid(name, 2)
end function

sub Cal_Paint()
    if m.view = invalid then return
    on = m.top.hasFocus()
    n = m.list.Count()
    if m.sel > n - 1 then m.sel = n - 1
    if m.sel < 0 then m.sel = 0
    if m.sel < m.first then m.first = m.sel
    if m.sel > m.first + m.nRows - 1 then m.first = m.sel - m.nRows + 1
    if m.first + m.nRows > n then m.first = n - m.nRows
    if m.first < 0 then m.first = 0
    for i = 0 to m.nRows - 1
        s = m.slots[i]
        at = m.first + i
        s.g.visible = at < n
        if at < n
            e = m.list[at]
            isNew = i = 0
            if not isNew then isNew = m.list[at - 1].day <> e.day
            s.day.visible = isNew
            s.date.visible = isNew
            if isNew
                s.day.text = Cal_DayName(e.day)
                parts = Fmt_Date(Cal_DayIso(e.day)).Split(" ")
                s.date.text = parts[0] + " " + parts[1]
            end if
            Cal_Row(s, e, on and at = m.sel)
        end if
    end for
end sub

sub Cal_Row(s as object, e as object, on as boolean)
    main = "0xFFFFFFFF"
    soft = "0xA9A9B8FF"
    s.bg.blendColor = "0x17171DFF"
    if on
        main = "0x0C0C0FFF"
        soft = "0x4A4A55FF"
        s.bg.blendColor = "0xFFFFFFFF"
    end if
    pic = Img_Sized(e.poster, "w154")
    if s.pic.uri <> pic then s.pic.uri = pic
    s.name.text = e.name
    s.name.color = main
    s.what.color = soft
    s.time.color = main
    s.more.color = soft
    s.time.text = ""
    s.more.text = ""
    if e.kind = "movie"
        s.what.text = L("Película")
        tags = { t: L("En cines"), h: L("Para ver en casa"), b: L("En disco"), r: L("Estreno") }
        if tags.DoesExist(e.g) then s.more.text = tags[e.g]
        return
    end if
    code = L("T{s} E{e}").Replace("{s}", e.s.ToStr()).Replace("{e}", e.e.ToStr())
    if e.to > e.e
        s.what.text = code + "-" + e.to.ToStr() + "  ·  " + L("{n} episodios").Replace("{n}", (e.to - e.e + 1).ToStr())
    else if e.t <> ""
        s.what.text = code + "  ·  " + e.t
    else
        s.what.text = code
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

function onKeyEvent(key as string, press as boolean) as boolean
    m.global.setField("uiAct", "CalendarScreen.onKeyEvent")
    if not press then return false
    if m.global.hasField("activity") then m.global.activity = true
    if key = "options"
        m.top.event = { action: "refresh" }
    else if key = "back" or key = "left"
        m.top.event = { action: "nav" }
    else if m.list.Count() = 0
        return false
    else if key = "up" or key = "down" or key = "rewind" or key = "fastforward"
        by = 1
        if key = "up" then by = -1
        if key = "rewind" then by = -m.nRows
        if key = "fastforward" then by = m.nRows
        m.sel = m.sel + by
        if m.sel > m.list.Count() - 1 then m.sel = m.list.Count() - 1
        if m.sel < 0 then m.sel = 0
        m.selKey = Cal_Key(m.list[m.sel])
        Cal_Paint()
    else if key = "OK" or key = "play"
        e = m.list[m.sel]
        m.selKey = Cal_Key(e)
        m.top.event = { action: "open", id: e.id, kind: e.kind, name: e.name, poster: e.poster }
    else
        return false
    end if
    return true
end function
