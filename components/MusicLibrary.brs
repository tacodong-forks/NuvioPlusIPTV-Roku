' Local ordering and filtering never alter the provider's original page or queue.
function Mu_LibraryView(items as object, order as integer, query as string, recent as object) as object
    matches = []
    query = LCase(query.Trim())
    for each it in items
        if query <> "" and Instr(1, LCase(Str_Of(it.t) + " " + Str_Of(it.a)), query) = 0 then continue for
        matches.Push(it)
    end for
    if order = 0 then return matches
    ranked = []
    for each it in matches
        key = LCase(Str_Of(it.t))
        if order = 2 then key = LCase(Str_Of(it.a)) + " " + key
        if order = 3
            at = Nu_IndexOf(recent, it.id)
            count = 0
            if at >= 0 then count = ToInt(recent[at].plays, 1)
            key = Right("000000" + (100000 - count).ToStr(), 6) + key
        end if
        at = ranked.Count()
        ranked.Push({ sortKey: key, item: it })
        while at > 0 and ranked[at - 1].sortKey > key
            ranked[at] = ranked[at - 1]
            at = at - 1
        end while
        ranked[at] = { sortKey: key, item: it }
    end for
    out = []
    for each row in ranked
        out.Push(row.item)
    end for
    return out
end function
