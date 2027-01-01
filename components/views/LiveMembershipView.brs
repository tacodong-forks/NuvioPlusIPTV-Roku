sub LiveMembership_Page(cmd as object)
    offset = ToInt(cmd.offset, 0)
    label = Str_Of(cmd.group)
    src = Str_Of(cmd.src)
    items = []
    records = m.gIndex[label]
    if cmd.kind = "all" then records = invalid
    if records <> invalid
        ' Group positions are sorted by original playlist position.
        part = invalid
        for each p in m.gLists
            if p.id = src then part = p
        end for
        from = 0
        if part <> invalid then from = LiveMembership_Lower(records, part.from)
        last = records.Count() - 1
        if part <> invalid then last = LiveMembership_Lower(records, part.to + 1) - 1
    else
        from = 0
        last = m.allKeys.Count() - 1 - Source_ExtraCount()
        if cmd.kind = "all" and src <> ""
            for each p in m.gLists
                if p.id = src
                    from = p.from
                    last = p.to
                    exit for
                end if
            end for
        end if
    end if
    if cmd.kind = "g" and records = invalid then last = -1
    index = from + offset
    while index <= last and index < from + offset + 40
        at = index
        if records <> invalid then at = records[index]
        key = m.allKeys[at]
        if Groups_VisibleKey(key)
            c = Live_Rec(at)
            if c <> invalid then items.Push({ key: key, title: Live_Name(c), fav: m.favs.DoesExist(key) })
        end if
        index = index + 1
    end while
    m.top.event = { action: "membershipPage", items: items, more: index <= last, cmd: cmd }
end sub

function LiveMembership_Lower(list as object, find as integer) as integer
    lo = 0
    hi = list.Count()
    while lo < hi
        mid = Int((hi + lo) / 2)
        if list[mid] < find then lo = mid + 1 else hi = mid
    end while
    return lo
end function
