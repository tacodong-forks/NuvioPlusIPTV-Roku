' The draft lives only on the main scene until Save; existing IDs are retained.
sub Source_Form(kind as string, lst as dynamic)
    Source_FormCancel()
    row = { type: kind, owner: Iptv_Pid(), on: true }
    if lst <> invalid then row = Stalker_EditForm(lst)
    m.sourceForm = { row: row, pid: Iptv_Pid(), advanced: false, original: lst, changes: {}, pin: Str_Of(Iptv_Prefs().pin), locked: Source_LoginsLocked() }
    Source_FormShow()
end sub

sub Source_FormField(items as object, row as object, key as string, label as string, secret = false as boolean)
    text = Str_Of(row[key])
    if secret and key <> "pass" and Len(text) > 80 then text = Left(text, 77) + "..."
    if key = "pass" and text <> "" then text = "••••"
    items.Push({ id: "field:" + key, label: label, badge: text, chevron: true })
end sub

sub Source_FormShow()
    if not Source_FormActive() then return
    row = m.sourceForm.row
    items = []
    Source_FormField(items, row, "name", L("Nombre de la lista"))
    if Source_IsXtream(row)
        Source_FormField(items, row, "server", L("Servidor"), true)
        Source_FormField(items, row, "user", L("Usuario"), true)
        Source_FormField(items, row, "pass", L("Contraseña"), true)
        items.Push({ id: "field:backups", label: L("Servidores de respaldo"), badge: Source_Backups(row).Count().ToStr() })
    else if Stalker_Is(row)
        Source_FormField(items, row, "server", L("Dirección del portal"), true)
        Source_FormField(items, row, "mac", L("Dirección MAC"), true)
    else
        Source_FormField(items, row, "url", L("Dirección de la lista M3U"), true)
    end if
    Source_FormField(items, row, "epg", L("Guía (EPG)"), true)
    if not Stalker_Is(row) then Source_FormField(items, row, "userAgent", L("Agente de usuario"))
    if Stalker_Is(row)
        items.Push({ id: "advanced", label: L("Opciones avanzadas"), checked: m.sourceForm.advanced })
        if m.sourceForm.advanced
            Source_FormField(items, row, "user", L("Usuario"), true)
            Source_FormField(items, row, "pass", L("Contraseña"), true)
            modelName = Str_Of(row.box)
            if modelName = "" then modelName = "MAG250"
            items.Push({ id: "box", label: L("Modelo"), badge: modelName })
            Source_FormField(items, row, "sn", L("Número de serie"), true)
            Source_FormField(items, row, "dev", L("ID del dispositivo"), true)
            Source_FormField(items, row, "dev2", L("ID del dispositivo 2"), true)
            Source_FormField(items, row, "sig", L("Firma"), true)
            Source_FormField(items, row, "tz", L("Zona horaria"))
            Source_FormField(items, row, "lang", L("Idioma"))
        end if
    end if
    if row.type <> "m3u" and not Stalker_Is(row) then items.Push({ id: "toggle:liveEnabled", label: L("Incluir canales de TV"), checked: Bool_Of(row.liveEnabled, true) })
    if Bool_Of(row.liveEnabled, true)
        items.Push({ id: "toggle:sportsonly", label: L("Solo para Deportes"), checked: Source_SportsOnly(row) })
        items.Push({ id: "toggle:builtInGuide", label: L("Cargar guía de la lista"), checked: Source_BuiltIn(row) })
    end if
    if not Stalker_Is(row) and not Source_SportsOnly(row) then items.Push({ id: "toggle:importVod", label: L("Incluir películas y series"), checked: Source_ImportVod(row) })
    items.Push({ id: "cancel", label: L("Cancelar") })
    if m.sourceForm.task = invalid then items.Push({ id: "save", label: L("Guardar") })
    Sheet_Open({ title: L("Administrar listas"), items: items, focus: ToInt(m.sourceForm.focus, 0), side: true }, "srcForm", { items: items })
end sub

function Source_FormChoice(handler as string, choice as string, data as dynamic) as boolean
    if handler <> "srcForm" and handler <> "srcBox" then return false
    if not Source_FormActive() then return true
    row = m.sourceForm.row
    if handler = "srcBox"
        if Left(choice, 3) = "MAG" then Source_FormPut("box", choice)
        Source_FormShow()
        return true
    end if
    for i = 0 to data.items.Count() - 1
        if data.items[i].id = choice then m.sourceForm.focus = i
    end for
    if choice = "cancel" or choice = "" or choice = "__back__"
        Source_FormCancel()
        focusCurrent()
    else if choice = "advanced"
        m.sourceForm.advanced = not m.sourceForm.advanced
        Source_FormShow()
    else if choice = "box"
        if Str_Of(row.box) = "" then modelValue = "MAG250" else modelValue = row.box
        items = []
        for each model in ["MAG250", "MAG254", "MAG256", "MAG322", "MAG324", "MAG420", "MAG520"]
            items.Push({ id: model, label: model, checked: modelValue = model })
        end for
        Sheet_Open({ title: L("Modelo"), items: items, side: true }, "srcBox", {})
    else if Left(choice, 7) = "toggle:"
        field = Mid(choice, 8)
        defaultOn = field <> "sportsonly"
        if field = "builtInGuide" then defaultOn = Source_BuiltIn(row)
        if field = "importVod" then defaultOn = Source_ImportVod(row)
        Source_FormPut(field, not Bool_Of(row[field], defaultOn))
        Source_FormShow()
    else if Left(choice, 6) = "field:"
        field = Mid(choice, 7)
        text = Str_Of(row[field])
        if field = "backups" then text = Source_Backups(row).Join(", ")
        if field = "tz" and text = "" then text = "UTC"
        if field = "lang" and text = "" then text = "en"
        showKeyboard("srcEdit:" + field, data.items[m.sourceForm.focus].label, text, {})
    else if choice = "review"
        Source_FormShow()
    else if choice = "anyway"
        Source_FormCommit()
    else if choice = "save"
        Source_FormSave()
    end if
    return true
end function

function Source_FormText(kind as string, text as string) as boolean
    if Left(kind, 8) <> "srcEdit:" then return false
    if not Source_FormActive() then return true
    field = Mid(kind, 9)
    row = m.sourceForm.row
    if field = "backups"
        parts = []
        for each part in text.Split(",")
            if part.Trim() <> ""
                if Source_Host(part) = "" or parts.Count() >= Source_MaxBackups()
                    Source_FormShow()
                    Toast_Show(L("Escribe solo la dirección del servidor, sin usuario ni contraseña."))
                    return true
                end if
                parts.Push(part)
            end if
        end for
        Source_FormPut("backups", Source_HostList(parts, Str_Of(row.server)))
    else if field = "pass" or field = "user" or field = "sn" or field = "dev" or field = "dev2" or field = "sig"
        Source_FormPut(field, text)
    else
        Source_FormPut(field, text.Trim())
    end if
    Source_FormShow()
    return true
end function

function Source_FormActive() as boolean
    f = m.sourceForm
    if f = invalid then return false
    if f.pid = Iptv_Pid() and f.locked = Source_LoginsLocked() and f.pin = Str_Of(Iptv_Prefs().pin) then return true
    Source_FormCancel()
    return false
end function

sub Source_FormCancel()
    if m.sourceForm <> invalid and m.sourceForm.task <> invalid
        m.sourceForm.task.unobserveField("result")
        m.sourceForm.task.control = "STOP"
    end if
    m.sourceForm = invalid
end sub

sub Source_FormPut(key as string, value as dynamic)
    if FormatJson(m.sourceForm.row[key]) = FormatJson(value) then return
    m.sourceForm.row[key] = value
    m.sourceForm.changes[key] = true
end sub

sub Source_FormSave()
    f = m.sourceForm
    if f.task <> invalid then return
    if f.original <> invalid and f.changes.Count() = 0
        Source_FormCancel()
        focusCurrent()
        return
    end if
    row = f.row
    err = Source_NormalizeDraft(row, f.changes, f.original = invalid)
    if err <> ""
        Toast_Show(err)
        Source_FormShow()
        return
    end if
    if Source_LoginChanged(f.original, row)
        f.task = CreateObject("roSGNode", "IptvTask")
        f.task.mode = "sourceCheck"
        f.task.params = { row: row }
        f.task.observeField("result", "onSourceFormCheck")
        f.task.control = "RUN"
        Sheet_Open({ title: L("Comprobando la lista..."), items: [{ id: "cancel", label: L("Cancelar") }], side: true }, "srcForm", { items: [{ id: "cancel" }] })
    else
        Source_FormCommit()
    end if
end sub

sub onSourceFormCheck(event as object)
    if not Source_FormActive() then return
    task = event.getRoSGNode()
    if m.sourceForm.task = invalid or not task.isSameNode(m.sourceForm.task) then return
    task.unobserveField("result")
    m.sourceForm.task = invalid
    if Bool_Of(task.result.ok, false)
        Source_FormCommit()
    else
        items = [{ id: "review", label: L("Cambiar") }, { id: "anyway", label: L("Guardar de todos modos") }, { id: "cancel", label: L("Cancelar") }]
        Sheet_Open({ title: L("No se pudo comprobar la lista. Revisa los datos."), items: items, side: true }, "srcForm", { items: items })
    end if
end sub

sub Source_FormCommit()
    f = m.sourceForm
    lists = Live_Lists()
    if not Source_CommitDraft(lists, f.row, f.original, f.changes)
        Source_FormCancel()
        Sheet_Close()
        focusCurrent()
        return
    end if
    Source_FormCancel()
    Sheet_Close()
    Live_SaveLists(lists)
    refreshSettings()
    focusCurrent()
    Live_UpdateNotice(L("Actualizando canales y guía..."))
end sub
