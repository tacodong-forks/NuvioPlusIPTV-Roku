sub init()
    m.top.functionName = "execute"
end sub

sub execute()
    fs = CreateObject("roFileSystem")
    ok = true
    for each dir in ["cachefs:/p/", "tmp:/p/", "cachefs:/", "tmp:/"]
        if not fs.Exists(dir) then continue for
        files = fs.GetDirectoryListing(dir)
        for each name in files
            path = TempCache_Path(dir, name, m.top.pid)
            if path <> "" and fs.Exists(path) and not fs.Delete(path) then ok = false
        end for
    end for
    m.top.result = { ok: ok }
end sub
