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
    m.sportsFirst = -1
    m.sportsData = { events: [], found: {}, day: 0, failed: 0, loaded: false, matched: false, matchAt: 0 }
    m.sportsPage.observeField("event", "onSportsEvent")
    m.sportsTimer = CreateObject("roSGNode", "Timer")
    m.sportsTimer.repeat = false
    m.sportsTimer.observeField("fire", "onSportsTimer")
end sub

sub Sports_ShowPage(visible as boolean)
    if m.sportsPage = invalid then return
    Sf_PageEnd()
    m.sportsPage.visible = visible
    if visible
        Sports_Load(false)
    else
        m.sportsTimer.control = "stop"
    end if
    Sports_GameShow(visible)
end sub

' Shows a day, and loads it unless wait is on: then a moment later, so that
' going through the calendar doesn't load every day on the way.
sub Sports_Load(fresh as boolean, wait = false as boolean)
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
    Sf_LoadSoon()
    if leagues.Count() = 0 and Sf_Param() = invalid then return
    if wait
        m.sportsTimer.duration = 0.5
        m.sportsTimer.control = "start"
        return
    end if
    m.sportsTask = CreateObject("roSGNode", "SportsTask")
    m.sportsTask.params = { leagues: leagues, day: day, match: now - d.matchAt > 600, follow: Sf_Param(), soon: Sf_State().soon }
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
    else if r.kind = "waiting"
        ' Looked at again when the channels arrive (Sports_ChannelsIn).
        d.waiting = Live_Lists().Count() > 0
        d.matched = not d.waiting
    else
        d.waiting = false
        d.found = r.found
        d.matched = true
        d.matchAt = CreateObject("roDateTime").AsSeconds()
    end if
    Sports_View()
end sub

' The channels are in: look for the games again if it was too early before.
sub Sports_ChannelsIn()
    if m.sportsPage = invalid or not Bool_Of(m.sportsData.waiting, false) then return
    m.sportsData.waiting = false
    if m.page = "sports" then Sports_Load(false)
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
    dateFocus = ToInt(m.sportsDateFocus, m.sportsDay)
    if dateFocus < m.sportsFirst then m.sportsFirst = dateFocus
    if dateFocus > m.sportsFirst + 5 then m.sportsFirst = dateFocus - 5
    if m.sportsFirst < -7 then m.sportsFirst = -7
    if m.sportsFirst > 55 then m.sportsFirst = 55
    for i = m.sportsFirst to m.sportsFirst + 5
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
    follow = Sf_Get()
    today = Sp_DayStart(0, now)
    tomorrow = Sp_DayStart(1, now)
    if d.day = today and d.loaded then m.sportsToday = { pid: d.pid, events: d.events, day: today }
    mine = []
    if not Sf_Empty(follow) and m.sportsToday <> invalid and m.sportsToday.pid = d.pid and m.sportsToday.day = today
        for each game in m.sportsToday.events
            if Bool_Of(game.mine, false) then mine.Push(game)
        end for
    end if
    for each game in Sf_State().soon
        if game.a >= tomorrow and Bool_Of(game.mine, false) then mine.Push(game)
    end for
    followedLeagues = []
    for each id in follow.leagues
        lg = Sp_League(id)
        if lg <> invalid then followedLeagues.Push({ id: id, name: lg.name })
    end for
    if follow.only
        picks = []
        for each game in events
            if Bool_Of(game.mine, false) then picks.Push(game)
        end for
        events = picks
    end if
    sports = Sports_BarSports(saved, follow)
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
    message = Sf_Message(message, events)
    note = L("* Ligas y opciones")
    if d.loaded and d.events.Count() > 0 and not d.matched then note = L("Buscando en tus canales...")
    m.sportsPage.view = { events: events, found: d.found, days: days, offset: m.sportsDay, from: -7, upto: 60, message: message, note: note, hide: Bool_Of(saved.hide, false), matched: d.matched, hasFollows: not Sf_Empty(follow), follow: follow, followedLeagues: followedLeagues, mine: mine, sports: sports, dayStart: today, dayEnd: tomorrow }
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
        m.sportsDateFocus = ev.offset
        Sports_Load(false, true)
    else if ev.action = "dates"
        m.sportsDateFocus = ev.offset
        Sports_View()
    else if ev.action = "hide"
        saved = Iptv_Store("Sports")
        saved.hide = not Bool_Of(saved.hide, false)
        Iptv_SaveStore("Sports", saved)
        Sports_View()
    else if ev.action = "follow"
        Sf_OpenPage()
    else if ev.action = "refresh"
        Sports_Load(true)
    else if ev.action = "options"
        Sports_OptionsSheet(Str_Of(ev.id))
    else if ev.action = "game"
        if Sf_GoTo(ev.id) then return
        game = Sf_Game(ev.id)
        if game <> invalid then Sports_OpenGame(game)
    end if
end sub

function Sports_Title(game as object) as string
    if game.away = invalid or game.home = invalid then return game.title
    if Sp_HomeFirst(game.sport) then return game.home.name + " - " + game.away.name
    return game.away.name + " @ " + game.home.name
end function

' The show to replay: the one in the guide, or the game's own time.
function Sports_Show(game as object, c as object) as object
    pr = { a: c.a, b: c.b, t: Sports_Title(game) }
    if pr.a = 0
        pr.a = game.a - 600
        pr.b = game.b + 1800
    end if
    return pr
end function

function Sports_SettingsGroup() as object
    rows = [Set_Row("sportsOptions", L("Opciones de deportes"), "", "")]
    return Set_Group("sports", L("Deportes"), rows)
end function

sub Sports_OptionsSheet(id = "" as string)
    saved = Iptv_Store("Sports")
    items = [{ id: "leagues", label: L("Elegir ligas") }]
    items.Append(Sf_Options(id))
    items.Push({ id: "mine", label: L("Solo los que están en mis canales"), checked: Bool_Of(saved.mine, false) })
    items.Push({ id: "hide", label: L("Ocultar marcadores"), checked: Bool_Of(saved.hide, false) })
    items.Push({ id: "probe", label: L("Comprobar si los canales funcionan"), checked: Bool_Of(saved.probe, false) })
    items.Push({ id: "refresh", label: L("Actualizar") })
    items.Push({ id: "close", label: L("Cerrar") })
    Sheet_Open({ title: L("Deportes"), items: items }, "sportsOpts", {})
end sub

function Sports_SportName(sport as string) as string
    names = { AMERICAN_FOOTBALL: L("Fútbol americano"), BASKETBALL: L("Básquetbol"), HOCKEY: "Hockey", BASEBALL: L("Béisbol"), FOOTBALL: L("Fútbol"), RUGBY: "Rugby", FIGHTING: L("Peleas"), RACING: L("Carreras"), WRESTLING: L("Lucha libre"), GOLF: "Golf", TENNIS: L("Tenis"), CRICKET: "Cricket", AUSSIE_RULES: L("Fútbol australiano"), VOLLEYBALL: L("Vóleibol"), LACROSSE: "Lacrosse" }
    if names.DoesExist(sport) then return names[sport]
    return L("Otros")
end function

function Sports_BarSports(saved as object, follow as object) as object
    out = []
    leagues = Sf_With(Sp_Picked(saved), follow, invalid, 0)
    seen = {}
    for each id in leagues
        lg = Sp_League(id)
        if lg <> invalid and not seen.DoesExist(lg.sport)
            seen[lg.sport] = true
            out.Push({ id: lg.sport, label: Sports_SportName(lg.sport), icon: "pkg:/images/ic_sports.png" })
        end if
    end for
    return out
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
    if Sf_Choice(choice) then return true
    if Left(handler, 6) <> "sports" then return false
    if Sfix_Sheet(handler, choice, data) then return true
    if handler = "sportsGame"
        kind = Left(choice, 2)
        if kind = "c:" or kind = "r:"
            c = data.list[Mid(choice, 3).ToInt()]
            if kind = "c:"
                m.sportsBack = true
                m.area = "page"
                showPage("live")
                m.livePage.command = { action: "play", key: c.k, row: Source_Row(c), backups: Sprobe_Backups(data.game, data.list, c.k) }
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
