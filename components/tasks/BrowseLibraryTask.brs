sub init()
    m.top.functionName = "readLibrary"
end sub

sub readLibrary()
    pid = St_ActiveProfile().id
    source = Track_LibSource(St_Integrations())
    rows = []
    if source <> ""
        cache = St_ReadFile("tlib_" + pid)
        if type(cache) = "roAssociativeArray" and Str_Of(cache.source) = source and type(cache.rows) = "roArray" then rows = cache.rows
    else
        rows = [{ key: "local", title: L("Mi lista"), items: St_Library() }]
    end if
    watched = St_Watched()
    for each row in rows
        if type(row.items) = "roArray"
            for each entry in row.items
                entry.browseWatched = watched.DoesExist(Str_Of(entry.id))
            end for
        end if
    end for
    m.top.result = { pid: pid, source: source, rows: rows }
end sub
