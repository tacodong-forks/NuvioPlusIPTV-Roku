' The page of one game, in the main scene. The node only exists while it's open.

sub Sports_OpenGame(game as object, focus = "" as string)
    if m.sportsPage = invalid then return
    if m.gamePage = invalid
        m.gamePage = CreateObject("roSGNode", "SportsGameScreen")
        m.gamePage.observeField("event", "onGameEvent")
        parent = m.sportsPage.getParent()
        for i = 0 to parent.getChildCount() - 1
            if parent.getChild(i).isSameNode(m.sportsPage)
                parent.insertChild(m.gamePage, i + 1)
                exit for
            end if
        end for
        m.gameTimer = CreateObject("roSGNode", "Timer")
        m.gameTimer.repeat = false
        m.gameTimer.duration = 45
        m.gameTimer.observeField("fire", "onGameTimer")
    end if
    m.game = game
    m.gameData = invalid
    m.gameLoaded = false
    m.gameStale = false
    m.gamePicked = focus
    m.sportsTimer.control = "stop"
    Sports_GameView()
    Sports_GameLoad()
    if m.area = "page" and not overlayOpen() then focusPage()
end sub

' Takes the page and everything it holds out of memory.
sub Sports_GameEnd()
    if m.gamePage = invalid then return
    Sports_GameStop()
    Sfix_StopSearch()
    m.gamePage.unobserveField("event")
    m.gamePage.getParent().removeChild(m.gamePage)
    m.gamePage = invalid
    m.gameTimer = invalid
    Sprobe_Stop(0)
    m.gameData = invalid
end sub

sub Sports_GameStop()
    m.gameTimer.control = "stop"
    if m.gameTask = invalid then return
    m.gameTask.unobserveField("result")
    m.gameTask.control = "STOP"
    m.gameTask = invalid
end sub

' Called when Sports appears or goes away. A channel opened from the game comes
' back to it, anything else to the list.
sub Sports_GameShow(visible as boolean)
    if not visible
        if m.gamePage <> invalid and not Bool_Of(m.sportsBack, false) then m.game = invalid
        Sports_GameEnd()
        return
    end if
    if Bool_Of(m.sportsBack, false)
        ' From the side menu, not from the player: that way back is gone.
        m.sportsBack = false
        m.game = invalid
    end if
    if m.game <> invalid and m.gamePage = invalid
        Sports_OpenGame(m.game, Str_Of(m.gamePicked))
    else if m.gamePage <> invalid
        Sports_GameClose()
    end if
end sub

sub Sports_GameClose()
    Sports_GameEnd()
    m.game = invalid
    m.sportsPage.visible = true
end sub

' True if the page took the focus. Coming back from a replay or a menu it
' catches up with a game that went on.
function Sports_GameFocus() as boolean
    if Sf_PageFocus() then return true
    if m.gamePage = invalid then return false
    m.gamePage.setFocus(true)
    if m.gameStale then Sports_GameLoad()
    return true
end function

sub Sports_GameLoad()
    Sports_GameStop()
    m.gameStale = false
    m.gameTask = CreateObject("roSGNode", "SportsGameTask")
    m.gameTask.params = { game: m.game, day: m.sportsData.day, hide: Bool_Of(Iptv_Store("Sports").hide, false) }
    m.gameTask.observeField("result", "onGameResult")
    m.gameTask.control = "RUN"
end sub

sub onGameResult(event as object)
    m.lastAct = "onGameResult"
    r = event.getData()
    if r = invalid or m.gamePage = invalid or m.game = invalid or r.id <> m.game.id then return
    m.gameTask = invalid
    m.gameLoaded = true
    ' Keep what is there if the feed can't be reached.
    if r.data <> invalid
        m.gameData = r.data
        m.game.state = r.data.state
        if not r.data.hidden then m.game.status = r.data.status
    end if
    Sports_GameView()
    now = CreateObject("roDateTime").AsSeconds()
    if m.game.state = "live" or (m.game.state = "pre" and Abs(m.game.a - now) < 900) then m.gameTimer.control = "start"
end sub

sub onGameTimer()
    m.lastAct = "onGameTimer"
    if m.gamePage = invalid then return
    if overlayOpen() then m.gameStale = true else Sports_GameLoad()
end sub

sub onGameEvent()
    m.lastAct = "onGameEvent"
    if m.gamePage = invalid then return
    ev = m.gamePage.event
    if ev = invalid then return
    if ev.action = "back"
        Sports_GameClose()
        Sports_Load(false)
        focusPage()
    else if ev.action = "nav"
        focusNav()
    else if ev.action = "options"
        Sf_GameSheet()
    else if ev.action = "retry"
        m.gameLoaded = false
        Sports_GameView()
        Sports_GameLoad()
    else if ev.action = "go"
        m.gamePicked = ev.picked
        Sports_Sheet("sportsGame", ev.id, { game: m.game, list: Sports_GameList() })
    end if
end sub

function Sports_GameList() as object
    list = m.sportsData.found[m.game.id]
    past = Sclip_Past()
    if list = invalid or list.Count() = 0 then return past
    if past.Count() = 0 then return list
    out = []
    seen = {}
    for each c in past
        out.Push(c)
        seen[c.k] = true
    end for
    for each c in list
        if not seen.DoesExist(c.k) then out.Push(c)
    end for
    return out
end function

' Replays first, then the channels it's on.
function Sports_GameButtons() as object
    items = []
    list = Sports_GameList()
    now = CreateObject("roDateTime").AsSeconds()
    if m.game.state <> "pre" and m.game.state <> "off"
        for i = 0 to list.Count() - 1
            if items.Count() < 3 and Sclip_CanReplay(m.game, list[i], now) then items.Push({ id: "r:" + i.ToStr(), label: L("Ver desde el principio"), note: list[i].n, focusKey: "r:" + list[i].k })
        end for
    end if
    if m.game.state <> "post"
        for i = 0 to list.Count() - 1
            note = L("En vivo")
            if m.game.state <> "live"
                note = ""
                if list[i].a > 0 then note = Live_ClockAt(list[i].a)
            end if
            items.Push({ id: "c:" + i.ToStr(), label: list[i].n, note: note, focusKey: "c:" + list[i].k })
        end for
    end if
    return Sfix_Buttons(items, list)
end function

' Also called when the list has news, such as the channels just found.
sub Sports_GameView()
    if m.gamePage = invalid then return
    g = m.game
    d = m.gameData
    hide = Bool_Of(Iptv_Store("Sports").hide, false)
    buttons = Sports_GameButtons()
    none = ""
    if not Sfix_CanPlay(buttons)
        if not m.sportsData.matched or Sclip_Searching()
            none = L("Buscando en tus canales...")
        else if Sports_GameList().Count() > 0
            none = L("Ninguno de tus canales guarda la repetición de este evento.")
        else
            none = L("No encontramos este evento en tus canales.")
            if g.tv.Count() > 0 then none = none + Chr(10) + "TV: " + g.tv[0]
        end if
    end if
    v = { id: g.id, league: g.short, note: g.note, state: g.state, status: "", title: g.title, hidden: hide and (g.state = "live" or g.state = "post"), buttons: buttons, none: none, picked: m.gamePicked, message: "", retry: false, heads: [], sections: [] }
    v.startTime = Live_ClockAt(g.a)
    v.big = v.startTime
    v.small = Catch_DayName(Catch_DayKey(g.a))
    if g.state = "live"
        v.big = L("EN VIVO")
        if g.status <> "" and not hide then v.big = g.status
    else if g.state = "post"
        v.big = g.status
        if g.status = "" or g.status = "Final" or hide then v.big = L("Final")
    else if g.state = "off"
        v.big = g.status
    end if
    if g.away <> invalid and g.home <> invalid
        a = g.away
        b = g.home
        if Sp_HomeFirst(g.sport)
            a = g.home
            b = g.away
        end if
        v.a = { name: a.full, short: a.name, logo: a.logo, abbr: a.abbr, win: a.win, score: a.score, record: "", line: [] }
        v.b = { name: b.full, short: b.name, logo: b.logo, abbr: b.abbr, win: b.win, score: b.score, record: "", line: [] }
        if v.a.name = "" then v.a.name = a.name
        if v.b.name = "" then v.b.name = b.name
        if d <> invalid
            v.a.Append(d.a)
            v.b.Append(d.b)
        end if
        if hide or (g.state <> "live" and g.state <> "post")
            v.a.score = ""
            v.b.score = ""
        end if
    end if
    if d <> invalid
        v.heads = d.heads
        v.sections.Append(d.sections)
    end if
    hasInfo = false
    for each section in v.sections
        if Str_Of(section.tab) = "info" then hasInfo = true
    end for
    if not hasInfo and g.tv.Count() > 0
        v.sections.Push({ title: L("Información"), tab: "info", kind: "list", rows: [{ label: "TV", text: g.tv.Join(", "), extra: "" }] })
    end if
    if not m.gameLoaded and d = invalid
        v.message = L("Cargando...")
    else if d = invalid
        v.message = L("No se pudieron cargar los detalles. Presiona OK para reintentar.")
        v.retry = true
    else if v.hidden
        v.message = L("Los marcadores y las jugadas están ocultos. Cámbialo en las opciones de Deportes.")
    else if d.sections.Count() = 0
        v.message = L("Todavía no hay más detalles de este evento.")
    end if
    m.gamePage.view = v
    Sprobe_Start()
end sub
