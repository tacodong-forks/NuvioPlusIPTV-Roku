function ColSearch_TmdbPath(mode as string) as string
    paths = { COLLECTION: "collection", COMPANY: "company", PERSON: "person", DIRECTOR: "person" }
    return Str_Of(paths[mode])
end function

function ColSearch_Results(raw as dynamic, mode as string) as object
    out = []
    if type(raw) = "roAssociativeArray"
        if type(raw.results) = "roArray" then raw = raw.results else raw = raw.lists
    end if
    if type(raw) <> "roArray" then return out
    seen = {}
    for each row in raw
        if type(row) <> "roAssociativeArray" then continue for
        entry = row
        if type(row.list) = "roAssociativeArray" then entry = row.list
        title = Str_Of(entry.name)
        if title = "" then title = Str_Of(entry.title)
        id = Str_Any(entry.id)
        source = { provider: "tmdb", tmdbSourceType: mode, title: title, mediaType: "MOVIE" }
        if mode = "TRAKT"
            if type(entry.ids) = "roAssociativeArray" then id = Str_Any(entry.ids.trakt)
            source = { provider: "trakt", traktListId: id, title: title, mediaType: "BOTH", sortBy: "rank", sortHow: "asc" }
        else if mode = "MDBLIST"
            source = { provider: "mdblist", listId: id, title: title, mediaType: "BOTH" }
        else
            source.tmdbId = id
        end if
        if id.ToInt() <= 0 or title = "" or seen.DoesExist(id) then continue for
        seen[id] = true
        out.Push(source)
        if out.Count() = 24 then exit for
    end for
    return out
end function

function ColSearch_Discover(title as string, media as string, filters as object, sortBy as string) as object
    return { provider: "tmdb", tmdbSourceType: "DISCOVER", mediaType: media, title: Left(title.Trim(), 60), filters: filters, sortBy: sortBy }
end function

function ColSearch_SortForMedia(sortBy as dynamic, media as string) as dynamic
    if sortBy <> "recent" then return sortBy
    if media = "TV" then return "first_air_date.desc"
    return "primary_release_date.desc"
end function
