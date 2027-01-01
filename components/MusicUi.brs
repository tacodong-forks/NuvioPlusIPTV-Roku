' Music in the main scene: the side menu item, its pages, Now Playing, menus and
' settings. The player stays while you look around the app.

function Music_On() as boolean
    return Bool_Of(MuSt_Prefs().on, false)
end function

' Called when a profile's settings are read.
sub Music_Apply()
    on = Music_On()
    if m.nav.music <> on then m.nav.music = on
    pid = Str_Of(St_ActiveProfile().id)
    if on and m.musicFor = pid then return
    m.musicFor = pid
    m.musicPaused = false
    if m.sheet.visible and Left(Str_Of(m.sheetHandler), 5) = "music"
        m.sheet.visible = false
        m.sheet.setFocus(false)
        m.sheetHandler = ""
        m.sheetData = invalid
    end if
    m.musicRatingKey = NuA_KeyOf(pid)
    m.musicRatings = {}
    m.musicCheckedId = ""
    m.musicNewList = invalid
    if m.musicDo <> invalid
        m.musicDo.unobserveField("result")
        m.musicDo.control = "STOP"
        m.musicDo = invalid
        m.musicAsked = invalid
    end if
    Music_CloseNow()
    if m.musicPlayer <> invalid
        m.musicPlayer.unobserveField("state")
        m.musicPlayer.callFunc("MuP_Do", { act: "stop" })
        m.top.removeChild(m.musicPlayer)
        m.musicPlayer = invalid
        m.global.musicSong = ""
    end if
    if m.music <> invalid
        m.music.unobserveField("event")
        m.music.callFunc("MuS_Do", { act: "stop" })
        m.top.removeChild(m.music)
        m.music = invalid
        if m.page = "music" and on then Music_ShowPage(true)
    end if
end sub

function Music_IsCurrent() as boolean
    return m.musicFor = Str_Of(St_ActiveProfile().id)
end function

' Another profile was chosen elsewhere: its music isn't this one's.
sub Music_ProfileCheck()
    if m.musicFor = invalid or Music_IsCurrent() then return
    if m.top.dialog <> invalid and Str_Of(m.kbKind) = "musicList" then m.top.dialog.close = true
    Music_Apply()
    if m.page = "music" and not Music_On() then showPage("home")
    if not overlayOpen() then focusPage()
end sub

sub Music_Player()
    if m.musicPlayer <> invalid then return
    m.musicPlayer = CreateObject("roSGNode", "MusicPlayer")
    m.top.insertChild(m.musicPlayer, 0)
    m.musicPlayer.observeField("state", "onMusicState")
    onMusicState()
end sub

sub onMusicState()
    m.lastAct = "onMusicState"
    if m.musicPlayer = invalid then return
    s = m.musicPlayer.state
    id = ""
    if s.song <> invalid then id = s.song.id
    if m.global.musicSong <> id then m.global.musicSong = id
    Music_NowRating()
end sub

sub Music_ShowPage(visible as boolean)
    if not visible
        Music_CloseNow()
        if m.music = invalid then return
        if not Bool_Of(MuSt_Prefs().browsing, true) then Music_Tell("pause")
        m.music.callFunc("MuS_Do", { act: "stop" })
        m.music.visible = false
        if App_Lite()
            m.top.removeChild(m.music)
            m.music = invalid
        end if
        return
    end if
    NuTube_Globals()
    if not m.global.hasField("musicSong") then m.global.addFields({ musicSong: "", musicOn: false, musicTaken: 0, musicReturned: 0 })
    Music_Player()
    if m.music = invalid
        m.music = CreateObject("roSGNode", "MusicScreen")
        NuTube_Insert(m.music, m.settings)
        m.music.observeField("event", "onMusicEvent")
        m.music.player = m.musicPlayer
    end if
    m.music.visible = true
    m.music.callFunc("MuS_Do", { act: "home" })
end sub

sub Music_Focus()
    if m.musicNow <> invalid
        m.musicNow.callFunc("MuN_Focus", invalid)
    else if m.music <> invalid
        m.music.callFunc("MuS_Focus", invalid)
    end if
end sub

sub Music_OpenNow()
    if m.musicPlayer = invalid or m.musicPlayer.state.song = invalid then return
    if m.musicNow = invalid
        m.musicNow = CreateObject("roSGNode", "MusicNow")
        NuTube_Insert(m.musicNow, m.trailerPlayer)
        m.musicNow.observeField("event", "onMusicNow")
        m.musicNow.player = m.musicPlayer
    end if
    Music_NowRating()
    Music_Focus()
end sub

sub Music_CloseNow()
    if m.musicNow = invalid then return
    m.musicCheckedId = ""
    m.musicNow.unobserveField("event")
    m.musicNow.callFunc("MuN_Leave", invalid)
    m.top.removeChild(m.musicNow)
    m.musicNow = invalid
    if m.music <> invalid then m.music.callFunc("MuS_Do", { act: "played" })
end sub

sub Music_Play(what as object)
    if m.personStack.Count() > 0 then closeDetails(false)
    Music_Player()
    if m.musicPlayer.callFunc("MuP_Do", what) = true then Music_OpenNow()
end sub

sub Music_Tell(act as string)
    if m.musicPlayer <> invalid then m.musicPlayer.callFunc("MuP_Do", { act: act })
end sub

' Pages, Settings and a title's page; not over a video or a menu.
function Music_KeyHere() as boolean
    if not overlayOpen() then return true
    if not m.settingsOpen and not m.detailsOpen then return false
    return not (m.ambient.active or m.sheet.visible or m.ratePanel.visible or m.player.visible or m.trailerOpen or m.profiles.visible or m.streamsOpen or m.nutubePlayer <> invalid)
end function

' The remote's play button, on any page: true when it was for the music.
function Music_PlayKey() as boolean
    ' Live TV's small player has the sound there.
    if m.musicPlayer = invalid or m.page = "live" or not Music_IsCurrent() then return false
    s = m.musicPlayer.state
    if s.song = invalid then return false
    playing = s.status = "playing" or s.status = "loading"
    ' Only music that was playing here: not a list from another day.
    if not playing and not Bool_Of(m.musicPaused, false) then return false
    m.musicPaused = playing
    if not playing
        ' A trailer that started on its own gives way.
        hideExpanded()
        m.hero.trailer = {}
    end if
    Music_Tell("toggle")
    if playing then Toast_Show(L("Música en pausa")) else Toast_Show(Str_Of(s.song.t))
    return true
end function

sub onMusicEvent(event as object)
    m.lastAct = "onMusicEvent"
    if m.music = invalid or not Music_IsCurrent() then return
    if not event.getRoSGNode().isSameNode(m.music) then return
    ev = event.getData()
    if ev = invalid then return
    if ev.action = "nav"
        focusNav()
    else if ev.action = "settings"
        openSettings()
        if m.settings.hasField("section") then m.settings.section = "live"
    else if ev.action = "play"
        Music_Play({ act: "play", songs: ev.songs, index: ev.index, shuffle: ev.shuffle = true, more: Str_Of(ev.more), from: ev.from, account: ev.account, radio: ev.radio = true, forceRadio: ev.forceRadio = true })
    else if ev.action = "now"
        Music_OpenNow()
    else if ev.action = "toggle"
        Music_Tell("toggle")
    else if ev.action = "fastforward"
        Music_Tell("next")
    else if ev.action = "rewind"
        Music_Tell("previous")
    else if ev.action = "options"
        Music_Options(ev.item)
    else if ev.action = "newLocal"
        m.musicLocalEdit = { pid: m.musicFor, item: { kind: "" }, edit: "new" }
        showKeyboard("musicLocal", L("Nueva lista de reproducción"), "", {})
    else if ev.action = "signin"
        NuTube_SignIn()
    else if ev.action = "message"
        Toast_Show(ev.text)
    else if ev.action = "accountEnded"
        NuTube_AccountChanged()
    end if
end sub

sub onMusicNow(event as object)
    m.lastAct = "onMusicNow"
    if m.musicNow = invalid or not Music_IsCurrent() then return
    if not event.getRoSGNode().isSameNode(m.musicNow) then return
    ev = event.getData()
    if ev = invalid then return
    if ev.action = "close"
        Music_CloseNow()
        if not overlayOpen() then focusPage()
    else if ev.action = "open"
        Music_Open(ev.item)
    else if ev.action = "options"
        Music_Options(ev.item)
    else if ev.action = "optionsNow"
        Music_Options(ev.item, true)
    else if ev.action = "heart"
        Music_Rate(ev.item)
    end if
end sub

sub Music_Open(it as object)
    Music_CloseNow()
    if m.music <> invalid then m.music.callFunc("MuS_Do", { act: "open", item: it })
    focusCurrent()
end sub

' ---- Menus ----

sub Music_Options(it as object, now = false as boolean)
    if it.kind = "local"
        Music_LocalMenu(it)
        return
    end if
    items = []
    if it.kind = "song"
        heart = { id: "heart", label: L("Me gusta"), icon: "pkg:/images/music_heart.png" }
        rated = Music_Rating(it)
        if rated = true
            heart.label = L("Quitar Me gusta")
            heart.icon = "pkg:/images/music_heart_fill.png"
        end if
        items.Push(heart)
        items.Push({ id: "lists", label: L("Guardar en una lista") })
        items.Push({ id: "local", label: L("Tus listas de reproducción") })
        items.Push({ id: "radio", label: L("Radio") })
        if now and it.v = true then items.Push({ id: "video", label: L("Video musical") })
        if now
            items.Push({ id: "sleep", label: L("Temporizador de apagado") })
            items.Push({ id: "settings", label: L("Ajustes de Música") })
        end if
        items.Push({ id: "play", label: L("Reproducir") })
        items.Push({ id: "after", label: L("Reproducir después de esta") })
        items.Push({ id: "last", label: L("Agregar al final") })
        if Str_Of(it.ai) <> "" then items.Push({ id: "artist", label: L("Ver el artista") })
        if Str_Of(it.ali) <> "" then items.Push({ id: "album", label: L("Ver el álbum") })
    else
        items.Push({ id: "open", label: L("Abrir") })
    end if
    if Nu_IndexOf(MuSt_List("Recent"), it.id) >= 0 then items.Push({ id: "forget", label: L("Quitar de lo escuchado") })
    items.Push({ id: "close", label: L("Cerrar") })
    Sheet_Open({ title: Str_Of(it.t), subtitle: Str_Of(it.a), items: items, side: true }, "musicItem", { it: it, key: NuA_KeyOf(Str_Of(m.musicFor)) })
end sub

function Music_Sheet(handler as string, choice as string, data as dynamic) as boolean
    if Left(handler, 5) <> "music" then return false
    if not Music_IsCurrent()
        Music_ProfileCheck()
        return true
    end if
    if handler = "musicLocal" or handler = "musicLocalConfirm"
        if Music_LocalSheet(handler, choice, data) then return true
        focusCurrent()
        return true
    end if
    if handler = "musicItem"
        if (data.it.own = true or choice = "heart" or choice = "lists") and data.key <> NuA_KeyOf(Str_Of(m.musicFor))
            focusCurrent()
            return true
        end if
        data = data.it
    end if
    if handler = "musicSleep"
        if choice <> "" and m.musicPlayer <> invalid then m.musicPlayer.callFunc("MuP_Do", { act: "sleep", minutes: choice.ToInt() })
    else if handler = "musicLists"
        if choice = "new"
            m.musicNewList = { id: data.id, key: data.key }
            showKeyboard("musicList", L("Nueva lista de reproducción"), "", {})
            return true
        end if
        for each one in data.lists
            if one.id = choice
                act = "add"
                if one.has then act = "remove"
                Music_AccountDo(act, { id: data.id }, "", { key: data.key, list: one.id })
                exit for
            end if
        end for
    else if choice = "local"
        Music_LocalMenu(data)
        return true
    else if choice = "radio"
        Music_Play({ act: "play", songs: [data], index: 0, forceRadio: true, account: Music_ItemAccount(data) })
    else if choice = "video" and data.v = true
        Music_Tell("pause")
        Music_CloseNow()
        NuTube_Globals()
        NuTube_Play({ id: data.id, kind: "video", t: data.t, c: data.a, p: data.p }, [])
        focusCurrent()
        return true
    else if choice = "sleep"
        items = [{ id: "0", label: L("Desactivado") }]
        for each mins in [15, 30, 45, 60, 90]
            items.Push({ id: mins.ToStr(), label: mins.ToStr() + " min" })
        end for
        Sheet_Open({ title: L("Temporizador de apagado"), side: true, items: items }, "musicSleep", invalid)
        return true
    else if choice = "settings"
        Music_CloseNow()
        openSettings()
        if m.settings.hasField("section") then m.settings.section = "live"
        return true
    else if choice = "heart"
        focusCurrent()
        Music_Rate(data)
        return true
    else if choice = "lists"
        focusCurrent()
        Music_AccountDo("lists", data, "picker")
        return true
    else if choice = "play"
        Music_Play({ act: "play", songs: [data], index: 0, radio: true, account: Music_ItemAccount(data) })
    else if choice = "after" or choice = "last"
        Music_Player()
        added = m.musicPlayer.callFunc("MuP_Do", { act: "add", item: data, after: choice = "after", account: Music_ItemAccount(data) })
        if added = true then Toast_Show(L("Agregada a la lista que suena."))
    else if choice = "artist" or choice = "album" or choice = "open"
        it = data
        if choice = "artist" then it = Mu_Item("artist", data.ai, data.a)
        if choice = "album"
            it = Mu_Item("album", data.ali, data.al)
            it.a = data.a
            it.p = data.p
        end if
        Music_Open(it)
        return true
    else if choice = "forget"
        MuSt_SaveList("Recent", Nu_Without(MuSt_List("Recent"), data.id))
        if m.music <> invalid then m.music.callFunc("MuS_Do", { act: "played" })
    end if
    focusCurrent()
    return true
end function

' ---- Settings ----

sub Music_Section(rows as object)
    p = MuSt_Prefs()
    on = Bool_Of(p.on, false)
    rows.Push(Set_Header(L("Música")))
    rows.Push(Set_Toggle("music:on", L("Mostrar Música en el menú"), L("YouTube Music. Con tu cuenta de NuTube, también tu biblioteca. Sigue sonando mientras miras la app; un video, un canal o un tráiler la pausa."), on))
    if not on then return
    account = NuA_Get(Str_Of(St_ActiveProfile().id))
    label = L("Iniciar sesión")
    if account <> invalid
        label = Str_Of(account.name)
        if label = "" then label = L("Conectado")
    end if
    rows.Push(Set_Row("music:account", L("Cuenta de YouTube"), "", label))
    label = L("Alta")
    if p.quality = "low" then label = L("Baja")
    rows.Push(Set_Row("music:quality", L("Calidad de audio"), "", label))
    rows.Push(Set_Toggle("music:browsing", L("Seguir escuchando al navegar"), "", Bool_Of(p.browsing, true)))
    rows.Push(Set_Toggle("music:autoplay", L("Seguir con canciones parecidas"), L("Cuando la lista termina."), Bool_Of(p.autoplay, true)))
    rows.Push(Set_Toggle("music:history", L("Guardar lo que escuchas"), L("Solo en este Roku y para este perfil. Aparece en el inicio de Música."), Bool_Of(p.history, true)))
    rows.Push(Set_Row("music:clear", L("Borrar lo escuchado"), L("También borra las búsquedas recientes de Música."), MuSt_List("Recent").Count().ToStr()))
end sub

function Music_Row(row as string) as boolean
    if Left(row, 6) <> "music:" then return false
    name = Mid(row, 7)
    if name = "account"
        NuTube_AccountOpen()
        return true
    else if name = "quality"
        quality = "low"
        if MuSt_Prefs().quality = "low" then quality = "high"
        MuSt_SetPref("quality", quality)
    else if name = "clear"
        MuSt_SaveList("Recent", [])
        MuSt_SaveList("Searches", [])
        Toast_Show(L("Se borró lo escuchado."))
    else
        p = MuSt_Prefs()
        MuSt_SetPref(name, not Bool_Of(p[name], name = "browsing" or name = "autoplay" or name = "history"))
        if name = "on"
            Music_Apply()
            if not Music_On() and m.page = "music" then showPage("home")
            m.nav.active = "settings"
        end if
    end if
    if m.music <> invalid then m.music.callFunc("MuS_Do", { act: "played" })
    refreshSettings()
    return true
end function
