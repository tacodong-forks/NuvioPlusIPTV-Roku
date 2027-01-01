sub ColSearch_Input(data as object)
    label = L("Buscar")
    if data.sourceType = "LIST" or data.sourceType = "NETWORK" then label = "TMDB ID"
    data.field = "lookup"
    showKeyboard("colTv", label, Str_Of(data.query), data)
end sub

sub ColSearch_Query(text as string, data as object)
    data.query = text.Trim()
    id = data.query.ToInt()
    mode = Str_Of(data.sourceType)
    if data.query = ""
        ColTv_Show(data.col, data.folder)
    else if id > 0 and id.ToStr() = data.query
        source = { provider: "tmdb", tmdbSourceType: mode, tmdbId: data.query, mediaType: "MOVIE", title: "TMDB " + data.query }
        if mode = "NETWORK" then source.mediaType = "TV"
        if mode = "TRAKT" then source = { provider: "trakt", traktListId: data.query, mediaType: "BOTH", title: "Trakt " + data.query }
        if mode = "MDBLIST" then source = { provider: "mdblist", listId: data.query, mediaType: "BOTH", title: "MDBList " + data.query }
        ColSearch_Media(data, source)
    else if mode = "LIST" or mode = "NETWORK"
        ColSearch_Show(data, [], L("No se encontró esa fuente."))
    else
        Sheet_Open({ title: data.query, subtitle: L("Cargando..."), items: [{ id: "cancel", label: L("Cancelar") }], side: true }, "colTvLookupWait", data)
        ColTv_Task({ op: "lookup", col: data.col, folder: data.folder, sourceType: mode, query: data.query })
    end if
end sub

sub ColSearch_Show(data as object, matches as object, errorText as string)
    data.matches = matches
    items = []
    for i = 0 to matches.Count() - 1
        items.Push({ id: "hit:" + i.ToStr(), label: matches[i].title })
    end for
    if errorText = "" and items.Count() = 0 then errorText = L("No hay elementos para mostrar")
    items.Push({ id: "again", label: L("Buscar") })
    items.Push({ id: "cancel", label: L("Volver") })
    Sheet_Open({ title: data.query, subtitle: errorText, items: items, side: true, leftAction: "back" }, "colTvLookup", data)
end sub

sub ColSearch_Media(data as object, source as object)
    mode = Str_Of(source.tmdbSourceType)
    if mode = "COLLECTION" or mode = "NETWORK" or mode = "LIST" or source.provider = "mdblist"
        ColSearch_Save(data, source)
        return
    end if
    data.source = source
    items = [{ id: "MOVIE", label: TypePlural("movie") }, { id: "TV", label: TypePlural("series") }]
    items.Push({ id: "BOTH", label: L("Todos") })
    items.Push({ id: "cancel", label: L("Volver") })
    Sheet_Open({ title: source.title, items: items, side: true, leftAction: "back" }, "colTvMedia", data)
end sub

sub ColSearch_Save(data as object, source as object)
    if source.mediaType <> "BOTH" and source.sortBy = "recent" then source.sortBy = ColSearch_SortForMedia(source.sortBy, source.mediaType)
    list = [source]
    if source.provider = "tmdb" and source.mediaType = "BOTH"
        list = []
        for each media in ["MOVIE", "TV"]
            copy = {}
            copy.Append(source)
            copy.mediaType = media
            copy.sortBy = ColSearch_SortForMedia(copy.sortBy, media)
            kind = "movie"
            if media = "TV" then kind = "series"
            copy.title = source.title + " · " + TypePlural(kind)
            list.Push(copy)
        end for
    end if
    ColTv_Task({ op: "tvSources", col: data.col, folder: data.folder, sources: list })
end sub

function ColSearch_Fields() as object
    return [["withGenres", L("ID de géneros")], ["withoutGenres", L("Excluir géneros (ID)")], ["year", L("Año")], ["withOriginalLanguage", L("Idioma original")], ["voteAverageGte", L("Puntuación mínima")], ["voteCountGte", L("Votos mínimos")], ["withKeywords", L("Palabras clave (ID)")], ["releaseDateGte", L("Desde (AAAA-MM-DD)")], ["releaseDateLte", L("Hasta (AAAA-MM-DD)")]]
end function

sub ColSearch_Custom(data as object)
    if data.filters = invalid then data.filters = {}
    if data.sortBy = invalid then data.sortBy = "popularity.desc"
    items = []
    for each pair in ColSearch_Fields()
        label = pair[1]
        value = Str_Any(data.filters[pair[0]])
        if value <> "" then label += ": " + value
        items.Push({ id: pair[0], label: label })
    end for
    items.Push({ id: "sort", label: L("Ordenar por") + ": " + ColSearch_Sorts()[data.sortBy] })
    items.Push({ id: "save", label: L("Guardar") })
    items.Push({ id: "cancel", label: L("Cancelar") })
    Sheet_Open({ title: data.title, items: items, side: true, leftAction: "back" }, "colTvCustom", data)
end sub

function ColSearch_Sorts() as object
    return { "popularity.desc": L("Popularidad"), "vote_average.desc": L("Mejor valoradas"), "vote_count.desc": L("Más votadas"), "recent": L("Recientes") }
end function

function ColSearch_Choose(handler as string, choice as string, data as object) as boolean
    if handler <> "colTvLookup" and handler <> "colTvLookupWait" and handler <> "colTvMedia" and handler <> "colTvCustom" then return false
    if choice = "cancel" or choice = "__back__"
        if handler = "colTvLookupWait" then ColSearch_Cancel()
        ColTv_Show(data.col, data.folder)
    else if handler = "colTvLookup" and choice = "again"
        ColSearch_Input(data)
    else if handler = "colTvLookup" and Left(choice, 4) = "hit:"
        i = Mid(choice, 5).ToInt()
        if i >= 0 and i < data.matches.Count() then ColSearch_Media(data, data.matches[i])
    else if handler = "colTvMedia"
        data.source.mediaType = choice
        ColSearch_Save(data, data.source)
    else if handler = "colTvCustom"
        if choice = "save"
            ColSearch_Media(data, ColSearch_Discover(data.title, "MOVIE", data.filters, data.sortBy))
        else if choice = "sort"
            data.sortBy = Set_Cycle(["popularity.desc", "vote_average.desc", "vote_count.desc", "recent"], data.sortBy)
            ColSearch_Custom(data)
        else
            for each pair in ColSearch_Fields()
                if pair[0] = choice
                    data.field = "filter"
                    data.filter = choice
                    showKeyboard("colTv", pair[1], Str_Any(data.filters[choice]), data)
                    exit for
                end if
            end for
        end if
    end if
    return true
end function

sub ColSearch_Cancel()
    if m.colTvTask = invalid then return
    m.colTvTask.unobserveField("result")
    m.colTvTask.control = "STOP"
    m.colTvTask = invalid
end sub
