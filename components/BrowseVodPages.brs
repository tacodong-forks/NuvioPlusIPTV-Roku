' The pure parts of On Demand, for the page and its task.

' Titles fetched at a time in "See all": whole rows of eight.
function BrowseVod_Limit() as integer
    return 48
end function

function BrowseVod_Cols() as integer
    return 8
end function

' The categories to show: one kind, and one playlist or all of them ("").
function BrowseVod_Pick(groups as object, kind as string, lst as string) as object
    out = []
    for each cat in groups
        if cat.kind = kind and (lst = "" or Str_Of(cat.lst) = lst) then out.Push(cat)
    end for
    return out
end function

' Marks the categories that have the same name in two playlists.
sub BrowseVod_MarkSame(groups as object)
    seen = {}
    for each cat in groups
        k = cat.kind + "|" + cat.name
        if seen.DoesExist(k)
            cat.same = true
            seen[k].same = true
        else
            seen[k] = cat
        end if
    end for
end sub

' How many titles each playlist has: { id: n }.
function BrowseVod_Counts(groups as object) as object
    out = {}
    for each cat in groups
        id = Str_Of(cat.lst)
        out[id] = ToInt(out[id], 0) + ToInt(cat.count, 0)
    end for
    return out
end function

function BrowseVod_Name(cat as object) as string
    if Left(cat.name, 7) = "IPTV - " then return Mid(cat.name, 8)
    return cat.name
end function

' The next categories to read once the focus is near the last row. Empty: none.
function BrowseVod_Next(choices as object, at as integer, focused as integer, shown as integer) as object
    out = []
    if at >= choices.Count() or focused < shown - 4 then return out
    for i = at to choices.Count() - 1
        if out.Count() >= 6 then exit for
        out.Push(choices[i])
    end for
    return out
end function
