' USB sidecars are chosen by the current recording's exact ID. Never use a title
' as a path and never send any data to a lyrics service.
function MuT_Lyrics(p as object) as object
    stem = MuL_FileStem(Str_Of(p.id))
    if stem = "" then return { status: "empty" }
    fs = CreateObject("roFileSystem")
    volumes = fs.GetVolumeList()
    if type(volumes) <> "roArray" then return { status: "empty" }
    external = []
    mount = CreateObject("roRegex", "^ext[0-9]+$", "i")
    for each volume in volumes
        name = Str_Of(volume).Replace(":/", "").Replace(":", "")
        if mount.IsMatch(name) then external.Push(name + ":/")
    end for
    failed = false
    for each ext in [".lrc", ".txt"]
        for each prefix in external
            path = prefix + stem + ext
            if not fs.Exists(path) then continue for
            info = fs.Stat(path)
            if info = invalid or info.size = invalid or info.size > 65536
                failed = true
            else if info.size > 0
                raw = ReadAsciiFile(path)
                if raw = ""
                    failed = true
                else
                    out = MuL_Parse(raw, ext = ".lrc")
                    if out.status = "ready" then return out
                    if out.status = "failed" or (ext = ".lrc" and raw.Trim() <> "") then failed = true
                end if
            end if
        end for
    end for
    if failed then return { status: "failed" }
    return { status: "empty" }
end function
