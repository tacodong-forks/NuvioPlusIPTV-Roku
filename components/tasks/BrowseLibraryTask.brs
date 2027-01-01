sub init()
    m.top.functionName = "readLibrary"
end sub

sub readLibrary()
    clock = CreateObject("roTimespan")
    pid = St_ActiveProfile().id
    if type(m.top.personalLists) = "roAssociativeArray" and m.top.personalLists.Count() > 0
        m.top.result = Personal_Run(pid, m.top.personalLists)
        return
    end if
    if type(m.top.collectionEdit) = "roAssociativeArray" and m.top.collectionEdit.Count() > 0
        m.top.result = ColTv_Run(pid, m.top.collectionEdit)
        return
    end if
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
    count = 0
    if rows.Count() > 0 and type(rows[0].items) = "roArray" then count = rows[0].items.Count()
    Dbg_Log("library read " + count.ToStr() + " missing=" + missing.ToStr() + " waiting=" + waiting.ToStr() + " " + clock.TotalMilliseconds().ToStr() + "ms")
    m.top.result = { pid: pid, source: source, rows: rows, waiting: waiting, missing: missing }
end sub

function ColTv_Run(pid as string, req as object) as object
    result = { pid: pid, col: req.col, folder: req.folder, raw: [], saved: false, error: "" }
    if pid <> Str_Of(req.pid) then return result
    raw = Coll_Raw(pid)
    op = Str_Of(req.op)
    if op = "lookup" then return ColSearch_Run(result, req)
    ci = Coll_Find(raw, Str_Of(req.col))
    if op = "tvField" or op = "tvSource" or op = "tvSources" or op = "tvSourceEdit"
        if ci < 0
            result.error = L("No se encontró esa colección.")
            return result
        end if
        col = raw[ci]
        fi = Coll_Find(col.folders, Str_Of(req.folder))
        folder = invalid
        if fi >= 0 then folder = col.folders[fi]
        if Str_Of(req.folder) <> "" and folder = invalid
            result.error = L("No se encontró esa carpeta.")
            return result
        end if
        ok = false
        if op = "tvField" then ok = ColTv_Patch(col, folder, req)
        if op = "tvSource" and folder <> invalid then ok = ColTv_AddSource(folder, req.source)
        if op = "tvSources" and folder <> invalid
            for each source in req.sources
                added = ColTv_AddSource(folder, source)
                ok = added or ok
            end for
        end if
        if op = "tvSourceEdit" and folder <> invalid then ok = ColTv_EditSource(folder, req)
        if ok
            Coll_Save(pid, raw)
            St_MarkDirty("collections")
            result.saved = true
        else if op = "tvSourceEdit"
            result.error = L("No se encontró esa fuente.")
        else if op = "tvSource"
            result.error = L("Ese catálogo ya está en la carpeta.")
        else
            result.error = L("Escribe un nombre.")
        end if
    else if op = "moveFolder" or op = "delFolder"
        fi = -1
        if ci >= 0 then fi = Coll_Find(raw[ci].folders, Str_Of(req.folder))
        if fi < 0
            result.error = L("No se encontró esa carpeta.")
            return result
        end if
        if op = "moveFolder"
            Coll_Move(raw[ci].folders, fi, ToInt(req.delta, 0))
        else
            raw[ci].folders.Delete(fi)
            result.folder = ""
        end if
        Coll_Save(pid, raw)
        St_MarkDirty("collections")
        result.saved = true
    else if op <> "read"
        result.error = Coll_Edit(req)
        result.saved = result.error = ""
        raw = Coll_Raw(pid)
        if op = "delCol" then result.col = ""
        if op = "delFolder" then result.folder = ""
    end if
    result.raw = raw
    return result
end function
