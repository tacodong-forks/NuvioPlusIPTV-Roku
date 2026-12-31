' Cache rows are already in provider order; local items are newest first.
function BrowseLib_Filter(items as object, kind as string, watched as string, order as string) as object
    result = []
    for each item in items
        itemKind = LCase(Str_Of(item.kind))
        if (kind = "" or kind = itemKind) and (watched = "" or (watched = "yes" and item.browseWatched = true) or (watched = "no" and item.browseWatched <> true))
            result.Push(item)
        end if
    end for
    if order = "az" then result.SortBy("name", "i")
    if order = "za" then result.SortBy("name", "ir")
    if order = "old" then result.Reverse()
    return result
end function

' Append 4 rows at a time, one row before focus reaches the end.
function BrowseLib_Target(focusedRow as integer, count as integer) as integer
    target = ((focusedRow + 1) \ 4 + 1) * 24
    if target > count then return count
    return target
end function
