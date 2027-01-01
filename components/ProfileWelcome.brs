function Prof_WelcomeEligible(seen as boolean, linked as boolean, addons as boolean, lists as boolean) as boolean
    return not (seen or linked or addons or lists)
end function

function Prof_HasAddons() as boolean
    if Prof_HasItems(St_Get("addons", [])) then return true
    for each p in St_Profiles()
        if Prof_HasItems(St_Get("addons_" + p.id, [])) then return true
    end for
    return false
end function

sub Prof_StartFirstRun()
    seen = St_Get("rokuWelcomeSeen", false) = true or St_Get("authSeen", false) = true or St_Settings().active <> "" or St_Profiles().Count() > 1
    m.profFresh = Prof_WelcomeEligible(seen, St_NuvioLinked(), Prof_HasAddons(), Iptv_All().Count() > 0)
    if m.profFresh and Auth_ShouldGate()
        Auth_Open("onboarding")
    else if not Prof_WelcomeStart()
        Profile_Startup()
    end if
end sub

function Prof_WelcomeStart() as boolean
    if m.profFresh <> true then return false
    m.profFresh = false
    St_Set("rokuWelcomeSeen", true)
    if Prof_HasAddons() or Iptv_All().Count() > 0 then return false
    showProfiles()
    Prof_WelcomeOpen()
    return true
end function

function Prof_AfterRestore(result as object) as boolean
    if m.profRestore <> true then return false
    if result.setupKnown <> true then return false
    m.profRestore = false
    ' The setup-sync store is distinct from the account. If it is enabled,
    ' first let its playlist pull establish the actual state.
    who = SSync_Now()
    if who <> invalid and SSync_State(who.uid, who.pid).on then return false
    return Prof_WelcomeStart()
end function

function Prof_HasItems(v as dynamic) as boolean
    return type(v) = "roArray" and v.Count() > 0
end function

function Prof_GuideTile(id as string, label as string, desc as string, ready as boolean) as object
    badge = ""
    if ready then badge = L("Configurado")
    return { id: id, label: label, desc: desc, badge: badge }
end function

sub Prof_WelcomeOpen()
    integ = St_Integrations()
    items = []
    if Live_On() then items.Push(Prof_GuideTile("live", "IPTV", L("TV en vivo desde M3U, Xtream, Stalker o un complemento."), Iptv_All().Count() > 0))
    items.Push(Prof_GuideTile("addons", L("Complementos"), L("Películas y series de tus complementos."), Prof_HasAddons()))
    items.Push(Prof_GuideTile("integration", "Debrid", L("Conecta TorBox o Premiumize."), Deb_Connected(integ).Count() > 0))
    items.Push(Prof_GuideTile("servers", L("Servidores multimedia"), L("Conecta Plex, Jellyfin o Emby."), Srv_List().Count() > 0))
    items.Push(Prof_GuideTile("nutube", "NuTube", L("Videos de YouTube en Nuvio."), NuTube_On()))
    items.Push(Prof_GuideTile("music", L("Música"), L("Canciones, álbumes y listas."), Music_On()))
    tracking = Str_Of(integ.traktToken) <> "" or Str_Of(integ.simklToken) <> "" or Str_Of(integ.mdbAccess) <> ""
    items.Push(Prof_GuideTile("tracking", L("Seguimiento"), "Trakt, Simkl, MDBList", tracking))
    done = false
    for each tile in items
        if tile.badge <> "" then done = true
    end for
    label = L("Omitir por ahora")
    if done then label = L("Continuar")
    items.Push({ id: "skip", label: label })
    Sheet_Open({ title: L("Configura Nuvio"), items: items, side: true, descriptions: true }, "profWelcome", {})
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
        if choice = "music" or choice = "nutube" then section = "live"
        m.settings.section = section
        if choice = "addons" then m.settings.setupRow = "addons"
        if choice = "servers" then m.settings.setupRow = "srvAdd:plex"
        if choice = "live" then m.settings.setupRow = "liveAdd:m3u"
        if choice = "music" then m.settings.setupRow = "music:on"
        if choice = "nutube" then m.settings.setupRow = "nutube:on"
        if choice = "tracking" then m.settings.setupRow = "trakt"
        if choice = "integration" then m.settings.setupRow = "deb:torbox"
    end if
    return true
end function
