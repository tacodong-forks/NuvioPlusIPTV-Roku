' Adding a Stalker portal in the settings, and replays from one, in the main scene.

sub Stalker_AddRow(rows as object)
    rows.Push(Set_Row("liveAdd:stalker", L("Portal Stalker"), L("Dirección del portal y dirección MAC de tu proveedor. La guía se carga sola."), ""))
end sub

function Stalker_Row(row as string) as boolean
    if row <> "liveAdd:stalker" then return false
    Stalker_AbandonCheck()
    m.stalkerForm = { server: "http://", mac: "00:1A:79:", user: "", pass: "", name: "" }
    Stalker_Ask("server", "")
    return true
end function

function Stalker_EmptyKeyboard(kind as string) as boolean
    return Left(kind, 8) = "stalker:"
end function

sub Stalker_Items(items as object, lst as object)
    if Stalker_Is(lst) then items.Unshift({ id: "stalkerEdit", label: L("Cambiar") })
end sub

sub Stalker_Ask(what as string, problem as string)
    f = m.stalkerForm
    title = ""
    if what = "server"
        title = L("Dirección del portal (por ejemplo http://proveedor.com:8080/c/)")
    else if what = "mac"
        title = L("Dirección MAC (por ejemplo 00:1A:79:AA:BB:CC)")
    else if what = "user"
        title = L("Usuario (déjalo vacío si no te dieron uno)")
    else if what = "pass"
        title = L("Contraseña")
    else if what = "name"
        title = L("Nombre de la lista")
    end if
    if problem <> "" then title = problem
    showKeyboard("stalker:" + what, title, Str_Of(f[what]), {})
end sub

function Stalker_Keyboard(kind as string, text as string) as boolean
    if Left(kind, 8) <> "stalker:" then return false
    if m.stalkerForm = invalid then return true
    what = Mid(kind, 9)
    f = m.stalkerForm
    if what = "pass" then f.pass = text else f[what] = text.Trim()
    if what = "server"
        if Stalker_Address(f.server) = "" then Stalker_Ask("server", Stalker_Text("address")) else Stalker_Ask("mac", "")
    else if what = "mac"
        if Stalker_Mac(f.mac) = ""
            Stalker_Ask("mac", Stalker_Text("mac"))
        else
            f.mac = Stalker_Mac(f.mac)
            Stalker_Ask("user", "")
        end if
    else if what = "user"
        if f.user <> ""
            Stalker_Ask("pass", "")
        else
            f.pass = ""
            Stalker_AskName()
        end if
    else if what = "pass"
        Stalker_AskName()
    else
        Stalker_TryPortal()
    end if
    return true
end function

sub Stalker_AskName()
    if Str_Of(m.stalkerForm.name) = "" then m.stalkerForm.name = Live_Host(m.stalkerForm.server)
    Stalker_Ask("name", "")
end sub

sub Stalker_TryPortal()
    made = Stalker_Entry(m.stalkerForm, Iptv_Pid())
    if made.err <> ""
        showMessage(L("TV en vivo"), Stalker_Text(made.err))
        return
    end if
    Stalker_AbandonCheck()
    m.stalkerNew = made.lst
    Toast_Show(L("Comprobando el portal..."))
    focusCurrent()
    m.stalkerTask = CreateObject("roSGNode", "IptvTask")
    m.stalkerTask.mode = "stalker"
    m.stalkerTask.params = { what: "check", lst: made.lst }
    m.stalkerTask.observeField("result", "onStalkerCheck")
    m.stalkerTask.control = "RUN"
end sub

sub Stalker_AbandonCheck()
    if m.stalkerTask <> invalid
        m.stalkerTask.unobserveField("result")
        m.stalkerTask.control = "STOP"
        m.stalkerTask = invalid
    end if
    m.stalkerNew = invalid
end sub

sub onStalkerCheck(event as object)
    m.lastAct = "onStalkerCheck"
    task = event.getRoSGNode()
    if m.stalkerTask = invalid or not task.isSameNode(m.stalkerTask) then return
    m.stalkerTask = invalid
    r = task.result
    if m.stalkerNew = invalid or r = invalid then return
    if Bool_Of(r.ok, false)
        Stalker_Save()
        return
    end if
    if not m.settingsOpen or m.sheet.visible or m.top.dialog <> invalid
        Toast_Show(Str_Of(r.text))
        return
    end if
    items = [{ id: "fix", label: L("Corregir los datos") }, { id: "save", label: L("Guardar de todos modos") }, { id: "close", label: L("Cerrar") }]
    Sheet_Open({ title: L("No se pudo entrar al portal"), subtitle: Str_Of(r.text), items: items }, "stalkerFail", {})
end sub

sub Stalker_Save()
    lists = Live_Lists()
    id = Str_Of(m.stalkerForm.id)
    message = L("Lista agregada. Cargando canales...")
    if m.stalkerNew.owner <> Iptv_Pid() then return
    if id = ""
        lists.Push(m.stalkerNew)
    else
        saved = false
        for each lst in lists
            if lst.id = id and Stalker_Is(lst) and Iptv_Mine(lst)
                Stalker_ApplyEdit(lst, m.stalkerNew)
                saved = true
            end if
        end for
        if not saved then return
        message = L("Guardado.")
    end if
    m.stalkerNew = invalid
    m.stalkerForm = invalid
    Live_SaveLists(lists)
    if m.settingsOpen then refreshSettings()
    Toast_Show(message)
end sub

function Stalker_Sheet(handler as string, choice as string, data as dynamic) as boolean
    if handler = "liveList" and choice = "stalkerEdit"
        for each lst in Live_Lists()
            if lst.id = Str_Of(data.id) and Stalker_Is(lst) and Iptv_Mine(lst)
                Stalker_AbandonCheck()
                m.stalkerForm = Stalker_EditForm(lst)
                Stalker_Ask("server", "")
                exit for
            end if
        end for
        return true
    end if
    if handler <> "stalkerFail" then return false
    focusCurrent()
    if choice = "save" and m.stalkerNew <> invalid then Stalker_Save()
    if choice = "fix" and m.stalkerForm <> invalid then Stalker_Ask("server", "")
    return true
end function

' ---- Replays ----

' True if the program is a portal's: a task makes its link, then it plays.
function Stalker_ReplayOpen(chan as object, pr as object) as boolean
    info = Catch_Unpack(Str_Of(chan.cu), Str_Of(chan.url))
    if info = invalid or info.kind <> "stalker" then return false
    Toast_Show(L("Abriendo el video..."))
    if m.stalkerReplay <> invalid then m.stalkerReplay.unobserveField("result")
    m.stalkerReplayFor = { chan: chan, pr: pr, days: info.days, page: m.page }
    m.stalkerReplay = CreateObject("roSGNode", "IptvTask")
    m.stalkerReplay.mode = "stalker"
    m.stalkerReplay.params = { what: "replay", url: info.url, a: ToInt(pr.a, 0), replay: Str_Of(pr.r), shift: ToInt(chan.shift, 0) }
    m.stalkerReplay.observeField("result", "onStalkerReplay")
    m.stalkerReplay.control = "RUN"
    return true
end function

sub onStalkerReplay(event as object)
    m.lastAct = "onStalkerReplay"
    task = event.getRoSGNode()
    if m.stalkerReplay = invalid or not task.isSameNode(m.stalkerReplay) then return
    m.stalkerReplay = invalid
    r = task.result
    f = m.stalkerReplayFor
    if r = invalid or m.page <> f.page or overlayOpen() or m.player.visible then return
    if not Bool_Of(r.ok, false)
        Toast_Show(Str_Of(r.text))
        return
    end if
    chan = {}
    chan.Append(f.chan)
    chan.cu = Catch_Pack("stalkerlink", f.days, r.url, 0, r.url)
    Catch_Play(chan, f.pr, invalid)
end sub
