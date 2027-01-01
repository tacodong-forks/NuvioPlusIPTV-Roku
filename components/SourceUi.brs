' A playlist's extra settings in Settings > Live TV: Sports only, backup servers
' and a channel lineup.

sub Source_Setup()
    if not m.global.hasField("sourceLogins") then m.global.addField("sourceLogins", "array", false)
end sub

function Source_Status(lst as object, status as string) as string
    if lst.on = false or not Source_SportsOnly(lst) then return status
    return L("Solo para Deportes")
end function

' Adds this file's entries to a playlist's menu: editing it first, then what is
' used often, and the settings for odd providers at the end, before "remove".
sub Source_Items(items as object, lst as object)
    tail = []
    while items.Count() > 0 and Str_Of(items[items.Count() - 1].id) <> "remove"
        tail.Unshift(items.Pop())
    end while
    if items.Count() > 0 then tail.Unshift(items.Pop())
    if lst.type <> "addon" then items.Unshift({ id: "srcEdit", label: L("Editar lista") })
    items.Push({ id: "srcSports", label: L("Solo para Deportes"), checked: Source_SportsOnly(lst) })
    if Source_IsXtream(lst)
        label = L("Servidores de respaldo")
        n = Source_Backups(lst).Count()
        if n > 0 then label = label + "  (" + n.ToStr() + ")"
        items.Push({ id: "srcHosts", label: label })
        items.Push({ id: "srcLineup", label: L("Orden de canales (M3U)") })
    end if
    if lst.type = "addon" then items.Push({ id: "srcGuideMatch", label: L("Coincidencia de guía"), checked: Bool_Of(lst.guideMatch, true) })
    items.Push({ id: "srcGuideShift", label: L("Desfase de la guía (minutos)"), badge: ToInt(lst.guideShift, 0).ToStr() })
    if not Stalker_Is(lst) and lst.type <> "addon"
        format = Str_Of(lst.streamFormat)
        if format = "" then format = L("Automático")
        items.Push({ id: "srcFormat", label: L("Formato de video"), badge: format })
        replay = UCase(Str_Of(lst.replayFormat))
        if replay = "" then replay = L("Automático")
        items.Push({ id: "srcReplayFormat", label: L("Formato de repetición"), badge: replay })
        zone = Str_Any(lst.catchOffset)
        if zone = "" then zone = L("Automático")
        items.Push({ id: "srcCatchZone", label: L("Zona horaria de repetición"), badge: zone })
        items.Push({ id: "srcCatchShift", label: L("Desfase de la repetición (minutos)"), badge: ToInt(lst.catchShift, 0).ToStr() })
    end if
    items.Append(tail)
end sub

function Source_Get(id as string) as dynamic
    for each lst in Live_Lists()
        if lst.id = id then return lst
    end for
    return invalid
end function

' Saves one setting of a playlist, or removes it (invalid), and loads it again.
sub Source_Set(id as string, field as string, value as dynamic)
    lists = Live_Lists()
    for each lst in lists
        if lst.id = id and Iptv_Mine(lst)
            if value = invalid then lst.Delete(field) else lst[field] = value
        end if
    end for
    Live_SaveLists(lists)
    refreshSettings()
end sub

sub Source_HostsSheet(lst as object)
    items = []
    hosts = Source_Backups(lst)
    for i = 0 to hosts.Count() - 1
        items.Push({ id: "rm:" + i.ToStr(), label: L("Quitar") + "  " + Source_CredentialText(hosts[i]), danger: true })
    end for
    if hosts.Count() < Source_MaxBackups() then items.Push({ id: "add", label: L("Agregar servidor") })
    items.Push({ id: "close", label: L("Listo") })
    Sheet_Open({ title: L("Servidores de respaldo"), subtitle: L("Otras direcciones de la misma cuenta. Si la principal no responde, se usa la siguiente."), items: items }, "srcHosts", { id: Str_Of(lst.id) })
end sub

sub Source_AskHost(id as string, text as string)
    showKeyboard("srcHost", L("Servidor de respaldo (con el mismo usuario y contraseña)"), text, { id: id })
end sub

sub Source_AskLineup(id as string, text as string)
    showKeyboard("srcLineup", L("Dirección de la lista M3U con el orden"), text, { id: id })
end sub

function Source_Sheet(handler as string, choice as string, data as dynamic) as boolean
    if handler = "liveList" and Left(choice, 3) = "src"
        lst = Source_Get(Str_Of(data.id))
        if lst = invalid then return true
        if not Iptv_Mine(lst) then return true
        if choice = "srcEdit"
            Source_Form(Str_Of(lst.type), lst)
        else if choice = "srcGuideMatch"
            Source_Set(lst.id, "guideMatch", not Bool_Of(lst.guideMatch, true))
            focusCurrent()
        else if choice = "srcGuideShift" or choice = "srcCatchShift" or choice = "srcCatchZone"
            key = "guideShift"
            if choice = "srcCatchShift" then key = "catchShift"
            if choice = "srcCatchZone" then key = "catchOffset"
            text = Str_Any(lst[key])
            title = L("Desfase de la guía (minutos)")
            if key = "catchShift" then title = L("Desfase de la repetición (minutos)")
            if key = "catchOffset" then title = L("Zona horaria de repetición (minutos desde UTC; vacío = automático)")
            showKeyboard("srcShift", title, text, { id: lst.id, field: key, pid: Iptv_Pid() })
        else if choice = "srcReplayFormat"
            Source_Set(lst.id, "replayFormat", Live_Cycle(["", "hls", "ts"], Str_Of(lst.replayFormat)))
            focusCurrent()
        else if choice = "srcFormat"
            Source_Set(lst.id, "streamFormat", Live_Cycle(["", "ts", "m3u8"], Str_Of(lst.streamFormat)))
            focusCurrent()
        else if choice = "srcSports"
            if Source_SportsOnly(lst)
                Source_Set(lst.id, "sportsonly", invalid)
                Toast_Show(L("Sus canales vuelven a la guía."))
            else
                Source_Set(lst.id, "sportsonly", true)
                Toast_Show(L("Sus canales salen solo en Deportes."))
            end if
            focusCurrent()
        else if choice = "srcHosts"
            Source_HostsSheet(lst)
        else
            url = Source_LineupUrl(lst)
            if url = ""
                Source_AskLineup(lst.id, "http://")
            else
                items = [{ id: "edit", label: L("Cambiar") }, { id: "clear", label: L("Quitar"), danger: true }, { id: "close", label: L("Cerrar") }]
                Sheet_Open({ title: L("Orden de canales (M3U)"), subtitle: Source_CredentialText(url), items: items }, "srcLineup", { id: lst.id })
            end if
        end if
        return true
    end if
    if handler = "srcAddons"
        if Left(choice, 2) = "a:" then Source_AddAddon(data.list[Mid(choice, 3).ToInt()])
        focusCurrent()
        return true
    end if
    if handler <> "srcHosts" and handler <> "srcLineup" then return false
    lst = Source_Get(Str_Of(data.id))
    if lst <> invalid
        if handler = "srcLineup"
            if choice = "edit"
                Source_AskLineup(lst.id, Source_LineupUrl(lst))
                return true
            end if
            if choice = "clear" then Source_Set(lst.id, "lineup", invalid)
        else if choice = "add"
            Source_AskHost(lst.id, "http://")
            return true
        else if Left(choice, 3) = "rm:"
            hosts = Source_Backups(lst)
            hosts.Delete(Mid(choice, 4).ToInt())
            if hosts.Count() = 0 then hosts = invalid
            Source_Set(lst.id, "backups", hosts)
            Source_HostsSheet(Source_Get(lst.id))
            return true
        end if
    end if
    focusCurrent()
    return true
end function

function Source_Keyboard(kind as string, text as string, data as dynamic) as boolean
    if kind = "srcShift"
        value = invalid
        if text.Trim() <> ""
            if not CreateObject("roRegex", "^-?[0-9]{1,4}$", "").IsMatch(text.Trim()) or Abs(text.ToInt()) > 840
                Toast_Show(L("Escribe un número entre -840 y 840."))
                return true
            end if
            value = text.ToInt()
        end if
        if data.pid = Iptv_Pid() then Source_Set(data.id, data.field, value)
        focusCurrent()
        return true
    end if
    if kind <> "srcHost" and kind <> "srcLineup" then return false
    lst = Source_Get(Str_Of(data.id))
    if lst = invalid then return true
    if kind = "srcHost"
        host = Source_Host(text)
        hosts = Source_Backups(lst)
        before = hosts.Count()
        hosts.Push(host)
        hosts = Source_HostList(hosts, Str_Of(lst.server))
        if host = ""
            showMessage(L("Servidores de respaldo"), L("Escribe solo la dirección del servidor, sin usuario ni contraseña."))
            return true
        end if
        if hosts.Count() > before then Source_Set(lst.id, "backups", hosts)
        Source_HostsSheet(Source_Get(lst.id))
        return true
    end if
    url = Source_CleanUrl(text)
    if url = ""
        showMessage(L("Orden de canales (M3U)"), L("Esa dirección no es válida."))
        return true
    end if
    Source_Set(lst.id, "lineup", url)
    Toast_Show(L("Nombres, orden y grupos salen de esa lista. Se reproduce con tu cuenta Xtream."))
    focusCurrent()
    return true
end function

' A channel found by Sports, as a saved row: the guide doesn't have the ones of a
' Sports-only playlist.
function Source_Row(c as object) as string
    parts = []
    for each v in [c.k, c.n, c.g, c.l, c.u, c.e, c.alts]
        parts.Push(Str_Of(v))
    end for
    if Str_Of(c.cu) <> "" then parts.Push(c.cu)
    return parts.Join(Chr(9))
end function

' ---- Channels of an addon ----

function Source_AddRow() as object
    return Set_Row("srcAddon", L("Canales de un addon"), L("Listas de canales de TV de tus addons instalados."), "")
end function

function Source_AddonRow(row as string) as boolean
    if row <> "srcAddon" then return false
    if m.srcTask <> invalid then return true
    Live_UpdateNotice(L("Buscando canales en tus addons..."))
    m.srcTask = CreateObject("roSGNode", "IptvTask")
    m.srcTask.mode = "addonLists"
    m.srcTask.observeField("result", "onSourceAddons")
    m.srcTask.control = "RUN"
    return true
end function

sub onSourceAddons()
    m.lastAct = "onSourceAddons"
    task = m.srcTask
    m.srcTask = invalid
    if task = invalid or not m.settingsOpen or m.sheet.visible or m.top.dialog <> invalid then return
    items = []
    list = task.result.list
    for i = 0 to list.Count() - 1
        items.Push({ id: "a:" + i.ToStr(), label: list[i].name + "  ·  " + list[i].addon })
    end for
    if items.Count() = 0
        showMessage(L("Canales de un addon"), L("Ninguno de tus addons tiene listas de canales de TV."))
        return
    end if
    items.Push({ id: "close", label: L("Cerrar") })
    Sheet_Open({ title: L("Canales de un addon"), items: items }, "srcAddons", { list: list })
end sub

sub Source_AddAddon(pick as dynamic)
    if pick = invalid then return
    lists = Live_Lists()
    for each lst in lists
        if Str_Of(lst.type) = "addon" and lst.url = pick.url and Str_Of(lst.addoncat) = pick.cat
            Toast_Show(L("Esa lista ya está agregada."))
            return
        end if
    end for
    lists.Push({ id: CreateObject("roDeviceInfo").GetRandomUUID(), type: "addon", name: pick.name, url: pick.url, server: "", user: "", pass: "", addontype: pick.kind, addoncat: pick.cat, epg: "", on: true, owner: Iptv_Pid(), shared: false })
    Live_SaveLists(lists)
    refreshSettings()
    Live_UpdateNotice(L("Lista agregada. Cargando canales..."))
end sub

function Source_LoginsLocked() as boolean
    return Iptv_LoginsLocked()
end function

function Source_CredentialText(text as string) as string
    if Source_LoginsLocked() and text <> "" then return "••••"
    return text
end function

function Source_RequirePin(handler as string, choice as string, data as dynamic) as boolean
    if Bool_Of(m.sourcePinOnce, false) or not Source_LoginsLocked() then return false
    protected = false
    if handler = "row" then protected = choice = "liveSet:lock_logins" or choice = "livePin" or Left(choice, 8) = "liveAdd:" or Left(choice, 8) = "liveEpg:"
    if handler = "liveList" then protected = choice = "epg" or choice = "srcEdit" or choice = "srcHosts" or choice = "srcLineup" or choice = "srcAdvanced"
    if handler = "liveGuideRemove" then protected = choice = "yes"
    if handler = "liveEpg" then protected = choice <> "close" and choice <> "" and choice <> "__back__"
    if handler = "srcLineup" or handler = "srcHosts" then protected = choice <> "close" and choice <> "" and choice <> "__back__"
    if not protected then return false
    Live_PinAsk(L("Bloquear credenciales de listas"), { action: "sourceLogin", handler: handler, choice: choice, data: data })
    return true
end function
