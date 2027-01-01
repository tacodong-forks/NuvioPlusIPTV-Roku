function Shuffle_Pool(seasons as object, today as string, watched as object, titleId as string, unseen as boolean, omit as string) as object
    pool = []
    for each season in seasons
        for each v in season.episodes
            date = Left(Str_Of(v.released), 10)
            if ToInt(v.season, 0) > 0 and ToInt(v.episode, 0) > 0 and Str_Of(v.id) <> "" and v.id <> omit and (date = "" or date <= today)
                key = St_WatchedKey(titleId, v.season, v.episode)
                if not unseen or not watched.DoesExist(key) then pool.Push({ season: season, video: v })
            end if
        end for
    end for
    return pool
end function

function Shuffle_Today() as string
    return Left(CreateObject("roDateTime").ToISOString(), 10)
end function

sub Shuffle_Open()
    if not m.ctx.metaReady then return
    all = Shuffle_Pool(m.ctx.seasons, Shuffle_Today(), {}, m.ctx.metaId, false, "")
    unseen = Shuffle_Pool(m.ctx.seasons, Shuffle_Today(), St_Watched(), m.ctx.metaId, true, "")
    items = []
    shuffleState = Shuffle_Run()
    if shuffleState <> invalid
        if Str_Of(shuffleState.video) <> "" then items.Push({ id: "resume", label: L("Continuar") })
        items.Push({ id: "off", label: L("Desactivar") + " · " + L("Aleatorio") })
    end if
    if all.Count() > 0 then items.Push({ id: "all", label: L("Todos los episodios") })
    if unseen.Count() > 0 then items.Push({ id: "unseen", label: L("Episodios no vistos") })
    items.Push({ id: "close", label: L("Cerrar") })
    subtitle = ""
    if all.Count() = 0 then subtitle = L("No hay episodios para elegir al azar.")
    Sheet_Open({ title: L("Aleatorio"), subtitle: subtitle, items: items, side: true }, "shufflePool", m.ctx.metaId)
end sub

sub Shuffle_Preview(mode as string, omit as string)
    pool = Shuffle_Pool(m.ctx.seasons, Shuffle_Today(), St_Watched(), m.ctx.metaId, mode = "unseen", "")
    if pool.Count() = 0
        Shuffle_Open()
        return
    end if
    draw = pool[Rnd(pool.Count()) - 1]
    if pool.Count() > 1 and draw.video.id = omit
        again = Shuffle_Pool(m.ctx.seasons, Shuffle_Today(), St_Watched(), m.ctx.metaId, mode = "unseen", omit)
        if again.Count() > 0 then draw = again[Rnd(again.Count()) - 1]
    end if
    v = draw.video
    resume = St_ResumeFor(v.id) > 0
    play = L("Reproducir")
    if resume then play = L("Continuar")
    items = [{ id: "play", label: play }, { id: "manual", label: L("Reproducir manualmente") }]
    if resume then items.Push({ id: "restart", label: L("Empezar desde el principio") })
    if pool.Count() > 1 then items.Push({ id: "again", label: L("Volver a elegir al azar") })
    items.Push({ id: "back", label: L("Volver") })
    desc = Str_OneLine(v.overview)
    if desc = "" then desc = Str_OneLine(v.description)
    caption = m.ctx.title
    if desc <> "" and not Bool_Of(St_Pref("hideSpoilers"), false) then caption = caption + chr(10) + Left(desc, 300)
    Sheet_Open({ title: episodeLabelFor(draw.season, v), subtitle: caption, items: items, side: true }, "shufflePreview", { id: m.ctx.metaId, video: v.id, mode: mode })
end sub

function Shuffle_Choose(handler as string, choice as string, data as dynamic) as boolean
    if handler <> "shufflePool" and handler <> "shufflePreview" then return false
    if not m.detailsOpen or m.ctx = invalid then return true
    if handler = "shufflePool" and data = m.ctx.metaId
        shuffleState = Shuffle_Run()
        if choice = "off" and shuffleState <> invalid
            St_Set(Shuffle_Key(), {})
            m.ctx.shuffleNext = invalid
            Shuffle_Open()
            return true
        else if choice = "resume" and shuffleState <> invalid
            pickEpisodeById(shuffleState.video)
            return true
        end if
        if choice = "all" or choice = "unseen"
            Shuffle_Preview(choice, "")
            return true
        end if
    else if handler = "shufflePreview" and data.id = m.ctx.metaId
        if choice = "back"
            Shuffle_Open()
            return true
        else if choice = "again"
            Shuffle_Preview(data.mode, data.video)
            return true
        else if choice = "play" or choice = "restart" or choice = "manual"
            St_Set(Shuffle_Key(), { "titleId": m.ctx.metaId, "mode": data.mode, "video": data.video })
            m.ctx.shuffleNext = invalid
            m.ctx.fromStart = choice = "restart"
            m.ctx.forceManual = choice = "manual"
            pickEpisodeById(data.video)
            return true
        end if
    end if
    focusCurrent()
    return true
end function

function Episode_PreviousSeasons(seasons as object, selected as object) as object
    pick = []
    target = ToInt(selected.season, 0)
    for each season in seasons
        for each v in season.episodes
            s = ToInt(v.season, 0)
            if s > 0 and s < target and ToInt(v.episode, 0) > 0 then pick.Push(v)
        end for
    end for
    return pick
end function

sub Comment_Open(index as integer)
    ex = m.details.extra
    if ex = invalid or type(ex.comments) <> "roArray" then return
    Comment_Show(ex.comments, index)
end sub

sub Comment_Show(list as object, index as integer, parent = invalid as dynamic)
    if index < 0 or index >= list.Count() then return
    c = list[index]
    title = Str_Of(c.user)
    if ToInt(c.rating, 0) > 0 then title = title + "  ·  " + ToInt(c.rating, 0).ToStr() + "/10"
    text = Str_Of(c.text)
    if Len(text) > 1400 then text = Left(text, 1400).Trim() + "..."
    if Bool_Of(c.translated, false) and Len(text) < 270 then text = text + chr(10) + L("Original:") + " " + Left(Str_Of(c.original), 180)
    title = title + "  ·  " + (index + 1).ToStr() + "/" + list.Count().ToStr()
    Sheet_Open({ title: title, subtitle: text, items: [{ id: "close", label: L("Cerrar") }], horizontal: true, width: 1460 }, "commentRead", { index: index, list: list, parent: parent })
end sub

function Comment_Choose(handler as string, choice as string, data as dynamic) as boolean
    if handler = "episodeComments"
        if choice = "retry"
            EpisodeComments_Load(data)
        else if Left(choice, 2) = "c:" and type(data.list) = "roArray"
            Comment_Show(data.list, Mid(choice, 3).ToInt(), data)
        else
            focusCurrent()
        end if
        return true
    end if
    if handler <> "commentRead" then return false
    index = ToInt(data.index, 0)
    if choice = "__prev__"
        if index > 0 then index = index - 1
    else if choice = "__next__"
        if index < data.list.Count() - 1 then index = index + 1
    else
        if data.parent <> invalid then EpisodeComments_List(data.parent) else focusCurrent()
        return true
    end if
    Comment_Show(data.list, index, data.parent)
    return true
end function

sub EpisodeComments_Load(data as object)
    if m.episodeCommentsTask <> invalid
        m.episodeCommentsTask.unobserveField("episodeCommentsResult")
        m.episodeCommentsTask.control = "STOP"
    end if
    task = CreateObject("roSGNode", "MetaTask")
    m.episodeCommentsTask = task
    m.episodeCommentsData = data
    task.episodeComments = data
    task.observeField("episodeCommentsResult", "onEpisodeComments")
    Sheet_Open({ title: L("Comentarios"), subtitle: L("Cargando..."), items: [{ id: "close", label: L("Cancelar") }], side: true }, "episodeComments", data)
    task.control = "RUN"
end sub

sub onEpisodeComments(event as object)
    if m.episodeCommentsTask = invalid or not event.getRoSGNode().isSameNode(m.episodeCommentsTask) then return
    m.episodeCommentsTask = invalid
    if not m.sheet.visible or m.sheetHandler <> "episodeComments" then return
    data = m.episodeCommentsData
    if not m.detailsOpen or m.ctx.metaId <> data.titleId then return
    result = event.getData()
    data.list = result.list
    data.failed = result.failed
    EpisodeComments_List(data)
end sub

sub EpisodeComments_List(data as object)
    items = []
    subtitle = Str_Of(data.label)
    if data.failed = true
        subtitle = L("No se pudo conectar")
        items.Push({ id: "retry", label: L("Reintentar") })
    else if type(data.list) = "roArray"
        for i = 0 to data.list.Count() - 1
            c = data.list[i]
            items.Push({ id: "c:" + i.ToStr(), label: Str_Of(c.user) + "  ·  " + Left(Str_OneLine(c.text), 72) })
        end for
        if items.Count() = 0 then subtitle = L("No hay elementos para mostrar")
    end if
    items.Push({ id: "close", label: L("Cerrar") })
    Sheet_Open({ title: L("Comentarios"), subtitle: subtitle, items: items, side: true }, "episodeComments", data)
end sub

function Shuffle_Key() as string
    return "shuffle_" + St_ActiveProfile().id
end function

function Shuffle_Run() as dynamic
    shuffleState = St_Get(Shuffle_Key(), invalid)
    if type(shuffleState) <> "roAssociativeArray" or shuffleState.titleId <> m.ctx.metaId then return invalid
    return shuffleState
end function

function Shuffle_Active() as boolean
    shuffleState = Shuffle_Run()
    return shuffleState <> invalid and (shuffleState.video = m.ctx.videoId or m.ctx.shuffleFinished = m.ctx.videoId)
end function

function Shuffle_Next() as dynamic
    shuffleState = Shuffle_Run()
    if shuffleState = invalid or not Shuffle_Active() then return invalid
    cached = m.ctx.shuffleNext
    if cached <> invalid and cached.fromVideo = m.ctx.videoId then return cached.pick
    pool = Shuffle_Pool(m.ctx.seasons, Shuffle_Today(), St_Watched(), m.ctx.metaId, shuffleState.mode = "unseen", m.ctx.videoId)
    pick = invalid
    if pool.Count() > 0 then pick = pool[Rnd(pool.Count()) - 1]
    m.ctx.shuffleNext = { fromVideo: m.ctx.videoId, pick: pick }
    return pick
end function

sub Shuffle_Finished()
    if not Shuffle_Active() then return
    m.ctx.shuffleFinished = m.ctx.videoId
    shuffleState = Shuffle_Run()
    nxt = Shuffle_Next()
    shuffleState.video = ""
    if nxt <> invalid then shuffleState.video = nxt.video.id
    St_Set(Shuffle_Key(), shuffleState)
end sub
