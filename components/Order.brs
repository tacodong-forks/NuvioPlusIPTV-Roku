' The viewer's own order for groups and for the channels in a group.
' Only what was moved is saved, as runs: [the entry before, moved, moved...],
' with "" for the start. Everything else keeps the playlist's position, so new
' channels land where the playlist has them.

function Order_Runs(full as object, moved as object) as object
    runs = []
    chain = invalid
    before = ""
    for each k in full
        if moved.DoesExist(k)
            if chain = invalid then chain = [before]
            chain.Push(k)
        else
            if chain <> invalid then runs.Push(chain)
            chain = invalid
            before = k
        end if
    end for
    if chain <> invalid then runs.Push(chain)
    return runs
end function

function Order_Moved(runs as dynamic) as object
    out = {}
    if type(runs) <> "roArray" then return out
    for each chain in runs
        for i = 1 to chain.Count() - 1
            out[chain[i]] = true
        end for
    end for
    return out
end function

' The playlist's entries in the viewer's order. A run whose entry before is gone
' starts from its first entry, at the playlist's position.
function Order_Apply(list as object, runs as dynamic) as object
    if type(runs) <> "roArray" or runs.Count() = 0 then return list
    have = {}
    for each k in list
        have[k] = true
    end for
    first = []
    after = {}
    moved = {}
    for each chain in runs
        before = chain[0]
        rest = []
        for i = 1 to chain.Count() - 1
            if have.DoesExist(chain[i]) then rest.Push(chain[i])
        end for
        if before <> "" and not have.DoesExist(before) and rest.Count() > 0 then before = rest.Shift()
        for each k in rest
            moved[k] = true
        end for
        if before = ""
            first.Append(rest)
        else if rest.Count() > 0
            after[before] = rest
        end if
    end for
    out = first
    for each k in list
        if not moved.DoesExist(k)
            out.Push(k)
            if after.DoesExist(k) then out.Append(after[k])
        end if
    end for
    ' Never lose an entry because of a damaged save.
    if out.Count() <> list.Count() then return list
    return out
end function

' Puts one entry after another one, or before the next one if it is now first.
function Order_Place(list as object, key as string, before as string, nxt as string) as object
    out = []
    for each k in list
        if k = nxt and before = "" then out.Push(key)
        if k <> key then out.Push(k)
        if k = before then out.Push(key)
    end for
    if out.Count() <> list.Count() then return list
    return out
end function

function Order_Same(a as object, b as object) as boolean
    if a.Count() <> b.Count() then return false
    for i = 0 to a.Count() - 1
        if a[i] <> b[i] then return false
    end for
    return true
end function

' What to save after moving one entry. Empty: the playlist's order.
function Order_Drop(list as object, runs as dynamic, key as string, before as string, nxt as string) as object
    full = Order_Place(Order_Apply(list, runs), key, before, nxt)
    if Order_Same(full, list) then return []
    moved = Order_Moved(runs)
    moved[key] = true
    return Order_Runs(full, moved)
end function
