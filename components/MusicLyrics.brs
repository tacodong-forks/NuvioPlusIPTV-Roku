' Rules for user-supplied LRC and plain text. Nothing in here opens a file.
function MuL_FileStem(id as string) as string
    match = CreateObject("roRegex", "^[A-Za-z0-9_-]{1,64}$", "").Match(id)
    if match.Count() = 0 or match[0] <> id then return ""
    return "NuvioLyrics/" + id
end function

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
