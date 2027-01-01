' Prefer prefix matches, then word starts, then results ordered by the add-ons.
function SearchSuggest_Rank(query as string, titles as object) as object
    q = LCase(query.Trim())
    out = []
    if Len(q) < 2 then return out
    seen = {}
    groups = [[], [], []]
    for each title in titles
        name = Str_Of(title).Trim()
        key = LCase(name)
        if key <> "" and key <> q and not seen.DoesExist(key)
            seen[key] = true
            bucket = 2
            if Left(key, Len(q)) = q
                bucket = 0
            else if Instr(1, key, " " + q) > 0
                bucket = 1
            end if
            groups[bucket].Push(name)
        end if
    end for
    for each group in groups
        for each name in group
            out.Push(name)
            if out.Count() >= 6 then return out
        end for
    end for
    return out
end function

sub SearchSuggest_Show()
    titles = []
    root = m.searchRows.content
    if root <> invalid
        for i = 0 to root.getChildCount() - 1
            row = root.getChild(i)
            for j = 0 to row.getChildCount() - 1
                item = row.getChild(j)
                if item.itemType = "movie" or item.itemType = "series" then titles.Push(item.title)
            end for
        end for
    end if
    if m.lastQuery <> m.keyboard.text.Trim() then return
    ranked = SearchSuggest_Rank(m.lastQuery, titles)
    items = []
    for i = 0 to ranked.Count() - 1
        items.Push({ id: "s:" + i.ToStr(), label: ranked[i] })
    end for
    if items.Count() = 0 then return
    items.Push({ id: "results", label: L("Ver todo") })
    Sheet_Open({ title: L("Sugerencias"), items: items, side: true }, "searchSuggestion", ranked)
end sub

function SearchSuggest_Choose(handler as string, choice as string, data as dynamic) as boolean
    if handler <> "searchSuggestion" then return false
    if m.page = "search" and Left(choice, 2) = "s:"
        at = Mid(choice, 3).ToInt()
        if at >= 0 and at < data.Count()
            q = data[at]
            m.keyboard.text = q
            St_AddSearch(q)
            runSearch(q)
            m.searchFocus = "results"
            focusCurrent()
            return true
        end if
    end if
    BrowseSearch_Below()
    return true
end function
