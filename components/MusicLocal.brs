' Use UTF-8 byte counts, not character counts, against the shared 32 KiB registry.
function Mu_LocalBytes(text as string) as integer
    bytes = CreateObject("roByteArray")
    bytes.FromAsciiString(text)
    return bytes.Count()
end function

function Mu_LocalSong(it as object) as object
    return { kind: it.kind, id: it.id, t: Left(Str_Of(it.t), 96), a: Left(Str_Of(it.a), 64), ai: Str_Of(it.ai), v: it.v = true }
end function

function Mu_HistoryPack(items as object, count = 25 as integer, budget = 2500 as integer) as string
    rows = []
    for each it in items
        if Str_Of(it.id) = "" then continue for
        row = [it.id, Left(Str_Of(it.t), 80), Left(Str_Of(it.a), 48), Str_Of(it.ai), it.kind, ToInt(it.plays, 1), ToInt(it.heardAt, 0), it.v = true]
        ' A song's cover comes from its ID. The others' has to be kept.
        if it.kind <> "song" and Str_Of(it.p) <> "" and Len(it.p) <= 300 then row.Push(it.p)
        rows.Push(row)
        if rows.Count() >= count then exit for
    end for
    text = FormatJson(rows)
    while Mu_LocalBytes(text) > budget and rows.Count() > 0
        rows.Pop()
        text = FormatJson(rows)
    end while
    return text
end function

function Mu_HistoryUnpack(text as string) as object
    out = []
    rows = ParseJson(text)
    if type(rows) <> "roArray" then return out
    for each r in rows
        if type(r) <> "roArray" or r.Count() < 8 then continue for
        it = { id: r[0], t: r[1], a: r[2], ai: r[3], kind: r[4], plays: r[5], heardAt: r[6], v: r[7], p: "" }
        if it.kind = "song" then it.p = Nu_Thumb(it.id)
        if r.Count() > 8 then it.p = Str_Of(r[8])
        out.Push(it)
    end for
    return out
end function

function Mu_LocalMove(list as object, at as integer, by as integer) as boolean
    to_ = at + by
    if at < 0 or at >= list.Count() or to_ < 0 or to_ >= list.Count() then return false
    item = list[at]
    list[at] = list[to_]
    list[to_] = item
    return true
end function

function Mu_PlaylistsPack(lists as object) as string
    out = []
    for each list in lists
        songs = []
        for each it in list.songs
            flags = 0
            if it.v = true then flags = 1
            songs.Push([it.id, it.t, it.a, it.ai, flags])
        end for
        out.Push([list.id, list.t, songs])
    end for
    return FormatJson(out)
end function

function Mu_PlaylistsUnpack(text as string) as object
    out = []
    rows = ParseJson(text)
    if type(rows) <> "roArray" then return out
    for each row in rows
        if type(row) = "roAssociativeArray"
            if type(row.songs) = "roArray" then out.Push(row)
        else if type(row) = "roArray" and row.Count() = 3 and type(row[2]) = "roArray"
            songs = []
            for each it in row[2]
                if type(it) = "roArray" and it.Count() = 5 then songs.Push({ id: it[0], t: it[1], a: it[2], ai: it[3], kind: "song", v: it[4] = 1 })
            end for
            out.Push({ id: row[0], t: row[1], songs: songs })
        end if
    end for
    return out
end function

function Mu_MediaReserve(space as integer, key as string, old as string, nextValue as string) as boolean
    extra = Mu_LocalBytes(nextValue) - Mu_LocalBytes(old)
    if old = "" then extra = extra + Mu_LocalBytes(key) + 32
    return space - extra >= 10000
end function

function Mu_MediaWrite(reg as object, sec as object, key as string, value as string) as boolean
    had = sec.Exists(key)
    old = ""
    if had then old = sec.Read(key)
    if not Mu_MediaReserve(reg.GetSpaceAvailable(), key, old, value) then return false
    if sec.Write(key, value) and sec.Flush() then return true
    if had then sec.Write(key, old) else sec.Delete(key)
    sec.Flush()
    return false
end function
