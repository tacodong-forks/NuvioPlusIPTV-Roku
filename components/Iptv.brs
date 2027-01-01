function Iptv_FavKey() as string
    return "iptvFavs_" + St_ActiveProfile().id
end function

function Iptv_Favs() as object
    v = St_Get(Iptv_FavKey(), invalid)
    if type(v) = "roArray" then return v
    return []
end function

function Iptv_Attr(line as string, name as string) as string
    q = Chr(34)
    key = name + "=" + q
    p = Instr(1, LCase(line), LCase(key))
    if p = 0 then return ""
    p = p + Len(key)
    e = Instr(p, line, q)
    if e = 0 then return ""
    return Mid(line, p, e - p).Trim()
end function

function Iptv_Server(url as string) as string
    a = url.Trim()
    if a = "" then return ""
    if Instr(1, a, "://") = 0 then a = "http://" + a
    while Right(a, 1) = "/"
        a = Left(a, Len(a) - 1)
    end while
    for each tail in ["/player_api.php", "/get.php"]
        p = Instr(1, LCase(a), tail)
        if p > 0 then a = Left(a, p - 1)
    end for
    return a
end function

function Iptv_Fetch(url as string, timeoutMs as integer, direct = false as boolean) as object
    if not direct then return Source_Fetch(url, timeoutMs)
    port = CreateObject("roMessagePort")
    ua = Str_Of(m.iptvAgent)
    if ua = "" then ua = "VLC/3.0.20 LibVLC/3.0.20"
    t = Http_Transfer(url, port, ua)
    out = { code: 0, body: "" }
    if not t.AsyncGetToString() then return out
    msg = wait(timeoutMs, port)
    if type(msg) = "roUrlEvent"
        out.code = msg.GetResponseCode()
        out.body = msg.GetString()
    else
        t.AsyncCancel()
    end if
    return out
end function

function Iptv_FetchFile(url as string, path as string, timeoutMs as integer, info = invalid as dynamic, maxMb = 0 as integer, direct = false as boolean) as integer
    if not direct then return Source_FetchFile(url, path, timeoutMs, info, maxMb)
    port = CreateObject("roMessagePort")
    ua = Str_Of(m.iptvAgent)
    if ua = "" then ua = "VLC/3.0.20 LibVLC/3.0.20"
    t = Http_Transfer(url, port, ua)
    if not t.AsyncGetToFile(path) then return 0
    clock = CreateObject("roTimespan")
    fs = CreateObject("roFileSystem")
    wait_ms = 10000
    if maxMb > 0 then wait_ms = 3000
    while clock.TotalMilliseconds() < timeoutMs
        msg = wait(wait_ms, port)
        if type(msg) = "roUrlEvent" then return msg.GetResponseCode()
        if Iptv_Stale()
            t.AsyncCancel()
            return 0
        end if
        if info <> invalid or maxMb > 0
            mb = 0
            st = fs.Stat(path)
            if st <> invalid and st.size <> invalid then mb = Int(st.size / 1048576)
            if info <> invalid then Iptv_Progress({ step: info.step, i: info.i, n: info.n, mb: mb })
            if maxMb > 0 and mb >= maxMb
                t.AsyncCancel()
                Dbg_Log("epg capped at " + mb.ToStr() + "MB")
                return 200
            end if
        end if
    end while
    t.AsyncCancel()
    return 0
end function

function Iptv_PlayUrl(url as string) as string
    u = url.Trim()
    low = LCase(u)
    q = Instr(1, low, "?")
    path = low
    if q > 0 then path = Left(low, q - 1)
    if Right(path, 3) = ".ts"
        cut = Len(path) - 3
        return Left(u, cut) + ".m3u8" + Mid(u, Len(path) + 1)
    end if
    return u
end function

function Iptv_ParseM3u(path as string, lst as object, out as object, epgs as object) as integer
    fs = CreateObject("roFileSystem")
    st = fs.Stat(path)
    if st = invalid or st.size = invalid or st.size = 0 then return -1
    size = st.size
    ba = CreateObject("roByteArray")
    ba.ReadFile(path, 0, 2)
    if ba.Count() >= 2 and ba[0] = 31 and ba[1] = 139 then return -1
    state = { pending: invalid, count: 0, seen: false, lid: Str_Of(lst.id), group: L("Sin grupo"), liveEnabled: Bool_Of(lst.liveEnabled, true), format: Str_Of(lst.streamFormat) }
    offset = 0
    chunk = 262144
    while offset < size and (state.count < Iptv_MaxChannels() or (Vod_Building() and m.vod.total < Vod_MaxItems()))
        want = chunk
        if offset + want > size then want = size - offset
        ba.ReadFile(path, offset, want)
        n = ba.Count()
        if n = 0 then exit while
        cut = n
        if offset + n < size
            while cut > 0 and ba[cut - 1] <> 10
                cut = cut - 1
            end while
            if cut = 0 then cut = n
        end if
        if cut < n then ba.ReadFile(path, offset, cut)
        offset = offset + cut
        Iptv_M3uLines(ba.ToAsciiString().Split(Chr(10)), state, out, epgs)
        sleep(15)
    end while
    if not state.seen then return -1
    return state.count
end function

function Iptv_MaxChannels() as integer
    return 20000
end function

function Iptv_Stale() as boolean
    if not App_Lite() then return false
    if m.iptvGen = invalid or m.iptvGen = 0 then return false
    return ToInt(m.global.iptvGen, 0) <> m.iptvGen
end function

function Iptv_BigList() as integer
    return 3000
end function

function Iptv_XtreamOnly(lists as object) as boolean
    any = false
    for each lst in lists
        if lst.on <> false
            if Str_Of(lst.type) <> "xtream" then return false
            any = true
        end if
    end for
    return any
end function

sub Iptv_VodAgain(lists as object)
    Vod_Begin(Iptv_Sig(lists))
    for each lst in lists
        if lst.on <> false and Str_Of(lst.type) = "xtream" and Source_ImportVod(lst) then Vod_QueueXtream(lst)
    end for
end sub

function Iptv_EpgCap(want as integer, inRam as boolean) as integer
    if not App_Lite() then return want
    budget = Int(Mem_FreeMb() / 3)
    if inRam then budget = Int(Mem_FreeMb() / 6)
    if budget < 16 then budget = 16
    if want > budget then return budget
    return want
end function

function Iptv_IsVod(url as string) as boolean
    low = LCase(url)
    if Instr(1, low, "/movie/") > 0 or Instr(1, low, "/series/") > 0 then return true
    q = Instr(1, low, "?")
    if q > 0 then low = Left(low, q - 1)
    for each ext in [".mp4", ".mkv", ".avi", ".mov", ".wmv", ".m4v"]
        if Right(low, Len(ext)) = ext then return true
    end for
    return false
end function

sub Iptv_M3uLines(lines as object, state as object, out as object, epgs as object)
    ln = ToInt(state.ln, 0)
    for each raw in lines
        ln = ln + 1
        Task_Yield(ln, 400)
        line = raw.Trim()
        if line = ""
        else if Left(line, 7) = "#EXTM3U"
            for each attr in ["url-tvg", "x-tvg-url", "tvg-url"]
                v = Iptv_Attr(line, attr)
                if v <> ""
                    for each one in v.Split(",")
                        if one.Trim() <> "" then epgs.Push(one.Trim())
                    end for
                end if
            end for
        else if Left(line, 7) = "#EXTINF"
            state.seen = true
            pieces = line.Split(Chr(34))
            last = pieces[pieces.Count() - 1]
            comma = Instr(1, last, ",")
            name = ""
            if comma > 0 then name = Mid(last, comma + 1).Trim()
            tvgName = Iptv_Attr(line, "tvg-name")
            if name = "" then name = tvgName
            state.pending = { n: name, l: Iptv_Attr(line, "tvg-logo"), g: Iptv_Attr(line, "group-title"), e: Iptv_Attr(line, "tvg-id"), t: Iptv_Attr(line, "tvg-id"), adult: Iptv_Attr(line, "is-adult"), language: Iptv_Attr(line, "tvg-language") }
            if state.pending.adult = "" then state.pending.adult = Iptv_Attr(line, "adult")
            if state.pending.e = "" then state.pending.e = tvgName
            if m.srcNames = true then state.pending.tn = tvgName
            cu = Catch_FromM3u(line)
            if cu <> "" then state.pending.cu = cu
        else if Left(line, 1) = "#"
            if state.pending <> invalid and Left(line, 8) = "#EXTGRP:" then state.pending.g = Mid(line, 9).Trim()
        else if state.pending <> invalid
            pending = state.pending
            state.pending = invalid
            if Iptv_IsVod(line)
                if Vod_Building() then Vod_AddM3u(pending, line)
            else if Bool_Of(state.liveEnabled, true) and state.count < Iptv_MaxChannels()
                pending.u = line
                if state.format <> "" and state.format <> invalid then pending.u = Source_StreamFormat(line, state.format)
                key = pending.e
                if key = "" then key = pending.n
                pending.k = state.lid + ":" + key + ":" + state.count.ToStr()
                pending.s = state.lid
                if pending.g = "" then pending.g = state.group
                out.Push(pending)
                state.count = state.count + 1
            end if
        end if
    end for
    state.ln = ln
end sub

' The names of an Xtream account's groups by ID, or invalid if it didn't answer.
function Iptv_XtreamGroups(api as string, wait as integer) as dynamic
    j = ParseJson(Iptv_Fetch(api + "&action=get_live_categories", wait).body)
    if type(j) <> "roArray" then return invalid
    cats = {}
    for each c in j
        if type(c) = "roAssociativeArray" then cats[Str_Any(c.category_id)] = Str_Of(c.category_name)
    end for
    return cats
end function

function Iptv_Xtream(lst as object, out as object, epgs as object) as integer
    base = Iptv_Server(Str_Of(lst.server))
    user = Str_Of(lst.user).EncodeUriComponent()
    pass = Str_Of(lst.pass).EncodeUriComponent()
    api = base + "/player_api.php?username=" + user + "&password=" + pass
    cats = Iptv_XtreamGroups(api, 30000)
    r = Iptv_Fetch(api + "&action=get_live_streams", 90000)
    Lp_Step("download")
    Lp_Add("listkb", Int(Len(r.body) / 1024))
    if App_Lite()
        Dbg_Log("iptv xtream got " + Int(Len(r.body) / 1024).ToStr() + "KB" + Dbg_Mem())
        sleep(50)
    end if
    j = ParseJson(r.body)
    Lp_Low()
    r = invalid
    if type(j) <> "roArray" then return -1
    ' A busy server can miss the first request. Without the names every channel
    ' would be in "No group", so ask again now that it's answering.
    if cats = invalid and j.Count() > 0 then cats = Iptv_XtreamGroups(api, 60000)
    if cats = invalid
        cats = {}
        if j.Count() > 0
            m.iptvNoGroups = true
            Dbg_Log("iptv xtream groups missing")
        end if
    end if
    lid = Str_Of(lst.id)
    count = 0
    format = Str_Of(lst.streamFormat)
    for each s in j
        if type(s) = "roAssociativeArray"
            sid = Str_Any(s.stream_id)
            g = cats[Str_Any(s.category_id)]
            if g = invalid or g = "" then g = L("Sin grupo")
            ch = { k: lid + ":" + sid, n: Str_Of(s.name), l: Str_Of(s.stream_icon), g: g, e: Str_Of(s.epg_channel_id), t: Str_Of(s.epg_channel_id), s: lid, u: base + "/live/" + Str_Of(lst.user) + "/" + Str_Of(lst.pass) + "/" + sid + ".m3u8" }
            if format <> "" then ch.u = Source_StreamFormat(ch.u, format)
            if ToInt(s.tv_archive, 0) = 1 then ch.cu = Catch_Pack("xtream", ToInt(s.tv_archive_duration, 0), "", 0, "")
            out.Push(ch)
            count = count + 1
            Task_Yield(count, 200)
            if count >= Iptv_MaxChannels() then exit for
        end if
    end for
    epgs.Push(base + "/xmltv.php?username=" + user + "&password=" + pass)
    return count
end function

' The channel list as text, for Sports, search and the guide. The Roku may delete the
' saved copy at any time, so while the app runs there's one in its temporary folder.
' kind is "" for the list, "_s" for the Sports only channels.
function Iptv_RowsText(kind = "" as string) as string
    name = "iptv_rows_" + Iptv_Pid() + kind + ".txt"
    text = ReadAsciiFile("tmp:/" + name)
    if text = "" then text = ReadAsciiFile("cachefs:/" + name)
    return text
end function

sub Iptv_KeepRows(kind as string, text as string)
    name = "iptv_rows_" + Iptv_Pid() + kind + ".txt"
    if text = "" or not Iptv_EpgInRam()
        DeleteFile("tmp:/" + name)
        return
    end if
    ' Only the profile in use has a copy.
    for each f in CreateObject("roFileSystem").GetDirectoryListing("tmp:/")
        if Left(f, 10) = "iptv_rows_" and Left(f, 10 + Len(Iptv_Pid())) <> "iptv_rows_" + Iptv_Pid() then DeleteFile("tmp:/" + f)
    end for
    WriteAsciiFile("tmp:/" + name, text)
end sub

function Iptv_Load(force as boolean, lists = invalid as dynamic) as object
    if App_Lite() then Iptv_DropLeftovers()
    if type(lists) <> "roArray" then lists = Iptv_Lists()
    Source_Publish(lists)
    Lp_Begin(lists)
    cache = "cachefs:/iptv_channels_" + Iptv_Pid() + ".json"
    base = "cachefs:/iptv_rows_" + Iptv_Pid()
    if not force
        raw = ReadAsciiFile(cache)
        if raw <> ""
            j = ParseJson(raw)
            raw = ""
            vodOk = false
            if type(j) = "roAssociativeArray" then vodOk = Vod_Fresh(Iptv_Sig(lists))
            if type(j) = "roAssociativeArray" and ToInt(j.fmt, 0) = 6 and Bool_Of(j.lite, false) = App_Lite() and Str_Of(j.sig) = Iptv_Sig(lists) and Abs(CreateObject("roDateTime").AsSeconds() - ToInt(j.at, 0)) < Iptv_Prefs().listHours * 3600 and (vodOk or (App_Lite() and Iptv_XtreamOnly(lists)))
                pack = { ok: true, errors: [], count: ToInt(j.count, 0), order: j.order, counts: j.counts, lists: j.lists, rows: ReadAsciiFile(base + ".txt"), keys: ReadAsciiFile(base + "_k.txt"), groups: ReadAsciiFile(base + "_g.txt") }
                own = ""
                if ToInt(j.own, 0) > 0 then own = Iptv_RowsText("_s")
                ' The Sports only channels are gone from the saved files: load again.
                if (pack.count = 0 or pack.rows <> "") and (ToInt(j.own, 0) = 0 or own <> "")
                    Iptv_KeepRows("", pack.rows)
                    Iptv_KeepRows("_s", own)
                    own = ""
                    if not vodOk then Iptv_VodAgain(lists)
                    if type(j.listEpg) = "roAssociativeArray" then WriteAsciiFile("cachefs:/iptv_epgs_" + Iptv_Pid() + ".json", FormatJson(j.listEpg))
                    wanted = {}
                    if type(j.wanted) = "roArray"
                        for each w in j.wanted
                            wanted[w] = true
                        end for
                    end if
                    m.epgPast = j.past
                    m.guideSource = j.guideSource
                    Lp_Add("shown", pack.count)
                    Lp_Step("cache")
                    return { ok: true, pack: pack, wanted: wanted, epgs: j.epgs, errors: [] }
                end if
            end if
        end if
    end if
    channels = []
    epgs = []
    errors = []
    listEpg = {}
    m.iptvNoGroups = false
    m.guideSource = {}
    m.guideSource.SetModeCaseSensitive()
    Source_Check()
    Vod_Begin(Iptv_Sig(lists))
    for each lst in lists
        if lst.on <> false
            Vod_From(Str_Of(lst.id))
            extra = []
            n = 0
            short = false
            m.iptvAgent = Str_Of(lst.userAgent)
            if Stalker_Is(lst)
                if Bool_Of(lst.liveEnabled, true) then n = Stalker_Load(lst, Source_Into(lst, channels))
                short = true
            else if Str_Of(lst.type) = "xtream"
                if Bool_Of(lst.liveEnabled, true) then n = Source_Xtream(lst, channels, extra)
                if App_Lite()
                    short = true
                    extra = []
                end if
                if App_Lite() then Dbg_Log("iptv xtream " + Str_Of(lst.name) + " channels=" + n.ToStr() + " short=" + short.ToStr() + Dbg_Mem()) else Dbg_Log("iptv xtream " + Str_Of(lst.name) + " channels=" + n.ToStr() + Dbg_Mem())
                if n >= 0 and Source_ImportVod(lst) then Vod_QueueXtream(lst)
            else if Str_Of(lst.type) = "addon"
                n = Source_Addon(lst, channels)
            else
                tmp = Source_ListFile()
                DeleteFile(tmp)
                code = Iptv_FetchFile(Iptv_RawUrl(Str_Of(lst.url)), tmp, 180000)
                Lp_Step("download")
                Lp_AddFile("listkb", tmp)
                if code >= 200 and code < 300 then n = Source_ParseM3u(tmp, lst, channels, extra) else n = -1
                DeleteFile(tmp)
                Dbg_Log("iptv list " + Str_Of(lst.name) + " code=" + code.ToStr() + " channels=" + n.ToStr() + Dbg_Mem())
            end if
            m.iptvAgent = ""
            Lp_Step("parse")
            Lp_Add("found", n)
            if n < 0 then Lp_Add("failed", 1)
            if n < 0 and Stalker_Is(lst) then errors.Push(Str_Of(lst.name) + " · " + Str_Of(m.stalkerWhy)) else if n < 0 then errors.Push(Str_Of(lst.name))
            own = Iptv_GuideUrls(lst, { list: extra })
            listEpg[lst.id] = { custom: Str_Of(lst.epg).Trim() <> "", urls: own, list: extra, short: short }
            for each e in own
                dup = false
                for each prev in epgs
                    if prev = e then dup = true
                end for
                if not dup
                    epgs.Push(e)
                    if ToInt(lst.guideShift, 0) <> 0 or Str_Of(lst.userAgent) <> "" then m.guideSource[e] = { "id": "own", "shift": ToInt(lst.guideShift, 0), "userAgent": Str_Of(lst.userAgent) }
                end if
            end for
        end if
    end for
    if Iptv_Stale()
        m.vod = invalid
        return { ok: false, errors: [], epgs: [], wanted: {} }
    end if
    if App_Lite() then Dbg_Log("iptv merge" + Dbg_Mem())
    channels = Iptv_Merge(channels, Bool_Of(Iptv_Prefs().mergeStations, false))
    Lp_Step("merge")
    if App_Lite() then Dbg_Log("iptv pack " + channels.Count().ToStr() + Dbg_Mem())
    pack = Iptv_Pack({ ok: true, errors: errors, channels: channels })
    Source_Finish(pack, errors)
    Lp_Step("pack")
    Lp_Add("shown", pack.count)
    channels = invalid
    if App_Lite() then Dbg_Log("iptv packed " + Int(Len(pack.rows) / 1024).ToStr() + "KB" + Dbg_Mem())
    wanted = pack.wanted
    pack.Delete("wanted")
    m.epgPast = pack.past
    pack.Delete("past")
    WriteAsciiFile("cachefs:/iptv_epgs_" + Iptv_Pid() + ".json", FormatJson(listEpg))
    DeleteFile(cache)
    WriteAsciiFile(base + ".txt", pack.rows)
    Iptv_KeepRows("", pack.rows)
    WriteAsciiFile(base + "_k.txt", pack.keys)
    WriteAsciiFile(base + "_g.txt", pack.groups)
    ' Kept to show, but tried again at the next start if a playlist failed.
    savedAt = CreateObject("roDateTime").AsSeconds()
    if errors.Count() > 0 or m.iptvNoGroups = true then savedAt = 0
    WriteAsciiFile(cache, FormatJson({ fmt: 6, lite: App_Lite(), past: m.epgPast, sig: Iptv_Sig(lists), at: savedAt, "guideSource": m.guideSource, own: ToInt(m.srcOwn, 0), count: pack.count, order: pack.order, counts: pack.counts, lists: pack.lists, wanted: wanted.Keys(), epgs: epgs, listEpg: listEpg }))
    Lp_Step("save")
    vodChanged = false
    if m.vod.xtream.Count() = 0 then vodChanged = Vod_Finish()
    Lp_Step("movies")
    return { ok: true, pack: pack, wanted: wanted, epgs: epgs, errors: errors, vodChanged: vodChanged }
end function

function Iptv_Pack(r as object) as object
    sep = Chr(9)
    lines = []
    keys = []
    groups = []
    order = []
    counts = {}
    ' Where each playlist's channels are, and how many each of its groups has.
    lists = []
    part = invalid
    wanted = {}
    past = {}
    list = r.channels
    if type(list) <> "roArray" then list = []
    i = 0
    for each c in list
        i = i + 1
        Task_Yield(i, 150)
        alts = ""
        if type(c.a) = "roArray" and c.a.Count() > 1
            parts = []
            for each a in c.a
                parts.Push(Iptv_Clean(Str_Of(a.u)) + Chr(2) + Iptv_Clean(Str_Of(a.n)))
            end for
            alts = parts.Join(Chr(1))
        end if
        k = Iptv_Clean(Str_Of(c.k))
        g = Iptv_Clean(Str_Of(c.g))
        cu = Str_Of(c.cu)
        tvg = Str_Of(c.t)
        exactName = Str_Of(c.n)
        if c.syncCollision = true or Iptv_Clean(tvg) <> tvg or Iptv_Clean(exactName) <> exactName then exactName = ""
        ' The last two columns only when they say something the others don't:
        ' with tens of thousands of channels every letter counts.
        tail = ""
        if exactName = "" or tvg <> Str_Of(c.e)
            tail = sep + Iptv_Clean(cu) + sep + Iptv_Clean(tvg) + sep + exactName
        else if cu <> ""
            tail = sep + Iptv_Clean(cu)
        end if
        lines.Push(k + sep + Iptv_Clean(Str_Of(c.n)) + sep + g + sep + Iptv_Clean(Str_Of(c.l)) + sep + Iptv_Clean(Str_Of(c.u)) + sep + Iptv_Clean(Str_Of(c.e)) + sep + alts + tail)
        keys.Push(k)
        groups.Push(g)
        if part = invalid or part.id <> Str_Of(c.s)
            part = { id: Str_Of(c.s), from: i - 1, to: i - 1, counts: {} }
            lists.Push(part)
        end if
        part.to = i - 1
        e = Str_Of(c.e)
        if e = "" then e = Str_Of(c.n)
        if e <> "" then wanted[LCase(e)] = true
        if cu <> "" and e <> ""
            info = Catch_Unpack(cu, Str_Of(c.u))
            if info <> invalid and Catch_Xtream(info.url) = invalid then past[LCase(e)] = info.days
        end if
        if g <> ""
            if not counts.DoesExist(g)
                counts[g] = 0
                order.Push(g)
            end if
            counts[g] = counts[g] + 1
            part.counts[g] = ToInt(part.counts[g], 0) + 1
        end if
    end for
    return { ok: r.ok, errors: r.errors, count: lines.Count(), rows: lines.Join(Chr(10)), keys: keys.Join(Chr(10)), groups: groups.Join(Chr(10)), order: order, counts: counts, lists: lists, wanted: wanted, past: past }
end function

function Iptv_Clean(s as string) as string
    if Instr(1, s, Chr(9)) = 0 and Instr(1, s, Chr(10)) = 0 and Instr(1, s, Chr(13)) = 0 then return s
    return s.Replace(Chr(9), " ").Replace(Chr(10), " ").Replace(Chr(13), " ")
end function

function Iptv_RawUrl(url as string) as string
    u = url.Trim()
    low = LCase(u)
    if Left(low, 19) = "https://github.com/" and Instr(1, low, "/blob/") > 0
        rest = Mid(u, 20)
        rest = rest.Replace("/blob/", "/")
        return "https://raw.githubusercontent.com/" + rest
    end if
    if Left(low, 19) = "https://github.com/" and Instr(1, low, "/raw/") > 0
        rest = Mid(u, 20)
        rest = rest.Replace("/raw/", "/")
        return "https://raw.githubusercontent.com/" + rest
    end if
    return u
end function

' The same channel twice in a playlist is one channel with a backup. Each playlist
' keeps its own copy, so it can be shown by itself, with the others' as backups.
function Iptv_Merge(channels as object, equivalents = false as boolean) as object
    merged = []
    byId = {}
    twins = {}
    several = false
    if channels.Count() > 1 then several = Str_Of(channels[0].s) <> Str_Of(channels[channels.Count() - 1].s)
    i = 0
    for each c in channels
        i = i + 1
        Task_Yield(i, 300)
        gid = LCase(Str_Of(c.t).Trim())
        if equivalents
            station = Iptv_NameKey(Str_Of(c.n))
            area = Iptv_GuideArea(gid)
            if area = "" then area = Iptv_TagArea(Str_Of(c.n))
            if area = "" then area = Iptv_TagArea(Str_Of(c.g))
            ' Only infer equivalence for feeds without explicit guide IDs.
            if gid = "" and Len(station) >= 3 then gid = "@name:" + Str_Of(c.s) + Chr(1) + Str_Of(c.g) + Chr(1) + area + ":" + station
        end if
        at = invalid
        if gid <> "" then at = byId[gid]
        if at <> invalid and ((several and Str_Of(merged[at].s) <> Str_Of(c.s)) or (equivalents and Left(gid, 6) = "@name:"))
            if not twins.DoesExist(gid) then twins[gid] = [at]
            twins[gid].Push(merged.Count())
            at = invalid
        end if
        if at <> invalid
            prior = merged[at]
            if prior.s = c.s and prior.n = c.n and prior.t = c.t then prior.syncCollision = true
            prior.a.Push({ u: c.u, n: c.n })
            if Str_Of(c.cu) <> "" and Str_Of(merged[at].cu) = "" then merged[at].cu = Str_Of(c.cu) + c.u
        else
            c.a = [{ u: c.u, n: c.n }]
            if gid <> "" then byId[gid] = merged.Count()
            merged.Push(c)
        end if
    end for
    for each gid in twins
        i = i + 1
        Task_Yield(i, 300)
        own = []
        for each at in twins[gid]
            own.Push(merged[at].a)
        end for
        for x = 0 to own.Count() - 1
            joined = []
            joined.Append(own[x])
            for y = 0 to own.Count() - 1
                if y <> x and joined.Count() < 8 then joined.Append(own[y])
            end for
            merged[twins[gid][x]].a = joined
        end for
    end for
    return merged
end function

function Iptv_Sig(lists as object) as string
    ' v4: channel numbers above 10 million were cut short in saved lists.
    parts = ["v5"]
    if Iptv_Prefs().vod_hide_non_english = true then parts.Push("vod-en")
    if Bool_Of(Iptv_Prefs().mergeStations, false) then parts.Push("stations")
    for each lst in lists
        portal = ""
        if Stalker_Is(lst) then portal = "|stalker:" + Stalker_Sig(lst)
        parts.Push(Str_Of(lst.id) + "|" + Str_Of(lst.url) + "|" + Str_Of(lst.server) + "|" + Str_Of(lst.user) + "|" + Str_Of(lst.epg) + "|" + Bool_Of(lst.on, true).ToStr() + Source_Sig(lst) + portal)
    end for
    return parts.Join(",")
end function

function Iptv_Shard(id as string) as integer
    h = 0
    for i = 1 to Len(id)
        h = (h * 31 + Asc(Mid(id, i, 1))) mod 65521
    end for
    return h mod 128
end function

function Iptv_Unescape(s as string) as string
    if Instr(1, s, "&") = 0 then return s
    out = s.Replace("&lt;", "<").Replace("&gt;", ">").Replace("&quot;", Chr(34)).Replace("&apos;", "'").Replace("&#39;", "'").Replace("&#039;", "'")
    p = Instr(1, out, "&#")
    while p > 0
        e = Instr(p, out, ";")
        if e = 0 or e - p > 8 then exit while
        code = Mid(out, p + 2, e - p - 2)
        n = 0
        if LCase(Left(code, 1)) = "x" then n = Val(Mid(code, 2), 16) else n = Val(code)
        if n > 0 then out = Left(out, p - 1) + Chr(n) + Mid(out, e + 1) else exit while
        p = Instr(p, out, "&#")
    end while
    return out.Replace("&amp;", "&")
end function

function Iptv_Tag(block as string, tag as string) as string
    p = Instr(1, block, "<" + tag)
    if p = 0 then return ""
    s = Instr(p, block, ">")
    if s = 0 then return ""
    if Mid(block, s - 1, 1) = "/" then return ""
    e = Instr(s, block, "</" + tag + ">")
    if e = 0 then return ""
    v = Mid(block, s + 1, e - s - 1)
    if Left(v, 9) = "<![CDATA[" then v = Mid(v, 10, Len(v) - 12)
    return Iptv_Unescape(v.Trim())
end function

function Iptv_Time(v as string, dt as object) as integer
    t = v.Trim()
    if Len(t) < 14 then return 0
    dt.FromISO8601String(Mid(t, 1, 4) + "-" + Mid(t, 5, 2) + "-" + Mid(t, 7, 2) + "T" + Mid(t, 9, 2) + ":" + Mid(t, 11, 2) + ":" + Mid(t, 13, 2) + "Z")
    secs = dt.AsSeconds()
    rest = Mid(t, 15).Trim()
    if Len(rest) >= 5
        sign = Left(rest, 1)
        off = Mid(rest, 2, 2).ToInt() * 3600 + Mid(rest, 4, 2).ToInt() * 60
        if sign = "+" then secs = secs - off
        if sign = "-" then secs = secs + off
    end if
    return secs
end function

function Iptv_Epg(force as boolean, epgs as object, wanted as object, rows = "" as string) as object
    base = "cachefs:/iptv_epg_" + Iptv_Pid() + "/"
    stamp = base + "at.json"
    now = CreateObject("roDateTime").AsSeconds()
    sig = "v2," + epgs.Join(",")
    if type(m.guideSource) = "roAssociativeArray"
        for each url in epgs
            custom = m.guideSource[url]
            if custom <> invalid then sig = sig + "|" + FormatJson([url, custom.shift, custom.userAgent])
        end for
    end if
    ram = Iptv_EpgInRam()
    ramDir = "tmp:/iptv_epg_" + Iptv_Pid() + "_a/"
    if Iptv_EpgDir() = ramDir then ramDir = "tmp:/iptv_epg_" + Iptv_Pid() + "_b/"
    if App_Lite() then sig = sig + "|lite"
    if not force
        j = ParseJson(ReadAsciiFile(stamp))
        if type(j) = "roAssociativeArray" and Str_Of(j.sig) = sig and Abs(now - ToInt(j.at, 0)) < Iptv_Prefs().epgHours * 3600 and Str_Of(j.dir) <> "" and ToInt(j.files, 0) > 0
            use = Str_Of(j.dir)
            left0 = Iptv_EpgFiles(use)
            now0 = Iptv_EpgDir()
            whole = left0 = j.files
            if ram and Left(now0, 5) = "tmp:/" and Iptv_EpgFiles(now0) = j.files
                use = now0
                whole = true
            else if ram and whole
                whole = Iptv_EpgCopy(use, ramDir) = j.files
                use = ramDir
            end if
            if whole
                WriteAsciiFile("tmp:/iptv_epg_dir_" + Iptv_Pid() + ".txt", use)
                return { ok: true, cached: true, count: ToInt(j.count, 0) }
            end if
            Dbg_Log("epg saved files gone: " + left0.ToStr() + " of " + ToInt(j.files, 0).ToStr() + " left")
        end if
    end if
    fs = CreateObject("roFileSystem")
    Iptv_Sweep(fs)
    pointer = "tmp:/iptv_epg_dir_" + Iptv_Pid() + ".txt"
    old = Iptv_EpgDir()
    hasOld = Iptv_EpgHasData(old)
    ' Programs can be asked for a few channels at a time while the whole guide comes in.
    if hasOld or (not App_Lite() and Iptv_AnyXtream()) then Iptv_Progress({ step: "ready" })
    big0 = Iptv_BigGuides()
    bigs = {}
    if not fs.Exists(base) then fs.CreateDirectory(base)
    dir = base + "a/"
    if old = dir then dir = base + "b/"
    if not fs.Exists(base)
        dir = "tmp:/iptv_epg_" + Iptv_Pid() + "_a/"
        if old = dir then dir = "tmp:/iptv_epg_" + Iptv_Pid() + "_b/"
    end if
    saveDir = dir
    if ram then dir = ramDir
    Iptv_ClearDir(dir)
    if not fs.Exists(dir) then fs.CreateDirectory(dir)
    if not fs.Exists(dir)
        dir = "tmp:/iptv_epg_" + Iptv_Pid() + "_t/"
        Iptv_ClearDir(dir)
        fs.CreateDirectory(dir)
    end if
    fromT = now - 10800
    toT = now + 86400
    total = 0
    failed = []
    anyCut = false
    stats = {}
    nUrls = epgs.Count()
    guides = {}
    for each g in Iptv_SetupGuides()
        if type(g) = "roAssociativeArray" then guides[Str_Of(g.url)] = g
    end for
    if type(m.guideSource) = "roAssociativeArray"
        for each url in m.guideSource
            if not guides.DoesExist(url) then guides[url] = m.guideSource[url]
        end for
    end if
    st = { dir: dir, spare: "", spares: [], i: 0, id: "", n: {}, links: {}, names: invalid, picks: {}, wanted: wanted }
    if not App_Lite() and rows <> ""
        chosen = ParseJson(ReadAsciiFile("cachefs:/iptv_picks_" + Iptv_Pid() + ".json"))
        if type(chosen) <> "roAssociativeArray" then chosen = {}
        found = Iptv_EpgNames(rows, chosen)
        st.names = found.names
        st.picks = found.picks
        found = invalid
        Lp_Step("guide-names")
    end if
    i = 0
    for each url in epgs
        if Iptv_Stale() then exit for
        i = i + 1
        m.epgStep = { i: i, n: nUrls }
        Iptv_Progress({ step: "get", i: i, n: nUrls })
        big = "tmp:/"
        if fs.Exists("cachefs:/") or fs.Exists(base) then big = "cachefs:/"
        low = LCase(url)
        q = Instr(1, low, "?")
        if q > 0 then low = Left(low, q - 1)
        file = big + "iptv_epg_src.xml"
        if Right(low, 3) = ".gz" then file = "tmp:/iptv_epg_src.gz"
        fs.Delete("tmp:/iptv_epg_src.gz")
        fs.Delete(big + "iptv_epg_src.xml")
        capMb = 200
        if Perf_Light() then capMb = 100
        if App_Lite() then capMb = 40
        if Left(file, 5) = "tmp:/" then capMb = 60
        capMb = Iptv_EpgCap(capMb, Left(file, 5) = "tmp:/")
        if not force and Iptv_TooBig(big0, url, now)
            code = -23
            bigs[url] = big0[url]
        else
            if guides[url] <> invalid then m.iptvAgent = Str_Of(guides[url].userAgent)
            code = Iptv_FetchFile(Iptv_RawUrl(url), file, 900000, { step: "get", i: i, n: nUrls }, capMb)
            m.iptvAgent = ""
            if code = -23 then bigs[url] = now
        end if
        Lp_Step("guide-download")
        Lp_AddFile("guidekb", file)
        if code >= 200 and code < 300 and Iptv_IsGzip(file)
            Iptv_Progress({ step: "unzip", i: i, n: nUrls })
            plain = big + "iptv_epg_plain.xml"
            fs.Delete(plain)
            plainCap = 250
            if Perf_Light() then plainCap = 120
            if App_Lite() then plainCap = 50
            plainCap = Iptv_EpgCap(plainCap, false)
            code = Iptv_FetchFile("http://127.0.0.1:8888/gz?f=" + file.EncodeUriComponent(), plain, 900000, { step: "unzip", i: i, n: nUrls }, plainCap)
            Lp_Step("guide-unzip")
            Lp_AddFile("plainkb", plain)
            fs.Delete(file)
            file = plain
        end if
        n = -1
        matched = 0
        cut = false
        while st.spares.Count() < i
            st.spares.Push("tmp:/iptv_epg_x" + (st.spares.Count() + 1).ToStr() + "/")
        end while
        if code >= 200 and code < 300
            cut = not Iptv_XmlComplete(file)
            if cut then anyCut = true
            st.i = i
            st.id = "own"
            shift = 0
            if guides.DoesExist(url)
                st.id = LCase(Str_Of(guides[url].id))
                shift = ToInt(guides[url].shift, 0) * 60
            end if
            st.spare = "tmp:/iptv_epg_x" + i.ToStr() + "/"
            if not fs.Exists(st.spare) then fs.CreateDirectory(st.spare)
            Iptv_ClearDir(st.spare)
            had = st.n.Count()
            n = Iptv_EpgParse(file, st, wanted, fromT, toT, shift)
            matched = st.n.Count() - had
        end if
        Lp_Step("guide-read")
        if n < 0 then failed.Push(url) else total = total + n
        Dbg_Log("epg " + i.ToStr() + "/" + nUrls.ToStr() + " code=" + code.ToStr() + " shows=" + n.ToStr() + Dbg_Mem())
        stats[url] = { n: n, code: code, ch: matched, cut: cut }
        fs.Delete(file)
        if total > 0 and not hasOld
            WriteAsciiFile(pointer, dir)
            Iptv_Progress({ step: "ready" })
        end if
    end for
    if Iptv_Stale()
        if old <> dir then Iptv_ClearDir(dir)
        return { ok: false, count: 0, failed: [] }
    end if
    Iptv_SaveBigGuides(bigs)
    filled = Iptv_EpgFill(st)
    for each d in st.spares
        Iptv_ClearDir(d)
    end for
    Dbg_Log("epg guides=" + nUrls.ToStr() + " channels with programs=" + st.n.Count().ToStr() + " filled by name or hand=" + filled.ToStr())
    Lp_Step("guide-match")
    WriteAsciiFile("cachefs:/iptv_epgstat_" + Iptv_Pid() + ".json", FormatJson({ at: now, stats: stats }))
    ' A guide that failed or came in cut short is read again at the next start.
    savedAt = now
    if failed.Count() > 0 or anyCut then savedAt = 0
    if total > 0 or not hasOld
        WriteAsciiFile(pointer, dir)
        files = Iptv_EpgFiles(dir)
        keepDir = dir
        if ram and Left(saveDir, 8) = "cachefs:"
            keepDir = saveDir
            Iptv_Progress({ step: "ready" })
            for each half in ["a/", "b/"]
                if base + half <> saveDir then Iptv_ClearDir(base + half)
            end for
            Iptv_EpgCopy(dir, saveDir)
        end if
        if Left(keepDir, 8) = "cachefs:" then WriteAsciiFile(stamp, FormatJson({ sig: sig, at: savedAt, count: total, dir: keepDir, files: files }))
        if old <> dir then Iptv_ClearDir(old)
    else
        Iptv_ClearDir(dir)
    end if
    return { ok: true, count: total, failed: failed, asks: Iptv_AnyXtream() and Iptv_AsksGuide() }
end function

' Guides the Roku had no room to save (error -23), with the time of the last try. They
' are left alone for a day, and the programs are asked for channel by channel.
function Iptv_BigGuides() as object
    j = ParseJson(ReadAsciiFile("cachefs:/iptv_epgbig_" + Iptv_Pid() + ".json"))
    if type(j) = "roAssociativeArray" then return j
    return {}
end function

sub Iptv_SaveBigGuides(bigs as object)
    path = "cachefs:/iptv_epgbig_" + Iptv_Pid() + ".json"
    if bigs.Count() = 0 then DeleteFile(path) else WriteAsciiFile(path, FormatJson(bigs))
end sub

function Iptv_TooBig(bigs as object, url as string, now as integer) as boolean
    at = ToInt(bigs[url], 0)
    return at > 0 and Abs(now - at) < 86400
end function

function Iptv_AnyXtream() as boolean
    for each lst in Iptv_Lists()
        if Str_Of(lst.type) = "xtream" then return true
    end for
    return false
end function

' Whether the server is asked for the programs of the channels on screen.
function Iptv_AsksGuide() as boolean
    return App_Lite() or Iptv_BigGuides().Count() > 0 or not Iptv_EpgHasData(Iptv_EpgDir())
end function

' Whether a channel's saved programs have all ended, or there are none.
function Iptv_Ended(list as dynamic, now as integer) as boolean
    if type(list) <> "roArray" then return true
    for each pr in list
        if pr.b > now then return false
    end for
    return true
end function

sub Iptv_Sweep(fs as object)
    ids = {}
    for each p in St_Profiles()
        ids[Str_Of(p.id)] = true
    end for
    if ids.Count() = 0 then return
    for each name in fs.GetDirectoryListing("cachefs:/")
        pid = ""
        isDir = false
        for each pre in [["iptv_epgstat_", ".json"], ["iptv_epgs_", ".json"], ["iptv_epgbig_", ".json"], ["iptv_vodmap_", ".json"], ["iptv_picks_", ".json"], ["iptv_channels_", ".json"], ["iptv_rows_", "_k.txt"], ["iptv_rows_", "_g.txt"], ["iptv_rows_", "_s.txt"], ["iptv_rows_", ".txt"], ["iptv_epg_", ""]]
            if pid = "" and Left(name, Len(pre[0])) = pre[0]
                rest = Mid(name, Len(pre[0]) + 1)
                if pre[1] = ""
                    if Instr(1, rest, ".") = 0
                        pid = rest
                        isDir = true
                    end if
                else if Right(rest, Len(pre[1])) = pre[1]
                    pid = Left(rest, Len(rest) - Len(pre[1]))
                end if
            end if
        end for
        if pid <> "" and not ids.DoesExist(pid)
            path = "cachefs:/" + name
            if isDir
                for each sub1 in fs.GetDirectoryListing(path)
                    Iptv_ClearDir(path + "/" + sub1 + "/")
                    fs.Delete(path + "/" + sub1 + "/")
                    fs.Delete(path + "/" + sub1)
                end for
            end if
            fs.Delete(path)
        end if
    end for
end sub

sub Iptv_Progress(info as object)
    Lp_Low()
    if m.top <> invalid and m.top.hasField("progress") then m.top.progress = info
    ' A light Roku has no memory for both while it reads the guide.
    if Bool_Of(m.vodMayRun, false) and (info.step = "get" or not App_Lite()) then Vod_IfAsked()
end sub

sub Iptv_EpgDrop()
    base = "cachefs:/iptv_epg_" + Iptv_Pid() + "/"
    Iptv_ClearDir(base + "a/")
    Iptv_ClearDir(base + "b/")
    DeleteFile(base + "at.json")
    DeleteFile("tmp:/iptv_epg_dir_" + Iptv_Pid() + ".txt")
end sub

sub Iptv_DropLeftovers()
    for each f in ["cachefs:/iptv_epg_src.xml", "cachefs:/iptv_epg_plain.xml", "tmp:/iptv_epg_src.gz", "tmp:/iptv_epg_src.xml", "tmp:/iptv_epg_plain.xml", "cachefs:/iptv_list.m3u"]
        DeleteFile(f)
    end for
    Source_DropLists()
end sub

sub Iptv_ClearDir(dir as string)
    fs = CreateObject("roFileSystem")
    if not fs.Exists(dir) then return
    for each f in fs.GetDirectoryListing(dir)
        if Right(f, 4) = ".tsv" then fs.Delete(dir + f)
    end for
end sub

function Iptv_EpgHasData(dir as string) as boolean
    fs = CreateObject("roFileSystem")
    if not fs.Exists(dir) then return false
    for each f in fs.GetDirectoryListing(dir)
        if Right(f, 4) = ".tsv" then return true
    end for
    return false
end function

function Iptv_XmlComplete(file as string) as boolean
    info = CreateObject("roFileSystem").Stat(file)
    if info = invalid or info.size = invalid then return false
    size = info.size
    want = 256
    if size < want then want = size
    ba = CreateObject("roByteArray")
    ba.ReadFile(file, size - want, want)
    return Instr(1, LCase(ba.ToAsciiString()), "</tv>") > 0
end function

function Iptv_IsGzip(file as string) as boolean
    head = CreateObject("roByteArray")
    head.ReadFile(file, 0, 2)
    return head.Count() >= 2 and head[0] = 31 and head[1] = 139
end function

' Reads one guide file. st says where to write and collects what was found:
' dir for channels asked for by their id, spare for those only a name or another
' guide could use, n the programs per guide channel, links the guide channels a
' playlist channel could use by name.
function Iptv_EpgParse(file as string, st as object, wanted as object, fromT as integer, toT as integer, shift = 0 as integer) as integer
    ba = CreateObject("roByteArray")
    ba.ReadFile(file, 0, 2)
    if ba.Count() >= 2 and ba[0] = 31 and ba[1] = 139 then return -1
    size = CreateObject("roFileSystem").Stat(file).size
    if size = invalid then return -1
    r = { dt: CreateObject("roDateTime"), times: {}, nTimes: 0, use: {}, known: {}, pastRoom: 16000000, pastDays: 7, count: 0, all: 0, unknown: 0, listed: 0 }
    r.fromT = fromT
    r.toT = toT
    r.nowT = r.dt.AsSeconds()
    r.shift = shift
    r.out = { dir: st.dir, bufs: {}, sizes: {} }
    r.spare = { dir: st.spare, bufs: {}, sizes: {} }
    past = m.epgPast
    if type(past) <> "roAssociativeArray" then past = {}
    r.past = past
    if App_Lite()
        r.pastRoom = 4000000
        r.pastDays = 2
    end if
    ' One limit for all guides together. A channel's past programs come from one of them.
    if st.pastBy = invalid then st.pastBy = {}
    if st.pastRoom <> invalid then r.pastRoom = st.pastRoom
    offset = 0
    carry = ""
    chunk = 524288
    lastPct = 0
    loops = 0
    while offset < size
        want = chunk
        if offset + want > size then want = size - offset
        ba.ReadFile(file, offset, want)
        n = ba.Count()
        if n = 0 then exit while
        cut = n
        if offset + n < size
            while cut > 0 and ba[cut - 1] <> 62
                cut = cut - 1
            end while
            if cut = 0 then cut = n
        end if
        if cut < n then ba.ReadFile(file, offset, cut)
        ' Cutting the text into programs at once is what makes this quick: looking for
        ' each one from the start of the text took minutes.
        parts = (carry + ba.ToAsciiString()).Split("<programme")
        carry = ""
        offset = offset + cut
        sleep(5)
        pct = Int(offset * 100.0 / size)
        if pct >= lastPct + 5
            lastPct = pct
            step0 = m.epgStep
            if step0 = invalid then step0 = { i: 1, n: 1 }
            Iptv_Progress({ step: "read", i: step0.i, n: step0.n, pct: pct })
        end if
        last = parts.Count() - 1
        for i = 0 to last
            block = parts[i]
            loops = loops + 1
            Task_Yield(loops, 400)
            if i = 0
                rest = block
            else
                e = Instr(1, block, "</programme>")
                if e > 0
                    Iptv_EpgProgram(block, e, r, st, wanted)
                    rest = Mid(block, e + 12)
                else
                    rest = ""
                    if i = last then carry = "<programme" + block
                end if
            end if
            if i = last and carry = ""
                ' What's left may be the start of something: it goes before the next piece.
                e = Iptv_EpgChannels(rest, r, st, wanted)
                if e > 1 then rest = Mid(rest, e)
                if Len(rest) < 1000000 then carry = rest
            else if Instr(1, rest, "<channel") > 0
                Iptv_EpgChannels(rest, r, st, wanted)
            end if
        end for
    end while
    for each out in [r.out, r.spare]
        for each k in out.bufs
            Iptv_Flush(out.dir, k.ToInt(), out.bufs[k].Join(""))
        end for
    end for
    Dbg_Log("epg read " + Int(size / 1024).ToStr() + "KB listed=" + r.listed.ToStr() + " programs=" + r.all.ToStr() + " unknown=" + r.unknown.ToStr() + " kept=" + r.count.ToStr() + " wanted=" + wanted.Count().ToStr())
    return r.count
end function

' The <channel> entries in a piece of text. Returns where the last whole one ends.
function Iptv_EpgChannels(text as string, r as object, st as object, wanted as object) as integer
    if Instr(1, text, "<channel ") = 0 then return 0
    parts = text.Split("</channel>")
    at = 1
    for i = 0 to parts.Count() - 2
        block = parts[i]
        at = at + Len(block) + 10
        p = Instr(1, block, "<channel ")
        if p > 0
            r.listed = r.listed + 1
            Task_Yield(r.listed, 400)
            block = Mid(block, p)
            cid = LCase(Iptv_Unescape(Iptv_Attr(Left(block, Instr(1, block, ">")), "id")))
            names = []
            pieces = block.Split("<display-name")
            for j = 1 to pieces.Count() - 1
                a = Instr(1, pieces[j], ">")
                b = Instr(1, pieces[j], "</display-name>")
                if a > 0 and b > a then names.Push(Iptv_Unescape(Mid(pieces[j], a + 1, b - a - 1).Trim()))
            end for
            if cid <> "" then Iptv_EpgUse(cid, names, r, st, wanted)
        end if
    end for
    return at
end function

' Which playlist channels could use this guide channel, and where its programs go:
' 1 with the channel that has this id, 2 aside, 0 nowhere.
function Iptv_EpgUse(cid as string, names as object, r as object, st as object, wanted as object) as integer
    use = 0
    if wanted.DoesExist(cid)
        use = 2
        if st.i = 1 then use = 1
        if st.i > 1 then Iptv_EpgLink(st, cid, cid, 3)
    end if
    picks = st.picks[st.id + Chr(1) + cid]
    if type(picks) = "roArray"
        for each eid in picks
            Iptv_EpgLink(st, eid, cid, 9)
        end for
        if use = 0 then use = 2
    end if
    hit = {}
    for each nm in names
        low = LCase(nm)
        if low <> cid and wanted.DoesExist(low) then hit[low] = true
    end for
    if st.names <> invalid
        area = Iptv_GuideArea(cid)
        keys = {}
        for each nm in names
            keys[Iptv_NameKey(nm)] = true
        end for
        keys[Iptv_NameKey(cid)] = true
        keys[Iptv_IdKey(cid)] = true
        for each k in keys
            found = invalid
            if k <> "" then found = st.names[k]
            if type(found) = "roArray"
                for each c in found
                    if c.e <> cid and (area = "" or c.a = "" or c.a = area) then hit[c.e] = true
                end for
            end if
        end for
    end if
    for each eid in hit
        Iptv_EpgLink(st, eid, cid, 1)
        if use = 0 then use = 2
    end for
    r.known[cid] = use
    return use
end function

' rank: picked by hand 9, same id in another guide 3, same name 1.
sub Iptv_EpgLink(st as object, eid as string, cid as string, rank as integer)
    if type(st.links[eid]) <> "roArray" then st.links[eid] = []
    st.links[eid].Push({ g: cid, i: st.i, r: rank })
end sub

sub Iptv_EpgProgram(block as string, e as integer, r as object, st as object, wanted as object)
    r.all = r.all + 1
    head = Left(block, Instr(1, block, ">"))
    raw = Iptv_Attr(head, "channel")
    use = r.use[raw]
    if use = invalid
        ch = LCase(Iptv_Unescape(raw))
        to0 = r.known[ch]
        if to0 = invalid then to0 = Iptv_EpgUse(ch, [], r, st, wanted)
        use = { ch: ch, to: to0 }
        r.use[raw] = use
    end if
    if use.to = 0 or use.ch = ""
        r.unknown = r.unknown + 1
        return
    end if
    ch = use.ch
    b = Iptv_EpgWhen(Iptv_Attr(head, "stop"), r)
    a = Iptv_EpgWhen(Iptv_Attr(head, "start"), r)
    if b <= a or a >= r.toT then return
    if b <= r.fromT
        if not r.past.DoesExist(ch) or r.pastRoom <= 0 then return
        days = ToInt(r.past[ch], 1)
        if days > r.pastDays then days = r.pastDays
        if a <= r.nowT - days * 86400 then return
        if st.pastBy[ch] = invalid then st.pastBy[ch] = st.i
        if st.pastBy[ch] <> st.i then return
        entry = ch + Chr(9) + a.ToStr() + Chr(9) + b.ToStr() + Chr(9) + Iptv_Line(Iptv_Tag(Left(block, e - 1), "title")) + Chr(10)
        r.pastRoom = r.pastRoom - Len(entry)
        st.pastRoom = r.pastRoom
        if r.pastRoom <= 0 then Dbg_Log("epg past programs full")
        Iptv_EpgPut(r.out, 128 + Iptv_Shard(ch), entry)
        return
    end if
    body = Left(block, e - 1)
    title = Iptv_Line(Iptv_Tag(body, "title"))
    if Iptv_NoShow(title) then return
    desc = Iptv_Line(Iptv_Tag(body, "desc")).Replace(Chr(13), "")
    if Len(desc) > 320 then desc = Left(desc, 317) + "..."
    icon = ""
    p = Instr(1, body, "<icon")
    if p > 0
        q = Instr(p, body, ">")
        if q > 0 then icon = Iptv_Unescape(Iptv_Attr(Mid(body, p, q - p + 1), "src"))
    end if
    ep = Iptv_Line(Iptv_Tag(body, "episode-num"))
    if Len(ep) > 24 then ep = ""
    if Instr(1, ep, ".") > 0 and Instr(1, LCase(ep), "s") = 0 then ep = Iptv_XmltvEp(ep)
    entry = ch + Chr(9) + a.ToStr() + Chr(9) + b.ToStr() + Chr(9) + title + Chr(9) + desc + Chr(9) + icon + Chr(9) + Iptv_Line(Iptv_Tag(body, "category")) + Chr(9) + ep + Chr(10)
    if use.to = 1 then Iptv_EpgPut(r.out, Iptv_Shard(ch), entry) else Iptv_EpgPut(r.spare, Iptv_Shard(ch), entry)
    key = st.i.ToStr() + "|" + ch
    st.n[key] = ToInt(st.n[key], 0) + 1
    r.count = r.count + 1
end sub

sub Iptv_EpgPut(out as object, shard as integer, entry as string)
    k = shard.ToStr()
    if out.bufs[k] = invalid
        out.bufs[k] = []
        out.sizes[k] = 0
    end if
    out.bufs[k].Push(entry)
    out.sizes[k] = out.sizes[k] + Len(entry)
    if out.sizes[k] > 65536
        Iptv_Flush(out.dir, shard, out.bufs[k].Join(""))
        out.bufs[k] = []
        out.sizes[k] = 0
    end if
end sub

function Iptv_EpgWhen(v as string, r as object) as integer
    t = r.times[v]
    if t <> invalid then return t
    t = Iptv_Time(v, r.dt)
    if t > 0 then t = t + r.shift
    if r.nTimes > 20000
        r.times = {}
        r.nTimes = 0
    end if
    r.nTimes = r.nTimes + 1
    r.times[v] = t
    return t
end function

function Iptv_Line(s as string) as string
    return s.Replace(Chr(9), " ").Replace(Chr(10), " ")
end function

' "No information" and the like: no program at all, so another guide may fill it.
function Iptv_NoShow(title as string) as boolean
    if Len(title) > 40 then return false
    if title = "" then return true
    if m.noShows = invalid
        m.noShows = {}
        for each t in ["programming", "program", "programme", "no information", "no info", "no program information", "no programme information", "to be announced", "tba", "tbd", "n/a", "na", "off air", "no data", "no epg", "not available", "information not available", "regular programming", "scheduled programming", "coming soon", "no program guide available"]
            m.noShows[t] = true
        end for
    end if
    low = LCase(title).Trim()
    if Right(low, 1) = "." then low = Left(low, Len(low) - 1)
    return m.noShows.DoesExist(low)
end function

' Channels without programs of their own get the best other guide channel: picked by
' hand first, then the same id, then the same name; the earlier guide on a tie.
function Iptv_EpgFill(st as object) as integer
    jobs = {}
    swaps = {}
    filled = 0
    for each eid in st.links
        best = invalid
        for each one in st.links[eid]
            if ToInt(st.n[one.i.ToStr() + "|" + one.g], 0) > 0
                if best = invalid or one.r > best.r then best = one
            end if
        end for
        own = ToInt(st.n["1|" + eid], 0) > 0
        if best <> invalid and (not own or best.r = 9) and not (best.i = 1 and best.g = eid)
            dir = st.spares[best.i - 1]
            if best.i = 1 and st.wanted.DoesExist(best.g) then dir = st.dir
            path = dir + "s" + Iptv_Shard(best.g).ToStr() + ".tsv"
            if jobs[path] = invalid then jobs[path] = {}
            if jobs[path][best.g] = invalid then jobs[path][best.g] = []
            jobs[path][best.g].Push(eid)
            if own then swaps[eid] = []
            filled = filled + 1
        end if
    end for
    out = { dir: st.dir, bufs: {}, sizes: {} }
    for each path in jobs
        job = jobs[path]
        for each line in ReadAsciiFile(path).Split(Chr(10))
            t = Instr(1, line, Chr(9))
            if t > 0
                eids = job[Left(line, t - 1)]
                if eids <> invalid
                    rest = Mid(line, t) + Chr(10)
                    for each eid in eids
                        if swaps[eid] <> invalid then swaps[eid].Push(eid + rest) else Iptv_EpgPut(out, Iptv_Shard(eid), eid + rest)
                    end for
                end if
            end if
        end for
    end for
    for each k in out.bufs
        Iptv_Flush(out.dir, k.ToInt(), out.bufs[k].Join(""))
    end for
    ' Last, because another channel may take its programs from one of these.
    for each eid in swaps
        Iptv_EpgCut(st.dir, eid)
        Iptv_Flush(st.dir, Iptv_Shard(eid), swaps[eid].Join(""))
    end for
    return filled
end function

sub Iptv_EpgCut(dir as string, eid as string)
    path = dir + "s" + Iptv_Shard(eid).ToStr() + ".tsv"
    keep = []
    start = eid + Chr(9)
    for each line in ReadAsciiFile(path).Split(Chr(10))
        if line <> "" and Left(line, Len(start)) <> start then keep.Push(line + Chr(10))
    end for
    ba = CreateObject("roByteArray")
    ba.FromAsciiString(keep.Join(""))
    ba.WriteFile(path)
end sub

' ---- Names, as Android reads them (LiveTvRepository.normalize, idName, guideCountry)

function Iptv_NameKey(name as string) as string
    if m.nameRx = invalid
        m.nameRx = {
            front: CreateObject("roRegex", "^[^a-z0-9\[(|\x80-\xff]+", "")
            tag: CreateObject("roRegex", "^[a-z]{2,3}\s*[:|]\s*", "")
            box: CreateObject("roRegex", "\[.*?\]|\(.*?\)", "")
            quality: CreateObject("roRegex", "\b(fhd|uhd|hd|sd|4k|8k|hevc|h265|h264|1080p|720p|backup|raw|\d{2,3}\s?fps)\b", "")
            marks: CreateObject("roRegex", "[\s!-/:-@\[-`{-~]+", "")
        }
    end if
    rx = m.nameRx
    n = LCase(name).Trim()
    n = rx.front.ReplaceAll(n, "")
    n = rx.tag.ReplaceAll(n, "")
    n = rx.box.ReplaceAll(n, " ")
    n = rx.quality.ReplaceAll(n, " ")
    return rx.marks.ReplaceAll(n, "")
end function

function Iptv_IdKey(id as string) as string
    if m.idRx = invalid then m.idRx = CreateObject("roRegex", "(\.(com|co|net|tv))?\.[a-z]{2}$", "i")
    k = Iptv_NameKey(m.idRx.ReplaceAll(id.Trim(), ""))
    if Len(k) < 3 then return ""
    return k
end function

' Only clearly different countries are told apart; codes that are as often a language aren't here.
function Iptv_Area(code as string) as string
    if m.areas = invalid
        m.areas = { de: "dach", at: "dach", ch: "dach", uk: "ukie", gb: "ukie", ie: "ukie", us: "usca", ca: "usca", au: "aunz", nz: "aunz" }
        for each c in ["fr", "it", "nl", "be", "pl", "bg", "ro", "hu", "gr", "tr", "se", "no", "dk", "fi", "cz", "sk", "hr", "rs", "si", "ba", "mk", "al", "ua", "lt", "lv", "ee", "in", "pk", "br", "mx", "il", "za"]
            m.areas[c] = c
        end for
    end if
    return Str_Of(m.areas[LCase(code)])
end function

function Iptv_GuideArea(id as string) as string
    if m.areaRx = invalid then m.areaRx = CreateObject("roRegex", "\.([a-z]{2})(?:@.*)?$", "i")
    hit = m.areaRx.Match(id.Trim())
    if hit.Count() < 2 then return ""
    return Iptv_Area(hit[1])
end function

function Iptv_TagArea(text as string) as string
    if m.tagRx = invalid then m.tagRx = CreateObject("roRegex", "^\s*[\[(]?([A-Za-z]{2})[\])]?\s*[|:\-]", "")
    hit = m.tagRx.Match(text)
    if hit.Count() < 2 then return ""
    return Iptv_Area(hit[1])
end function

' The playlist's channels by name: { key: [{ e, a }] }, and the hand-picked guides
' as { guide + Chr(1) + guide channel: [e] }.
function Iptv_EpgNames(rows as string, chosen as object) as object
    out = { names: {}, picks: {} }
    seen = {}
    i = 0
    for each line in rows.Split(Chr(10))
        f = line.Split(Chr(9))
        if f.Count() >= 6 and Left(f[5], 16) <> "addon-unmatched:"
            i = i + 1
            Task_Yield(i, 150)
            eid = LCase(f[5])
            if eid = "" then eid = LCase(f[1])
            if chosen.Count() > 0
                c = Instr(1, f[0], ":")
                pick = chosen[Left(f[0], c) + "|" + f[5] + "|" + f[1]]
                if pick <> invalid
                    p = LCase(pick)
                    if out.picks[p] = invalid then out.picks[p] = []
                    out.picks[p].Push(eid)
                end if
            end if
            area = Iptv_TagArea(f[1])
            if area = "" then area = Iptv_TagArea(f[2])
            key = Iptv_NameKey(f[1])
            for each k in [key, Iptv_IdKey(f[5])]
                if k <> "" and not seen.DoesExist(k + Chr(9) + eid)
                    seen[k + Chr(9) + eid] = true
                    if out.names[k] = invalid then out.names[k] = []
                    out.names[k].Push({ e: eid, a: area })
                end if
            end for
        end if
    end for
    return out
end function

' ---- Guides from the saved Live TV setup

function Iptv_SetupGuides() as object
    v = St_Get("iptvGuides_" + Iptv_Pid(), invalid)
    if type(v) <> "roArray" then return []
    return v
end function

function Iptv_WithGuides(epgs as object) as object
    out = []
    have = {}
    for each u in epgs
        out.Push(u)
        have[u] = true
    end for
    for each g in Iptv_SetupGuides()
        if type(g) = "roAssociativeArray" and Str_Of(g.url) <> "" and not have.DoesExist(g.url)
            have[g.url] = true
            out.Push(g.url)
        end if
    end for
    return out
end function

function Iptv_EpgFiles(dir as string) as integer
    n = 0
    fs = CreateObject("roFileSystem")
    if not fs.Exists(dir) then return 0
    for each f in fs.GetDirectoryListing(dir)
        if Right(f, 4) = ".tsv" then n = n + 1
    end for
    return n
end function

' The Roku deletes saved files whenever it wants the space, a few at a time. While the
' app runs, the guide is read from its own temporary folder, which is left alone.
function Iptv_EpgInRam() as boolean
    return not App_Lite() and not Perf_Light()
end function

function Iptv_EpgCopy(src as string, dest as string) as integer
    fs = CreateObject("roFileSystem")
    if not fs.Exists(dest) then fs.CreateDirectory(dest)
    Iptv_ClearDir(dest)
    n = 0
    for each f in fs.GetDirectoryListing(src)
        if Right(f, 4) = ".tsv" and fs.CopyFile(src + f, dest + f) then n = n + 1
    end for
    return n
end function

sub Iptv_Flush(dir as string, shard as integer, text as string)
    ba = CreateObject("roByteArray")
    ba.FromAsciiString(text)
    path = dir + "s" + shard.ToStr() + ".tsv"
    if shard > 127 then path = dir + "p" + (shard - 128).ToStr() + ".tsv"
    if CreateObject("roFileSystem").Exists(path) then ba.AppendFile(path) else ba.WriteFile(path)
end sub

function Iptv_EpgDir() as string
    d = ReadAsciiFile("tmp:/iptv_epg_dir_" + Iptv_Pid() + ".txt")
    if d <> "" then return d
    j = ParseJson(ReadAsciiFile("cachefs:/iptv_epg_" + Iptv_Pid() + "/at.json"))
    if type(j) = "roAssociativeArray" and Str_Of(j.dir) <> "" then return Str_Of(j.dir)
    return "cachefs:/iptv_epg_" + Iptv_Pid() + "/a/"
end function

function Iptv_XmltvEp(v as string) as string
    parts = v.Split(".")
    if parts.Count() < 2 then return ""
    s = parts[0].Trim()
    e = parts[1].Trim()
    sl = Instr(1, s, "/")
    if sl > 0 then s = Left(s, sl - 1)
    sl = Instr(1, e, "/")
    if sl > 0 then e = Left(e, sl - 1)
    if s = "" or e = "" then return ""
    return "T" + (s.ToInt() + 1).ToStr() + ":E" + (e.ToInt() + 1).ToStr()
end function

function Iptv_Guide(ids as object, shift = 0 as integer) as object
    dir = Iptv_EpgDir()
    byShard = {}
    for each id in ids
        if id <> ""
            k = Iptv_Shard(LCase(id)).ToStr()
            if not byShard.DoesExist(k) then byShard[k] = {}
            byShard[k][LCase(id)] = true
        end if
    end for
    out = {}
    oldest = CreateObject("roDateTime").AsSeconds() - 10800
    for each k in byShard
        want = byShard[k]
        text = ReadAsciiFile(dir + "s" + k + ".tsv")
        if text <> ""
            for each line in text.Split(Chr(10))
                t1 = Instr(1, line, Chr(9))
                if t1 > 0
                    ch = Left(line, t1 - 1)
                    if want.DoesExist(ch)
                        f = line.Split(Chr(9))
                        if f.Count() >= 4 and f[2].ToInt() + shift >= oldest
                            if not out.DoesExist(ch) then out[ch] = []
                            pr = { a: f[1].ToInt() + shift, b: f[2].ToInt() + shift, t: f[3], d: "" }
                            if f.Count() >= 5 then pr.d = f[4]
                            if f.Count() >= 6 and f[5] <> "" then pr.i = f[5]
                            if f.Count() >= 7 and f[6] <> "" then pr.c = f[6]
                            if f.Count() >= 8 and f[7] <> "" then pr.e = f[7]
                            out[ch].Push(pr)
                        end if
                    end if
                end if
            end for
        end if
    end for
    for each ch in out
        out[ch].SortBy("a")
        clean = []
        lastA = -1
        for each pr in out[ch]
            if pr.a <> lastA then clean.Push(pr)
            lastA = pr.a
        end for
        out[ch] = clean
    end for
    return out
end function

function Iptv_Art(titles as object) as object
    out = {}
    key = Key_Tmdb(St_Integrations())
    if key = "" then return out
    path = "cachefs:/iptv_art2.json"
    cache = ParseJson(ReadAsciiFile(path))
    if type(cache) <> "roAssociativeArray" or cache.Count() > 1500 then cache = {}
    now = CreateObject("roDateTime").AsSeconds()
    lang = Tmdb_Lang()
    changed = false
    asked = 0
    for each t in titles
        q = Vod_Query(Str_Of(t))
        norm = Vod_Key(q)
        if Len(norm) >= 3
            c = cache[norm]
            if type(c) = "roAssociativeArray" and (Str_Of(c.p) <> "" or now - ToInt(c.at, 0) < 259200)
                out[t] = c
            else if asked < 10
                asked = asked + 1
                j = Http_FetchJson("https://api.themoviedb.org/3/search/multi?api_key=" + key + "&language=" + lang + "&include_adult=false&query=" + q.EncodeUriComponent(), 6000)
                c = { p: "", b: "", at: now }
                if type(j) = "roAssociativeArray" and type(j.results) = "roArray"
                    n = 0
                    best = invalid
                    bestScore = 0
                    for each r in j.results
                        n = n + 1
                        if n > 10 then exit for
                        kind = Str_Of(r.media_type)
                        if (kind = "movie" or kind = "tv") and Str_Of(r.poster_path) <> ""
                            score = 0
                            for each nm in [Str_Of(r.title), Str_Of(r.name), Str_Of(r.original_title), Str_Of(r.original_name)]
                                sc = Vod_Score(norm, Vod_Key(nm))
                                if sc > score then score = sc
                            end for
                            if score > bestScore
                                best = r
                                bestScore = score
                            end if
                            if score >= 3 then exit for
                        end if
                    end for
                    if best <> invalid
                        c.p = "https://image.tmdb.org/t/p/w342" + Str_Of(best.poster_path)
                        if Str_Of(best.backdrop_path) <> "" then c.b = "https://image.tmdb.org/t/p/w1280" + Str_Of(best.backdrop_path)
                    end if
                end if
                cache[norm] = c
                changed = true
                out[t] = c
            end if
        end if
    end for
    if changed then WriteAsciiFile(path, FormatJson(cache))
    return out
end function

function Iptv_B64(text as string) as string
    s = text.Trim()
    if s = "" or Instr(1, s, " ") > 0 or Len(s) mod 4 <> 0 then return text
    ba = CreateObject("roByteArray")
    ba.FromBase64String(s)
    if ba.Count() = 0 then return text
    out = ba.ToAsciiString()
    if out = "" then return text
    i = 0
    n = ba.Count()
    while i < n
        b = ba[i]
        need = 0
        if b < 32
            if b <> 10 and b <> 13 and b <> 9 then return text
        else if b = 127
            return text
        else if b >= 194 and b <= 223
            need = 1
        else if b >= 224 and b <= 239
            need = 2
        else if b >= 240 and b <= 244
            need = 3
        else if b >= 128
            return text
        end if
        for k = 1 to need
            if i + k >= n then return text
            c = ba[i + k]
            if c < 128 or c > 191 then return text
        end for
        i = i + need + 1
    end while
    return out.Replace(Chr(9), " ").Replace(Chr(10), " ").Replace(Chr(13), " ")
end function

function Iptv_ShortParse(body as string, shift as integer, oldest as integer) as object
    res = []
    if body = "" then return res
    j = ParseJson(body)
    if type(j) <> "roAssociativeArray" then return res
    arr = j.epg_listings
    if type(arr) <> "roArray" then return res
    for each e in arr
        if type(e) = "roAssociativeArray"
            a = ToInt(e.start_timestamp, 0)
            b = ToInt(e.stop_timestamp, 0)
            if a > 0 and b > a and b + shift >= oldest
                res.Push({ a: a + shift, b: b + shift, t: Iptv_B64(Str_Of(e.title)), d: Iptv_B64(Str_Of(e.description)) })
            end if
        end if
    end for
    res.SortBy("a")
    clean = []
    lastA = -1
    for each pr in res
        if pr.a <> lastA then clean.Push(pr)
        lastA = pr.a
    end for
    return clean
end function

function Iptv_ShortEpg(reqs as object, shift as integer) as object
    out = { guide: {}, none: [] }
    if reqs.Count() = 0 then return out
    byId = {}
    Source_Check()
    for each lst in Iptv_Lists()
        if Str_Of(lst.type) = "xtream" and Bool_Of(lst.builtInGuide, true) and Bool_Of(lst.liveEnabled, true) then byId[Str_Of(lst.id)] = lst
    end for
    jobs = []
    for each q in reqs
        k = Str_Of(q.key)
        c = Instr(1, k, ":")
        if c > 1
            lst = byId[Left(k, c - 1)]
            sid = Source_StreamId(Mid(k, c + 1))
            if lst <> invalid and sid <> ""
                api = Iptv_Server(Str_Of(lst.server)) + "/player_api.php?username=" + Str_Of(lst.user).EncodeUriComponent() + "&password=" + Str_Of(lst.pass).EncodeUriComponent()
                jobs.Push({ id: Str_Of(q.id), shift: shift + ToInt(lst.guideShift, 0) * 60, agent: Str_Of(lst.userAgent), url: Source_Url(api + "&action=get_short_epg&stream_id=" + sid.EncodeUriComponent() + "&limit=12") })
            end if
        end if
    end for
    if jobs.Count() = 0 then return out
    oldest = CreateObject("roDateTime").AsSeconds() - 10800
    port = CreateObject("roMessagePort")
    running = {}
    nextJob = 0
    clock = CreateObject("roTimespan")
    while (nextJob < jobs.Count() or running.Count() > 0) and clock.TotalMilliseconds() < 25000
        while nextJob < jobs.Count() and running.Count() < 5
            job = jobs[nextJob]
            nextJob = nextJob + 1
            ua = job.agent
            if ua = "" then ua = "VLC/3.0.20 LibVLC/3.0.20"
            t = Http_Transfer(job.url, port, ua)
            if t.AsyncGetToString()
                running[t.GetIdentity().ToStr()] = { t: t, id: job.id, shift: job.shift, at: clock.TotalMilliseconds() }
            else
                out.none.Push(job.id)
            end if
        end while
        msg = wait(400, port)
        if type(msg) = "roUrlEvent"
            rid = msg.GetSourceIdentity().ToStr()
            job = running[rid]
            if job <> invalid
                running.Delete(rid)
                list = []
                if msg.GetResponseCode() = 200 then list = Iptv_ShortParse(msg.GetString(), job.shift, oldest)
                if list.Count() > 0 then out.guide[job.id] = list else out.none.Push(job.id)
            end if
        end if
        now = clock.TotalMilliseconds()
        for each rid in running.Keys()
            job = running[rid]
            if now - job.at > 9000
                job.t.AsyncCancel()
                running.Delete(rid)
                out.none.Push(job.id)
            end if
        end for
    end while
    for each rid in running
        running[rid].t.AsyncCancel()
    end for
    return out
end function
