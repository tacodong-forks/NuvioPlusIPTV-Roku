' Following teams, leagues and names, in the main scene: the page to pick them,
' the * menu's rows and the Sports list with followed games first.

function Sf_State() as object
    pid = Iptv_Pid()
    if m.sf = invalid or m.sf.pid <> pid then m.sf = { pid: pid, soon: [], past: [], at: 0, task: invalid, shown: {}, last: {}, pollAt: 0, poll: invalid, ticks: 0 }
    return m.sf
end function

' What SportsTask needs, or invalid if nothing is followed.
function Sf_Param() as dynamic
    f = Sf_Get()
    if Sf_Empty(f) then return invalid
    return f
end function

' ---- the next games ---------------------------------------------------------

' Kept half an hour. Nothing is asked for if nothing is followed.
sub Sf_LoadSoon()
    s = Sf_State()
    f = Sf_Get()
    now = CreateObject("roDateTime").AsSeconds()
    if Sf_Empty(f)
        s.soon = []
        s.past = []
        return
    end if
    if s.task <> invalid or now - s.at < 1800 then return
    s.at = now
    s.task = CreateObject("roSGNode", "SportsFollowTask")
    s.task.observeField("result", "onFollowSoon")
    s.task.params = { kind: "soon", follow: f }
    s.task.control = "RUN"
end sub

sub onFollowSoon(event as object)
    m.lastAct = "onFollowSoon"
    s = Sf_State()
    task = event.getRoSGNode()
    if s.task = invalid or not s.task.isSameNode(task) then return
    s.task = invalid
    r = event.getData()
    if r = invalid or type(r.events) <> "roArray"
        ' Try again in five minutes.
        s.at = s.at - 1500
        return
    end if
    s.soon = r.events
    if type(r.past) = "roArray" then s.past = r.past
    now = CreateObject("roDateTime").AsSeconds()
    day = Sp_DayStart(m.sportsDay, now)
    asked = Sf_With(Sp_Picked(Iptv_Store("Sports")), Sf_Get(), invalid, day)
    needed = Sf_With(asked, Sf_Get(), s.soon, day)
    if m.page <> "sports" or m.gamePage <> invalid or m.followPage <> invalid then return
    ' A cup game today is in a league that wasn't asked for yet.
    if needed.Count() > asked.Count()
        m.sportsData.matchAt = 0
        Sports_Load(false)
    else
        Sports_View()
    end if
end sub

' Something was followed or not any more: look again.
sub Sf_Changed()
    s = Sf_State()
    if s.task <> invalid
        s.task.unobserveField("result")
        s.task.control = "STOP"
        s.task = invalid
    end if
    s.at = 0
    s.last = {}
    f = Sf_Get()
    keep = []
    for each ev in s.soon
        Sf_Mark(ev, invalid, f)
        if ev.mine then keep.Push(ev)
    end for
    s.soon = keep
    Sf_LoadSoon()
end sub

' ---- the Sports list --------------------------------------------------------

' Followed games first, with the next ones when looking at today.
function Sf_View(events as object) as object
    f = Sf_Get()
    if Sf_Empty(f) then return events
    if f.only
        mine = []
        for each ev in events
            if Bool_Of(ev.mine, false) then mine.Push(ev)
        end for
        events = mine
    end if
    now = CreateObject("roDateTime").AsSeconds()
    soon = []
    if m.sportsDay = 0 then soon = Sf_State().soon
    return Sf_Order(events, soon, now, Sp_DayStart(1, now))
end function

function Sf_Message(message as string, events as object) as string
    if events.Count() > 0 or message = "" or Sf_Param() = invalid then return message
    d = m.sportsData
    if not d.loaded then return L("Cargando...")
    if d.failed > 0 and d.events.Count() = 0 then return L("No se pudieron cargar los resultados. Presiona OK para reintentar.")
    if Sf_Get().only then return L("No hay partidos de lo que sigues este día.")
    if d.events.Count() = 0 then return L("No hay partidos este día en tus ligas.")
    return message
end function

' A next game is on another day: OK goes to that day.
function Sf_GoTo(id as string) as boolean
    now = CreateObject("roDateTime").AsSeconds()
    for each ev in m.sportsData.events
        if ev.id = id then return false
    end for
    known = []
    known.Append(Sf_State().soon)
    known.Append(Sf_State().past)
    for each ev in known
        if ev.id = id
            for i = -7 to 60
                if ev.a >= Sp_DayStart(i, now) and ev.a < Sp_DayStart(i + 1, now)
                    m.sportsDay = i
                    m.sportsDateFocus = i
                    m.sportsFirst = i - 2
                    Sports_Load(false)
                    Sports_OpenGame(ev)
                    return true
                end if
            end for
        end if
    end for
    return false
end function

function Sf_Game(id as string) as dynamic
    for each ev in m.sportsData.events
        if ev.id = id then return ev
    end for
    known = []
    known.Append(Sf_State().soon)
    known.Append(Sf_State().past)
    for each ev in known
        if ev.id = id then return ev
    end for
    return invalid
end function

' ---- the * menus ------------------------------------------------------------

function Sf_GameItems(game as dynamic) as object
    items = []
    m.sfGame = game
    if game = invalid then return items
    keys = Sf_Keys(Sf_Get())
    if game.away <> invalid and game.home <> invalid
        order = ["away", "home"]
        if Sp_HomeFirst(game.sport) then order = ["home", "away"]
        for each k in order
            side = game[k]
            if Str_Of(side.id) <> ""
                label = L("Seguir a {n}")
                if keys.DoesExist(Sf_TeamKey(game.lg, side.id)) then label = L("Dejar de seguir a {n}")
                items.Push({ id: "fol:" + k, label: label.Replace("{n}", side.name) })
            end if
        end for
    else
        label = L("Seguir a {n}")
        if keys.DoesExist("l:" + game.lg) then label = L("Dejar de seguir a {n}")
        items.Push({ id: "fol:league", label: label.Replace("{n}", Sp_League(game.lg).name) })
    end if
    return items
end function

function Sf_AlertItems() as object
    f = Sf_Get()
    items = [{ id: "fol:start", label: L("Avisar cuando empiece lo que sigo"), checked: f.start }]
    items.Push({ id: "fol:score", label: L("Avisar cuando anoten mis equipos"), checked: f.score })
    return items
end function

' Rows for the Sports menu. id: the game chosen in the list.
function Sf_Options(id as string) as object
    items = Sf_GameItems(Sf_Game(id))
    items.Push({ id: "fol:page", label: L("Equipos, ligas y nombres que sigo") })
    if Sf_Param() <> invalid
        items.Push({ id: "fol:only", label: L("Mostrar solo lo que sigo"), checked: Sf_Get().only })
        items.Append(Sf_AlertItems())
    end if
    return items
end function

' The menu of a game's page.
sub Sf_GameSheet()
    items = Sf_GameItems(m.game)
    items.Append(Sf_AlertItems())
    if m.game.state <> "off" then items.Push({ id: "fix", label: L("Corregir canal") })
    items.Push({ id: "close", label: L("Cerrar") })
    Sheet_Open({ title: Sports_Title(m.game), items: items }, "sportsFollow", {})
end sub

' True if the choice was one of ours.
function Sf_Choice(choice as string) as boolean
    if Left(choice, 4) <> "fol:" then return false
    what = Mid(choice, 5)
    f = Sf_Get()
    game = m.sfGame
    if what = "page"
        Sf_OpenPage()
        return true
    else if what = "only" or what = "start" or what = "score"
        f[what] = not f[what]
        Sf_Save(f)
        if what = "score" and f.score and Bool_Of(Iptv_Store("Sports").hide, false) then Toast_Show(L("Los avisos de marcador no salen mientras los marcadores estén ocultos."))
        if what <> "only" then Sf_LoadSoon()
        if m.page = "sports" then Sports_View()
    else if game <> invalid
        name = ""
        if what = "league"
            name = Sp_League(game.lg).name
            room = Sf_ToggleLeague(f, game.lg)
            on = Sf_Keys(f).DoesExist("l:" + game.lg)
        else
            side = game[what]
            name = side.name
            logo = side.logo
            room = Sf_ToggleTeam(f, { lg: game.lg, id: side.id, name: side.name, abbr: side.abbr, color: Str_Of(side.color), logo: logo })
            on = Sf_Keys(f).DoesExist(Sf_TeamKey(game.lg, side.id))
        end if
        Sf_Told(f, room, on, name)
        for each ev in m.sportsData.events
            ' Names found in the feed are kept until the next load.
            who = Bool_Of(ev.mine, false) and Sf_IsEvent(ev.lg) and what <> "league"
            if not who then Sf_Mark(ev, invalid, f)
        end for
        Sf_Changed()
        Sports_View()
    end if
    focusCurrent()
    return true
end function

sub Sf_Told(f as object, room as boolean, on as boolean, name as string)
    if not room
        Toast_Show(L("Ya sigues el máximo. Quita alguno primero."))
        return
    end if
    Sf_Save(f)
    if on then Toast_Show(L("Ahora sigues a {n}.").Replace("{n}", name)) else Toast_Show(L("Ya no sigues a {n}.").Replace("{n}", name))
end sub

' ---- the page to pick them --------------------------------------------------

sub Sf_OpenPage()
    if m.sportsPage = invalid or m.followPage <> invalid then return
    m.followPage = CreateObject("roSGNode", "SportsFollowScreen")
    m.followPage.observeField("event", "onFollowEvent")
    parent = m.sportsPage.getParent()
    for i = 0 to parent.getChildCount() - 1
        if parent.getChild(i).isSameNode(m.sportsPage)
            parent.insertChild(m.followPage, i + 1)
            exit for
        end if
    end for
    m.sportsTimer.control = "stop"
    m.sportsPage.visible = false
    m.followDirty = false
    m.followItems = {}
    side = [{ id: "mine", label: L("Lo que sigo") }, { id: "people", label: L("Buscar un nombre") }]
    seen = {}
    for each id in Sp_Picked(Iptv_Store("Sports"))
        seen[id] = true
        side.Push({ id: id, label: Sp_League(id).name })
    end for
    for each lg in Sp_Data().leagues
        if not seen.DoesExist(lg.id) then side.Push({ id: lg.id, label: lg.name })
    end for
    m.followPage.marks = Sf_Keys(Sf_Get())
    m.followPage.side = side
    first = side[2].id
    if not Sf_Empty(Sf_Get()) then first = "mine"
    m.followPage.start = first
    if m.area = "page" and not overlayOpen() then focusPage()
end sub

function Sf_PageFocus() as boolean
    if m.followPage = invalid then return false
    m.followPage.setFocus(true)
    return true
end function

sub Sf_TeamsStop()
    if m.followTask = invalid then return
    m.followTask.unobserveField("result")
    m.followTask.control = "STOP"
    m.followTask = invalid
end sub

' Takes the page out of memory.
sub Sf_PageEnd()
    if m.followPage = invalid then return
    Sf_TeamsStop()
    m.followPage.unobserveField("event")
    m.followPage.getParent().removeChild(m.followPage)
    m.followPage = invalid
    m.followItems = {}
    if not m.followDirty then return
    m.followDirty = false
    ' Load the list again, whenever it is shown.
    m.sportsData.day = 0
    m.sportsToday = invalid
    Sf_Changed()
end sub

sub Sf_PageClose()
    Sf_PageEnd()
    m.sportsPage.visible = true
    Sports_Load(false)
    focusPage()
end sub

' items: { k, name, sub, logo, color }. m.followItems keeps what each one is.
sub Sf_Show(id as string, items as object, message as string)
    m.followPage.view = { id: id, items: items, message: message }
end sub

function Sf_LeagueItem(id as string, sub1 as string) as object
    m.followItems["l:" + id] = { kind: "league", id: id }
    return { k: "l:" + id, name: Sp_League(id).name, sub: sub1, logo: "", color: "" }
end function

function Sf_TeamItem(t as object, sub1 as string) as object
    key = Sf_TeamKey(t.lg, t.id)
    m.followItems[key] = { kind: "team", team: t }
    name = Str_Of(t.full)
    if name = "" then name = t.name
    return { k: key, name: name, sub: sub1, logo: Str_Of(t.logo), color: Str_Of(t.color) }
end function

function Sf_NameItem(n as object) as object
    key = Sf_NameKey(n)
    m.followItems[key] = { kind: "name", name: n }
    sub1 = L("Cualquier liga que veas")
    if Str_Of(n.lg) <> "" then sub1 = Sf_ShortOf(n.lg)
    if Str_Of(n.t) <> "" then sub1 = sub1 + "  ·  " + n.t
    return { k: key, name: n.n, sub: sub1, logo: "", color: "" }
end function

sub Sf_ShowLeague(id as string)
    Sf_TeamsStop()
    m.followItems = {}
    m.followAt = id
    if id = "mine"
        f = Sf_Get()
        items = []
        for each t in f.teams
            items.Push(Sf_TeamItem(t, Sf_ShortOf(t.lg)))
        end for
        for each lg in f.leagues
            items.Push(Sf_LeagueItem(lg, L("Toda la liga")))
        end for
        for each n in f.names
            items.Push(Sf_NameItem(n))
        end for
        message = ""
        if items.Count() = 0 then message = L("Todavía no sigues nada. Elige una liga a la izquierda para ver sus equipos.")
        Sf_Show(id, items, message)
    else if id = "people"
        m.followItems["ask"] = { kind: "ask" }
        Sf_Show(id, [{ k: "ask", name: L("Escribir un nombre"), sub: "", logo: "", color: "" }], L("Sigue a un jugador, piloto o peleador y verás sus partidos, carreras o peleas."))
    else
        items = [Sf_LeagueItem(id, L("Toda la liga"))]
        if Sf_IsEvent(id)
            Sf_Show(id, items, L("Para seguir a una persona, usa Buscar un nombre."))
            return
        end if
        Sf_Show(id, items, L("Cargando..."))
        m.followTask = CreateObject("roSGNode", "SportsFollowTask")
        m.followTask.observeField("result", "onFollowTeams")
        m.followTask.params = { kind: "teams", lg: id }
        m.followTask.control = "RUN"
    end if
end sub

function Sf_ShortOf(id as string) as string
    lg = Sp_League(id)
    if lg = invalid then return ""
    return lg.short
end function

sub onFollowTeams(event as object)
    m.lastAct = "onFollowTeams"
    r = event.getData()
    if m.followPage = invalid or r = invalid or m.followTask = invalid or not event.getRoSGNode().isSameNode(m.followTask) then return
    m.followTask = invalid
    if r.kind = "people"
        items = []
        if type(r.list) = "roArray"
            for each n in r.list
                items.Push(Sf_NameItem(n))
            end for
        end if
        if Str_Of(r.text) <> "" then items.Push(Sf_NameItem({ n: r.text, lg: "", t: "" }))
        m.followItems["ask"] = { kind: "ask" }
        items.Push({ k: "ask", name: L("Escribir un nombre"), sub: "", logo: "", color: "" })
        message = ""
        if Bool_Of(r.failed, false) then message = L("No se pudo buscar. Puedes seguir el nombre tal como lo escribiste.")
        Sf_Show("people", items, message)
        return
    end if
    lg = m.followAt
    items = [Sf_LeagueItem(lg, L("Toda la liga"))]
    message = ""
    if type(r.list) <> "roArray"
        message = L("No se pudieron cargar los equipos. Vuelve a elegir la liga para reintentar.")
    else
        for each t in r.list
            items.Push(Sf_TeamItem(t, t.abbr))
        end for
        if r.list.Count() = 0 then message = L("ESPN no tiene la lista de equipos de esta liga.")
    end if
    Sf_Show(lg, items, message)
end sub

sub onFollowEvent()
    m.lastAct = "onFollowEvent"
    if m.followPage = invalid then return
    ev = m.followPage.event
    if ev = invalid then return
    if ev.action = "back"
        Sf_PageClose()
    else if ev.action = "nav"
        focusNav()
    else if ev.action = "league"
        Sf_ShowLeague(ev.id)
    else if ev.action = "pick"
        it = m.followItems[ev.k]
        if it = invalid then return
        if it.kind = "ask"
            showKeyboard("sportsFollowName", L("Nombre de un jugador, piloto o peleador"), "", {})
            return
        end if
        f = Sf_Get()
        if it.kind = "team"
            room = Sf_ToggleTeam(f, it.team)
            name = it.team.name
        else if it.kind = "league"
            room = Sf_ToggleLeague(f, it.id)
            name = Sp_League(it.id).name
        else
            room = Sf_ToggleName(f, it.name)
            name = it.name.n
        end if
        keys = Sf_Keys(f)
        Sf_Told(f, room, keys.DoesExist(ev.k), name)
        if room
            m.followDirty = true
            m.followPage.marks = keys
        end if
    end if
end sub

function Sf_Keyboard(kind as string, text as string) as boolean
    if kind <> "sportsFollowName" then return false
    text = text.Trim()
    if m.followPage = invalid then return true
    if Len(text) < 3
        Toast_Show(L("Escribe al menos 3 letras."))
    else
        Sf_TeamsStop()
        m.followItems = {}
        m.followItems["ask"] = { kind: "ask" }
        Sf_Show("people", [{ k: "ask", name: L("Escribir un nombre"), sub: "", logo: "", color: "" }], L("Buscando..."))
        m.followTask = CreateObject("roSGNode", "SportsFollowTask")
        m.followTask.observeField("result", "onFollowTeams")
        m.followTask.params = { kind: "people", text: Left(text, 60) }
        m.followTask.control = "RUN"
    end if
    focusCurrent()
    return true
end function
