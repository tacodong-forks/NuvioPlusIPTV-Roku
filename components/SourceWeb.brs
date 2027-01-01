' The same settings on the phone page.

function Source_WebState(lst as object) as object
    out = { sports: Source_SportsOnly(lst), backups: Source_Backups(lst), lineup: Source_LineupUrl(lst), liveEnabled: Bool_Of(lst.liveEnabled, true), builtInGuide: Source_BuiltIn(lst), importVod: Source_ImportVod(lst), guideMatch: Bool_Of(lst.guideMatch, true) }
    for each key in ["userAgent", "mac", "sn", "dev", "dev2", "sig", "tz", "lang", "box", "streamFormat", "replayFormat", "guideShift", "catchShift", "catchOffset"]
        out[key] = Str_Any(lst[key])
    end for
    return out
end function

' Reads what the page sent into lst. Returns "" or what is wrong.
function Source_WebApply(lst as object, body as object) as string
    if IsBool(body.sports) and Source_SportsOnly(lst) <> body.sports
        if Bool_Of(body.sports, false) then lst.sportsonly = true else lst.Delete("sportsonly")
    end if
    for each key in ["liveEnabled", "builtInGuide", "importVod", "guideMatch"]
        if IsBool(body[key]) then lst[key] = body[key]
    end for
    for each spec in [["streamFormat", "ts", "m3u8"], ["replayFormat", "hls", "ts"]]
        key = spec[0]
        if body.DoesExist(key)
            value = Str_Of(body[key])
            if value <> "" and value <> spec[1] and value <> spec[2] then return L("Faltan datos de la lista.")
            lst[key] = value
        end if
    end for
    for each key in ["guideShift", "catchShift", "catchOffset"]
        if body.DoesExist(key)
            value = Str_Any(body[key]).Trim()
            if value = ""
                lst.Delete(key)
            else
                if not CreateObject("roRegex", "^-?[0-9]{1,4}$", "").IsMatch(value) or Abs(value.ToInt()) > 840 then return L("Escribe un número entre -840 y 840.")
                lst[key] = value.ToInt()
            end if
        end if
    end for
    if not Source_IsXtream(lst) then return ""
    if body.DoesExist("backups")
        typed = []
        for each part in Str_Of(body.backups).Replace(Chr(10), ",").Replace(" ", ",").Split(",")
            if part.Trim() <> ""
                if Source_Host(part) = "" or typed.Count() >= Source_MaxBackups() then return L("Escribe solo la dirección del servidor, sin usuario ni contraseña.")
                typed.Push(part)
            end if
        end for
        hosts = Source_HostList(typed, Str_Of(lst.server))
        if hosts.Count() > 0 then lst.backups = hosts else lst.Delete("backups")
    end if
    if body.DoesExist("lineup")
        text = Str_Of(body.lineup).Trim()
        url = Source_CleanUrl(text)
        if text <> "" and url = "" then return L("Esa dirección no es válida.")
        if url <> "" then lst.lineup = url else lst.Delete("lineup")
    end if
    return ""
end function

function Source_WebCommit(act as string, body as object, checked = invalid as dynamic) as object
    res = { ok: true, error: "", message: "", reload: true, what: "iptv" }
    lists = Iptv_Lists()
    if Iptv_LoginsLocked() and (act = "iptvExtra" or act = "iptvEpg" or act = "addIptv") then return Source_WebFail(res, L("Bloquear credenciales de listas"))
    if act = "addIptv"
        kind = Str_Of(body.type)
        entry = { id: CreateObject("roDeviceInfo").GetRandomUUID(), type: "m3u", name: Str_Of(body.name).Trim(), url: "", server: "", user: "", pass: "", epg: Str_Of(body.epg).Trim(), on: true, owner: Iptv_Pid(), shared: Bool_Of(body.shared, false) }
        if kind = "xtream"
            entry.type = "xtream"
            entry.server = SSync_ServerUrl(Str_Of(body.server))
            entry.user = Str_Of(body.user).Trim()
            entry.pass = Str_Of(body.pass).Trim()
            if entry.server = "" or entry.user = "" or entry.pass = "" then return Source_WebFail(res, L("Faltan datos de la lista."))
        else if kind = "stalker"
            made = Stalker_Entry(body, Iptv_Pid())
            if made.err <> "" then return Source_WebFail(res, Stalker_Text(made.err))
            made.lst.epg = entry.epg
            entry = made.lst
        else
            entry.url = Str_Of(body.url).Trim()
            if entry.url = "" then return Source_WebFail(res, L("Faltan datos de la lista."))
            if Instr(1, entry.url, "://") = 0 then entry.url = "http://" + entry.url
        end if
        if entry.name = ""
            src = entry.url
            if entry.type = "xtream" then src = entry.server
            p = Instr(1, src, "://")
            if p > 0 then src = Mid(src, p + 3)
            q = Instr(1, src, "/")
            if q > 0 then src = Left(src, q - 1)
            entry.name = src
        end if
        lists.Push(entry)
        res.message = L("Guardado.")
        if Bool_Of(Iptv_Prefs().updateBanners, true) then res.message = L("Lista agregada. Cargando canales...")
    else
        id = Str_Of(body.id)
        out = []
        found = false
        for each lst in lists
            if lst.id = id
                found = true
                if not Iptv_Mine(lst) then return Source_WebFail(res, L("Solo ese perfil puede cambiarla."))
                lst = SSync_Copy(lst)
                if act = "shareIptv"
                    lst.shared = not Bool_Of(lst.shared, false)
                    out.Push(lst)
                else if act = "toggleIptv"
                    lst.on = lst.on = false
                    out.Push(lst)
                else if act = "iptvExtra"
                    draft = Source_WebDraft(lst, body)
                    if draft.err <> "" then return Source_WebFail(res, draft.err)
                    if Source_LoginChanged(lst, draft.row)
                        if checked = invalid or Source_LoginChanged(checked, lst) then return Source_WebFail(res, L("No se pudo comprobar la lista. Revisa los datos."))
                    end if
                    lst = draft.row
                    wrong = Source_WebApply(lst, body)
                    if wrong <> "" then return Source_WebFail(res, wrong)
                    out.Push(lst)
                else if act = "iptvEpg"
                    lst.epg = Str_Of(body.epg).Trim()
                    if body.DoesExist("add")
                        lst.epgAdd = Bool_Of(body.add, false)
                        if IsBool(lst.builtInGuide) then lst.builtInGuide = lst.epgAdd or lst.epg = ""
                    end if
                    out.Push(lst)
                else if act = "removeIptv"
                    SSync_NoteRemoved(lst)
                else
                    return Source_WebFail(res, L("Acción desconocida."))
                end if
            else
                out.Push(lst)
            end if
        end for
        if not found then return Source_WebFail(res, L("No se encontró esa lista."))
        lists = out
        if act = "removeIptv" then res.message = L("Lista eliminada.") else res.message = L("Guardado.")
    end if
    Iptv_SaveLists(lists)
    res.savedIptv = lists
    return res
end function

function Source_WebFail(res as object, text as string) as object
    res.ok = false
    res.error = text
    res.reload = false
    return res
end function

sub onSourceWebRequest(event as object)
    task = event.getRoSGNode()
    if m.server = invalid or not task.isSameNode(m.server) then return
    req = event.getData()
    if type(req) <> "roAssociativeArray" or CreateObject("roAppManager").GetUptime().TotalMilliseconds() >= req.expires then return
    result = Source_WebCommit(req.action, req.body, req.checked)
    task.iptvReply = { ticket: req.ticket, result: result }
end sub

' Whitelist phone edits; passwords are write-only and an omitted password stays saved.
function Source_WebDraft(saved as object, body as object) as object
    row = SSync_Copy(saved)
    changes = {}
    fields = ["name", "epg", "userAgent"]
    if saved.type = "m3u" then fields.Push("url")
    if Source_IsXtream(saved) then fields.Append(["server", "user", "pass"])
    if Stalker_Is(saved) then fields.Append(["server", "mac", "user", "pass", "sn", "dev", "dev2", "sig", "tz", "lang", "box"])
    if Stalker_Is(saved) then fields.Delete(2)
    if saved.type = "addon" then fields = []
    for each key in fields
        if body.DoesExist(key)
            text = Str_Of(body[key])
            if key <> "user" and key <> "pass" and key <> "sn" and key <> "dev" and key <> "dev2" and key <> "sig" then text = text.Trim()
            if (key <> "pass" or text <> "") and text <> Str_Of(saved[key])
                row[key] = text
                changes[key] = true
            end if
        end if
    end for
    err = Source_NormalizeDraft(row, changes, false)
    return { row: row, changes: changes, err: err }
end function
