' Catch-up work for IptvTask: reading playlists and asking the provider.

function Catch_FromM3u(line as string) as string
    if Instr(1, line, "catchup") = 0 and Instr(1, line, "tvg-rec") = 0 then return ""
    kind = Iptv_Attr(line, "catchup")
    if kind = "" then kind = Iptv_Attr(line, "catchup-type")
    days = Iptv_Attr(line, "catchup-days")
    if days = "" then days = Iptv_Attr(line, "tvg-rec")
    if kind = "" and days.ToInt() < 1 then return ""
    if kind = "0" or LCase(kind) = "none" then return ""
    if kind = "" then kind = "default"
    return Catch_Pack(kind, days.ToInt(), Iptv_Attr(line, "catchup-source"), Int(Val(Iptv_Attr(line, "catchup-correction")) * 3600), "")
end function

' How far the provider's clock is from UTC, from its account reply. It is the
' distance today: a program from before a clock change can be an hour off.
function Catch_Offset(reply as dynamic) as dynamic
    if type(reply) <> "roAssociativeArray" or type(reply.server_info) <> "roAssociativeArray" then return invalid
    stamp = ToInt(reply.server_info.timestamp_now, 0)
    f = CreateObject("roRegex", "^(\d{4})-(\d\d)-(\d\d)[ T](\d\d):(\d\d)", "").Match(Str_Of(reply.server_info.time_now))
    if stamp <= 0 or f.Count() < 6 then return invalid
    d = CreateObject("roDateTime")
    d.FromISO8601String(f[1] + "-" + f[2] + "-" + f[3] + " " + f[4] + ":" + f[5] + ":00")
    diff = d.AsSeconds() - stamp
    quarter = 900
    diff = Int((diff + 450) / quarter) * quarter
    if Abs(diff) > 50400 then return invalid
    return diff
end function

function Catch_Escape(text as string) as string
    if Instr(1, text, "%") > 0 then return text
    return text.EncodeUriComponent()
end function

' Runs in a Task. Past programs of one channel, newest last, and the provider's clock.
function Catch_History(p as object) as object
    out = { list: [], offset: invalid }
    info = Catch_Unpack(Str_Of(p.cu), Str_Of(p.url))
    if info = invalid then return out
    if info.kind = "stalker" then return Stalker_History(p, info.days)
    now = CreateObject("roDateTime").AsSeconds()
    oldest = now - info.days * 86400
    shift = ToInt(p.shift, 0)
    found = []
    x = Catch_Xtream(info.url)
    if x <> invalid
        api = x.base + "/player_api.php?username=" + Catch_Escape(x.user) + "&password=" + Catch_Escape(x.pass)
        key = Str_Of(p.channelKey)
        cut = Instr(1, key, ":")
        shiftOwn = 0
        if cut > 1
            lid = Left(key, cut - 1)
            for each lst in Iptv_Lists()
                if lst.id = lid
                    m.iptvAgent = Str_Of(lst.userAgent)
                    shiftOwn = ToInt(lst.guideShift, 0) * 60
                    if lst.catchOffset <> invalid then out.offset = ToInt(lst.catchOffset, 0) * 60
                    exit for
                end if
            end for
        end if
        if out.offset = invalid then out.offset = Catch_Offset(ParseJson(Iptv_Fetch(api, 10000).body))
        if Bool_Of(p.offsetOnly, false) then return out
        found = Iptv_ShortParse(Iptv_Fetch(api + "&action=get_simple_data_table&stream_id=" + x.id, 20000).body, shift + shiftOwn, oldest)
    end if
    if Bool_Of(p.offsetOnly, false) then return out
    if found.Count() = 0
        id = LCase(Str_Of(p.id))
        for each kind in ["p", "s"]
            text = ReadAsciiFile(Iptv_EpgDir() + kind + Iptv_Shard(id).ToStr() + ".tsv")
            for each line in text.Split(Chr(10))
                f = line.Split(Chr(9))
                if f.Count() >= 4 and f[0] = id then found.Push({ a: f[1].ToInt() + shift, b: f[2].ToInt() + shift, t: f[3] })
            end for
        end for
        found.SortBy("a")
    end if
    lastA = -1
    for each pr in found
        if p.after <> invalid
            ' What follows a program: also what is still to come.
            if pr.a <> lastA and pr.b > p.after and out.list.Count() < 60 then out.list.Push({ a: pr.a, b: pr.b, t: pr.t })
        else if pr.a <> lastA and Str_Of(pr.t) <> "" and Catch_Can(info, pr.a, now)
            out.list.Push({ a: pr.a, b: pr.b, t: pr.t })
        end if
        lastA = pr.a
    end for
    return out
end function
