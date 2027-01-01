' Receive-only readers for the typed preferences in Android's Setup Sync export.
function SSC_Key(key as string, pid as string) as string
    if pid = "n1" then return key
    if Left(pid, 1) <> "n" then return ""
    slot = ToInt(Mid(pid, 2), 0)
    if slot > 1 and pid = "n" + slot.ToStr() then return key + "_p" + slot.ToStr()
    return ""
end function

function SSC_List(root as dynamic, key as string, mode as string) as dynamic
    if root = invalid or key = "" then return invalid
    item = SSL_Unique(root, key)
    if not item.ok or item.entry = invalid then return invalid
    if Left(item.entry.v, 1) <> "{" then return invalid
    inner = SSync_Members(item.entry.v)
    if inner = invalid or inner.Count() <> 2 then return invalid
    tag = SSL_Unique(inner, "t")
    value = SSL_Unique(inner, "v")
    if not tag.ok or not value.ok or tag.entry = invalid or value.entry = invalid then return invalid
    if SSync_Value(tag.entry.v) <> "str" then return invalid
    raw = SSync_Value(value.entry.v)
    if not IsStr(raw) then return invalid
    list = ParseJson(raw)
    if type(list) <> "roArray" then return invalid
    out = []
    seen = SSync_Map()
    for each entry in list
        if mode = "strings"
            if not IsStr(entry) or entry.Trim() = "" then return invalid
            id = entry
        else
            if type(entry) <> "roAssociativeArray" or not IsStr(entry.id) or not IsStr(entry.name) then return invalid
            if entry.id.Trim() = "" then return invalid
            if mode = "groups" and not SSL_Valid(entry.keys) then return invalid
            id = entry.id
        end if
        if seen.DoesExist(id)
            if mode <> "strings" and FormatJson(seen[id]) <> FormatJson(entry) then return invalid
        else
            seen[id] = entry
            out.Push(entry)
        end if
    end for
    return out
end function

function SSC_Favorites(root as dynamic, pid as string) as object
    return { favs: SSC_List(root, SSC_Key("favorites", pid), "strings"), groups: SSC_List(root, SSC_Key("custom_groups", pid), "groups") }
end function

' Epoch detects leaving and returning to the same profile/account mid-request.
function SSC_Current(a as dynamic, b as dynamic) as boolean
    if a = invalid or b = invalid then return false
    return a.uid = b.uid and a.pid = b.pid and a.epoch = b.epoch
end function

function SSC_Calendar(root as dynamic, pid as string) as object
    follows = SSC_List(root, SSC_Key("calendar_follows", pid), "calendar")
    hidden = SSC_List(root, SSC_Key("calendar_hidden_shows", pid), "calendar")
    return { follows: SSC_CalendarMap(follows, true), hidden: SSC_CalendarMap(hidden, false) }
end function

function SSC_CalendarMap(entries as dynamic, follows as boolean) as dynamic
    if entries = invalid then return invalid
    out = SSync_Map()
    for each e in entries
        item = { id: e.id, name: e.name }
        if follows
            if e.type = "airing" then continue for ' Guide-airing bells have no Calendar equivalent.
            if e.type <> "series" and e.type <> "movie" then return invalid
            if e.poster <> invalid and not IsStr(e.poster) then return invalid
            item.kind = e.type
            item.poster = Str_Of(e.poster)
        end if
        out[e.id] = item
    end for
    return out
end function
