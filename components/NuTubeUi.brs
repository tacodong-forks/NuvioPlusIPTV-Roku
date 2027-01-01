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
        m.nutube.callFunc("NuS_Do", { act: "dispose" })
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
    NuTube_Globals()
    if m.nutube = invalid
        m.nutube = CreateObject("roSGNode", "NuTubeScreen")
        NuTube_Insert(m.nutube, m.settings)
        m.nutube.observeField("event", "onNuTubeEvent")
    end if
    m.nutube.visible = true
    m.nutube.callFunc("NuS_Do", { act: "home" })
    NuTube_LoadSubs()
end sub

' What NuTube and Music share while the app is open.
sub NuTube_Globals()
    if not m.global.hasField("nutubeVisitor") then m.global.addFields({ nutubeVisitor: "", nutubePause: 0, nutubeFile: 0, nutubeLight: false, nutubeSaved: "", nutubeSubs: "", nutubeLang: Lang_UiCode() })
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
    shorts = invalid
    if item.short = true and m.nutube <> invalid then shorts = m.nutube.callFunc("NuS_Do", { act: "shorts", item: item })
    if m.personStack.Count() > 0 then closeDetails(false)
    if m.nutubePlayer = invalid
        m.nutubePlayer = CreateObject("roSGNode", "NuTubePlayer")
        NuTube_Insert(m.nutubePlayer, m.trailerPlayer)
        m.nutubePlayer.observeField("event", "onNuTubePlayer")
    end if
    m.nutubePlayer.callFunc("NuP_Do", { act: "play", item: item, queue: queue, shorts: shorts })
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
    else if ev.action = "do"
        NuTube_Do({ act: ev.act, id: ev.id, list: ev.list, title: ev.title, token: ev.menu }, Str_Of(ev.key))
    else if ev.action = "newlist"
        m.nutubeVideo = ev.id
        m.nutubeListKey = NuA_KeyOf(m.nutubeFor)
        showKeyboard("nutubeList", L("Nueva lista de reproducción"), "", {})
    else if ev.action = "follow"
        NuTube_Follow(ev.id, ev.title, "")
    else if ev.action = "channel"
        NuTube_Close()
        NuTube_OpenChannel(ev.item)
        focusCurrent()
    else if ev.action = "block"
        NuTube_Block(ev.item)
    else if ev.action = "settings"
        refreshSettings()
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
    else if ev.action = "account"
        NuTube_AccountOpen()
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
    if kind = "nutubeKeyword"
        if m.keywordPid = Str_Of(St_ActiveProfile().id)
            word = Nu_Keyword(text)
            words = NuTube_Keywords()
            if word <> "" and words.Count() < 25 and not NuTube_HasKind(words, word)
                words.Push(word)
                NuSt_SetPref("keywords", words)
                NuTube_TabSave()
            end if
        end if
        m.keywordPid = invalid
        focusCurrent()
        return true
    end if
    if kind = "nutubeRegion"
        code = Nu_Region(text)
        if text.Trim() = "" or code <> ""
            NuSt_SetPref("region", code)
            if m.nutube <> invalid then m.nutube.callFunc("NuS_Do", { act: "region" })
            refreshSettings()
        end if
        focusCurrent()
        return true
    end if
    if kind = "musicLocal"
        Music_LocalKeyboard(text)
        focusCurrent()
        return true
    end if
    if kind = "musicList"
        if m.musicNewList <> invalid and text.Trim() <> ""
            data = m.musicNewList
            Music_AccountDo("newlist", { id: data.id }, "", { key: data.key, title: text.Trim() })
        end if
        m.musicNewList = invalid
        return true
    end if
    if kind = "nutubeList"
        if text.Trim() <> "" then NuTube_Do({ act: "newlist", id: Str_Of(m.nutubeVideo), title: text.Trim() }, m.nutubeListKey)
        return true
    end if
    return false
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
    if m.nutubeSubsTask <> invalid
        m.nutubeSubsTask.unobserveField("result")
        m.nutubeSubsTask.control = "STOP"
        m.nutubeSubsTask = invalid
    end if
    if m.nutube <> invalid then m.nutube.callFunc("NuS_Do", { act: "account" })
    NuTube_LoadSubs()
    Music_AccountChanged()
    refreshSettings()
end sub

sub NuTube_AccountOpen()
    if NuA_Accounts(m.nutubeFor).Count() = 0 then NuTube_SignIn() else NuTube_AccountSheet()
end sub

sub NuTube_AccountSheet()
    items = []
    for each acc in NuA_Accounts(m.nutubeFor)
        title = acc.name
        if title = "" then title = "YouTube"
        if acc.active then title = title + "  ·  " + L("Conectado")
        items.Push({ id: "pick:" + acc.key, label: title })
    end for
    items.Push({ id: "add", label: L("Añadir otra cuenta") })
    if NuA_KeyOf(m.nutubeFor) <> "" then items.Push({ id: "out", label: L("Cerrar sesión"), danger: true })
    Sheet_Open({ title: L("Cuenta de YouTube"), side: true, subtitle: L("La cuenta es solo para este perfil y se queda en este Roku."), items: items }, "nutubeAccount", { pid: m.nutubeFor })
end sub

' A local sign-out must not revoke another sign-in for the same Google account.
sub NuTube_SignOut()
    acc = NuA_Get(m.nutubeFor)
    if acc = invalid then return
    NuA_End(m.nutubeFor, Str_Of(acc.key))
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
    ' A change to the account is finished before the next one starts.
    if m.nutubeDo <> invalid and m.nutubeDo.params.kind = "do"
        act = m.nutubeDo.params.act
        if act <> "lists" and act <> "channelof"
            Toast_Show(L("Cargando..."))
            return
        end if
    end if
    params.kind = "do"
    params.pid = m.nutubeFor
    params.key = now
    params.where = NuTube_Where()
    params.video = ""
    if m.nutubePlayer <> invalid then params.video = Mid(params.where, 2)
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

sub onNuTubeSubs(event as object)
    m.lastAct = "onNuTubeSubs"
    if m.nutubeSubsTask = invalid or not event.getRoSGNode().isSameNode(m.nutubeSubsTask) then return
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
        if m.nutubePlayer <> invalid
            NuTube_Tell(r)
        else if not overlayOpen()
            NuTube_ListsSheet(r)
        end if
        return
    end if
    said = { like: L("Te gusta este video."), dislike: L("No te gusta este video."), removelike: L("Se quitó tu valoración."), subscribe: L("Te suscribiste a {c}."), unsubscribe: L("Cancelaste la suscripción a {c}."), add: L("Guardado en {c}."), remove: L("Se quitó de {c}."), newlist: L("Guardado en {c}."), notinterested: L("YouTube te mostrará menos videos así."), deletelist: L("Se eliminó {c}.") }
    if said[r.act] <> invalid then Toast_Show(said[r.act].Replace("{c}", Str_Of(m.nutubeAsked.title)))
    if m.nutubePlayer <> invalid then NuTube_Tell(r)
    if m.nutube = invalid then return
    if r.act = "deletelist" then NuSt_Unpin(m.nutubeAsked.id)
    if r.act = "deletelist" or r.act = "notinterested"
        m.nutube.callFunc("NuS_Do", { act: "gone", id: m.nutubeAsked.id })
        return
    end if
    m.nutube.callFunc("NuS_Do", { act: "acted" })
end sub

' The player shows likes, subscriptions and lists itself.
sub NuTube_Tell(r as object)
    m.nutubePlayer.callFunc("NuP_Do", { act: "did", r: r, asked: { video: m.nutubeAsked.video, list: Str_Of(m.nutubeAsked.list) } })
end sub

' Kept by name as well: the account's pages don't say the channel's id.
sub NuTube_Block(it as object)
    id = Str_Of(it.ci)
    if id = "" then id = it.c
    NuSt_SaveList("Blocked", Nu_AddFirst(NuSt_List("Blocked"), { id: id, t: it.c }, 60))
    Toast_Show(L("Ya no verás {c} en NuTube.").Replace("{c}", it.c))
    if m.nutube <> invalid then m.nutube.callFunc("NuS_Do", { act: "changed" })
end sub

sub NuTube_ListsSheet(r as object, handler = "nutubeLists" as string)
    ' First, so that it's not below every playlist.
    items = [{ id: "new", label: L("Nueva lista de reproducción") }]
    for each one in r.lists
        items.Push({ id: one.id, label: one.t, checked: one.has })
    end for
    items.Push({ id: "close", label: L("Cerrar") })
    if handler = "nutubeLists"
        m.nutubeVideo = r.id
        m.nutubeListKey = m.nutubeAsked.key
    end if
    Sheet_Open({ title: L("Guardar en una lista"), items: items }, handler, r)
end sub

function NuTube_Subscribed(id as string) as boolean
    return m.global.hasField("nutubeSubs") and NuA_Subscribed(m.global.nutubeSubs, NuA_KeyOf(m.nutubeFor), id)
end function

' ---- Menus ----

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
        if Str_Of(it.ci) <> ""
            items.Push({ id: "channel", label: L("Abrir canal") })
            items.Push(NuTube_FollowItem(it.ci))
        else if it.kind = "channel"
            items.Push({ id: "channel", label: L("Abrir canal") })
            items.Push(NuTube_FollowItem(it.id))
        else if it.kind = "video" and Str_Of(it.c) <> ""
            ' The account's pages don't say which channel it is: YouTube is asked then.
            items.Push({ id: "channel", label: L("Abrir canal") })
        end if
        if it.kind = "video" and NuA_Get(m.nutubeFor) <> invalid then items.Push({ id: "lists", label: L("Añadir a la lista de reproducción") })
        if it.kind = "video" and Str_Of(it.c) <> "" then items.Push({ id: "block", label: L("Ocultar este canal") })
        if it.kind = "video" and Str_Of(it.menu) <> "" and NuA_Get(m.nutubeFor) <> invalid then items.Push({ id: "notinterested", label: L("No me interesa") })
        if it.kind = "video"
            items.Push({ id: "play", label: L("Reproducir") })
            if NuSt_ResumeAt(it.id) > 0 then items.Push({ id: "start", label: L("Empezar desde el principio") })
        end if
        if Nu_IndexOf(NuSt_List("History"), it.id) >= 0 then items.Push({ id: "forget", label: L("Quitar del historial") })
        if it.kind = "playlist"
            items.Push({ id: "open", label: L("Abrir la lista") })
            if NuSt_Pinned(it.id) then items.Push({ id: "pin", label: L("Quitar de la página de NuTube") }) else items.Push({ id: "pin", label: L("Fijar en la página de NuTube") })
            if it.own = true and Len(it.id) > 2 and NuA_Get(m.nutubeFor) <> invalid then items.Push({ id: "delete", label: L("Eliminar la lista"), danger: true })
        end if
    end if
    if items.Count() = 0 then return
    items.Push({ id: "close", label: L("Cerrar") })
    Sheet_Open({ title: title, items: items }, "nutubeCard", { item: it, key: NuA_KeyOf(m.nutubeFor) })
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
    if handler = "nutubeKeywords"
        if data.pid <> Str_Of(St_ActiveProfile().id) then return true
        if choice = "add"
            m.keywordPid = data.pid
            showKeyboard("nutubeKeyword", L("Añadir palabra"), "", {})
            return true
        else if Left(choice, 5) = "word:"
            word = Mid(choice, 6)
            Sheet_Open({ title: word, side: true, focus: 0, items: [{ id: "cancel", label: L("Cancelar") }, { id: "yes", label: L("Quitar") }] }, "nutubeKeywordRemove", { pid: data.pid, word: word })
            return true
        end if
    else if handler = "nutubeKeywordRemove"
        if choice = "yes" and data.pid = Str_Of(St_ActiveProfile().id)
            out = []
            for each word in NuTube_Keywords()
                if word <> data.word then out.Push(word)
            end for
            NuSt_SetPref("keywords", out)
            NuTube_TabSave()
        end if
    else if handler = "nutubeTabs"
        if choice = "reset"
            NuSt_SetPref("tabOrder", [])
            NuSt_SetPref("hiddenTabs", [])
            NuTube_TabSave()
        else if choice <> ""
            NuTube_TabEdit(choice)
        end if
    else if handler = "nutubeTabEdit"
        if data.pid <> Str_Of(St_ActiveProfile().id) then return true
        NuTube_TabChange(data.id, choice)
    else if handler = "nutubeQuality"
        if choice <> ""
            NuSt_SetPref("quality", choice.ToInt())
            refreshSettings()
        end if
    else if handler = "nutubeDelete"
        if choice = "yes" then NuTube_Do({ act: "deletelist", id: data.item.id, title: Str_Of(data.item.t) }, data.key)
    else if handler = "nutubeAccount"
        if data.pid <> m.nutubeFor then return true
        if choice = "add"
            NuTube_SignIn()
            return true
        else if Left(choice, 5) = "pick:"
            key = Mid(choice, 6)
            if key <> NuA_KeyOf(m.nutubeFor) and NuA_Select(m.nutubeFor, key) then NuTube_AccountChanged()
        else if choice = "out"
            Sheet_Open({ title: L("Cerrar sesión"), side: true, items: [{ id: "cancel", label: L("Cancelar") }, { id: "yes", label: L("Cerrar sesión"), danger: true }] }, "nutubeAccountOut", { pid: m.nutubeFor, key: NuA_KeyOf(m.nutubeFor) })
            return true
        end if
    else if handler = "nutubeAccountOut"
        if choice = "yes" and data.pid = m.nutubeFor and data.key = NuA_KeyOf(m.nutubeFor) then NuTube_SignOut()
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
        key = data.key
        data = data.item
        if key <> NuA_KeyOf(m.nutubeFor)
            focusCurrent()
            return true
        end if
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
            NuTube_Block(data)
        else if choice = "open"
            m.nutube.callFunc("NuS_Do", { act: "playlist", id: data.id, title: Str_Of(data.t), pic: Str_Of(data.p), own: data.own = true })
        else if choice = "notinterested"
            NuTube_Do({ act: "notinterested", id: data.id, title: "", token: data.menu })
        else if choice = "pin"
            on = NuSt_TogglePin(data)
            if on = invalid
                Toast_Show(L("Ya hay 12 listas fijadas. Quita alguna primero."))
            else if on
                Toast_Show(L("Fijada en la página de NuTube."))
            else
                Toast_Show(L("Quitada de la página de NuTube."))
            end if
            m.nutube.callFunc("NuS_Do", { act: "changed" })
        else if choice = "delete"
            Sheet_Open({ title: L("Eliminar la lista"), subtitle: L("¿Eliminar {c} de tu cuenta de YouTube? No se puede deshacer.").Replace("{c}", Str_Of(data.t)), items: [{ id: "no", label: L("Cancelar") }, { id: "yes", label: L("Eliminar la lista"), danger: true }] }, "nutubeDelete", { item: data, key: key })
            return true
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
    sec = { id: "nutube", label: "NuTube", subtitle: L("YouTube dentro de la app"), rows: [Set_Header("NuTube")] }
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
    sec.rows.Push(Set_Toggle("nutube:autoplay", L("Reproducir el siguiente video"), L("Al terminar un video sigue el próximo de la lista o uno relacionado."), Bool_Of(p.autoplay, true)))
    sec.rows.Push(Set_Toggle("nutube:autoSubs", L("Seleccionar subtítulos automáticamente"), "", Bool_Of(p.autoSubs, false)))
    region = Str_Of(p.region)
    if region = "" then region = L("Automático")
    sec.rows.Push(Set_Row("nutube:region", L("Región del contenido"), L("Código de país de dos letras; vacío para automático."), region))
    sec.rows.Push(Set_Toggle("nutube:clock", L("Reloj"), "", Bool_Of(p.clock, true)))
    sec.rows.Push(Set_Row("nutube:columns", L("Columnas de pósteres"), "", Nu_PosterColumns(p.posterColumns, false).ToStr()))
    sec.rows.Push(Set_Row("nutube:tabs", L("Pestañas de NuTube"), "", ">"))
    sec.rows.Push(Set_Toggle("nutube:rememberTab", L("Abrir en la última pestaña"), "", Bool_Of(p.rememberTab, true)))
    sec.rows.Push(Set_Toggle("nutube:brandTitles", L("Títulos de DeArrow"), L("Envía solo el ID del video a DeArrow."), Bool_Of(p.brandTitles, false)))
    sec.rows.Push(Set_Toggle("nutube:brandThumbs", L("Miniaturas de DeArrow"), "", Bool_Of(p.brandThumbs, false)))
    sec.rows.Push(Set_Toggle("nutube:previews", L("Vistas previas en silencio"), "", Bool_Of(p.previews, false)))
    sec.rows.Push(Set_Toggle("nutube:hideWatched", L("Ocultar videos vistos"), "", Bool_Of(p.hideWatched, false)))
    sec.rows.Push(Set_Toggle("nutube:hideShorts", L("Ocultar Shorts"), "", Bool_Of(p.hideShorts, false)))
    sec.rows.Push(Set_Row("nutube:keywords", L("Palabras ocultas"), L("Oculta videos por título o canal."), NuTube_Keywords().Count().ToStr()))
    sec.rows.Push(Set_Row("nutube:blocked", L("Canales que no se muestran"), L("Elige uno para volver a mostrarlo."), NuSt_List("Blocked").Count().ToStr()))
    sec.rows.Push(Set_Toggle("nutube:light", L("Usar solo video H.264"), L("Actívalo si los videos se congelan o no empiezan. La calidad llega hasta 1080p."), Bool_Of(p.light, false)))
    sec.rows.Push(Set_Header(L("Historial")))
    sec.rows.Push(Set_Toggle("nutube:history", L("Guardar lo que ves"), L("Solo en este Roku y para este perfil. También sirve para seguir donde te quedaste."), Bool_Of(p.history, true)))
    sec.rows.Push(Set_Row("nutube:clear", L("Borrar el historial de NuTube"), L("También borra las búsquedas recientes. Los canales que sigues se conservan."), NuSt_List("History").Count().ToStr()))
    sec.rows.Push(Set_Header("SponsorBlock"))
    sponsor = Bool_Of(p.sponsor, false)
    sec.rows.Push(Set_Toggle("nutube:sponsor", L("Saltar patrocinios (SponsorBlock)"), L("Salta partes marcadas por otras personas. El servicio no recibe qué video ves, solo una parte de un código."), sponsor))
    if sponsor
        sec.rows.Push(Set_Toggle("nutube:sponsorAsk", L("Preguntar antes de saltar"), "", Bool_Of(p.sponsorAsk, false)))
        sec.rows.Push(Set_Toggle("nutube:sponsorNotice", L("Mostrar aviso al saltar"), "", Bool_Of(p.sponsorNotice, true)))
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
        NuTube_AccountOpen()
        return true
    else if name = "columns"
        n = Nu_PosterColumns(p.posterColumns, false) + 1
        if n > 5 then n = 3
        NuSt_SetPref("posterColumns", n)
        NuTube_TabSave()
        return true
    else if name = "tabs"
        items = []
        for each entry in Nu_TabOrder(p.tabOrder, p.hiddenTabs, true)
            label = entry.t
            if Nu_VisibleTab(entry.id, p) <> entry.id then label = "× " + label
            items.Push({ id: entry.id, label: label })
        end for
        items.Push({ id: "reset", label: L("Restablecer") })
        Sheet_Open({ title: L("Pestañas de NuTube"), side: true, items: items }, "nutubeTabs", invalid)
        return true
    else if name = "region"
        showKeyboard("nutubeRegion", L("Región del contenido"), Str_Of(p.region), {})
        return true
    else if name = "quality"
        NuTube_QualitySheet("nutubeQuality")
        return true
    else if name = "keywords"
        words = NuTube_Keywords()
        items = []
        if words.Count() < 25 then items.Push({ id: "add", label: L("Añadir palabra") })
        for each word in words
            items.Push({ id: "word:" + word, label: word })
        end for
        items.Push({ id: "close", label: L("Cerrar") })
        Sheet_Open({ title: L("Palabras ocultas"), side: true, items: items }, "nutubeKeywords", { pid: Str_Of(St_ActiveProfile().id) })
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
        NuSt_SetPref(name, not Bool_Of(p[name], name = "sponsorNotice" or name = "clock" or name = "rememberTab"))
        if name = "on"
            NuTube_Apply()
            ' The page behind the settings may be the one that was turned off.
            if m.page = "nutube" and not NuTube_On() then showPage("home")
            m.nav.active = "settings"
        end if
    end if
    if (name = "clear" or name = "history" or name = "hideShorts" or name = "hideWatched" or name = "clock" or name = "previews" or name = "brandTitles" or name = "brandThumbs") and m.nutube <> invalid then m.nutube.callFunc("NuS_Do", { act: "changed" })
    refreshSettings()
    return true
end function

sub NuTube_TabSave()
    if m.nutube <> invalid then m.nutube.callFunc("NuS_Do", { act: "changed" })
    refreshSettings()
end sub

sub NuTube_TabEdit(id as string)
    p = NuSt_Prefs()
    order = Nu_TabOrder(p.tabOrder, p.hiddenTabs, true)
    at = Nu_IndexOf(order, id)
    if at < 0 then return
    items = [{ id: "cancel", label: L("Cancelar") }]
    if at > 0 then items.Push({ id: "up", label: L("Subir") })
    if at < order.Count() - 1 then items.Push({ id: "down", label: L("Bajar") })
    if id <> "home"
        title = L("Ocultar pestaña")
        if Nu_VisibleTab(id, p) <> id then title = L("Mostrar pestaña")
        items.Push({ id: "toggle", label: title })
    end if
    Sheet_Open({ title: order[at].t, side: true, focus: 0, items: items }, "nutubeTabEdit", { id: id, pid: Str_Of(St_ActiveProfile().id) })
end sub

sub NuTube_TabChange(id as string, choice as string)
    p = NuSt_Prefs()
    if choice = "toggle" and id <> "home"
        hidden = []
        if type(p.hiddenTabs) = "roArray"
            for each entry in p.hiddenTabs
                if entry <> id then hidden.Push(entry)
            end for
        end if
        if Nu_VisibleTab(id, p) = id then hidden.Push(id)
        NuSt_SetPref("hiddenTabs", hidden)
    else if choice = "up" or choice = "down"
        order = Nu_TabOrder(p.tabOrder, p.hiddenTabs, true)
        at = Nu_IndexOf(order, id)
        offset = 1
        if choice = "up" then offset = -1
        if not Mu_LocalMove(order, at, offset) then return
        ids = []
        for each entry in order
            ids.Push(entry.id)
        end for
        NuSt_SetPref("tabOrder", ids)
    else
        return
    end if
    NuTube_TabSave()
end sub

function NuTube_Keywords() as object
    words = NuSt_Prefs().keywords
    if type(words) = "roArray" then return words
    return []
end function
