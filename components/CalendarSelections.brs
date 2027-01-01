' Calendar-only selections. Never touch the Library, history, or Trakt lists.
function Cal_Selections(pid as string) as object
    v = St_Get("calendarSelections_" + pid, invalid)
    if type(v) <> "roAssociativeArray" then v = {}
    return { follows: Cal_SelectionMap(v.follows), hidden: Cal_SelectionMap(v.hidden), received: Cal_SelectionMap(St_Get("calendarReceived_" + pid, invalid)) }
end function

' What came from other devices is kept in a file: the registry has 32 KB for the whole app.
sub Cal_SaveSelections(pid as string, saved as object)
    St_Set("calendarSelections_" + pid, { follows: saved.follows, hidden: saved.hidden })
    St_Set("calendarReceived_" + pid, saved.received)
end sub

function Cal_SelectionMap(value as dynamic) as object
    out = {}
    out.SetModeCaseSensitive()
    if type(value) = "roAssociativeArray" then out.Append(value)
    return out
end function

function Cal_SelectionMerge(local as object, base as dynamic, remote as object) as object
    saved = Cal_SelectionMap(local)
    known = Cal_SelectionMap(base)
    for each id in known.Keys()
        old = known[id]
        if IsBool(old) then continue for
        if FormatJson(old) <> FormatJson(saved[id])
            known[id] = false
        else if not remote.DoesExist(id)
            known.Delete(id)
            saved.Delete(id)
        end if
    end for
    for each id in remote
        if IsBool(known[id]) then continue for
        if not known.DoesExist(id) and saved.DoesExist(id)
            known[id] = false
        else
            item = remote[id]
            saved[id] = item
            known[id] = item
        end if
    end for
    return { local: saved, base: known }
end function

sub Cal_SelectionEdit(saved as object, kind as string, id as string, value as dynamic)
    if value = invalid then saved[kind].Delete(id) else saved[kind][id] = value
    for each uid in saved.received
        base = saved.received[uid][kind]
        if type(base) = "roAssociativeArray" and base.DoesExist(id) then base[id] = false
    end for
end sub

function Cal_SelectionTargets(normal as object, saved as object) as object
    out = []
    used = Cal_SelectionMap(invalid)
    for each id in saved.follows
        if saved.hidden.DoesExist(id) then continue for
        used[id] = true
        out.Push(saved.follows[id])
    end for
    for each t in normal
        if not used.DoesExist(t.id) and not saved.hidden.DoesExist(t.id) then out.Push(t)
    end for
    return out
end function

function Cal_SelectionVisible(rows as object, hidden as object) as object
    out = []
    for each row in rows
        if not hidden.DoesExist(row.id) then out.Push(row)
    end for
    return out
end function
