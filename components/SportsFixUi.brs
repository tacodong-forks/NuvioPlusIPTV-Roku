' Fix channel, in the main scene: the buttons it adds to a game's page and its
' menus. The rules are in SportsFix.brs.

' Called with the buttons of a game: what the checks found, the videos and Fix.
function Sfix_Buttons(items as object, list as object) as object
    items = Sprobe_Mark(items, list)
    items = Sclip_Buttons(items, list)
    if m.game.state <> "off"
        label = L("Corregir canal")
        if list.Count() = 0 then label = L("Elegir canal")
        items.Push({ id: "fix", label: label, note: L("Si no es el correcto") })
        if list.Count() = 0 then items[items.Count() - 1].note = ""
    end if
    return items
end function

' Whether a button opens the game itself.
function Sfix_CanPlay(items as object) as boolean
    for each it in items
        if Left(it.id, 2) = "c:" or Left(it.id, 2) = "r:" then return true
    end for
    return false
end function

function Sfix_Sheet(handler as string, choice as string, data as dynamic) as boolean
    if handler = "sportsFollow" and choice = "fix"
        if m.game <> invalid and m.game.state <> "off" then Sfix_MainSheet() else focusCurrent()
        return true
    end if
    if handler = "sportsGame"
        Sprobe_Stop(30)
        if choice = "fix"
            if m.game.state <> "off" then Sfix_MainSheet() else focusCurrent()
            return true
        end if
        return Sclip_Choose(choice)
    else if handler = "sportsOpts" and choice = "probe"
        saved = Iptv_Store("Sports")
        saved.probe = not Bool_Of(saved.probe, false)
        Iptv_SaveStore("Sports", saved)
        focusCurrent()
        return true
    else if handler = "sportsClips"
        Sclip_FromList(choice)
        return true
    end if
    if Left(handler, 9) <> "sportsFix" then return false
    if m.game = invalid or m.gamePage = invalid
        focusCurrent()
        return true
    end if
    if handler = "sportsFix"
        if choice = "search"
            Sfix_Ask("")
        else if choice = "not"
            Sfix_NotSheet()
        else if choice = "reset"
            Sfix_Save(Sfix_Reset(Iptv_Store("SportsFix"), m.game))
            Toast_Show(L("Listo. Buscando de nuevo en tus canales."))
        else
            focusCurrent()
        end if
    else if handler = "sportsFixNot"
        if Left(choice, 2) = "n:"
            c = data.list[Mid(choice, 3).ToInt()]
            Sfix_Save(Sfix_Block(Iptv_Store("SportsFix"), m.game, c.k))
            Toast_Show(L("{n} ya no saldrá en este evento.").Replace("{n}", c.n))
        else if choice = "__back__"
            Sfix_MainSheet()
        else
            focusCurrent()
        end if
    else if handler = "sportsFixFound"
        if Left(choice, 2) = "f:"
            Sfix_ScopeSheet(data.list[Mid(choice, 3).ToInt()], data, Mid(choice, 3).ToInt())
        else if choice = "again" or choice = "__back__"
            Sfix_Ask(data.query)
        else
            focusCurrent()
        end if
    else if handler = "sportsFixScope"
        if choice = "__back__"
            Sfix_Results(data.found.list, data.found.query, data.index)
            return true
        end if
        cut = Instr(1, choice, ":")
        if cut > 0
            c = data.channel
            Sfix_Save(Sfix_Pick(Iptv_Store("SportsFix"), m.game, c, Left(choice, cut - 1), Mid(choice, cut + 1), CreateObject("roDateTime").AsSeconds()))
            Toast_Show(L("Listo. {n} quedó guardado.").Replace("{n}", c.n))
        else
            focusCurrent()
        end if
    end if
    return true
end function

sub Sfix_MainSheet()
    items = [{ id: "search", label: L("Buscar el canal por nombre") }]
    if Sports_GameList().Count() > 0 then items.Push({ id: "not", label: L("Este no es el canal...") })
    if Sfix_Any(Iptv_Store("SportsFix"), m.game) then items.Push({ id: "reset", label: L("Volver a lo automático") })
    items.Push({ id: "close", label: L("Cerrar") })
    Sheet_Open({ title: L("Corregir canal"), subtitle: Sports_Title(m.game), items: items }, "sportsFix", {})
end sub

sub Sfix_NotSheet()
    list = Sports_GameList()
    items = []
    for i = 0 to list.Count() - 1
        items.Push({ id: "n:" + i.ToStr(), label: list[i].n })
    end for
    items.Push({ id: "__back__", label: L("Volver") })
    Sheet_Open({ title: L("¿Cuál no lo transmite?"), subtitle: L("Se quitará solo de este evento."), items: items, leftAction: "back" }, "sportsFixNot", { list: list })
end sub

sub Sfix_Ask(query as string)
    showKeyboard("sportsFix", L("Nombre del canal"), query, {})
end sub

function Sfix_Keyboard(kind as string, text as string) as boolean
    if kind <> "sportsFix" then return false
    if m.game = invalid then return true
    if Len(Sp_Norm(text).Trim()) < 2
        Toast_Show(L("Escribe al menos 2 letras."))
        return true
    end if
    Sfix_StopSearch()
    showBusy(L("Buscando..."))
    m.sfixQuery = text.Trim()
    m.sfixTask = Sfix_Run({ mode: "search", query: m.sfixQuery }, "onSfixFound")
    return true
end function

function Sfix_Run(params as object, handler as string) as object
    task = CreateObject("roSGNode", "SportsFixTask")
    task.params = params
    task.observeField("result", handler)
    task.control = "RUN"
    return task
end function

sub Sfix_StopSearch()
    if m.sfixTask = invalid then return
    m.sfixTask.unobserveField("result")
    m.sfixTask.control = "STOP"
    m.sfixTask = invalid
    hideBusy()
end sub

sub onSfixFound(event as object)
    m.lastAct = "onSfixFound"
    if m.sfixTask = invalid or not event.getRoSGNode().isSameNode(m.sfixTask) then return
    m.sfixTask = invalid
    hideBusy()
    if m.game = invalid or m.gamePage = invalid or overlayOpen() then return
    list = event.getData().list
    if list.Count() = 0
        Toast_Show(L("No hay canales con ese nombre."))
        focusCurrent()
        return
    end if
    Sfix_Results(list, m.sfixQuery)
end sub

sub Sfix_Results(list as object, query as string, index = 0 as integer)
    items = []
    for i = 0 to list.Count() - 1
        items.Push({ id: "f:" + i.ToStr(), label: list[i].n })
    end for
    items.Push({ id: "again", label: L("Buscar otra vez") })
    items.Push({ id: "close", label: L("Cerrar") })
    Sheet_Open({ title: L("Elegir canal"), subtitle: Sports_Title(m.game), items: items, focus: index, leftAction: "back" }, "sportsFixFound", { list: list, query: query })
end sub

sub Sfix_ScopeSheet(c as object, found as object, index as integer)
    g = m.game
    items = [{ id: "ev:", label: L("Solo este evento") }]
    for each side in [g.away, g.home]
        key = Sfix_TeamKey(g, side)
        if key <> "" then items.Push({ id: "team:" + key, label: L("Siempre para {n}").Replace("{n}", side.name) })
    end for
    items.Push({ id: "lg:", label: L("Siempre para {n}").Replace("{n}", Sp_League(g.lg).name) })
    for i = 0 to g.tv.Count() - 1
        key = Sp_NetKey(g.tv[i])
        if i < 4 and key <> "" then items.Push({ id: "net:" + key, label: L("Cuando sea en {n}").Replace("{n}", g.tv[i]) })
    end for
    items.Push({ id: "close", label: L("Cerrar") })
    Sheet_Open({ title: c.n, subtitle: L("¿Cuándo usar este canal?"), items: items, leftAction: "back" }, "sportsFixScope", { channel: c, found: found, index: index })
end sub

' Shows the change at once, then searches again: other games can change too.
sub Sfix_Save(fix as object)
    Iptv_SaveStore("SportsFix", fix)
    list = Sfix_Without(Sports_GameList(), m.game, fix)
    Sclip_StopPast()
    m.sclipCache = invalid
    m.sportsData.found[m.game.id] = list
    m.sportsData.matchAt = 0
    m.sportsData.matched = false
    Sports_Load(false)
    focusCurrent()
end sub
