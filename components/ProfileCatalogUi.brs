sub Prof_CatalogOpen(kind as string, profile as object)
    if m.profTask <> invalid then return
    if kind = "copy"
        items = [{ id: "cancel", label: L("Cancelar") }]
        for each p in St_Profiles()
            if p.id <> profile.id and ToInt(p.remote, 0) > 0 and p.pin <> true then items.Push({ id: p.id, label: p.name })
        end for
        Sheet_Open({ title: L("Copiar ajustes"), items: items, side: true }, "profCopySource", profile)
    else
        Prof_CatalogRun("profileCatalog", { kind: kind, profile: profile })
    end if
end sub

sub Prof_CatalogRun(mode as string, data as object)
    m.profData = data
    m.profTask = CreateObject("roSGNode", "AccountTask")
    m.profTask.mode = mode
    m.profTask.params = data
    m.profTask.observeField("result", "onProfCatalogResult")
    m.profTask.control = "RUN"
    Toast_Show(L("Cargando..."))
    focusCurrent()
end sub

sub onProfCatalogResult(event as object)
    task = event.getRoSGNode()
    if m.profTask = invalid or not task.isSameNode(m.profTask) then return
    m.profTask = invalid
    r = task.result
    data = m.profData
    m.profData = invalid
    if Bool_Of(m.pendingSync, false)
        m.pendingSync = false
        startQuietSync(true)
    end if
    if r.mode = "profileCopy"
        Prof_ShowNotice(r)
        if r.ok = true
            Toast_Show(L("Ajustes copiados"))
        else if Str_Of(data.createdName) <> "" and r.profileNotice <> "collision"
            Toast_Show(L("Se creó el perfil, pero no se copiaron los ajustes."))
        else
            Toast_Show(L("No se pudieron copiar los ajustes."))
        end if
        if r.ok = true or r.profileNotice = "collision" then startQuietSync(true)
        return
    end if
    if not m.settingsOpen and not m.profiles.visible then return
    if m.sheet.visible then return
    title = L("Elegir avatar")
    selected = Str_Of(data.profile.avatarId)
    if data.kind = "background"
        title = L("Elegir fondo")
        selected = Str_Of(data.profile.backgroundId)
    end if
    if r.ok <> true or r.items.Count() = 0
        Toast_Show(L("No hay opciones disponibles."))
        return
    end if
    items = []
    byId = {}
    for each row in r.items
        byId[row.id] = row
        items.Push({ id: row.id, label: row.label, photo: row.uri, checked: row.id = selected })
    end for
    Sheet_Open({ title: title, items: items, side: true }, "profCosmetic", { kind: data.kind, id: data.profile.id, items: byId })
end sub

function Prof_CatalogChosen(handler as string, choice as string, data as dynamic) as boolean
    if handler = "profCopySource"
        profiles = St_Profiles()
        idx = St_ProfileIndex(profiles, choice)
        if idx >= 0
            p = profiles[idx]
            msg = p.name + " → " + data.name + Chr(10) + L("Solo se copian ajustes compatibles de reproducción y diseño. No se copian claves ni listas IPTV.")
            cfg = { source: p.remote, target: data.remote, summary: msg, playback: false, layout: false }
            Prof_CopyConfirm(cfg)
        else
            focusCurrent()
        end if
        return true
    end if
    if handler = "profCopyApply"
        if choice = "select"
            Prof_CopyChoices(data)
            return true
        end if
        if choice = "yes" and m.profTask = invalid and m.accountTask = invalid and m.pushTask = invalid
            if St_Get("profilesDirty", false) = true or St_SyncDirty("n" + data.source.ToStr()).DoesExist("settings") or St_SyncDirty("n" + data.target.ToStr()).DoesExist("settings")
                Toast_Show(L("Espera a que termine la sincronización."))
            else
                Prof_CatalogRun("profileCopy", data)
            end if
        end if
        focusCurrent()
        return true
    end if
    if handler = "profCopyChoices"
        if choice = "playback" or choice = "layout"
            data[choice] = data[choice] <> true
            Prof_CopyChoices(data)
        else if choice = "apply"
            data.groups = []
            for each group in ["playback", "layout"]
                if data[group] = true then data.groups.Push(group)
            end for
            if data.groups.Count() = 0 then Prof_CopyChoices(data) else Prof_CopyConfirm(data)
        else
            Prof_CopyConfirm(data)
        end if
        return true
    end if
    if handler = "profCreateSource"
        if choice = "cancel"
            focusCurrent()
            return true
        end if
        if not Prof_CanEdit() then return true
        profiles = St_Profiles()
        idx = St_ProfileIndex(profiles, choice)
        if choice <> "fresh" and idx < 0 then return true
        ready = not St_Get("profilesDirty", false)
        if idx >= 0 then ready = ready and not St_SyncDirty(profiles[idx].id).DoesExist("settings")
        p = St_AddProfile(data.name)
        if p = invalid
            showMessage(L("No se creó"), Profile_Limit())
            return true
        end if
        refreshMenu()
        refreshSettings()
        if m.profiles.visible then showProfiles()
        if idx >= 0
            if ready
                Prof_CatalogRun("profileCopy", { source: profiles[idx].remote, target: p.remote, createdName: p.name })
            else
                Toast_Show(L("Se creó el perfil, pero no se copiaron los ajustes."))
            end if
        end if
        focusCurrent()
        return true
    end if
    if handler <> "profCosmetic" then return false
    profiles = St_Profiles()
    idx = St_ProfileIndex(profiles, data.id)
    item = data.items[choice]
    if idx >= 0 and item <> invalid and St_NuvioLinked() and Prof_CanEdit()
        p = profiles[idx]
        if data.kind = "avatar"
            p.avatarId = item.id
            p.avatar = item.uri
            St_Set("profiles", profiles)
            St_ProfileEdit(p, { avatar_id: item.id })
        else
            p.backgroundId = item.id
            p.backgroundUrl = ""
            St_Set("profiles", profiles)
            St_ProfileEdit(p, { profile_background_id: item.id })
        end if
        applyTheme()
        if m.profiles.visible then showProfiles()
    end if
    focusCurrent()
    return true
end function

sub onProfManage()
    if m.profiles.manage <> "__add" then Profile_Sheet(m.profiles.manage, 0)
end sub

sub onProfHighlight()
    if not m.profiles.visible then return
    list = St_Profiles()
    idx = St_ProfileIndex(list, m.profiles.highlight)
    m.profiles.background = ""
    if idx < 0 or not St_NuvioLinked() then return
    p = list[idx]
    if Left(LCase(p.backgroundUrl), 8) = "https://"
        m.profiles.background = p.backgroundUrl
    else if p.backgroundId <> "" and m.profBgTask = invalid
        m.profBgRequested = p.backgroundId
        m.profBgTask = CreateObject("roSGNode", "AccountTask")
        m.profBgTask.mode = "profileBackground"
        m.profBgTask.params = { id: p.backgroundId }
        m.profBgTask.observeField("result", "onProfBackground")
        m.profBgTask.control = "RUN"
    end if
end sub

sub onProfBackground(event as object)
    m.profBgTask = invalid
    if not m.profiles.visible then return
    list = St_Profiles()
    idx = St_ProfileIndex(list, m.profiles.highlight)
    if idx < 0 then return
    if list[idx].backgroundId <> m.profBgRequested
        onProfHighlight()
    else
        r = event.getData()
        if r.ok = true and r.id = list[idx].backgroundId then m.profiles.background = r.uri
    end if
end sub

sub Prof_CreateSource(name as string)
    items = [{ id: "fresh", label: L("Empezar de cero") }]
    for each p in St_Profiles()
        if ToInt(p.remote, 0) > 0 and p.pin <> true then items.Push({ id: p.id, label: L("Copiar ajustes") + ": " + p.name })
    end for
    items.Push({ id: "cancel", label: L("Cancelar") })
    Sheet_Open({ title: L("Nuevo perfil"), subtitle: name, items: items, side: true }, "profCreateSource", { name: name })
end sub

sub Prof_CopyConfirm(data as object)
    items = [{ id: "cancel", label: L("Cancelar") }, { id: "select", label: L("Elegir ajustes") }]
    label = L("Copiar ajustes")
    if type(data.groups) = "roArray"
        label = L("Copiar ajustes seleccionados")
    end if
    items.Push({ id: "yes", label: label, danger: true })
    Sheet_Open({ title: L("Copiar ajustes"), subtitle: data.summary, items: items, side: true, focus: 0 }, "profCopyApply", data)
end sub

sub Prof_CopyChoices(data as object)
    items = [{ id: "playback", label: L("Reproducción"), checked: data.playback = true }, { id: "layout", label: L("Diseño"), checked: data.layout = true }, { id: "apply", label: L("Aplicar") }, { id: "cancel", label: L("Cancelar") }]
    Sheet_Open({ title: L("Elegir ajustes"), items: items, side: true }, "profCopyChoices", data)
end sub
