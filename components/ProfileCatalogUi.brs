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
    if r.mode = "profileCopy"
        if r.ok = true
            Toast_Show(L("Ajustes copiados"))
            startQuietSync(true)
        else
            Toast_Show(L("No se pudieron copiar los ajustes."))
        end if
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
            msg = p.name + " → " + data.name + Chr(10) + L("Solo se copian los ajustes de TV. No se copian claves ni listas IPTV.")
            Sheet_Open({ title: L("Copiar ajustes"), subtitle: msg, items: [{ id: "cancel", label: L("Cancelar") }, { id: "yes", label: L("Copiar ajustes"), danger: true }], side: true, focus: 0 }, "profCopyApply", { source: p.remote, target: data.remote })
        else
            focusCurrent()
        end if
        return true
    end if
    if handler = "profCopyApply"
        if choice = "yes" and m.profTask = invalid and m.accountTask = invalid and m.pushTask = invalid
            if St_Get("profilesDirty", false) = true
                Toast_Show(L("Espera a que termine la sincronización."))
            else
                Prof_CatalogRun("profileCopy", data)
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
