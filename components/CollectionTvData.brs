' Edit raw records one field at a time. Never round-trip through the Roku view.
function ColTv_Patch(col as object, folder as dynamic, req as object) as boolean
    field = Str_Of(req.field)
    target = col
    allowed = { title: true, backdropImageUrl: true, pinToTop: true }
    if folder <> invalid
        target = folder
        allowed = { title: true, coverImageUrl: true, coverEmoji: true, focusGifUrl: true, heroBackdropUrl: true, heroVideoUrl: true, titleLogoUrl: true, hideTitle: true, tileShape: true, focusGifEnabled: true }
    end if
    if not allowed.DoesExist(field) then return false
    value = req.value
    if IsStr(value)
        value = value.Trim()
        if field = "title"
            if value = "" then return false
            value = Left(value, 60)
        else if value = ""
            value = invalid
        end if
    end if
    target[field] = value
    return true
end function

function ColTv_AddSource(folder as object, source as object) as boolean
    active = folder.sources
    legacy = folder.catalogSources
    if type(active) <> "roArray" or active.Count() = 0
        active = []
        if type(legacy) = "roArray" then active.Append(legacy)
    end if
    for each src in active
        if type(src) = "roAssociativeArray"
            if ColTv_SourceKey(src) = ColTv_SourceKey(source) then return false
        end if
    end for
    active.Push(source)
    folder.sources = active
    if Str_Of(source.provider) <> "" and source.provider <> "addon" then return true
    if type(legacy) <> "roArray" then legacy = []
    folder.catalogSources = legacy
    legacy.Push({ "addonId": source.addonId, "type": source["type"], "catalogId": source.catalogId, "genre": source.genre })
    return true
end function

function ColTv_SourceKey(src as object) as string
    provider = LCase(Str_Of(src.provider))
    if provider = "tmdb" and src.tmdbSourceType = "DISCOVER"
        parts = [provider, "DISCOVER", Str_Of(src.mediaType), Str_Of(src.sortBy)]
        filters = src.filters
        if type(filters) = "roAssociativeArray"
            keys = filters.Keys()
            keys.Sort()
            for each key in keys
                value = Str_Any(filters[key])
                if value <> "" then parts.Push(key + "=" + value)
            end for
        end if
        return FormatJson(parts)
    end if
    if provider = "tmdb" then return FormatJson([provider, Str_Of(src.tmdbSourceType), Str_Any(src.tmdbId), Str_Of(src.mediaType)])
    if provider = "trakt" then return FormatJson([provider, Str_Any(src.traktListId), Str_Of(src.mediaType)])
    if provider = "mdblist" then return FormatJson([provider, Str_Any(src.listId), Str_Of(src.mediaType)])
    addon = Str_Of(src.addonId)
    if addon = "" then addon = Str_Of(src.addon_id)
    cat = Str_Of(src.catalogId)
    if cat = "" then cat = Str_Of(src.catalog_id)
    return FormatJson(["addon", addon, Str_Of(src["type"]), cat, Str_Of(src.genre)])
end function

function ColTv_EditSource(folder as object, req as object) as boolean
    active = folder.sources
    if type(active) <> "roArray" or active.Count() = 0
        active = []
        if type(folder.catalogSources) = "roArray" then active.Append(folder.catalogSources)
    end if
    at = ToInt(req.index, -1)
    if at < 0 or at >= active.Count() or type(active[at]) <> "roAssociativeArray" then return false
    item = active[at]
    if ColTv_SourceKey(item) <> req.key then return false
    legacy = folder.catalogSources
    if req.action = "remove"
        active.Delete(at)
        if type(legacy) = "roArray"
            for i = legacy.Count() - 1 to 0 step -1
                if type(legacy[i]) = "roAssociativeArray" and ColTv_SourceKey(legacy[i]) = req.key then legacy.Delete(i)
            end for
        end if
    else if req.action = "move"
        other = at + ToInt(req.delta, 0)
        if other < 0 or other >= active.Count() or other = at then return false
        active[at] = active[other]
        active[other] = item
    else if req.action = "title"
        item["title"] = Left(Str_Of(req.value).Trim(), 80)
    else
        return false
    end if
    folder.sources = active
    return true
end function
