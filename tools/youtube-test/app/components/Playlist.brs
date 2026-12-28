' Each version in a master playlist: { bandwidth, height, codec }.
function Playlist_Variants(text as string) as object
    out = []
    for each line in text.Split(Chr(10))
        if Left(line, 18) = "#EXT-X-STREAM-INF:" then out.Push(Playlist_Info(line))
    end for
    return out
end function

function Playlist_Info(line as string) as object
    info = { bandwidth: 0, height: 0, codec: "", hdr: Instr(1, line, "VIDEO-RANGE=PQ") > 0 or Instr(1, line, "VIDEO-RANGE=HLG") > 0 }
    found = CreateObject("roRegex", "BANDWIDTH=([0-9]+)", "").Match(line)
    if found.Count() > 1 then info.bandwidth = found[1].ToInt()
    found = CreateObject("roRegex", "RESOLUTION=[0-9]+x([0-9]+)", "").Match(line)
    if found.Count() > 1 then info.height = found[1].ToInt()
    if Instr(1, line, "avc1.") > 0
        info.codec = "H.264"
    else if Instr(1, line, "vp09.") > 0
        info.codec = "VP9"
    end if
    return info
end function

' mode "h264" keeps only H.264, "uhd" keeps only standard-range 4K. Subtitles are dropped in both.
function Playlist_Filter(text as string, mode as string) as object
    out = []
    count = 0
    skip = false
    subs = CreateObject("roRegex", "SUBTITLES=" + Chr(34) + "[^" + Chr(34) + "]*" + Chr(34) + ",?", "")
    for each line in text.Split(Chr(10))
        if Left(line, 18) = "#EXT-X-STREAM-INF:"
            info = Playlist_Info(line)
            keep = info.codec = "H.264"
            if mode = "uhd" then keep = info.height >= 2160 and not info.hdr
            skip = not keep
            if keep
                count = count + 1
                out.Push(subs.ReplaceAll(line, ""))
            end if
        else if Left(line, 1) <> "#" and line.Trim() <> ""
            if not skip then out.Push(line)
            skip = false
        else if Instr(1, line, "TYPE=SUBTITLES") = 0 and line.Trim() <> ""
            out.Push(line)
        end if
    end for
    return { text: out.Join(Chr(10)) + Chr(10), count: count }
end function
