function Prof_MenuOrder() as object
    return ["home", "discover", "search", "library", "calendar", "live", "sports", "vod", "nutube", "music"]
end function

function Prof_MenuSorted(saved as dynamic) as object
    defaults = Prof_MenuOrder()
    out = []
    if type(saved) = "roArray"
        for each id in saved
            if Prof_MenuIndex(defaults, id) >= 0 and Prof_MenuIndex(out, id) < 0 then out.Push(id)
        end for
    end if
    for each id in defaults
        if Prof_MenuIndex(out, id) < 0 then out.Push(id)
    end for
    return out
end function

function Prof_MenuIndex(list as object, id as dynamic) as integer
    if type(id) <> "String" and type(id) <> "roString" then return -1
    for i = 0 to list.Count() - 1
        if list[i] = id then return i
    end for
    return -1
end function

function Prof_MenuMove(list as object, id as string, delta as integer) as boolean
    i = Prof_MenuIndex(list, id)
    if i < 0 or i + delta < 0 or i + delta >= list.Count() then return false
    list[i] = list[i + delta]
    list[i + delta] = id
    return true
end function
