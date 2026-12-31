' Parsing and cue lookup for supplied LRC and plain text.
function MuL_Parse(text as string, lrc as boolean) as object
    blank = { status: "empty", timed: false, lines: [] }
    if text.Len() > 65536 then return { status: "failed" }
    lf = Chr(10)
    text = text.Replace(Chr(65279), "").Replace(Chr(13) + lf, lf).Replace(Chr(13), lf)
    stamp = CreateObject("roRegex", "^\[([0-9]{1,3}):([0-5][0-9])(?:[.:]([0-9]{1,3}))?\]", "")
    word = CreateObject("roRegex", "<[0-9]{1,3}:[0-5][0-9](?:[.:][0-9]{1,3})?>", "")
    shift = CreateObject("roRegex", "^\[offset:([+-]?[0-9]{1,7})\]$", "i")
    tag = CreateObject("roRegex", "^\[[A-Za-z]+:.*\]$", "")
    offset = 0
    rows = []
    words = false
    gap = true
    for each raw in text.Split(lf)
        line = raw.Trim()
        if lrc
            match = shift.Match(line)
            if match.Count() > 0 then offset = Val(match[1])
            stamps = []
            match = stamp.Match(line)
            while match.Count() > 0
                ms = match[1].ToInt() * 60000 + match[2].ToInt() * 1000
                frac = Str_Of(match[3])
                ms += Left(frac + "000", 3).ToInt()
                stamps.Push(ms)
                if stamps.Count() > 512 then return { status: "failed" }
                line = Mid(line, match[0].Len() + 1)
                match = stamp.Match(line)
            end while
            if Left(line, 3) = "<R>" then line = Mid(line, 4)
            line = word.ReplaceAll(line, "").Trim()
            if stamps.Count() > 0 and line.Len() > 2048 then return { status: "failed" }
            for each ms in stamps
                rows.Push({ ms: ms, text: line, order: ms * 1024# + rows.Count() })
                if rows.Count() > 512 then return { status: "failed" }
            end for
            if stamps.Count() > 0 and line <> "" then words = true
        else
            ' Preserve stanza breaks but not empty padding at the start or end.
            if tag.IsMatch(line) then continue for
            if line.Len() > 2048 then return { status: "failed" }
            if line <> "" or not gap
                rows.Push({ ms: 0, text: line })
                if rows.Count() > 512 then return { status: "failed" }
            end if
            gap = line = ""
            if not gap then words = true
        end if
    end for
    if not words then return blank
    if lrc
        rows.SortBy("order")
        kept = []
        for i = 0 to rows.Count() - 1
            row = rows[i]
            ' Short empty stamps between phrases should not blink the highlight.
            if row.text = "" and i + 1 < rows.Count()
                if rows[i + 1].ms - row.ms < 2000 then continue for
            end if
            row.ms -= offset ' Positive LRC offsets display the cue earlier.
            kept.Push(row)
        end for
        rows = kept
    else
        while rows[rows.Count() - 1].text = ""
            rows.Pop()
        end while
    end if
    return { status: "ready", timed: lrc, lines: rows }
end function

' Last cue at or before position, including duplicate stamps and backwards seeks.
function MuL_Line(lines as object, ms as integer) as integer
    low = 0
    high = lines.Count()
    while low < high
        midAt = (low + high) \ 2
        if lines[midAt].ms <= ms then low = midAt + 1 else high = midAt
    end while
    return low - 1
end function

' ---- Which lyrics belong to a song ----

' A YouTube title as a lyrics list knows it. Only credits and packaging go; what
' names another recording (remix, live, acoustic) stays, or the words would be of
' another song.
function MuL_Name(title as string) as string
    name = title
    for each p in ["\s*[(\[]\s*(feat|ft|featuring|with)\b[^)\]]*[)\]]", "\s+(feat|ft|featuring)\.?\s+.*$", "\s*[(\[]\s*(official\s*)?(music\s*)?(video|audio|visuali[sz]er|lyrics?\s*video|lyrics?|m/?v|hd|hq|4k)\s*[)\]]", "\s*[(\[]\s*official\s*[)\]]"]
        name = CreateObject("roRegex", p, "i").ReplaceAll(name, " ")
    end for
    name = CreateObject("roRegex", "\s+", "").ReplaceAll(name, " ").Trim()
    if name = "" then return title.Trim()
    return name
end function

' The first of the artists: the lists are filed under one.
function MuL_Artist(artist as string) as string
    name = artist.Trim()
    if Right(name, 8) = " - Topic" then name = Left(name, name.Len() - 8).Trim()
    for each cut in [", ", " & ", " feat. ", " ft. ", " x "]
        at = Instr(1, name, cut)
        if at > 1 then name = Left(name, at - 1).Trim()
    end for
    return name
end function

' "3:45" in seconds.
function MuL_Seconds(clock as string) as integer
    total = 0
    for each part in clock.Split(":")
        total = total * 60 + Val(part, 10)
    end for
    return total
end function

' Lower case letters and digits only, to compare names.
function MuL_Bare(text as string) as string
    return CreateObject("roRegex", "[\s\-_.,'’`!?()\[\]:&/" + Chr(34) + "]+", "").ReplaceAll(LCase(text), "")
end function

' Another artist's song of the same name is out. A name in another script, such
' as 周杰倫 for Jay Chou, says nothing: the length decides there.
function MuL_SameArtist(ours as string, theirs as string) as boolean
    a = MuL_Bare(ours)
    b = MuL_Bare(theirs)
    if a = "" or b = "" then return true
    if Instr(1, a, b) > 0 or Instr(1, b, a) > 0 then return true
    latin = CreateObject("roRegex", "^[\x20-\x7e]+$", "")
    return latin.IsMatch(a) <> latin.IsMatch(b)
end function

function MuL_IsNumber(v as dynamic) as boolean
    for each kind in ["ifInt", "ifFloat", "ifDouble", "ifLongInt"]
        if GetInterface(v, kind) <> invalid then return true
    end for
    return false
end function

' The best of LRCLIB's answers. Timed lyrics only from a recording just as long,
' or they would drift; without the length nothing timed is sure enough.
function MuL_Pick(hits as dynamic, title as string, seconds as integer, artist = "" as string) as dynamic
    if type(hits) <> "roArray" then return invalid
    wanted = MuL_Bare(title)
    best = invalid
    bestOff = 99999.0
    bestTimed = false
    for each h in hits
        if type(h) = "roAssociativeArray" and MuL_Bare(Str_Of(h.trackName)) = wanted and MuL_SameArtist(artist, Str_Of(h.artistName))
            off = 99999.0
            if seconds > 0 and MuL_IsNumber(h.duration) then off = Abs(h.duration - seconds)
            timed = Str_Of(h.syncedLyrics) <> "" and off <= 3
            usable = timed or (Str_Of(h.plainLyrics) <> "" and (off <= 20 or seconds = 0))
            if usable and ((timed and not bestTimed) or (timed = bestTimed and off < bestOff) or best = invalid)
                best = h
                bestOff = off
                bestTimed = timed
            end if
        end if
    end for
    if best = invalid then return invalid
    if bestTimed then return { text: best.syncedLyrics, timed: true }
    return { text: best.plainLyrics, timed: false }
end function

' Where YouTube Music keeps a song's lyrics page: its second tab.
function MuL_PageId(reply as dynamic) as string
    for each one in Nu_All(reply, "tabRenderer", [])
        id = Nu_At(one, "endpoint.browseEndpoint.browseId")
        if IsStr(id) and Left(id, 4) = "MPLY" then return id
    end for
    return ""
end function

' The lines this Roku has letters for: its font has no Korean or Japanese, and the
' Lite version no Chinese. Nothing when most of the song would be missing.
function MuL_Shown(lines as object, timed as boolean) as object
    out = []
    all = 0
    lost = 0
    for each row in lines
        if row.text = ""
            ' Without times, one gap at most and none at the top.
            if timed or (out.Count() > 0 and out.Peek().text <> "") then out.Push(row)
        else
            all++
            text = Str_Glyphs(row.text, true)
            ' What was between them is gone.
            if text <> row.text then text = CreateObject("roRegex", "\s*\(\s*\)", "").ReplaceAll(text, "")
            if Len(MuL_Bare(text)) * 2 < Len(MuL_Bare(row.text))
                lost++
                if timed then out.Push({ ms: row.ms, text: "" })
            else
                kept = {}
                kept.Append(row)
                kept.text = text
                out.Push(kept)
            end if
        end if
    end for
    if lost * 2 > all then return []
    return out
end function
