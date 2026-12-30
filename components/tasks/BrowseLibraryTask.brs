sub init()
    m.top.functionName = "readLibrary"
end sub

sub readLibrary()
    pid = St_ActiveProfile().id
    source = Track_LibSource(St_Integrations())
    rows = []
    waiting = false
    missing = false
    if source <> ""
        cache = St_ReadFile("tlib_" + pid)
        if type(cache) = "roAssociativeArray" and Str_Of(cache.source) = source and type(cache.rows) = "roArray" then rows = cache.rows else waiting = true
    else
        ' The Roku may delete this file when it needs the room. With an account the
        ' list can be fetched again, so a missing file is not an empty library.
        missing = St_Integrations().nuvioAccess <> "" and ToInt(St_ActiveProfile().remote, 0) > 0 and St_Get(St_LibraryKey(), invalid) = invalid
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
    m.top.result = { pid: pid, source: source, rows: rows, waiting: waiting, missing: missing }
end sub
