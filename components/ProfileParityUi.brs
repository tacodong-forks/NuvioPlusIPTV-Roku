sub Prof_ParityBlack(rows as object)
    rows.Push(Set_Toggle("amoled", L("Modo AMOLED"), L("Usa un fondo negro puro."), Bool_Of(St_Pref("amoled"), false)))
    if Bool_Of(St_Pref("amoled"), false) then rows.Push(Set_Toggle("blackSurfaces", L("Panel de ajustes negro puro"), "", Bool_Of(St_Pref("blackSurfaces"), false)))
end sub

sub Prof_ParityAmbient(rows as object, ambient as boolean)
    if ambient and type(m.catalogs) = "roArray" and m.catalogs.Count() > 0
        rows.Push(Set_Row("ambientCatalogs", L("Catálogos del modo ambiente"), L("Elige hasta tres catálogos para los fondos."), ""))
    end if
end sub

function Prof_ParityRow(row as string) as boolean
    if row = "amoled" or row = "blackSurfaces"
        St_SetPref(row, not Bool_Of(St_Pref(row), false))
        applyTheme()
        refreshSettings()
    else if row = "ambientCatalogs"
        Prof_AmbientChoose()
    else if row = "updateBanner"
        St_Set("updateBanner", not Bool_Of(St_Get("updateBanner", true), true))
        if not St_Get("updateBanner", true) and m.updateTimer <> invalid
            m.updateTimer.control = "stop"
            m.updateInfo = invalid
        end if
        refreshSettings()
    else if row = "manualUpdate"
        Toast_Show(L("Buscando actualizaciones..."))
        Update_Start(true)
    else if row = "refreshAddons"
        if St_NuvioLinked()
            m.syncToast = true
            startQuietSync(true)
        else
            loadHome()
        end if
        Toast_Show(L("Actualizando addons..."))
    else if row = "privacyPolicy"
        Sheet_Open({ title: L("Política de privacidad"), subtitle: "github.com/tacodong-forks/NuvioPlusIPTV-Roku" + Chr(10) + "PRIVACY.md", items: [{ id: "ok", label: L("Cerrar") }], side: true }, "profOverview", {})
    else if row = "startupSplash"
        St_SetPref(row, not Bool_Of(St_Pref(row), true))
        refreshSettings()
    else if row = "clearTemporaryCache"
        if m.tempCacheTask = invalid then Sheet_Open({ title: L("Borrar archivos temporales"), subtitle: L("Conserva el historial y los ajustes."), focus: 0, side: true, items: [{ id: "cancel", label: L("Cancelar") }, { id: "yes", label: L("Borrar"), danger: true }] }, "profClearTemporaryCache", {})
    else if row = "clearHistory"
        Sheet_Open({ title: L("Borrar historial de Seguir viendo"), subtitle: L("Solo de este perfil."), focus: 0, side: true, items: [{ id: "cancel", label: L("Cancelar") }, { id: "yes", label: L("Borrar"), danger: true }] }, "profClearHistory", {})
    else
        return false
    end if
    return true
end function

function Prof_AmbientKeys() as object
    keys = St_Pref("ambientCatalogs")
    if type(keys) = "roArray" and keys.Count() > 0 then return keys
    keys = St_Pref("heroCatalogs")
    if type(keys) = "roArray" then return keys
    return []
end function

sub Prof_AmbientChoose(focus = 0 as integer)
    picked = St_Pref("ambientCatalogs")
    if type(picked) <> "roArray" then picked = []
    items = [{ id: "auto", label: L("Igual que la portada"), checked: picked.Count() = 0 }]
    seen = {}
    for each c in m.catalogs
        key = Hero_Key(Str_Of(c.key))
        if key <> "" and not seen.DoesExist(key) and not Bool_Of(c.hidden, false)
            seen[key] = true
            checked = false
            for each v in picked
                if v = key then checked = true
            end for
            items.Push({ id: key, label: Str_Of(c.name) + " · " + TypePlural(Str_Of(c.kind)), checked: checked })
        end if
    end for
    Sheet_Open({ title: L("Catálogos del modo ambiente"), subtitle: L("Elige hasta tres catálogos para los fondos."), items: items, focus: focus, side: true }, "profAmbient", items)
end sub

function Prof_ParitySheet(handler as string, choice as string, data as dynamic) as boolean
    if handler = "profClearTemporaryCache"
        if choice = "yes" and m.tempCacheTask = invalid
            Poster_Stop()
            Cal_Stop()
            m.tempCacheTask = CreateObject("roSGNode", "TemporaryCacheTask")
            m.tempCacheTask.pid = St_ActiveProfile().id
            m.tempCacheTask.observeField("result", "onTemporaryCacheCleared")
            m.tempCacheTask.control = "RUN"
        end if
        focusCurrent()
    else if handler = "profClearHistory"
        if choice = "yes"
            St_ClearProgress()
            refreshContinueRow()
            Toast_Show(L("Se borró el historial de Seguir viendo de este perfil."))
        end if
        focusCurrent()
    else if handler = "profAmbient"
        list = St_Pref("ambientCatalogs")
        if type(list) <> "roArray" then list = []
        St_SetPref("ambientCatalogs", Prof_AmbientToggle(list, choice))
        focus = 0
        for i = 0 to data.Count() - 1
            if data[i].id = choice then focus = i
        end for
        Prof_AmbientChoose(focus)
    else
        return false
    end if
    return true
end function

sub Prof_AboutRows(rows as object)
    if CreateObject("roAppInfo").IsDev()
        rows.Push(Set_Toggle("updateBanner", L("Aviso automático de actualizaciones"), "", Bool_Of(St_Get("updateBanner", true), true)))
        rows.Push(Set_Row("manualUpdate", L("Buscar actualizaciones"), "", ""))
    end if
    rows.Push(Set_Row("privacyPolicy", L("Política de privacidad"), "", ""))
end sub

sub onTemporaryCacheCleared(event as object)
    m.tempCacheTask = invalid
    m.posterMap = {}
    m.metaCache = {}
    m.metaCacheCount = 0
    St_Bump()
    m.needsReload = true
    if not m.settingsOpen then loadHome()
    if m.page = "calendar" and not m.settingsOpen then Cal_Load(true)
    if event.getData().ok
        Toast_Show(L("Archivos temporales borrados."))
    else
        Toast_Show(L("No se pudieron borrar todos los archivos temporales."))
    end if
end sub
