' Use UTF-8 byte counts, not character counts, against the shared 32 KiB registry.
function Mu_LocalBytes(text as string) as integer
    bytes = CreateObject("roByteArray")
    bytes.FromAsciiString(text)
    return bytes.Count()
end function

function Mu_LocalSong(it as object) as object
    return { kind: it.kind, id: it.id, t: Left(Str_Of(it.t), 96), a: Left(Str_Of(it.a), 64), ai: Str_Of(it.ai), v: it.v = true }
end function

function Mu_HistoryPack(items as object) as string
    rows = []
    for each it in items
        if Str_Of(it.id) = "" then continue for
        rows.Push([it.id, Left(Str_Of(it.t), 80), Left(Str_Of(it.a), 48), Str_Of(it.ai), it.kind, ToInt(it.plays, 1), ToInt(it.heardAt, 0), it.v = true])
        if rows.Count() >= 180 then exit for
    end for
    text = FormatJson(rows)
    while Mu_LocalBytes(text) > 10000 and rows.Count() > 0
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
        if type(r) <> "roArray" or r.Count() <> 8 then continue for
        it = { id: r[0], t: r[1], a: r[2], ai: r[3], kind: r[4], plays: r[5], heardAt: r[6], v: r[7], p: "" }
        if it.kind = "song" then it.p = Nu_Thumb(it.id)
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
