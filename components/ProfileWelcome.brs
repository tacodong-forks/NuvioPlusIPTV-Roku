function Prof_WelcomeEligible(seen as boolean, linked as boolean, addons as boolean, lists as boolean) as boolean
    return not (seen or linked or addons or lists)
end function

function Prof_WelcomeStart() as boolean
    addons = Prof_HasItems(St_Get("addons", []))
    for each p in St_Profiles()
        addons = addons or Prof_HasItems(St_Get("addons_" + p.id, []))
    end for
    seen = St_Get("rokuWelcomeSeen", false) = true or St_Get("authSeen", false) = true or St_Settings().active <> ""
    if not Prof_WelcomeEligible(seen, St_NuvioLinked(), addons, Iptv_All().Count() > 0) then return false
    St_Set("rokuWelcomeSeen", true)
    St_Set("authSeen", true)
    showProfiles()
    Prof_WelcomeOpen()
    return true
end function

function Prof_HasItems(v as dynamic) as boolean
    return type(v) = "roArray" and v.Count() > 0
end function

sub Prof_WelcomeOpen()
    items = []
    if Live_On() then items.Push({ id: "live", label: L("TV en vivo") })
    items.Push({ id: "addons", label: L("Complementos") })
    items.Push({ id: "integration", label: L("Servicios conectados") })
    items.Push({ id: "servers", label: L("Servidores multimedia") })
    items.Push({ id: "music", label: L("Música y NuTube") })
    items.Push({ id: "tracking", label: "Trakt / Simkl / MDBList" })
    items.Push({ id: "account", label: L("Cuenta de Nuvio") })
    items.Push({ id: "skip", label: L("Omitir por ahora") })
    Sheet_Open({ title: L("Configura Nuvio"), items: items, side: true }, "profWelcome", {})
end sub

function Prof_WelcomeChosen(handler as string, choice as string) as boolean
    if handler <> "profWelcome" then return false
    if choice = "skip"
        focusCurrent()
    else
        m.profiles.visible = false
        m.welcomeSettings = true
        openSettings()
        section = choice
        if choice = "addons" or choice = "servers" then section = "content"
        if choice = "music" then section = "live"
        m.settings.section = section
        if choice = "addons" then m.settings.setupRow = "addons"
        if choice = "servers" then m.settings.setupRow = "srvAdd:plex"
        if choice = "live" then m.settings.setupRow = "liveAdd:m3u"
        if choice = "music" then m.settings.setupRow = "music:on"
        if choice = "tracking" then m.settings.setupRow = "trakt"
        if choice = "integration" then m.settings.setupRow = "deb:torbox"
    end if
    return true
end function
