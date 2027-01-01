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
            if Str_Of(src.addonId) = Str_Of(source.addonId) and Str_Of(src["type"]) = Str_Of(source["type"]) and Str_Of(src.catalogId) = Str_Of(source.catalogId) and Str_Of(src.genre) = Str_Of(source.genre) then return false
        end if
    end for
    active.Push(source)
    folder.sources = active
    if type(legacy) <> "roArray" then legacy = []
    folder.catalogSources = legacy
    legacy.Push({ "addonId": source.addonId, "type": source["type"], "catalogId": source.catalogId, "genre": source.genre })
    return true
end function
