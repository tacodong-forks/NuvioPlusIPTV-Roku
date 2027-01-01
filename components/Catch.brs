' Catch-up: which programs can be replayed, and the address of each replay.
' A channel keeps its details in one text (cu): type, days, source, correction
' in seconds, and the address if it isn't the channel's own.

function Catch_Pack(kind as string, days as integer, source as string, fix as integer, url as string) as string
    return [kind, days.ToStr(), source, fix.ToStr(), url].Join(Chr(2))
end function

function Catch_Unpack(cu as string, url as string) as dynamic
    if cu = "" then return invalid
    f = cu.Split(Chr(2))
    if f.Count() < 5 then return invalid
    days = f[1].ToInt()
    if days < 1 then days = 1
    out = { kind: LCase(f[0]), days: days, source: f[2], fix: f[3].ToInt(), url: f[4] }
    if out.url = "" then out.url = url
    return out
end function

function Catch_Can(info as dynamic, startAt as integer, now as integer) as boolean
    if info = invalid or startAt <= 0 or startAt >= now then return false
    return now - startAt <= info.days * 86400
end function

' The parts of an Xtream channel address, or invalid.
function Catch_Xtream(url as string) as dynamic
    r = CreateObject("roRegex", "^(https?://[^?#\s]+?)/(?:live/)?([^/?#]+)/([^/?#]+)/(\d+)(\.[a-z0-9]+)?(\?.*)?$", "i")
    f = r.Match(url)
    if f.Count() < 5 then return invalid
    out = { base: f[1], user: f[2], pass: f[3], id: f[4], ext: "", query: "" }
    if f.Count() > 5 then out.ext = f[5]
    if f.Count() > 6 then out.query = f[6]
    return out
end function

function Catch_Pad(n as integer) as string
    if n < 10 then return "0" + n.ToStr()
    return n.ToStr()
end function

' offset is the provider's distance from UTC in seconds; invalid uses the Roku's own time.
function Catch_Time(pattern as string, t as integer, offset as dynamic) as string
    d = CreateObject("roDateTime")
    if offset = invalid
        d.FromSeconds(t)
        d.ToLocalTime()
    else
        d.FromSeconds(t + offset)
    end if
    v = { y: d.GetYear().ToStr(), mo: Catch_Pad(d.GetMonth()), d: Catch_Pad(d.GetDayOfMonth()), h: Catch_Pad(d.GetHours()), mi: Catch_Pad(d.GetMinutes()), s: Catch_Pad(d.GetSeconds()) }
    out = ""
    for i = 1 to Len(pattern)
        ch = Mid(pattern, i, 1)
        code = Asc(ch)
        if code = 89
            out = out + v.y
        else if code = 109
            out = out + v.mo
        else if code = 100
            out = out + v.d
        else if code = 72
            out = out + v.h
        else if code = 77
            out = out + v.mi
        else if code = 83
            out = out + v.s
        else
            out = out + ch
        end if
    end for
    return out
end function

function Catch_Fill(template as string, a as integer, b as integer, now as integer, length as integer, offset as dynamic) as string
    values = { utc: a, start: a, timestamp: now, utcend: b, lutc: now, now: now, duration: length, offset: now - a }
    values["end"] = b
    zone = 0
    low = LCase(template)
    if (Instr(1, low, "/timeshift/") > 0 or Instr(1, low, "timeshift.php") > 0) and offset <> invalid then zone = offset
    r = CreateObject("roRegex", "\$?\{([a-z]+|[YmdHMS])(?::([^}]+))?\}", "")
    out = ""
    rest = template
    while true
        f = r.Match(rest)
        if f.Count() = 0 then exit while
        at = Instr(1, rest, f[0])
        name = f[1]
        pattern = ""
        if f.Count() > 2 then pattern = f[2]
        text = f[0]
        if Len(name) = 1
            text = Catch_Time(name, a, offset)
        else if values.DoesExist(name)
            if pattern = ""
                text = values[name].ToStr()
            else if name = "duration" or name = "offset"
                if pattern.ToInt() > 0 then text = Int(values[name] / pattern.ToInt()).ToStr()
            else
                text = Catch_Time(pattern, values[name], zone)
            end if
        end if
        out = out + Left(rest, at - 1) + text
        rest = Mid(rest, at + Len(f[0]))
    end while
    return out + rest
end function

function Catch_Join(url as string, extra as string) as string
    if Instr(1, url, "?") > 0 then return url + "&" + extra
    return url + "?" + extra
end function

' The ways to open a replay, best first: [{ url, fmt }]. Empty if there is none.
function Catch_Attempts(info as dynamic, startAt as integer, endAt as integer, now as integer, offset as dynamic, preferHls = true as boolean) as object
    if info = invalid or info.url = "" then return []
    a = startAt + info.fix
    b = endAt + info.fix
    length = b - a
    if length < 60 then length = 60
    kind = info.kind
    source = info.source
    if kind = "xc" or kind = "xtream" or (source = "" and (kind = "default" or kind = "shift" or kind = "timeshift"))
        x = Catch_Xtream(info.url)
        if x <> invalid then return Catch_XtreamAttempts(x, a, length, now, offset, preferHls)
        if kind = "xc" or kind = "xtream" then return []
    end if
    if kind = "stalkerlink" then return Stream_Attempts(source)
    url = ""
    if kind = "shift" or kind = "timeshift" or (kind = "default" and source = "")
        url = Catch_Join(info.url, "utc=" + a.ToStr() + "&lutc=" + now.ToStr())
    else if kind = "fs" or Left(kind, 9) = "flussonic"
        url = Catch_Flussonic(info.url, a, length)
    else if source <> ""
        url = Catch_Fill(source, a, b, now, length, offset)
        if kind = "append" or (kind = "default" and LCase(Left(source, 4)) <> "http") then url = info.url + url
    end if
    if url = "" then return []
    return Stream_Attempts(url)
end function

function Catch_Flussonic(url as string, a as integer, length as integer) as string
    f = CreateObject("roRegex", "^(https?://[^/]+)/(.*)/([^/?]*)(\?.*)?$", "i").Match(url)
    if f.Count() < 4 then return ""
    query = ""
    if f.Count() > 4 then query = f[4]
    file = f[3]
    if file = "" or LCase(Right(file, 5)) = ".m3u8"
        name = "index"
        if Len(file) > 5 then name = Left(file, Len(file) - 5)
        file = name + "-" + a.ToStr() + "-" + length.ToStr() + ".m3u8"
    else
        file = "timeshift_abs-" + a.ToStr() + ".ts"
    end if
    return f[1] + "/" + f[2] + "/" + file + query
end function

function Catch_XtreamAttempts(x as object, a as integer, length as integer, now as integer, offset as dynamic, preferHls = true as boolean) as object
    mins = Int(length / 60)
    stamp = Catch_Time("Y-m-d:H-M", a, offset)
    head = x.base + "/timeshift/" + x.user + "/" + x.pass + "/"
    tail = "/" + stamp + "/" + x.id
    out = [{ url: head + mins.ToStr() + tail + ".m3u8" + x.query, fmt: "hls" }]
    out.Push({ url: head + mins.ToStr() + tail + ".ts" + x.query, fmt: "ts" })
    if not preferHls
        hls = out.Shift()
        out.Push(hls)
    end if
    aired = Int((now - a) / 60)
    if aired < 1 then aired = 1
    if aired < mins then out.Push({ url: head + aired.ToStr() + tail + ".m3u8" + x.query, fmt: "hls" })
    out.Push({ url: x.base + "/streaming/timeshift.php?username=" + x.user + "&password=" + x.pass + "&stream=" + x.id + "&start=" + stamp + "&duration=" + mins.ToStr(), fmt: "ts" })
    if offset = invalid
        other = Catch_Time("Y-m-d:H-M", a, 0)
        if other <> stamp then out.Push({ url: head + mins.ToStr() + "/" + other + "/" + x.id + ".m3u8" + x.query, fmt: "hls" })
    end if
    return out
end function

function Catch_ReplayFormat(attempts as object, format as string) as object
    if format = "" then return attempts
    preferred = []
    for each attempt in attempts
        if attempt.fmt = format then preferred.Push(attempt)
    end for
    if preferred.Count() = 0 then return attempts
    return preferred
end function
