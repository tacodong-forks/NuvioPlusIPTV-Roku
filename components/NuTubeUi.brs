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
    NuTube_SignStop()
    NuTube_Close()
    if m.nutube <> invalid
        m.top.removeChild(m.nutube)
        m.nutube = invalid
        if m.page = "nutube" and on then NuTube_ShowPage(true)
    end if
end sub

' Another profile was chosen on a phone, or by a sync, while NuTube was open. What's
' on screen belongs to the old one, so it goes at once.
sub NuTube_ProfileCheck()
    if m.nutubeFor = invalid or m.nutubeFor = Str_Of(St_ActiveProfile().id) then return
    NuTube_CloseSheet()
    if m.top.dialog <> invalid and Left(Str_Of(m.kbKind), 6) = "nutube" then m.top.dialog.close = true
    NuTube_Apply()
    if m.page = "nutube" and not NuTube_On() then showPage("home")
    if not overlayOpen() then focusPage()
end sub

sub NuTube_CloseSheet()
    if m.sheet.visible and Left(Str_Of(m.sheetHandler), 6) = "nutube" then Sheet_Close()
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
    if not m.global.hasField("nutubeVisitor") then m.global.addFields({ nutubeVisitor: "", nutubePause: 0, nutubeFile: 0, nutubeLight: false, nutubeSubs: "", nutubeLang: Lang_UiCode() })
    if m.nutube = invalid
        m.nutube = CreateObject("roSGNode", "NuTubeScreen")
        NuTube_Insert(m.nutube, m.settings)
        m.nutube.observeField("event", "onNuTubeEvent")
    end if
    m.nutube.visible = true
    m.nutube.callFunc("NuS_Do", { act: "home" })
    NuTube_LoadSubs()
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
    else if ev.action = "over"
        ' An open menu is about a video that isn't playing any more.
        NuTube_CloseSheet()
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
        NuTube_SearchSheet(ev.text)
    else if ev.action = "account"
        if NuA_Get(m.nutubeFor) = invalid then NuTube_SignIn() else NuTube_AccountSheet()
    else if ev.action = "settings"
        openSettings()
        if m.settings.hasField("section") then m.settings.section = "live"
    else if ev.action = "signedOut"
        Toast_Show(ev.text)
        NuTube_AccountChanged()
    else if ev.action = "do"
        NuTube_Do({ act: ev.act, id: ev.id, title: ev.title })
    else if ev.action = "play"
        NuTube_Play(ev.item, ev.queue)
    else if ev.action = "follow"
        NuTube_Follow(ev.id, ev.title, ev.pic)
    else if ev.action = "options"
        NuTube_CardSheet(ev)
    end if
end sub

function NuTube_Keyboard(kind as string, text as string) as boolean
    if kind = "nutubeList"
        if text.Trim() <> "" then NuTube_Do({ act: "newlist", id: Str_Of(m.nutubeVideo), title: text.Trim() }, m.nutubeListKey)
        return true
    end if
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

' ---- The account ----

' The code to enter on a phone, in the same panel as Trakt's.
sub NuTube_SignIn()
    NuTube_SignStop()
    m.trackAuth.info = { service: "youtube" }
    m.trackAuth.status = L("Iniciando la conexión con {p}...").Replace("{p}", "YouTube")
    m.trackAuth.visible = true
    m.trackAuth.setFocus(true)
    m.nutubeSign = CreateObject("roSGNode", "NuTubeTask")
    m.nutubeSign.params = { kind: "signin", pid: m.nutubeFor }
    m.nutubeSign.observeField("result", "onNuTubeSign")
    m.nutubeSign.control = "RUN"
end sub

' True when a sign-in was going on.
function NuTube_SignStop() as boolean
    if m.nutubeSign = invalid then return false
    m.nutubeSign.unobserveField("result")
    m.nutubeSign.control = "STOP"
    m.nutubeSign = invalid
    if m.trackAuth.visible then TrackAuth_Hide()
    return true
end function

sub onNuTubeSign(event as object)
    m.lastAct = "onNuTubeSign"
    if m.nutubeSign = invalid or not event.getRoSGNode().isSameNode(m.nutubeSign) then return
    r = event.getData()
    if r.kind = "code"
        m.trackAuth.info = { service: "youtube", userCode: r.code, url: r.url, expires: r.expires }
        m.trackAuth.status = L("Esperando aprobación")
    else if r.error <> ""
        ' The panel stays, with the reason.
        m.trackAuth.info = { service: "youtube" }
        m.trackAuth.status = r.error
    else
        NuTube_SignStop()
        name = Str_Of(r.name)
        if name = "" then name = "YouTube"
        Toast_Show(L("Conectado como {u}").Replace("{u}", name))
        NuTube_AccountChanged()
        focusCurrent()
    end if
end sub

sub NuTube_AccountChanged()
    if m.nutube <> invalid then m.nutube.callFunc("NuS_Do", { act: "account" })
    NuTube_LoadSubs()
    refreshSettings()
end sub

sub NuTube_AccountSheet()
    acc = NuA_Get(m.nutubeFor)
    if acc = invalid then return
    title = Str_Of(acc.name)
    if title = "" then title = "YouTube"
    items = [{ id: "close", label: L("Cerrar") }, { id: "out", label: L("Cerrar sesión"), danger: true }]
    Sheet_Open({ title: title, subtitle: L("La cuenta es solo para este perfil y se queda en este Roku."), items: items }, "nutubeAccount", invalid)
end sub

' Forgotten here first, whether or not Google can be told.
sub NuTube_SignOut()
    acc = NuA_Get(m.nutubeFor)
    if acc = invalid then return
    NuA_End(m.nutubeFor, Str_Of(acc.key))
    NuTube_Run({ kind: "signout", token: acc.refresh })
    Toast_Show(L("Se cerró la sesión de YouTube."))
    NuTube_AccountChanged()
end sub

sub NuTube_Run(params as object)
    m.nutubeDo = CreateObject("roSGNode", "NuTubeTask")
    m.nutubeDo.params = params
    m.nutubeDo.observeField("result", "onNuTubeDo")
    m.nutubeDo.control = "RUN"
end sub

' With a key, only while that sign-in is still the current one.
sub NuTube_Do(params as object, key = "" as string)
    now = NuA_KeyOf(m.nutubeFor)
    if key <> "" and key <> now then return
    params.kind = "do"
    params.pid = m.nutubeFor
    params.key = now
    params.where = NuTube_Where()
    m.nutubeAsked = params
    NuTube_Run(params)
end sub

' The video or page in front.
function NuTube_Where() as string
    if m.nutubePlayer <> invalid then return "v" + Str_Of(m.nutubePlayer.callFunc("NuP_Do", { act: "where" }))
    if m.nutube = invalid or m.page <> "nutube" then return ""
    return Str_Of(m.nutube.callFunc("NuS_Do", { act: "where" }))
end function

' Which channels the account follows, for "Subscribe" and "Unsubscribe".
sub NuTube_LoadSubs()
    if m.nutube = invalid or not m.global.hasField("nutubeSubs") then return
    key = NuA_KeyOf(m.nutubeFor)
    if key = "" or NuA_SubsKnown(m.global.nutubeSubs, key) then return
    m.nutubeSubsTask = CreateObject("roSGNode", "NuTubeTask")
    m.nutubeSubsTask.params = { kind: "do", act: "subs", pid: m.nutubeFor, key: key }
    m.nutubeSubsTask.observeField("result", "onNuTubeSubs")
    m.nutubeSubsTask.control = "RUN"
end sub

sub onNuTubeSubs()
    m.lastAct = "onNuTubeSubs"
    m.nutubeSubsTask = invalid
    if m.nutube <> invalid then m.nutube.callFunc("NuS_Do", { act: "subs" })
end sub

sub onNuTubeDo(event as object)
    m.lastAct = "onNuTubeDo"
    if m.nutubeDo = invalid or not event.getRoSGNode().isSameNode(m.nutubeDo) then return
    m.nutubeDo = invalid
    r = event.getData()
    if r.kind <> "do" then return
    ' Signed out, or in as someone else, since.
    now = NuA_KeyOf(m.nutubeFor)
    if m.nutubeAsked.pid <> m.nutubeFor or (now <> "" and now <> m.nutubeAsked.key) then return
    if now = "" and r.signedOut <> true then return
    if r.signedOut = true
        Toast_Show(r.error)
        NuTube_AccountChanged()
        return
    end if
    if r.error <> ""
        Toast_Show(r.error)
        return
    end if
    if r.act = "channelof"
        ' Only while the page that asked is still in front.
        if m.sheet.visible or m.settingsOpen or m.top.dialog <> invalid or m.nutubeAsked.where <> NuTube_Where() then return
        if not overlayOpen() then NuTube_OpenChannel({ ci: r.ci, c: m.nutubeAsked.title })
        return
    end if
    if r.act = "lists"
        ' Only while the page or video that asked is still in front.
        if m.sheet.visible or m.settingsOpen or m.top.dialog <> invalid or m.nutubeAsked.where <> NuTube_Where() then return
        if m.nutubePlayer <> invalid or not overlayOpen() then NuTube_ListsSheet(r)
        return
    end if
    said = { like: L("Te gusta este video."), dislike: L("No te gusta este video."), removelike: L("Se quitó tu valoración."), subscribe: L("Te suscribiste a {c}."), unsubscribe: L("Cancelaste la suscripción a {c}."), add: L("Guardado en {c}."), remove: L("Se quitó de {c}."), newlist: L("Guardado en {c}.") }
    if said[r.act] <> invalid then Toast_Show(said[r.act].Replace("{c}", Str_Of(m.nutubeAsked.title)))
    if m.nutube <> invalid then m.nutube.callFunc("NuS_Do", { act: "acted" })
end sub

sub NuTube_ListsSheet(r as object)
    items = []
    for each one in r.lists
        items.Push({ id: one.id, label: one.t, checked: one.has })
    end for
    items.Push({ id: "new", label: L("Nueva lista de reproducción") })
    items.Push({ id: "close", label: L("Cerrar") })
    m.nutubeVideo = r.id
    m.nutubeListKey = m.nutubeAsked.key
    Sheet_Open({ title: L("Guardar en una lista"), items: items }, "nutubeLists", r)
end sub

function NuTube_Subscribed(id as string) as boolean
    return m.global.hasField("nutubeSubs") and NuA_Subscribed(m.global.nutubeSubs, NuA_KeyOf(m.nutubeFor), id)
end function

' ---- Menus ----

' The keyboard, or one of the last searches.
sub NuTube_SearchSheet(text as string)
    items = [{ id: "new", label: L("Buscar en YouTube") }]
    for each q in NuSt_List("Searches")
        if IsStr(q) then items.Push({ id: "q:" + q, label: q })
    end for
    if items.Count() = 1 or text <> ""
        showKeyboard("nutubeSearch", L("Buscar en YouTube"), text, {})
        return
    end if
    items.Push({ id: "clear", label: L("Borrar búsquedas recientes") })
    Sheet_Open({ title: L("Buscar"), items: items }, "nutubeSearches", invalid)
end sub

function NuTube_FollowItem(id as string) as object
    if NuA_Get(m.nutubeFor) <> invalid
        if NuTube_Subscribed(id) then return { id: "unsubscribe", label: L("Cancelar suscripción") }
        return { id: "subscribe", label: L("Suscribirse") }
    end if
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
            items.Push({ id: "channel", label: L("Ver el canal") })
            items.Push(NuTube_FollowItem(it.id))
        else if it.kind = "video" and Str_Of(it.c) <> ""
            ' The account's pages don't say which channel it is: YouTube is asked then.
            items.Push({ id: "channel", label: L("Ver el canal") })
        end if
        if it.kind = "video" and NuA_Get(m.nutubeFor) <> invalid then items.Push({ id: "lists", label: L("Guardar en una lista") })
        if it.kind = "video" and Str_Of(it.c) <> "" then items.Push({ id: "block", label: L("No mostrar este canal") })
        if Nu_IndexOf(NuSt_List("History"), it.id) >= 0 then items.Push({ id: "forget", label: L("Quitar del historial") })
    end if
    if items.Count() = 0 then return
    items.Push({ id: "close", label: L("Cerrar") })
    Sheet_Open({ title: title, items: items }, "nutubeCard", it)
end sub

sub NuTube_PlayerSheet(ev as object)
    m.nutubePlayer.callFunc("NuP_Do", { act: "sheet" })
    items = []
    if ev.over then items.Push({ id: "retry", label: L("Reintentar") })
    if not ev.live and not ev.over
        items.Push({ id: "captions", label: L("Subtítulos") })
        if ev.chapters.Count() > 0 then items.Push({ id: "chapters", label: L("Capítulos") })
        items.Push({ id: "restart", label: L("Empezar desde el principio") })
        items.Push({ id: "sponsor", label: L("Saltar patrocinios (SponsorBlock)"), checked: Bool_Of(NuSt_Prefs().sponsor, false) })
    end if
    if ev.sounds.Count() > 1 and not ev.over then items.Push({ id: "audio", label: L("Audio") })
    items.Push({ id: "quality", label: L("Calidad"), badge: NuTube_QualityName(ToInt(NuSt_Prefs().quality, 0)) })
    items.Push({ id: "about", label: L("Descripción") })
    if not ev.live then items.Push({ id: "comments", label: L("Comentarios") })
    if NuA_Get(m.nutubeFor) <> invalid
        items.Push({ id: "like", label: L("Me gusta") })
        items.Push({ id: "dislike", label: L("No me gusta") })
        items.Push({ id: "removelike", label: L("Quitar mi valoración") })
        items.Push({ id: "lists", label: L("Guardar en una lista") })
    end if
    if Str_Of(ev.item.ci) <> ""
        items.Push({ id: "channel", label: L("Ver el canal") })
        items.Push(NuTube_FollowItem(ev.item.ci))
    end if
    if ev.past then items.Push({ id: "previous", label: L("Video anterior") })
    if not ev.tried and not ev.over then items.Push({ id: "light", label: L("El video no se ve bien: probar otra versión") })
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

function NuTube_QualityName(top as integer) as string
    if top = 0 then return L("Automática")
    return top.ToStr() + "p"
end function

sub NuTube_QualitySheet(handler as string)
    now = ToInt(NuSt_Prefs().quality, 0)
    items = []
    for each top in [0, 2160, 1440, 1080, 720, 480, 360]
        items.Push({ id: top.ToStr(), label: NuTube_QualityName(top), checked: top = now })
    end for
    Sheet_Open({ title: L("Calidad"), items: items }, handler, invalid)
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
        else if choice = "quality"
            NuTube_QualitySheet("nutubeQuality")
            return true
        else if choice = "chapters"
            items = []
            for i = 0 to data.chapters.Count() - 1
                c = data.chapters[i]
                here = data.at >= c.at
                if i < data.chapters.Count() - 1 then here = here and data.at < data.chapters[i + 1].at
                items.Push({ id: c.at.ToStr(), label: Nu_Clock(c.at) + "   " + c.t, checked: here })
            end for
            Sheet_Open({ title: L("Capítulos"), items: items }, "nutubeChapters", invalid)
            return true
        else if choice = "audio"
            items = []
            for each s in data.sounds
                name = s.name
                if name = "" then name = s.lang
                items.Push({ id: s.id, label: name, checked: s.id = data.sound })
            end for
            Sheet_Open({ title: L("Audio"), items: items }, "nutubeAudio", invalid)
            return true
        else if choice = "about" or choice = "comments" or choice = "previous"
            focusCurrent()
            m.nutubePlayer.callFunc("NuP_Do", { act: choice })
            return true
        else if choice = "like" or choice = "dislike" or choice = "removelike" or choice = "lists"
            NuTube_Do({ act: choice, id: data.item.id, title: "" })
        else if choice = "subscribe" or choice = "unsubscribe"
            NuTube_Do({ act: choice, id: data.item.ci, title: Str_Of(data.item.c) })
        else if choice = "restart" or choice = "light" or choice = "retry"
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
    else if handler = "nutubeQuality"
        if choice <> ""
            NuSt_SetPref("quality", choice.ToInt())
            refreshSettings()
            if m.nutubePlayer <> invalid then m.nutubePlayer.callFunc("NuP_Do", { act: "quality" })
        end if
    else if handler = "nutubeChapters"
        if m.nutubePlayer <> invalid and choice <> "" then m.nutubePlayer.callFunc("NuP_Do", { act: "seek", at: choice.ToInt() })
    else if handler = "nutubeAudio"
        if m.nutubePlayer <> invalid and choice <> "" then m.nutubePlayer.callFunc("NuP_Do", { act: "audio", id: choice })
    else if handler = "nutubeSearches"
        if choice = "new"
            showKeyboard("nutubeSearch", L("Buscar en YouTube"), "", {})
            return true
        else if choice = "clear"
            NuSt_SaveList("Searches", [])
        else if Left(choice, 2) = "q:"
            NuTube_Keyboard("nutubeSearch", Mid(choice, 3))
        end if
    else if handler = "nutubeAccount"
        if choice = "out" then NuTube_SignOut()
    else if handler = "nutubeBlocked"
        if choice <> "" and choice <> "close"
            NuSt_SaveList("Blocked", Nu_Without(NuSt_List("Blocked"), choice))
            if m.nutube <> invalid then m.nutube.callFunc("NuS_Do", { act: "changed" })
            refreshSettings()
        end if
    else if handler = "nutubeLists"
        if choice = "new"
            showKeyboard("nutubeList", L("Nueva lista de reproducción"), "", {})
            return true
        end if
        for each one in data.lists
            if one.id = choice
                act = "add"
                if one.has then act = "remove"
                NuTube_Do({ act: act, id: data.id, list: one.id, title: one.t }, m.nutubeListKey)
            end if
        end for
    else if handler = "nutubeCard"
        if choice = "play"
            NuTube_Play(data, [])
        else if choice = "start"
            NuSt_Watched(data, 0, 0)
            NuTube_Play(data, [])
        else if choice = "channel"
            if data.kind = "channel"
                m.nutube.callFunc("NuS_Do", { act: "channel", id: data.id, title: Str_Of(data.t), pic: Str_Of(data.p) })
            else if Str_Of(data.ci) <> ""
                NuTube_OpenChannel(data)
            else
                NuTube_Do({ act: "channelof", id: data.id, title: Str_Of(data.c) })
            end if
        else if choice = "follow"
            if data.kind = "channel" then NuTube_Follow(data.id, Str_Of(data.t), Str_Of(data.p)) else NuTube_Follow(data.ci, Str_Of(data.c), "")
        else if choice = "forget"
            NuSt_SaveList("History", Nu_Without(NuSt_List("History"), data.id))
            m.nutube.callFunc("NuS_Do", { act: "changed" })
        else if choice = "subscribe" or choice = "unsubscribe"
            if data.kind = "channel" then NuTube_Do({ act: choice, id: data.id, title: Str_Of(data.t) }) else NuTube_Do({ act: choice, id: data.ci, title: Str_Of(data.c) })
        else if choice = "lists"
            NuTube_Do({ act: "lists", id: data.id, title: "" })
        else if choice = "block"
            ' Kept by name as well: the account's pages don't say the channel's id.
            id = Str_Of(data.ci)
            if id = "" then id = data.c
            NuSt_SaveList("Blocked", Nu_AddFirst(NuSt_List("Blocked"), { id: id, t: data.c }, 60))
            Toast_Show(L("Ya no verás {c} en NuTube.").Replace("{c}", data.c))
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
    sec = { id: "nutube", label: "NuTube", subtitle: L("YouTube dentro de la app"), rows: [] }
    sec.rows.Push(Set_Toggle("nutube:on", L("Mostrar NuTube en el menú"), L("En prueba: puede que no funcione en tu Roku. Lo que ves aquí no llega a Seguir viendo ni a Trakt, Simkl o MDBList."), on))
    if not on then return sec
    text = L("Iniciar sesión")
    acc = NuA_Get(Str_Of(St_ActiveProfile().id))
    if acc <> invalid
        text = Str_Of(acc.name)
        if text = "" then text = L("Conectado")
    end if
    sec.rows.Push(Set_Row("nutube:account", L("Cuenta de YouTube"), L("Para ver tu inicio, suscripciones, historial y listas. Es solo para este perfil y se queda en este Roku."), text))
    sec.rows.Push(Set_Row("nutube:quality", L("Calidad"), L("La más alta que NuTube puede usar."), NuTube_QualityName(ToInt(p.quality, 0))))
    sec.rows.Push(Set_Row("nutube:blocked", L("Canales que no se muestran"), L("Elige uno para volver a mostrarlo."), NuSt_List("Blocked").Count().ToStr()))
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
    if name = "account"
        if NuA_Get(m.nutubeFor) = invalid then NuTube_SignIn() else NuTube_AccountSheet()
        return true
    else if name = "quality"
        NuTube_QualitySheet("nutubeQuality")
        return true
    else if name = "blocked"
        items = []
        for each b in NuSt_List("Blocked")
            items.Push({ id: b.id, label: b.t })
        end for
        items.Push({ id: "close", label: L("Cerrar") })
        Sheet_Open({ title: L("Canales que no se muestran"), items: items }, "nutubeBlocked", invalid)
        return true
    else if name = "clear"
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
