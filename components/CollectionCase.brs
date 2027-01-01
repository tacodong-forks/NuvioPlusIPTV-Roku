' Roku can store names written in code without their capitals ("addonid").
' Other Nuvio apps read them exactly, so they're put right before sending.
function Coll_Names() as object
    names = {}
    for each n in ["pinToTop", "backdropImageUrl", "viewMode", "showAllTab", "focusGlowEnabled", "coverImageUrl", "coverEmoji", "focusGifUrl", "focusGifEnabled", "heroBackdropUrl", "heroVideoUrl", "titleLogoUrl", "hideTitle", "tileShape", "catalogSources", "addonId", "addonBaseUrl", "catalogId", "catalogName", "tmdbSourceType", "tmdbId", "mediaType", "sortBy", "sortHow", "traktListId"]
        names[LCase(n)] = n
    end for
    return names
end function

function Coll_Cased(value as dynamic, names as object) as dynamic
    if type(value) = "roArray"
        list = []
        for each v in value
            list.Push(Coll_Cased(v, names))
        end for
        return list
    end if
    if type(value) <> "roAssociativeArray" then return value
    out = {}
    for each k in value.Keys()
        name = k
        ' Only an all-lowercase name was damaged; anything else stays as it came.
        if k = LCase(k) and names.DoesExist(k) then name = names[k]
        out[name] = Coll_Cased(value[k], names)
    end for
    return out
end function
