function Home_HiddenTitles() as object
    found = St_Get("hiddenHomeTitles_" + St_ActiveProfile().id, {})
    if type(found) <> "roAssociativeArray" then return {}
    return found
end function

function Home_TitleKey(kind as string, id as string) as string
    kind = LCase(kind)
    if kind = "tv" or kind = "show" then kind = "series"
    if id = "" or (kind <> "series" and kind <> "movie") then return ""
    return kind + ":" + id
end function

