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
