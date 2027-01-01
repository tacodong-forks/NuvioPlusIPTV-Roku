' Pure schedule and focus helpers. Shelves hold references, never SceneGraph nodes.
function Sl_Sections(events as object, sport as string, now as integer) as object
    groups = [[], [], []]
    for each ev in events
        if sport = "" or ev.sport = sport
            if ev.state = "live"
                groups[0].Push(ev)
            else if ev.state = "pre"
                if ev.a >= now - 10800 then groups[1].Push(ev)
            else
                groups[2].Push(ev)
            end if
        end if
    end for
    groups[1].SortBy("a")
    return groups
end function

function Sl_Index(i as integer, count as integer) as integer
    if i < 0 or count <= 0 then return 0
    if i >= count then return count - 1
    return i
end function

function Sl_First(first as integer, index as integer, count as integer, window as integer) as integer
    if index < first then first = index
    if index >= first + window then first = index - window + 1
    return Sl_Index(first, count - window + 1)
end function

function Sl_Anchor(events as object) as integer
    for i = 0 to events.Count() - 1
        if events[i].state = "live" then return i
    end for
    for i = 0 to events.Count() - 1
        if events[i].state = "pre" then return i
    end for
    return 0
end function

function Sl_Followed(events as object, lg as string, team = "" as string) as object
    out = []
    for each ev in events
        if team = ""
            if ev.lg = lg then out.Push(ev)
        else if Sf_Family(ev.lg) = Sf_Family(lg)
            if (ev.away <> invalid and ev.away.id = team) or (ev.home <> invalid and ev.home.id = team) then out.Push(ev)
        end if
    end for
    out.SortBy("a")
    return out
end function

function Sl_SectionTab(kind as string, region as string) as string
    if region <> "" then return region
    if kind = "table" or kind = "form" then return kind
    return "overview"
end function

function Sl_IsReplay(id as string) as boolean
    prefix = Left(id, 2)
    return prefix = "r:" or prefix = "v:" or id = "videos"
end function

' "Wed": the first letters of the day's name.
function Sl_Weekday(n as integer) as string
    names = [L("domingo"), L("lunes"), L("martes"), L("miércoles"), L("jueves"), L("viernes"), L("sábado")]
    s = Left(names[n], 3)
    return UCase(Left(s, 1)) + Mid(s, 2)
end function

' Keep new rows in their built-in order after previously arranged rows.
function Sl_RowOrder(rows as object, ids as dynamic) as object
    if type(ids) <> "roArray" then return rows
    byId = {}
    for each row in rows
        byId[row.id] = row
    end for
    out = []
    for each id in ids
        if byId.DoesExist(id)
            out.Push(byId[id])
            byId.Delete(id)
        end if
    end for
    for each row in rows
        if byId.DoesExist(row.id) then out.Push(row)
    end for
    return out
end function
