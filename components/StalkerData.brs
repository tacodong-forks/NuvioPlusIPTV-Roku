' Work with a Stalker portal. Runs in a Task (IptvTask, and what loads the lists).
' The session is shared by every task through a file in tmp:, which is memory.

' ---- Requests ----

function Stalker_Transfer(url as string, lst as object, endpoint as string, token as string, port as object) as object
    t = Http_Transfer(url, port, Stalker_Agent().Replace("MAG250", Stalker_Or(lst.box, "MAG250")))
    heads = Stalker_Headers(lst, endpoint, token)
    for each k in heads
        t.AddHeader(k, heads[k])
    end for
    return t
end function

' One request: { err, js, code }. maxMb > 0 goes through a file and stops at that size.
function Stalker_Get(lst as object, endpoint as string, token as string, params as object, timeoutMs as integer, maxMb = 0 as integer) as object
    port = CreateObject("roMessagePort")
    t = Stalker_Transfer(Stalker_Request(endpoint, params), lst, endpoint, token, port)
    file = "cachefs:/iptv_stalker.json"
    if maxMb > 0
        DeleteFile(file)
        started = t.AsyncGetToFile(file)
    else
        started = t.AsyncGetToString()
    end if
    if not started then return { err: "network", js: invalid, code: -1 }
    fs = CreateObject("roFileSystem")
    clock = CreateObject("roTimespan")
    action = Stalker_Param(params, "action")
    while clock.TotalMilliseconds() < timeoutMs
        msg = wait(1000, port)
        if type(msg) = "roUrlEvent"
            if maxMb = 0 then return Stalker_Read(msg.GetResponseCode(), msg.GetString(), action)
            Lp_Step("download")
            Lp_AddFile("listkb", file)
            r = Stalker_Read(msg.GetResponseCode(), ReadAsciiFile(file), action)
            DeleteFile(file)
            return r
        end if
        big = false
        if maxMb > 0
            st = fs.Stat(file)
            big = st <> invalid and ToInt(st.size, 0) > maxMb * 1048576
        end if
        if big or Iptv_Stale()
            t.AsyncCancel()
            DeleteFile(file)
            if big then return { err: "large", js: invalid, code: 200 }
            return { err: "network", js: invalid, code: 0 }
        end if
    end while
    t.AsyncCancel()
    if maxMb > 0 then DeleteFile(file)
    return Stalker_Read(0, "", action)
end function

function Stalker_Param(params as object, name as string) as string
    for each p in params
        if p[0] = name then return Str_Any(p[1])
    end for
    return ""
end function

' ---- Session ----

function Stalker_File(lst as object) as string
    return "tmp:/stalker_" + CreateObject("roRegex", "[^A-Za-z0-9._-]", "").ReplaceAll(Str_Of(lst.id), "_") + ".json"
end function

function Stalker_Sig(lst as object) as string
    parts = []
    for each k in ["server", "mac", "user", "pass", "sn", "dev", "dev2", "sig", "tz", "lang"]
        parts.Push(Str_Of(lst[k]))
    end for
    modelName = Stalker_Or(lst.box, "MAG250")
    if modelName <> "MAG250" then parts.Push(modelName)
    bytes = CreateObject("roByteArray")
    bytes.FromAsciiString(FormatJson(parts))
    digest = CreateObject("roEVPDigest")
    digest.Setup("md5")
    return digest.Process(bytes)
end function

function Stalker_Saved(lst as object) as dynamic
    j = ParseJson(ReadAsciiFile(Stalker_File(lst)))
    if type(j) <> "roAssociativeArray" or Str_Of(j.sig) <> Stalker_Sig(lst) or Str_Of(j.ep) = "" then return invalid
    return { err: "", code: 200, ep: j.ep, token: Str_Of(j.token) }
end function

' Signs in: { err, code, ep, token }. Tries each address the portal may answer at.
function Stalker_SignIn(lst as object) as object
    fail = invalid
    if Stalker_Mac(Str_Of(lst.mac)) = "" then return { err: "mac", code: 0 }
    ends = Stalker_Endpoints(Stalker_Address(Str_Of(lst.server)))
    if ends.Count() = 0 then return { err: "address", code: 0 }
    known = Stalker_Known(lst)
    if known <> "" then ends.Unshift(known)
    rank = { blocked: 9, badlogin: 9, login: 8, device: 7, auth: 6, server: 5, redirects: 4, network: 3, invalid: 2, unsupported: 1 }
    for each ep in ends
        s = Stalker_SignInAt(lst, ep)
        if s.err = ""
            WriteAsciiFile(Stalker_File(lst), FormatJson({ sig: Stalker_Sig(lst), ep: ep, token: s.token }))
            return s
        end if
        ' The same computer for every address: no use in trying the others.
        if s.err = "notfound" or s.err = "connect" or s.err = "timeout" or s.err = "tls" then return s
        if fail = invalid or ToInt(rank[s.err], 0) > ToInt(rank[fail.err], 0) then fail = s
        if ToInt(rank[s.err], 0) >= 8 then return s
    end for
    return fail
end function

function Stalker_Known(lst as object) as string
    s = Stalker_Saved(lst)
    if s = invalid then return ""
    return s.ep
end function

function Stalker_Device(lst as object) as object
    out = []
    for each pair in [["sn", "sn"], ["dev", "device_id"], ["dev2", "device_id2"], ["sig", "signature"]]
        if Str_Of(lst[pair[0]]) <> "" then out.Push([pair[1], lst[pair[0]]])
    end for
    return out
end function

function Stalker_SignInAt(lst as object, ep as string) as object
    r = Stalker_Get(lst, ep, "", [["type", "stb"], ["action", "handshake"], ["token", ""]], 12000)
    if r.err <> "" then return { err: r.err, code: r.code }
    if type(r.js) <> "roAssociativeArray" or not r.js.DoesExist("token") then return { err: "invalid", code: r.code }
    hello = r.js
    token = Str_Any(hello.token)
    if not CreateObject("roRegex", "^[!-~]*$", "").IsMatch(token) then return { err: "invalid", code: r.code }
    r = Stalker_Profile(lst, ep, token, hello, "0")
    if r.err <> "" then return { err: r.err, code: r.code }
    status = Stalker_First(r.js, ["status"])
    if status = "2"
        user = Str_Of(lst.user)
        if user = "" or Str_Of(lst.pass) = "" then return { err: "login", code: r.code }
        params = [["type", "stb"], ["action", "do_auth"], ["login", user], ["password", Str_Of(lst.pass)]]
        params.Append(Stalker_Device(lst))
        r = Stalker_Get(lst, ep, token, params, 12000)
        if r.err <> "" and r.err <> "auth" then return { err: r.err, code: r.code }
        if r.err <> "" or not Bool_Of(Stalker_Flag(r.js), false) then return { err: "badlogin", code: r.code }
        r = Stalker_Profile(lst, ep, token, hello, "1")
        if r.err <> "" then return { err: r.err, code: r.code }
        status = Stalker_First(r.js, ["status"])
        if status = "2" then return { err: "badlogin", code: r.code }
    end if
    if status = "1" then return { err: "blocked", code: r.code }
    if status <> "" and status <> "0" then return { err: "auth", code: r.code }
    if status = ""
        any = false
        for each k in ["id", "name", "stb_type", "account_page_url", "watchdog_timeout", "login"]
            if r.js.DoesExist(k) then any = true
        end for
        if not any then return { err: "invalid", code: r.code }
    end if
    return { err: "", code: 200, ep: ep, token: token }
end function

function Stalker_Profile(lst as object, ep as string, token as string, hello as object, second as string) as object
    metrics = { mac: Stalker_Mac(Str_Of(lst.mac)), "model": Stalker_Or(lst.box, "MAG250"), "type": "STB" }
    if Str_Of(lst.sn) <> "" then metrics.sn = lst.sn
    if Str_Of(lst.dev) <> "" then metrics.uid = lst.dev
    if Stalker_First(hello, ["random"]) <> "" then metrics.random = Stalker_First(hello, ["random"])
    params = [["type", "stb"], ["action", "get_profile"], ["stb_type", Stalker_Or(lst.box, "MAG250")], ["hd", "1"], ["auth_second_step", second], ["metrics", FormatJson(metrics)]]
    params.Append(Stalker_Device(lst))
    stale = Stalker_First(hello, ["not_valid"])
    if stale <> "" then params.Push(["not_valid_token", stale])
    r = Stalker_Get(lst, ep, token, params, 12000)
    if r.err <> "" then return r
    if type(r.js) <> "roAssociativeArray"
        r.err = "invalid"
        return r
    end if
    status = Stalker_First(r.js, ["status"])
    if status <> "0" and status <> "1" and status <> "2"
        why = LCase(Stalker_First(r.js, ["error", "msg", "block_msg"]))
        if Instr(1, why, "device") > 0 or Instr(1, why, "serial") > 0 or Instr(1, why, "signature") > 0 then r.err = "device"
    end if
    return r
end function

function Stalker_Session(lst as object) as object
    s = Stalker_Saved(lst)
    if s <> invalid then return s
    return Stalker_SignIn(lst)
end function

' After a refusal: another task may have signed in again already.
function Stalker_Renew(lst as object, used as object) as object
    s = Stalker_Saved(lst)
    if s <> invalid and s.token <> used.token then return s
    return Stalker_SignIn(lst)
end function

' One request with the session, signing in again once if it had expired.
function Stalker_Call(lst as object, params as object, timeoutMs as integer, maxMb = 0 as integer) as object
    s = Stalker_Session(lst)
    if s.err <> "" then return { err: s.err, js: invalid, code: s.code, ep: "" }
    r = Stalker_Get(lst, s.ep, s.token, params, timeoutMs, maxMb)
    if r.err = "auth"
        s = Stalker_Renew(lst, s)
        if s.err <> "" then return { err: s.err, js: invalid, code: s.code, ep: "" }
        r = Stalker_Get(lst, s.ep, s.token, params, timeoutMs, maxMb)
    end if
    r.ep = s.ep
    return r
end function

' ---- Channels ----

function Stalker_Lists() as object
    out = {}
    for each lst in Iptv_Lists()
        if Stalker_Is(lst) then out[Str_Of(lst.id)] = lst
    end for
    return out
end function

function Stalker_Genres(lst as object) as object
    r = Stalker_Call(lst, [["type", "itv"], ["action", "get_genres"]], 20000)
    r.names = {}
    if r.err <> "" then return r
    rows = Stalker_Rows(r.js)
    if rows = invalid then rows = []
    for each row in rows
        id = Stalker_First(row, ["id"])
        if id <> "" and id <> "*" then r.names[id] = Stalker_First(row, ["title", "name"])
    end for
    return r
end function

function Stalker_Channel(row as object, lid as string, endpoint as string, genres as object) as dynamic
    id = Stalker_First(row, ["id"])
    if id = "" then return invalid
    name = Stalker_First(row, ["name", "title"])
    if name = "" then name = id
    tmp = Stalker_Flag(row.use_http_tmp_link)
    balanced = Stalker_Flag(row.use_load_balancing)
    fixed = false
    if tmp <> invalid or balanced <> invalid then fixed = not Bool_Of(tmp, false) and not Bool_Of(balanced, false)
    cmd = Str_Any(row.cmd).Trim()
    group = Str_Of(genres[Stalker_First(row, ["tv_genre_id", "genre_id"])])
    if group = "" then group = L("Sin grupo")
    guide = Stalker_First(row, ["xmltv_id", "epg_id"])
    ch = { k: lid + ":" + id, n: name, l: Stalker_Image(Stalker_First(row, ["logo", "screenshot_uri"]), endpoint), g: group, e: guide, t: guide, s: lid, u: Stalker_Pack(lid, fixed, id, cmd) }
    days = Stalker_Days(ToInt(Stalker_First(row, ["tv_archive_duration", "archive_duration"]), 0))
    archive = Stalker_Flag(row.tv_archive)
    if archive = invalid then archive = Stalker_Flag(row.archive)
    if archive = invalid then archive = Stalker_Flag(row.enable_tv_archive)
    if Bool_Of(archive, false) and days > 0 then ch.cu = Catch_Pack("stalker", days, "", 0, "")
    return ch
end function


sub Stalker_Take(rows as object, lid as string, ep as string, genres as object, seen as object, out as object)
    for each row in rows
        if seen.Count() >= Iptv_MaxChannels() then return
        ch = Stalker_Channel(row, lid, ep, genres)
        if ch <> invalid and not seen.DoesExist(ch.k)
            seen[ch.k] = true
            out.Push(ch)
            Task_Yield(seen.Count(), 200)
        end if
    end for
end sub

' Puts a portal's channels in out. How many, or -1; the reason is in m.stalkerWhy.
function Stalker_Load(lst as object, out as object) as integer
    m.stalkerWhy = ""
    g = Stalker_Genres(lst)
    if g.err <> "" and g.err <> "unsupported" and g.err <> "invalid" then return Stalker_Failed(g)
    lid = Str_Of(lst.id)
    seen = {}
    ' Everything at once is quickest, unless it's too big to read here.
    cap = 16
    if Perf_Light() then cap = 8
    if App_Lite() then cap = 4
    r = Stalker_Call(lst, [["type", "itv"], ["action", "get_all_channels"]], 90000, cap)
    if r.err = ""
        rows = Stalker_Rows(r.js)
        total = 0
        if type(r.js) = "roAssociativeArray" then total = ToInt(r.js.total_items, 0)
        r.js = invalid
        if rows <> invalid and total <= rows.Count() then Stalker_Take(rows, lid, r.ep, g.names, seen, out)
        rows = invalid
    end if
    if seen.Count() = 0
        bulk = r.err
        r = Stalker_Pages(lst, lid, g.names, seen, out)
        if r.err <> "" and seen.Count() = 0 then return Stalker_Failed(r)
        Dbg_Log("stalker pages, all at once: " + bulk)
    end if
    if seen.Count() = 0 then return Stalker_Failed({ err: "empty", code: 0 })
    return seen.Count()
end function

function Stalker_Failed(r as object) as integer
    m.stalkerWhy = Stalker_Text(r.err, r.code)
    Dbg_Log("stalker failed " + r.err + " " + r.code.ToStr())
    return -1
end function

function Stalker_PageParams(page as integer) as object
    return [["type", "itv"], ["action", "get_ordered_list"], ["genre", "*"], ["sortby", "number"], ["p", page.ToStr()]]
end function

function Stalker_Pages(lst as object, lid as string, genres as object, seen as object, out as object) as object
    r = Stalker_Call(lst, Stalker_PageParams(1), 20000)
    if r.err <> "" then return r
    rows = Stalker_Rows(r.js)
    if rows = invalid
        r.err = "invalid"
        return r
    end if
    Stalker_Take(rows, lid, r.ep, genres, seen, out)
    if type(r.js) <> "roAssociativeArray" or rows.Count() = 0 then return r
    size = ToInt(r.js.max_page_items, 0)
    if size < 1 then size = rows.Count()
    total = ToInt(r.js.total_items, 0)
    last = Int((total + size - 1) / size)
    if total <= 0 then last = 1 + Int(Iptv_MaxChannels() / size)
    page = 2
    clock = CreateObject("roTimespan")
    while page <= last and seen.Count() < Iptv_MaxChannels() and not Iptv_Stale()
        if clock.TotalMilliseconds() > 420000
            Dbg_Log("stalker pages: stopped at " + page.ToStr() + "/" + last.ToStr())
            exit while
        end if
        jobs = []
        for i = page to page + 3
            if i <= last then jobs.Push(Stalker_PageParams(i))
        end for
        before = seen.Count()
        for each a in Stalker_Many(lst, jobs, 20000)
            rows = invalid
            if a.err = "" then rows = Stalker_Rows(a.js)
            if rows <> invalid then Stalker_Take(rows, lid, r.ep, genres, seen, out)
        end for
        if seen.Count() = before and total <= 0 then exit while
        page = page + 4
    end while
    return r
end function

' Several requests at the same time (four at most are given), in order. One that
' fails is asked for again by itself, which also renews the session.
function Stalker_Many(lst as object, jobs as object, timeoutMs as integer) as object
    out = []
    s = Stalker_Session(lst)
    port = CreateObject("roMessagePort")
    running = {}
    for i = 0 to jobs.Count() - 1
        out.Push(invalid)
        if s.err = ""
            t = Stalker_Transfer(Stalker_Request(s.ep, jobs[i]), lst, s.ep, s.token, port)
            if t.AsyncGetToString() then running[t.GetIdentity().ToStr()] = { t: t, i: i }
        end if
    end for
    clock = CreateObject("roTimespan")
    while running.Count() > 0 and clock.TotalMilliseconds() < timeoutMs
        msg = wait(500, port)
        if type(msg) = "roUrlEvent"
            key = msg.GetSourceIdentity().ToStr()
            job = running[key]
            if job <> invalid
                running.Delete(key)
                out[job.i] = Stalker_Read(msg.GetResponseCode(), msg.GetString(), Stalker_Param(jobs[job.i], "action"))
            end if
        end if
    end while
    for each key in running
        running[key].t.AsyncCancel()
    end for
    for i = 0 to jobs.Count() - 1
        if out[i] = invalid
            out[i] = { err: "timeout", js: invalid, code: 0 }
        else if out[i].err = "auth" or out[i].err = "server" or out[i].err = "network"
            if out[i].err <> "auth" then sleep(750)
            out[i] = Stalker_Call(lst, jobs[i], timeoutMs)
        end if
    end for
    return out
end function

' ---- Links ----

' The link of a channel, made now: { url, err, ep }.
function Stalker_Link(lst as object, ref as object) as object
    s = Stalker_Session(lst)
    if s.err <> "" then return { url: "", err: s.err, code: s.code, ep: "" }
    if ref.fixed
        url = Stalker_Direct(ref.cmd)
        if url <> "" then return { url: url, err: "", code: 200, ep: s.ep }
    end if
    return Stalker_Create(lst, "itv", ref.cmd)
end function

function Stalker_Create(lst as object, kind as string, cmd as string) as object
    out = { url: "", err: "link", code: 0, ep: "" }
    r = Stalker_Call(lst, [["type", kind], ["action", "create_link"], ["cmd", cmd], ["series", ""], ["forced_storage", ""], ["disable_ad", "0"], ["download", "0"]], 15000)
    out.ep = r.ep
    out.code = r.code
    if r.err <> ""
        out.err = r.err
        if r.err = "unsupported" or r.err = "invalid" then out.err = "link"
        return out
    end if
    if type(r.js) <> "roAssociativeArray" then return out
    why = LCase(Stalker_First(r.js, ["error"]))
    if why <> "" and why <> "0"
        if why = "limit" then out.err = "limit"
        return out
    end if
    out.url = Stalker_Resolved(Stalker_First(r.js, ["cmd", "url"]), r.ep, cmd)
    if out.url <> "" then out.err = ""
    return out
end function

' What a player needs besides the link. The MAC only goes to the portal itself:
' a cookie for its address, not a header that would follow to other servers.
function Stalker_Play(lst as object, got as object) as object
    out = { ok: got.err = "", url: got.url, text: "", mac: "", host: "" }
    if got.err <> "" then out.text = Stalker_Text(got.err, got.code)
    if got.err <> "" or got.ep = "" then return out
    a = Stalker_Url(got.ep)
    b = Stalker_Url(got.url)
    if a <> invalid and b <> invalid and LCase(a.origin) = LCase(b.origin)
        out.mac = Stalker_Mac(Str_Of(lst.mac)).EncodeUriComponent()
        out.host = LCase(b.host.Split(":")[0])
    end if
    return out
end function

' ---- Guide ----

function Stalker_Day(t as integer) as string
    d = CreateObject("roDateTime")
    d.FromSeconds(t)
    return d.ToISOString().Split("T")[0]
end function

' Now and next: { err, code, list }.
function Stalker_Next(lst as object, id as string) as object
    r = Stalker_Call(lst, [["type", "itv"], ["action", "get_short_epg"], ["ch_id", id], ["size", "10"]], 9000)
    out = { err: r.err, code: r.code, list: [] }
    if r.err = "" then out.list = Stalker_Programs(Stalker_Rows(r.js), Stalker_Or(lst.tz, "UTC"))
    if out.list.Count() = 0 and (r.err = "" or r.err = "unsupported" or r.err = "invalid") then return Stalker_Table(lst, id, Stalker_Day(CreateObject("roDateTime").AsSeconds()), 3)
    return out
end function

' One day of a channel, a few pages at most: { err, code, list }.
function Stalker_Table(lst as object, id as string, day as string, maxPages as integer) as object
    base = [["type", "epg"], ["action", "get_simple_data_table"], ["ch_id", id], ["date", day]]
    first = []
    first.Append(base)
    first.Push(["p", "1"])
    r = Stalker_Call(lst, first, 9000)
    out = { err: r.err, code: r.code, list: [] }
    if r.err <> "" then return out
    tz = Stalker_Or(lst.tz, "UTC")
    rows = Stalker_Rows(r.js)
    out.list = Stalker_Programs(rows, tz)
    if type(r.js) <> "roAssociativeArray" or rows = invalid or rows.Count() = 0 then return out
    size = ToInt(r.js.max_page_items, 0)
    if size < 1 then size = rows.Count()
    last = Int((ToInt(r.js.total_items, 0) + size - 1) / size)
    if last > maxPages then last = maxPages
    page = 2
    while page <= last
        jobs = []
        for i = page to page + 2
            if i <= last
                one = []
                one.Append(base)
                one.Push(["p", i.ToStr()])
                jobs.Push(one)
            end if
        end for
        for each a in Stalker_Many(lst, jobs, 9000)
            if a.err = "" then out.list = Stalker_Join(out.list, Stalker_Programs(Stalker_Rows(a.js), tz))
        end for
        page = page + 3
    end while
    return out
end function

' Adds programs to the app's guide files, where they are kept like any other.
function Stalker_Keep(e as string, list as object) as object
    old = Iptv_Guide([e])[e]
    have = {}
    if type(old) = "roArray"
        for each pr in old
            have[pr.a.ToStr()] = true
        end for
    end if
    now = CreateObject("roDateTime").AsSeconds()
    sep = Chr(9)
    fresh = []
    lines = []
    for each pr in list
        if pr.b > now - 10800
            fresh.Push(pr)
            if not have.DoesExist(pr.a.ToStr()) then lines.Push(e + sep + pr.a.ToStr() + sep + pr.b.ToStr() + sep + pr.t + sep + pr.d + Chr(10))
        end if
    end for
    if lines.Count() > 0
        fs = CreateObject("roFileSystem")
        dir = Iptv_EpgDir()
        path = ""
        parts = dir.Split("/")
        for i = 0 to parts.Count() - 2
            path = path + parts[i] + "/"
            if i > 0 and not fs.Exists(path) then fs.CreateDirectory(path)
        end for
        Iptv_Flush(dir, Iptv_Shard(e), lines.Join(""))
    end if
    return Stalker_Join(old, fresh)
end function

function Stalker_Shifted(list as object, shift as integer) as object
    if shift = 0 then return list
    for each pr in list
        pr.a = pr.a + shift
        pr.b = pr.b + shift
    end for
    return list
end function

' Without an XMLTV guide nothing else clears the guide files, so once a day.
sub Stalker_Tidy(epgs as object)
    if epgs.Count() > 0 or Stalker_Lists().Count() = 0 then return
    file = "cachefs:/iptv_stalker_at.txt"
    now = CreateObject("roDateTime").AsSeconds()
    if Abs(now - ReadAsciiFile(file).ToInt()) < 86400 then return
    Iptv_EpgDrop()
    WriteAsciiFile(file, now.ToStr())
end sub

' ---- Catch-up ----

' The programs of the last days that the portal kept.
function Stalker_History(p as object, days as integer) as object
    out = { list: [], offset: invalid }
    if Bool_Of(p.offsetOnly, false) then return out
    ref = Stalker_Unpack(Str_Of(p.url))
    if ref = invalid then return out
    lst = Stalker_Lists()[ref.lid]
    if lst = invalid then return out
    now = CreateObject("roDateTime").AsSeconds()
    if days > 14 then days = 14
    clock = CreateObject("roTimespan")
    all = []
    for i = 0 to days
        if clock.TotalMilliseconds() > 25000 then exit for
        r = Stalker_Table(lst, ref.id, Stalker_Day(now - i * 86400), 6)
        if r.err <> "" then exit for
        all = Stalker_Join(all, r.list)
    end for
    shift = ToInt(p.shift, 0)
    for each pr in all
        if pr.r <> "" and pr.t <> "" and pr.a < now and now - pr.a <= days * 86400 then out.list.Push({ a: pr.a + shift, b: pr.b + shift, t: pr.t, r: pr.r })
    end for
    return out
end function

function Stalker_Replay(lst as object, ref as object, p as object) as object
    id = Str_Of(p.replay)
    if id = ""
        a = ToInt(p.a, 0) - ToInt(p.shift, 0)
        r = Stalker_Table(lst, ref.id, Stalker_Day(a), 6)
        if r.err <> "" then return { url: "", err: r.err, code: r.code, ep: "" }
        for each pr in r.list
            if Abs(pr.a - a) < 60 and pr.r <> "" then id = pr.r
        end for
        if id = "" then return { url: "", err: "link", code: 0, ep: "" }
    end if
    return Stalker_Create(lst, "tv_archive", "auto /media/" + id + ".mpg")
end function

' ---- The task's work ----

' p.what: check, link, replay, next (several channels) or day (one channel).
function Stalker_Work(p as object) as object
    what = Str_Of(p.what)
    out = { mode: "stalker", what: what, ok: false, text: "", token: Str_Of(p.token) }
    if what = "check"
        r = Stalker_Check(p.lst)
        out.ok = r.err = ""
        if not out.ok then out.text = Stalker_Text(r.err, r.code)
        return out
    end if
    lists = Stalker_Lists()
    if what = "link" or what = "replay"
        ref = Stalker_Unpack(Str_Of(p.url))
        lst = invalid
        if ref <> invalid then lst = lists[ref.lid]
        if lst = invalid
            out.text = Stalker_Text("link")
            return out
        end if
        if what = "link" then got = Stalker_Link(lst, ref) else got = Stalker_Replay(lst, ref, p)
        play = Stalker_Play(lst, got)
        out.Append(play)
        return out
    end if
    out.guide = {}
    out.none = []
    out.down = []
    down = {}
    shift = ToInt(p.shift, 0)
    now = CreateObject("roDateTime").AsSeconds()
    for each q in p.reqs
        ref = Stalker_Unpack(Str_Of(q.u))
        lst = invalid
        if ref <> invalid then lst = lists[ref.lid]
        if lst <> invalid and Bool_Of(lst.builtInGuide, true) and not down.DoesExist(ref.lid)
            if what = "day"
                r = Stalker_Table(lst, ref.id, Stalker_Day(now), 6)
                if r.err = "" and Stalker_Day(now + 43200) <> Stalker_Day(now)
                    more = Stalker_Table(lst, ref.id, Stalker_Day(now + 43200), 6)
                    r.list = Stalker_Join(r.list, more.list)
                end if
            else
                r = Stalker_Next(lst, ref.id)
            end if
            if r.err <> ""
                down[ref.lid] = true
                out.down.Push(ref.lid)
                Dbg_Log("stalker guide " + r.err + " " + r.code.ToStr())
            else
                list = Stalker_Keep(q.e, r.list)
                if list.Count() > 0 then out.guide[q.e] = Stalker_Shifted(list, shift + ToInt(lst.guideShift, 0) * 60) else out.none.Push(q.e)
            end if
        end if
    end for
    out.ok = true
    return out
end function

' Before saving a portal: signs in and looks for channels.
function Stalker_Check(lst as object) as object
    DeleteFile(Stalker_File(lst))
    r = Stalker_Genres(lst)
    if r.err = "" and r.names.Count() > 0 then return r
    if r.err <> "" and r.err <> "unsupported" and r.err <> "invalid" then return r
    r = Stalker_Call(lst, Stalker_PageParams(1), 20000)
    if r.err <> "" then return r
    rows = Stalker_Rows(r.js)
    if rows = invalid or rows.Count() = 0 then r.err = "empty"
    return r
end function
