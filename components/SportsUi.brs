' The Sports page in the main scene: loads scores, finds channels and opens them.

sub Sports_Setup()
    m.sportsPage = m.top.findNode("sportsPage")
    if m.sportsPage = invalid then return
    if not Live_On()
        m.sportsPage.getParent().removeChild(m.sportsPage)
        m.sportsPage = invalid
        return
    end if
    m.nav.sports = true
    m.sportsDay = 0
    m.sportsData = { events: [], found: {}, day: 0, failed: 0, loaded: false, matched: false, matchAt: 0 }
    m.sportsPage.observeField("event", "onSportsEvent")
    m.sportsTimer = CreateObject("roSGNode", "Timer")
    m.sportsTimer.repeat = false
    m.sportsTimer.observeField("fire", "onSportsTimer")
end sub

sub Sports_ShowPage(visible as boolean)
    if m.sportsPage = invalid then return
    m.sportsPage.visible = visible
    if visible
        Sports_Load(false)
    else
        m.sportsTimer.control = "stop"
    end if
    Sports_GameShow(visible)
end sub

sub Sports_Load(fresh as boolean)
    now = CreateObject("roDateTime").AsSeconds()
    day = Sp_DayStart(m.sportsDay, now)
    d = m.sportsData
    pid = Iptv_Pid()
    if fresh or d.day <> day or d.pid <> pid then m.sportsData = { events: [], found: {}, day: day, pid: pid, failed: 0, loaded: false, matched: false, matchAt: 0 }
    d = m.sportsData
    m.sportsTimer.control = "stop"
    if m.sportsTask <> invalid
        m.sportsTask.unobserveField("result")
        m.sportsTask.control = "STOP"
    end if
    leagues = Sp_Picked(Iptv_Store("Sports"))
    Sports_View()
    if leagues.Count() = 0 then return
    m.sportsTask = CreateObject("roSGNode", "SportsTask")
    m.sportsTask.params = { leagues: leagues, day: day, match: now - d.matchAt > 600 }
    m.sportsTask.observeField("result", "onSportsResult")
    m.sportsTask.control = "RUN"
end sub

sub onSportsResult(event as object)
    m.lastAct = "onSportsResult"
    r = event.getData()
    d = m.sportsData
    if r = invalid or r.day <> d.day then return
    if r.kind = "scores"
        ' Keep the last scores if the feed can't be reached.
        if r.events.Count() > 0 or r.failed = 0 or not d.loaded then d.events = r.events
        d.failed = r.failed
        d.loaded = true
        soon = 600
        now = CreateObject("roDateTime").AsSeconds()
        for each ev in d.events
            if ev.state = "live" or (ev.state = "pre" and Abs(ev.a - now) < 900) then soon = 45
        end for
        if m.page = "sports"
            m.sportsTimer.duration = soon
            m.sportsTimer.control = "start"
        end if
    else
        d.found = r.found
        d.matched = true
        d.matchAt = CreateObject("roDateTime").AsSeconds()
    end if
    Sports_View()
end sub

sub onSportsTimer()
    m.lastAct = "onSportsTimer"
    if m.page = "sports" and not m.player.visible and m.gamePage = invalid then Sports_Load(false)
end sub

sub Sports_View()
    d = m.sportsData
    saved = Iptv_Store("Sports")
    now = CreateObject("roDateTime").AsSeconds()
    days = []
    for i = -1 to 4
        at = Sp_DayStart(i, now) + 43200
        text = Catch_Time("Y-m-d", at, invalid)
        if i = -1
            text = L("Ayer")
        else if i = 0
            text = L("Hoy")
        else if i = 1
            text = L("Mañana")
        else
            parts = Fmt_Date(text).Split(" ")
            text = parts[0] + " " + parts[1]
        end if
        days.Push({ offset: i, label: text })
    end for
    events = d.events
    if Bool_Of(saved.mine, false) and d.matched
        events = []
        for each ev in d.events
            if d.found.DoesExist(ev.id) then events.Push(ev)
        end for
    end if
    message = ""
    if Sp_Picked(saved).Count() = 0
        message = L("Presiona * para elegir tus ligas.")
    else if not d.loaded
        message = L("Cargando...")
    else if d.events.Count() > 0 and events.Count() = 0
        message = L("Ninguno de los partidos de este día está en tus canales.")
    else if d.events.Count() = 0
        if d.failed > 0 then message = L("No se pudieron cargar los resultados. Presiona OK para reintentar.") else message = L("No hay partidos este día en tus ligas.")
    end if
    note = L("* Ligas y opciones")
    if d.loaded and d.events.Count() > 0 and not d.matched then note = L("Buscando en tus canales...")
    m.sportsPage.view = { events: events, found: d.found, days: days, offset: m.sportsDay, message: message, note: note, hide: Bool_Of(saved.hide, false), matched: d.matched }
    Sports_GameView()
end sub

sub onSportsEvent()
    m.lastAct = "onSportsEvent"
    ev = m.sportsPage.event
    if ev = invalid then return
    if ev.action = "nav"
        focusNav()
    else if ev.action = "day"
        m.sportsDay = ev.offset
        Sports_Load(false)
    else if ev.action = "refresh"
        Sports_Load(true)
    else if ev.action = "options"
        Sports_OptionsSheet()
    else if ev.action = "game"
        for each game in m.sportsData.events
            if game.id = ev.id then Sports_OpenGame(game)
        end for
    end if
end sub

function Sports_Title(game as object) as string
    if game.away = invalid or game.home = invalid then return game.title
    if Sp_HomeFirst(game.sport) then return game.home.name + " - " + game.away.name
    return game.away.name + " @ " + game.home.name
end function

sub Sports_GameSheet(game as object)
    list = m.sportsData.found[game.id]
    if list = invalid then list = []
    now = CreateObject("roDateTime").AsSeconds()
    items = []
    if game.state <> "pre"
        n = 0
        for i = 0 to list.Count() - 1
            pr = Sports_Show(game, list[i])
            if n < 3 and Catch_Can(Catch_Unpack(list[i].cu, list[i].u), pr.a, now)
                items.Push({ id: "r:" + i.ToStr(), label: L("Ver desde el principio") + "  ·  " + list[i].n })
                n = n + 1
            end if
        end for
    end if
    if game.state <> "post"
        for i = 0 to list.Count() - 1
            items.Push({ id: "c:" + i.ToStr(), label: list[i].n })
        end for
    end if
    sub1 = game.short + "  ·  " + Live_ClockAt(game.a)
    if game.tv.Count() > 0 then sub1 = sub1 + "  ·  " + game.tv[0]
    if items.Count() = 0
        if not m.sportsData.matched
            sub1 = sub1 + Chr(10) + L("Buscando en tus canales...")
        else
            sub1 = sub1 + Chr(10) + L("No encontramos este evento en tus canales.")
        end if
    end if
    items.Push({ id: "close", label: L("Cerrar") })
    Sheet_Open({ title: Sports_Title(game), subtitle: sub1, items: items }, "sportsGame", { game: game, list: list })
end sub

' The show to replay: the one in the guide, or the game's own time.
function Sports_Show(game as object, c as object) as object
    pr = { a: c.a, b: c.b, t: Sports_Title(game) }
    if pr.a = 0
        pr.a = game.a - 600
        pr.b = game.b + 1800
    end if
    return pr
end function

sub Sports_OptionsSheet()
    saved = Iptv_Store("Sports")
    items = [{ id: "leagues", label: L("Elegir ligas") }]
    items.Push({ id: "mine", label: L("Solo los que están en mis canales"), checked: Bool_Of(saved.mine, false) })
    items.Push({ id: "hide", label: L("Ocultar marcadores"), checked: Bool_Of(saved.hide, false) })
    items.Push({ id: "refresh", label: L("Actualizar") })
    items.Push({ id: "close", label: L("Cerrar") })
    Sheet_Open({ title: L("Deportes"), items: items }, "sportsOpts", {})
end sub

function Sports_SportName(sport as string) as string
    names = { AMERICAN_FOOTBALL: L("Fútbol americano"), BASKETBALL: L("Básquetbol"), HOCKEY: "Hockey", BASEBALL: L("Béisbol"), FOOTBALL: L("Fútbol"), RUGBY: "Rugby", FIGHTING: L("Peleas"), RACING: L("Carreras"), GOLF: "Golf", TENNIS: L("Tenis"), CRICKET: "Cricket", AUSSIE_RULES: L("Fútbol australiano"), VOLLEYBALL: L("Vóleibol"), LACROSSE: "Lacrosse" }
    if names.DoesExist(sport) then return names[sport]
    return L("Otros")
end function

sub Sports_SportsSheet(focus as integer)
    picked = Sp_Picked(Iptv_Store("Sports"))
    counts = {}
    order = []
    for each lg in Sp_Data().leagues
        if not counts.DoesExist(lg.sport)
            counts[lg.sport] = 0
            order.Push(lg.sport)
        end if
        for each id in picked
            if id = lg.id then counts[lg.sport] = counts[lg.sport] + 1
        end for
    end for
    items = []
    for each sport in order
        label = Sports_SportName(sport)
        if counts[sport] > 0 then label = label + "  (" + counts[sport].ToStr() + ")"
        items.Push({ id: sport, label: label })
    end for
    items.Push({ id: "close", label: L("Listo") })
    Sheet_Open({ title: L("Elegir ligas"), items: items, focus: focus, leftAction: "back" }, "sportsPick", { order: order })
end sub

sub Sports_LeagueSheet(sport as string, focus as integer)
    picked = {}
    for each id in Sp_Picked(Iptv_Store("Sports"))
        picked[id] = true
    end for
    items = []
    for each lg in Sp_Data().leagues
        if lg.sport = sport then items.Push({ id: lg.id, label: lg.name, checked: picked.DoesExist(lg.id) })
    end for
    items.Push({ id: "__back__", label: L("Volver") })
    Sheet_Open({ title: Sports_SportName(sport), items: items, focus: focus, leftAction: "back" }, "sportsLeague", { sport: sport, items: items })
end sub

function Sports_Sheet(handler as string, choice as string, data as dynamic) as boolean
    if Left(handler, 6) <> "sports" then return false
    if handler = "sportsGame"
        kind = Left(choice, 2)
        if kind = "c:" or kind = "r:"
            c = data.list[Mid(choice, 3).ToInt()]
            if kind = "c:"
                m.sportsBack = true
                m.area = "page"
                showPage("live")
                m.livePage.command = { action: "play", key: c.k }
                return true
            end if
            focusCurrent()
            Catch_Start({ cu: c.cu, url: c.u, id: c.e, key: c.k, name: c.n, logo: "", shift: ToInt(Iptv_Prefs().epgShift, 0) * 60 }, Sports_Show(data.game, c))
            return true
        end if
    else if handler = "sportsOpts"
        if choice = "leagues"
            Sports_SportsSheet(0)
            return true
        else if choice = "hide" or choice = "mine"
            saved = Iptv_Store("Sports")
            saved[choice] = not Bool_Of(saved[choice], false)
            Iptv_SaveStore("Sports", saved)
            Sports_View()
        else if choice = "refresh"
            Sports_Load(true)
        end if
    else if handler = "sportsPick"
        if choice = "__back__"
            Sports_OptionsSheet()
            Sports_Load(true)
            return true
        end if
        for each sport in data.order
            if sport = choice
                Sports_LeagueSheet(sport, 0)
                return true
            end if
        end for
        Sports_Load(true)
    else if handler = "sportsLeague"
        if choice = "__back__"
            Sports_SportsSheet(0)
            return true
        end if
        for i = 0 to data.items.Count() - 1
            if data.items[i].id = choice
                saved = Iptv_Store("Sports")
                keep = []
                had = false
                for each id in Sp_Picked(saved)
                    if id = choice then had = true else keep.Push(id)
                end for
                if not had then keep.Push(choice)
                saved.leagues = keep
                Iptv_SaveStore("Sports", saved)
                Sports_LeagueSheet(data.sport, i)
                return true
            end if
        end for
        Sports_Load(true)
    end if
    focusCurrent()
    return true
end function

' Called when the live player closes: true if it was opened from Sports.
function Sports_Return() as boolean
    if not Bool_Of(m.sportsBack, false) then return false
    m.sportsBack = false
    if m.page <> "live" then return false
    m.livePage.command = { action: "stop" }
    m.area = "page"
    showPage("sports")
    return true
end function
