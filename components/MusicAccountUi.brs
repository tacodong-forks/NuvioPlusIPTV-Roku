' Music actions use the same TV account and playlist picker as NuTube.
function Music_ItemAccount(it as object) as dynamic
    if it.own <> true then return invalid
    return { pid: m.musicFor, key: NuA_KeyOf(m.musicFor) }
end function

sub Music_AccountChanged()
    key = NuA_KeyOf(Str_Of(m.musicFor))
    if key <> m.musicRatingKey
        m.musicRatingKey = key
        m.musicNewList = invalid
        if m.musicDo <> invalid
            m.musicDo.unobserveField("result")
            m.musicDo.control = "STOP"
            m.musicDo = invalid
            m.musicAsked = invalid
        end if
        m.musicRatings = {}
        m.musicCheckedId = ""
        if m.musicPlayer <> invalid
            m.musicPlayer.callFunc("MuP_Do", { act: "account", key: key })
            if m.musicNow <> invalid and m.musicPlayer.state.song = invalid
                Music_CloseNow()
                focusCurrent()
            end if
        end if
    end if
    if m.music <> invalid then m.music.callFunc("MuS_Do", { act: "account", ended: key = "" and m.musicExpiry = true })
    Music_NowRating()
end sub

function Music_Rating(it as object) as dynamic
    key = NuA_KeyOf(Str_Of(m.musicFor))
    if key = "" or key <> m.musicRatingKey or m.musicRatings = invalid then return invalid
    if m.musicRatings.DoesExist(it.id) then return m.musicRatings[it.id]
    if it.liked = true then return true
    return invalid
end function

sub Music_NowRating()
    if m.musicNow = invalid or m.musicPlayer = invalid then return
    it = m.musicPlayer.state.song
    if it = invalid then return
    rated = Music_Rating(it)
    state = ""
    if rated = true then state = "liked"
    if rated = false then state = "unliked"
    if m.musicNow.rating <> state then m.musicNow.rating = state
    if rated = invalid and m.musicCheckedId <> it.id and m.musicDo = invalid and NuA_KeyOf(Str_Of(m.musicFor)) <> ""
        m.musicCheckedId = it.id
        Music_AccountDo("mine", it, "now")
    end if
end sub

sub Music_Rate(it as object)
    if NuA_KeyOf(Str_Of(m.musicFor)) = ""
        NuTube_SignIn()
        return
    end if
    ' When it isn't known yet, the button says Like: liking a song twice does no harm.
    if Music_Rating(it) = true then act = "removelike" else act = "like"
    Music_AccountDo(act, it, "")
end sub

function Music_Where() as string
    if m.musicNow <> invalid and m.musicPlayer.state.song <> invalid then return "now|" + m.musicPlayer.state.song.id
    if m.music = invalid or m.page <> "music" then return ""
    return "music|" + Str_Any(m.music.callFunc("MuS_Do", { act: "where" }))
end function

sub Music_AccountDo(act as string, it as object, purpose as string, edit = invalid as dynamic)
    pid = Str_Of(m.musicFor)
    if pid <> Str_Of(St_ActiveProfile().id) then return
    key = NuA_KeyOf(pid)
    if edit <> invalid and edit.key <> key then return
    if key = ""
        NuTube_SignIn()
        return
    end if
    if m.musicDo <> invalid
        if m.musicDo.params.act <> "mine" or purpose = "now"
            if purpose <> "now" then Toast_Show(L("Cargando..."))
            return
        end if
        ' A background state read must not delay the user's action.
        m.musicDo.unobserveField("result")
        m.musicDo.control = "STOP"
    end if
    p = { kind: "accountdo", act: act, pid: pid, key: key, id: it.id }
    if edit <> invalid
        p.title = Str_Of(edit.title)
        p.list = Str_Of(edit.list)
    end if
    m.musicAsked = { pid: pid, key: key, it: it, list: Str_Of(p.list), purpose: purpose, where: Music_Where() }
    m.musicDo = CreateObject("roSGNode", "MusicTask")
    m.musicDo.params = p
    m.musicDo.observeField("result", "onMusicDo")
    m.musicDo.control = "RUN"
end sub

sub onMusicDo(event as object)
    if m.musicDo = invalid or not event.getRoSGNode().isSameNode(m.musicDo) then return
    m.musicDo = invalid
    r = event.getData()
    asked = m.musicAsked
    m.musicAsked = invalid
    if asked.pid <> Str_Of(m.musicFor) or asked.pid <> Str_Of(St_ActiveProfile().id) then return
    key = NuA_KeyOf(asked.pid)
    if key <> asked.key
        if key = "" and r.signedOut = true
            if asked.where = Music_Where() then Toast_Show(r.error)
            m.musicExpiry = true
            NuTube_AccountChanged()
            m.musicExpiry = false
        end if
        return
    end if
    same = asked.where <> "" and asked.where = Music_Where()
    if r.error <> ""
        if same and asked.purpose <> "now" then Toast_Show(r.error)
        return
    end if
    clear = not (m.sheet.visible or m.settingsOpen or m.trackAuth.visible or m.top.dialog <> invalid)
    if r.act = "lists"
        if same and clear
            r.key = asked.key
            NuTube_ListsSheet(r, "musicLists")
        end if
        return
    end if
    if r.act = "add" or r.act = "remove" or r.act = "newlist"
        if same then Toast_Show(L("Lista de reproducción actualizada."))
        if m.music <> invalid then m.music.callFunc("MuS_Do", { act: "listsChanged", id: asked.it.id, list: asked.list, removed: r.act = "remove" })
        return
    end if
    rated = invalid
    if r.act = "like" or r.mine = "LIKE" then rated = true
    if r.act = "removelike" or r.mine = "DISLIKE" or r.mine = "INDIFFERENT" then rated = false
    if rated <> invalid
        if m.musicRatingKey <> key or m.musicRatings = invalid or m.musicRatings.Count() >= 250 then m.musicRatings = {}
        m.musicRatingKey = key
        m.musicNewList = invalid
        if m.musicDo <> invalid
            m.musicDo.unobserveField("result")
            m.musicDo.control = "STOP"
            m.musicDo = invalid
            m.musicAsked = invalid
        end if
        m.musicRatings[asked.it.id] = rated
    end if
    Music_NowRating()
    if r.act = "like" or r.act = "removelike"
        ' Now Playing's button shows it already.
        if same and m.musicNow = invalid
            if rated then Toast_Show(L("Agregada a Música que me gusta.")) else Toast_Show(L("Quitada de Música que me gusta."))
        end if
        if m.music <> invalid then m.music.callFunc("MuS_Do", { act: "rating", id: asked.it.id, rated: rated })
    end if
end sub
