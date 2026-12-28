' NuTube in the main scene: the side menu item, its page and player, menus and settings.

function NuTube_On() as boolean
    return Bool_Of(NuSt_Prefs().on, false)
end function

' Called when a profile's settings are read. The page exists only while it's used.
sub NuTube_Apply()
    on = NuTube_On()
    if m.nav.nutube <> on then m.nav.nutube = on
    pid = Str_Of(St_ActiveProfile().id)
    if on and m.nutubeFor = pid then return
    m.nutubeFor = pid
    NuTube_Close()
    if m.nutube <> invalid
        m.top.removeChild(m.nutube)
        m.nutube = invalid
    end if
end sub

sub NuTube_ShowPage(visible as boolean)
    if not visible
        NuTube_Close()
        if m.nutube <> invalid
            m.nutube.visible = false
            if App_Lite()
                m.top.removeChild(m.nutube)
                m.nutube = invalid
            end if
        end if
        return
    end if
    if not m.global.hasField("nutubeVisitor") then m.global.addFields({ nutubeVisitor: "", nutubePause: 0, nutubeFile: 0, nutubeLight: false, nutubeLang: Lang_UiCode() })
    if m.nutube = invalid
        m.nutube = CreateObject("roSGNode", "NuTubeScreen")
        NuTube_Insert(m.nutube, m.settings)
        m.nutube.observeField("event", "onNuTubeEvent")
    end if
    m.nutube.visible = true
    m.nutube.callFunc("NuS_Do", { act: "home" })
end sub

' Puts a new screen just below another one.
sub NuTube_Insert(node as object, below as object)
    for i = 0 to m.top.getChildCount() - 1
        if below.isSameNode(m.top.getChild(i))
            m.top.insertChild(node, i)
            return
        end if
    end for
    m.top.appendChild(node)
end sub

sub NuTube_Focus()
    if m.nutubePlayer <> invalid
        m.nutubePlayer.callFunc("NuP_Do", { act: "focus" })
    else if m.nutube <> invalid
        m.nutube.callFunc("NuS_Focus", invalid)
    end if
end sub

sub NuTube_Play(item as object, queue as object)
    if m.nutubePlayer = invalid
        m.nutubePlayer = CreateObject("roSGNode", "NuTubePlayer")
        NuTube_Insert(m.nutubePlayer, m.trailerPlayer)
        m.nutubePlayer.observeField("event", "onNuTubePlayer")
    end if
    m.nutubePlayer.callFunc("NuP_Do", { act: "play", item: item, queue: queue })
end sub

sub NuTube_Close()
    if m.nutubePlayer = invalid then return
    m.nutubePlayer.unobserveField("event")
    m.nutubePlayer.callFunc("NuP_Do", { act: "stop" })
    m.top.removeChild(m.nutubePlayer)
    m.nutubePlayer = invalid
    if m.nutube <> invalid then m.nutube.callFunc("NuS_Do", { act: "played" })
end sub

sub onNuTubePlayer()
    m.lastAct = "onNuTubePlayer"
    if m.nutubePlayer = invalid then return
    ev = m.nutubePlayer.event
    if ev = invalid then return
    if ev.action = "close"
        NuTube_Close()
        if not overlayOpen() then focusPage()
    else if ev.action = "menu"
        NuTube_PlayerSheet(ev)
    end if
end sub

sub onNuTubeEvent()
    m.lastAct = "onNuTubeEvent"
    if m.nutube = invalid then return
    ev = m.nutube.event
    if ev = invalid then return
    if ev.action = "nav"
        focusNav()
    else if ev.action = "toast"
        Toast_Show(ev.text)
    else if ev.action = "search"
        showKeyboard("nutubeSearch", L("Buscar en YouTube"), ev.text, {})
    else if ev.action = "play"
        NuTube_Play(ev.item, ev.queue)
    else if ev.action = "follow"
        NuTube_Follow(ev.id, ev.title, ev.pic)
    else if ev.action = "options"
        NuTube_CardSheet(ev)
    end if
end sub

function NuTube_Keyboard(kind as string, text as string) as boolean
    if kind <> "nutubeSearch" then return false
    if text.Trim() <> "" and m.nutube <> invalid then m.nutube.callFunc("NuS_Do", { act: "search", query: text.Trim() })
    return true
end function

sub NuTube_Follow(id as string, title as string, pic as string)
    on = NuSt_ToggleChannel(id, title, pic)
    if on = invalid
        Toast_Show(L("Ya sigues 40 canales. Deja de seguir alguno primero."))
    else if on
        Toast_Show(L("Ahora sigues {c} en este Roku.").Replace("{c}", title))
    else
        Toast_Show(L("Dejaste de seguir {c}.").Replace("{c}", title))
    end if
    if m.nutube <> invalid then m.nutube.callFunc("NuS_Do", { act: "changed" })
end sub

' ---- Menus ----

function NuTube_FollowItem(id as string) as object
    if NuSt_Follows(id) then return { id: "follow", label: L("Dejar de seguir el canal") }
    return { id: "follow", label: L("Seguir el canal en este Roku") }
end function

sub NuTube_CardSheet(ev as object)
    items = []
    it = ev.item
    title = "NuTube"
    if it <> invalid
        title = Str_Of(it.t)
        if it.kind = "video"
            items.Push({ id: "play", label: L("Reproducir") })
            if NuSt_ResumeAt(it.id) > 0 then items.Push({ id: "start", label: L("Empezar desde el principio") })
        end if
        if Str_Of(it.ci) <> ""
            items.Push({ id: "channel", label: L("Ver el canal") })
            items.Push(NuTube_FollowItem(it.ci))
        else if it.kind = "channel"
            items.Push(NuTube_FollowItem(it.id))
        end if
        if Nu_IndexOf(NuSt_List("History"), it.id) >= 0 then items.Push({ id: "forget", label: L("Quitar del historial") })
    end if
    if ev.kind = "home" and NuSt_List("Searches").Count() > 0 then items.Push({ id: "searches", label: L("Borrar búsquedas recientes") })
    if items.Count() = 0 then return
    items.Push({ id: "close", label: L("Cerrar") })
    Sheet_Open({ title: title, items: items }, "nutubeCard", it)
end sub

sub NuTube_PlayerSheet(ev as object)
    m.nutubePlayer.callFunc("NuP_Do", { act: "sheet" })
    items = []
    if not ev.live
        items.Push({ id: "captions", label: L("Subtítulos") })
        items.Push({ id: "restart", label: L("Empezar desde el principio") })
        items.Push({ id: "sponsor", label: L("Saltar patrocinios (SponsorBlock)"), checked: Bool_Of(NuSt_Prefs().sponsor, false) })
    end if
    if Str_Of(ev.item.ci) <> ""
        items.Push({ id: "channel", label: L("Ver el canal") })
        items.Push(NuTube_FollowItem(ev.item.ci))
    end if
    if not ev.tried then items.Push({ id: "light", label: L("El video no se ve bien: probar otra versión") })
    items.Push({ id: "close", label: L("Cerrar") })
    Sheet_Open({ title: Str_Of(ev.item.t), items: items }, "nutubePlayer", ev)
end sub

sub NuTube_CaptionSheet(ev as object)
    items = [{ id: "-1", label: L("Desactivados"), checked: ev.track < 0 }]
    ' The app's language and English come first.
    for turn = 0 to 2
        for i = 0 to ev.tracks.Count() - 1
            base = LCase(ev.tracks[i].lang).Split("-")[0]
            place = 2
            if base = "en" then place = 1
            if base = Lang_UiCode() then place = 0
            if place = turn then items.Push({ id: i.ToStr(), label: Str_Of(ev.tracks[i].name), checked: i = ev.track })
        end for
    end for
    text = ""
    if ev.tracks.Count() = 0 then text = L("Este video no tiene subtítulos.")
    Sheet_Open({ title: L("Subtítulos"), subtitle: text, items: items }, "nutubeCaptions", ev)
end sub

function NuTube_Sheet(handler as string, choice as string, data as dynamic) as boolean
    if Left(handler, 6) <> "nutube" then return false
    if handler = "nutubeCaptions"
        if m.nutubePlayer <> invalid and choice <> "" then m.nutubePlayer.callFunc("NuP_Do", { act: "captions", index: choice.ToInt() })
    else if handler = "nutubePlayer"
        if m.nutubePlayer = invalid
            focusCurrent()
            return true
        end if
        if choice = "captions"
            NuTube_CaptionSheet(data)
            return true
        else if choice = "restart" or choice = "light"
            m.nutubePlayer.callFunc("NuP_Do", { act: choice })
        else if choice = "sponsor"
            NuSt_SetPref("sponsor", not Bool_Of(NuSt_Prefs().sponsor, false))
            m.nutubePlayer.callFunc("NuP_Do", { act: "segments" })
        else if choice = "channel"
            NuTube_Close()
            NuTube_OpenChannel(data.item)
        else if choice = "follow"
            NuTube_Follow(data.item.ci, Str_Of(data.item.c), "")
        end if
    else if handler = "nutubeCard"
        if choice = "play"
            NuTube_Play(data, [])
        else if choice = "start"
            NuSt_Watched(data, 0, 0)
            NuTube_Play(data, [])
        else if choice = "channel"
            NuTube_OpenChannel(data)
        else if choice = "follow"
            if data.kind = "channel" then NuTube_Follow(data.id, Str_Of(data.t), Str_Of(data.p)) else NuTube_Follow(data.ci, Str_Of(data.c), "")
        else if choice = "forget"
            NuSt_SaveList("History", Nu_Without(NuSt_List("History"), data.id))
            m.nutube.callFunc("NuS_Do", { act: "changed" })
        else if choice = "searches"
            NuSt_SaveList("Searches", [])
            m.nutube.callFunc("NuS_Do", { act: "changed" })
        end if
    end if
    focusCurrent()
    return true
end function

sub NuTube_OpenChannel(it as object)
    if m.nutube <> invalid then m.nutube.callFunc("NuS_Do", { act: "channel", id: it.ci, title: Str_Of(it.c) })
end sub

' ---- Settings ----

function NuTube_Section() as object
    p = NuSt_Prefs()
    on = Bool_Of(p.on, false)
    sec = { id: "nutube", label: "NuTube", subtitle: L("YouTube dentro de la app, sin iniciar sesión"), rows: [] }
    sec.rows.Push(Set_Toggle("nutube:on", L("Mostrar NuTube en el menú"), L("En prueba: puede que no funcione en tu Roku. Lo que ves aquí no llega a Seguir viendo ni a Trakt, Simkl o MDBList."), on))
    if not on then return sec
    sec.rows.Push(Set_Toggle("nutube:light", L("Usar solo video H.264"), L("Actívalo si los videos se congelan o no empiezan. La calidad llega hasta 1080p."), Bool_Of(p.light, false)))
    sec.rows.Push(Set_Header(L("Historial")))
    sec.rows.Push(Set_Toggle("nutube:history", L("Guardar lo que ves"), L("Solo en este Roku y para este perfil. También sirve para seguir donde te quedaste."), Bool_Of(p.history, true)))
    sec.rows.Push(Set_Row("nutube:clear", L("Borrar el historial de NuTube"), L("También borra las búsquedas recientes. Los canales que sigues se conservan."), NuSt_List("History").Count().ToStr()))
    sec.rows.Push(Set_Header("SponsorBlock"))
    sponsor = Bool_Of(p.sponsor, false)
    sec.rows.Push(Set_Toggle("nutube:sponsor", L("Saltar patrocinios (SponsorBlock)"), L("Salta partes marcadas por otras personas. El servicio no recibe qué video ves, solo una parte de un código."), sponsor))
    if sponsor
        names = NuTube_KindNames()
        for each k in Nu_SponsorKinds()
            sec.rows.Push(Set_Toggle("nutube:kind:" + k, names[k], "", NuTube_HasKind(p.kinds, k)))
        end for
    end if
    return sec
end function

function NuTube_KindNames() as object
    return { sponsor: L("Patrocinios"), selfpromo: L("Autopromoción"), interaction: L("Recordatorios de suscribirse"), intro: L("Introducciones"), outro: L("Pantallas finales"), preview: L("Avances y resúmenes"), music_offtopic: L("Partes sin música en videos musicales"), filler: L("Relleno y bromas") }
end function

function NuTube_HasKind(kinds as object, kind as string) as boolean
    for each k in kinds
        if k = kind then return true
    end for
    return false
end function

function NuTube_Row(row as string) as boolean
    if Left(row, 7) <> "nutube:" then return false
    name = Mid(row, 8)
    p = NuSt_Prefs()
    if name = "clear"
        NuSt_SaveList("History", [])
        NuSt_SaveList("Searches", [])
        Toast_Show(L("Historial de NuTube borrado."))
    else if Left(name, 5) = "kind:"
        kind = Mid(name, 6)
        out = []
        for each k in p.kinds
            if k <> kind then out.Push(k)
        end for
        if not NuTube_HasKind(p.kinds, kind) then out.Push(kind)
        NuSt_SetPref("kinds", out)
    else
        NuSt_SetPref(name, not Bool_Of(p[name], false))
        if name = "on"
            NuTube_Apply()
            ' The page behind the settings may be the one that was turned off.
            if m.page = "nutube" and not NuTube_On() then showPage("home")
            m.nav.active = "settings"
        end if
    end if
    if (name = "clear" or name = "history") and m.nutube <> invalid then m.nutube.callFunc("NuS_Do", { act: "changed" })
    refreshSettings()
    return true
end function
