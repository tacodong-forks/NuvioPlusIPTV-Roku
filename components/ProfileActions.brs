sub Prof_PinOpen(p as object, action as string)
    m.profPinAction = action
    m.profCurrentPin = ""
    m.profNewPin = ""
    Pin_Open(p)
    Prof_PinHeading(action)
end sub

sub Prof_PinHeading(action as string)
    heading = L("Introduce el PIN actual")
    if action = "set" then heading = L("Introduce el PIN nuevo")
    if action = "confirm" then heading = L("Confirma el PIN nuevo")
    m.pinPad.prompt = heading
end sub

sub Prof_PinCancel()
    m.profPinAction = ""
    m.profCurrentPin = ""
    m.profNewPin = ""
    m.pinPad.prompt = ""
    Pin_Close()
end sub

sub Prof_PinDone(r as object)
    action = Str_Of(m.profPinAction)
    m.pinPad.working = false
    if action = "change" or action = "delete"
        if r.ok = true and r.unlocked = true
            if action = "delete"
                pid = m.pinProfile.id
                Prof_PinCancel()
                Prof_DeleteConfirmed(pid)
            else
                m.profPinAction = "set"
                m.pinPad.error = ""
                Prof_PinHeading("set")
            end if
            return
        end if
        m.profCurrentPin = ""
    else if r.ok = true
        profiles = St_Profiles()
        idx = St_ProfileIndex(profiles, m.pinProfile.id)
        if idx >= 0
            profiles[idx].pin = action <> "remove"
            St_Set("profiles", profiles)
        end if
        Prof_PinCancel()
        if m.profiles.visible then showProfiles()
        refreshSettings()
        return
    else if r.currentRequired = true
        m.profCurrentPin = ""
        m.profPinAction = "change"
        Prof_PinHeading("change")
    end if
    msg = L("PIN incorrecto. Intenta de nuevo.")
    if r.ok <> true and action = "confirm" and r.currentRequired <> true
        m.profCurrentPin = ""
        m.profPinAction = "set"
        if m.pinProfile.pin = true then m.profPinAction = "change"
        Prof_PinHeading(m.profPinAction)
        msg = L("No se pudo guardar el PIN.")
    end if
    if Str_Of(r.error) <> "" then msg = r.error
    if ToInt(r.retry, 0) > 0 then msg = L("Perfil bloqueado. Intenta de nuevo en") + " " + ToInt(r.retry, 0).ToStr() + " s."
    m.pinPad.error = msg
end sub

sub Prof_DeleteConfirmed(pid as string)
    if not Profile_Delete(pid) then return
    applyTheme()
    refreshSettings()
    if m.profiles.visible then showProfiles() else focusCurrent()
end sub

sub Prof_Use(p as object)
    if p.pin = true and St_NuvioLinked()
        Pin_Open(p)
    else
        Profile_Enter(p.id)
    end if
end sub

sub Prof_SignOut()
    subtitle = L("Tus datos locales se conservan.")
    if St_Get("profilesDirty", false) = true then subtitle = subtitle + Chr(10) + L("Se perderán los cambios de perfil sin guardar.")
    Sheet_Open({ title: L("Cerrar sesión"), subtitle: subtitle, items: [{ id: "no", label: L("Cancelar") }, { id: "yes", label: L("Cerrar sesión"), danger: true }], focus: 0, side: true }, "profLogout", {})
end sub

function Prof_ExtraChosen(handler as string, choice as string, data as dynamic) as boolean
    if handler = "profOverview"
        focusCurrent()
        return true
    end if
    if handler = "profLogout"
        if choice = "yes"
            if m.accountTask <> invalid or m.pushTask <> invalid or m.progressTask <> invalid or m.profTask <> invalid or m.profBgTask <> invalid
                startQuietSync(true)
                Toast_Show(L("Espera a que termine la sincronización."))
            else
                integ = St_Integrations()
                integ.nuvioAccess = ""
                integ.nuvioRefresh = ""
                integ.nuvioEmail = ""
                integ.nuvioLastSync = ""
                Prof_DiscardPending()
                m.pushTimer.control = "stop"
                m.pendingSync = false
                St_SaveIntegrations(integ)
                m.profOverview = invalid
                refreshSettings()
            end if
        end if
        focusCurrent()
        return true
    end if
    return Prof_CatalogChosen(handler, choice, data)
end function

function Prof_CanEdit() as boolean
    if not St_NuvioLinked() then return true
    if m.accountTask = invalid and m.pushTask = invalid and m.pinTask = invalid and m.profTask = invalid then return true
    Toast_Show(L("Espera a que termine la sincronización."))
    focusCurrent()
    return false
end function

sub Prof_AccountOverview()
    items = []
    if type(m.profOverview) = "roArray"
        for each item in m.profOverview
            items.Push(item)
        end for
    end if
    if items.Count() = 0
        startQuietSync(true)
        Toast_Show(L("Sincronizando con Nuvio..."))
        focusCurrent()
    else
        Sheet_Open({ title: L("Cuenta de Nuvio"), subtitle: L("Complementos") + " / " + L("Biblioteca") + " / " + L("Seguir viendo"), items: items, side: true }, "profOverview", {})
    end if
end sub

sub Prof_ShowNotice(result as dynamic)
    if type(result) <> "roAssociativeArray" then return
    if result.profileNotice = "collision"
        Toast_Show(L("Otro dispositivo ya creó ese perfil."))
    else if result.profileNotice = "incomplete" and m.profIncompleteShown <> true
        m.profIncompleteShown = true
        Toast_Show(L("No se pudieron guardar los cambios de perfil."))
    else if result.profileNotice = "" and St_Get("profilesDirty", false) <> true
        m.profIncompleteShown = false
    end if
end sub
