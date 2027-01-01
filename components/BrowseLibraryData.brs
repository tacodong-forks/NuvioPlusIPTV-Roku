' Cache rows are already in provider order; local items are newest first.
function BrowseLib_Filter(items as object, kind as string, watched as string, order as string, genre = "" as string, year = "" as string) as object
    result = []
    for each item in items
        itemKind = LCase(Str_Of(item.kind))
        if (kind = "" or kind = itemKind) and (watched = "" or (watched = "yes" and item.browseWatched = true) or (watched = "no" and item.browseWatched <> true))
            if (genre = "" or BrowseLib_Genres(item).DoesExist(genre)) and (year = "" or BrowseLib_Year(item) = year) then result.Push(item)
        end if
    end for
    if order = "az" then result.SortBy("name", "i")
    if order = "za" then result.SortBy("name", "ir")
    if order = "old" then result.Reverse()
    if order = "released_desc" or order = "released_asc"
        dated = []
        unknown = []
        for each item in result
            release = Str_Of(item.released)
            if BrowseLib_Year(item) = ""
                unknown.Push(item)
            else
                if Left(release, 4) <> BrowseLib_Year(item) then release = BrowseLib_Year(item)
                dated.Push({ key: release, item: item })
            end if
        end for
        if order = "released_desc" then dated.SortBy("key", "r") else dated.SortBy("key")
        result = []
        for each row in dated
            result.Push(row.item)
        end for
        result.Append(unknown)
    end if
    return result
end function

' Append 4 rows at a time, one row before focus reaches the end.
function BrowseLib_Target(focusedRow as integer, count as integer) as integer
    target = ((focusedRow + 1) \ 4 + 1) * 24
    if target > count then return count
    return target
end function

function BrowseLib_Year(item as object) as string
    value = Str_Any(item.year)
    if value = "" then value = Str_Of(item.released)
    match = CreateObject("roRegex", "[12][0-9]{3}", "").Match(value)
    if match.Count() > 0 then return match[0]
    return ""
end function

function BrowseLib_Genres(item as object) as object
    found = {}
    values = item.genres
    if IsStr(values) then values = values.Split(",")
    if type(values) <> "roArray" then return found
    for each value in values
        name = Str_Of(value).Trim()
        if type(value) = "roAssociativeArray" then name = Str_Of(value.name).Trim()
        if name <> "" then found[LCase(name)] = name
    end for
    return found
end function

function BrowseLib_Dimensions(items as object, state as object) as object
    genres = {}
    years = {}
    for each item in items
        if state.kind = "" or LCase(Str_Of(item.kind)) = state.kind
            names = BrowseLib_Genres(item)
            year = BrowseLib_Year(item)
            if state.year = "" or year = state.year
                for each key in names
                    genres[key] = names[key]
                end for
            end if
            if year <> "" and (state.genre = "" or names.DoesExist(state.genre)) then years[year] = year
        end if
    end for
    return { genres: genres, years: years }
end function
