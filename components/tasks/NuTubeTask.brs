' Everything NuTube asks the network for. Replies are big, so only the short
' lists made from them leave this task.
sub init()
    m.top.functionName = "execute"
end sub

sub execute()
    p = m.top.params
    out = invalid
    try
        if p.kind = "search"
            out = NuT_Search(p)
        else if p.kind = "suggest"
            out = NuT_Suggest(p)
        else if p.kind = "channel" or p.kind = "playlist"
            out = NuT_Browse(p)
        else if p.kind = "more"
            if p.own = true then out = NuT_OwnMore(p) else out = NuT_More(p)
        else if p.kind = "tab"
            if p.own = true then out = NuT_Own(p) else out = NuT_Topics(p)
        else if p.kind = "signin"
            out = NuT_SignIn(p)
        else if p.kind = "do"
            out = NuT_Do(p)
        else if p.kind = "details"
            out = NuT_Details(p)
        else if p.kind = "comments" or p.kind = "replies"
            fields = Nu_Field("continuation", p.token)
            r = invalid
            if Str_Of(p.key) <> "" then r = NuT_AskOwn(p, "next", fields)
            if r = invalid or r.error <> "" then r = NuT_Ask("next", fields, "web")
            out = { thread: Nu_Thread(r.json), error: r.error }
        else if p.kind = "chat"
            out = NuT_Chat(p)
        else if p.kind = "newest"
            out = NuT_Newest(p)
        else if p.kind = "branding"
            out = Nu_Branding("", invalid)
            if Nu_BrandingId(Str_Of(p.id))
                r = NuT_Fetch("https://sponsor.ajay.app/api/branding?videoID=" + p.id, {}, "")
                if r.code = 200 then out = Nu_Branding(p.id, ParseJson(r.body))
            end if
        else if p.kind = "preview"
            out = NuT_Play({ id: p.id, sound: true })
        else if p.kind = "play"
            out = NuT_Play(p)
        else if p.kind = "h264"
            out = NuT_Shorter(p)
        else if p.kind = "segments"
            out = NuT_Segments(p)
        else if p.kind = "captions"
            out = NuT_Captions(p)
        end if
    catch e
        if p.kind <> "signin" and p.kind <> "do" and p.kind <> "comments" and p.kind <> "replies" and p.kind <> "preview" and p.kind <> "branding" and p.own <> true then Dbg_Log("nutube " + Str_Of(p.kind) + " " + Str_Of(e.message))
        out = { error: L("No se pudo leer la respuesta de YouTube.") }
    end try
    if out = invalid then out = { error: "" }
    if out.error = invalid then out.error = ""
    if type(out.items) <> "roArray" then out.items = []
    out.kind = p.kind
    m.top.result = out
end sub

function NuT_Busy() as string
    return L("YouTube está limitando las peticiones de tu red. Intenta de nuevo en unos minutos.")
end function

function NuT_Now() as integer
    return CreateObject("roDateTime").AsSeconds()
end function

' Stop asking for five minutes, so that YouTube doesn't block the network for longer.
sub NuT_Pause()
    m.global.nutubePause = NuT_Now() + 300
end sub

function NuT_Ask(endpoint as string, fields as string, client as string, region = "US" as string) as object
    if m.global.nutubePause > NuT_Now() then return { json: invalid, error: NuT_Busy() }
    visitor = m.global.nutubeVisitor
    headers = { "User-Agent": Nu_Agent(), "Content-Type": "application/json", "X-Youtube-Client-Name": "1", "X-Youtube-Client-Version": Nu_WebVersion() }
    if client = "player"
        headers["X-Youtube-Client-Name"] = "101"
        headers["X-Youtube-Client-Version"] = "1.02"
    end if
    if visitor <> "" then headers["X-Goog-Visitor-Id"] = visitor
    r = NuT_Fetch("https://www.youtube.com/youtubei/v1/" + endpoint + "?prettyPrint=false", headers, Nu_Body(fields, client, visitor, region))
    if r.code = 429
        NuT_Pause()
        return { json: invalid, error: NuT_Busy() }
    end if
    if r.code <> 200 then return { json: invalid, error: NuT_Failed(r.code) }
    data = ParseJson(r.body)
    if not Nu_Obj(data) then return { json: invalid, error: L("No se pudo leer la respuesta de YouTube.") }
    if visitor = ""
        found = Nu_At(data, "responseContext.visitorData")
        if IsStr(found) then m.global.nutubeVisitor = found
    end if
    return { json: data, error: "" }
end function

function NuT_Failed(code as integer) as string
    if code <= 0 then return L("No se pudo conectar con YouTube.")
    return L("YouTube respondió con el error {n}.").Replace("{n}", code.ToStr())
end function

' Its own request instead of Http_Request, which would read every reply as JSON.
function NuT_Fetch(url as string, headers as object, body as string, keep = false as boolean) as object
    port = CreateObject("roMessagePort")
    t = CreateObject("roUrlTransfer")
    t.SetUrl(url)
    t.SetPort(port)
    t.SetCertificatesFile("common:/certs/ca-bundle.crt")
    t.EnableEncodings(true)
    t.RetainBodyOnError(true)
    for each name in headers
        t.AddHeader(name, headers[name])
    end for
    if body = "" then ok = t.AsyncGetToString() else ok = t.AsyncPostFromString(body)
    if not ok then return { code: 0, body: "" }
    msg = wait(20000, port)
    if type(msg) <> "roUrlEvent"
        t.AsyncCancel()
        return { code: 0, body: "" }
    end if
    code = msg.GetResponseCode()
    if code <> 200 and not keep then return { code: code, body: "" }
    text = msg.GetString()
    ' Playlists can exceed 1 MB; cap what is parsed, even in the Task.
    maxBytes = 4194304
    if App_Lite() then maxBytes = 2097152
    if Len(text) > maxBytes then return { code: 413, body: "" }
    return { code: code, body: text }
end function

function NuT_List(r as object) as object
    out = Nu_Parse(r.json)
    out.error = r.error
    return out
end function

function NuT_Search(p as object) as object
    filters = { videos: "EgIQAQ==", channels: "EgIQAg==", playlists: "EgIQAw==", live: "EgJAAQ==" }
    fields = Nu_Field("query", p.query)
    if filters.DoesExist(p.tab) then fields = fields + "," + Nu_Field("params", filters[p.tab])
    out = NuT_List(NuT_Ask("search", fields, "web"))
    out.from = "search"
    return out
end function

function NuT_Suggest(p as object) as object
    url = "https://suggestqueries.google.com/complete/search?client=firefox&ds=yt&ie=utf-8&oe=utf-8&hl=" + Nu_Lang() + "&q=" + p.query.EncodeUriComponent()
    r = NuT_Fetch(url, { "User-Agent": Nu_Agent() }, "")
    return { items: Nu_Suggestions(r.body) }
end function

function NuT_Browse(p as object) as object
    ' The account's own playlists may be private, so the account asks for them.
    if p.kind = "playlist" and p.own = true
        r = NuT_AskOwn(p, "browse", Nu_Field("browseId", "VL" + p.id))
        return { items: NuA_Tiles(r.json, 100), more: NuA_Next(r.json), from: "browse", error: r.error, signedOut: r.signedOut }
    end if
    tabs = { videos: "EgZ2aWRlb3PyBgQKAjoA", live: "EgdzdHJlYW1z8gYECgJ6AA==", playlists: "EglwbGF5bGlzdHPyBgQKAkIA" }
    if p.kind = "channel"
        fields = Nu_Field("browseId", p.id) + "," + Nu_Field("params", tabs[p.tab])
    else
        fields = Nu_Field("browseId", "VL" + p.id)
    end if
    r = NuT_Ask("browse", fields, "web")
    out = NuT_List(r)
    out.from = "browse"
    out.head = Nu_Head(r.json)
    ' YouTube shows another tab when a channel doesn't have the one asked for.
    if p.kind = "channel" and not NuT_HasTab(r.json, tabs[p.tab])
        out.items = []
        out.more = ""
    end if
    ' After a short playlist come suggestions, not more of its videos.
    if p.kind = "playlist" and out.items.Count() < 95 then out.more = ""
    for each it in out.items
        if p.kind = "channel" and it.c = ""
            it.c = out.head.t
            it.ci = p.id
        end if
    end for
    return out
end function

function NuT_HasTab(reply as dynamic, params as string) as boolean
    tabs = Nu_At(reply, "contents.twoColumnBrowseResultsRenderer.tabs")
    if type(tabs) <> "roArray" then return true
    for each t in tabs
        shown = Nu_At(t, "tabRenderer")
        if Nu_Obj(shown) and shown.selected = true
            have = Str_Of(Nu_At(shown, "endpoint.browseEndpoint.params"))
            ' The first characters name the tab; the rest changes.
            return have = "" or Left(have, 8) = Left(params, 8)
        end if
    end for
    return true
end function

function NuT_More(p as object) as object
    out = NuT_List(NuT_Ask(p.from, Nu_Field("continuation", p.token), "web"))
    out.from = p.from
    return out
end function

' The followed channels' newest videos, from the small public feed of each one.
function NuT_Newest(p as object) as object
    port = CreateObject("roMessagePort")
    items = []
    active = {}
    at = 0
    clock = CreateObject("roTimespan")
    while (at < p.ids.Count() or active.Count() > 0) and clock.TotalMilliseconds() < 30000
        while at < p.ids.Count() and active.Count() < 3
            t = CreateObject("roUrlTransfer")
            t.SetUrl("https://www.youtube.com/feeds/videos.xml?channel_id=" + p.ids[at])
            t.SetPort(port)
            t.SetCertificatesFile("common:/certs/ca-bundle.crt")
            t.EnableEncodings(true)
            t.AddHeader("User-Agent", Nu_Agent())
            if t.AsyncGetToString() then active[t.GetIdentity().ToStr()] = t
            at = at + 1
        end while
        msg = wait(1000, port)
        if type(msg) = "roUrlEvent"
            active.Delete(msg.GetSourceIdentity().ToStr())
            if msg.GetResponseCode() = 200
                for each it in Nu_Feed(msg.GetString(), 6)
                    items.Push(it)
                end for
            end if
        end if
    end while
    for each k in active
        active[k].AsyncCancel()
    end for
    out = Nu_Newest(items, 40)
    for each it in out
        it.n = Fmt_Date(Left(it.at, 10))
    end for
    return { items: out, error: "" }
end function

function NuT_Play(p as object) as object
    for attempt = 0 to 1
        ' The player refuses anyone without a visitor id, and any page hands one out.
        if m.global.nutubeVisitor = ""
            r = NuT_Ask("browse", Nu_Field("browseId", "FEwhat_to_watch"), "web")
            if r.error <> "" then return { error: r.error }
        end if
        r = NuT_Ask("player", Nu_Field("videoId", p.id) + "," + Chr(34) + "contentCheckOk" + Chr(34) + ":true," + Chr(34) + "racyCheckOk" + Chr(34) + ":true", "player")
        if r.error <> "" then return { error: r.error }
        out = Nu_Playback(r.json)
        if out.url <> ""
            ' Music makes its own list.
            if p.sound = true then return out
            return NuT_Light(out, p)
        end if
        if not out.bot
            if out.error = "" then out.error = L("Este video no se puede ver aquí.")
            return out
        end if
        ' An old visitor id asks for a sign-in too: try a new one before giving up.
        m.global.nutubeVisitor = ""
    end for
    NuT_Pause()
    return { error: NuT_Busy() }
end function

' The list of versions made ready before playing. The plain address stays as the
' way out when that isn't possible.
function NuT_Light(out as object, p as object) as object
    r = NuT_Shorter({ url: out.url, top: p.top, light: p.light, relay: p.relay })
    if r.error = "" then out.play = r.url
    return out
end function

' A shorter list, saved where the player can open it.
function NuT_Shorter(p as object) as object
    r = NuT_Fetch(p.url, { "User-Agent": Nu_Agent() }, "")
    if r.code <> 200 then return { error: NuT_Failed(r.code) }
    made = Nu_Versions(r.body, ToInt(p.top, 0), p.light = true)
    if made.count = 0 then return { error: L("Este video no se puede ver aquí.") }
    if p.relay <> invalid
        clock = CreateObject("roTimespan")
        while p.relay.port = 0 and clock.TotalMilliseconds() < 4000
            sleep(50)
        end while
        if p.relay.port > 0 then made.text = Nu_RelayText(made.text, p.relay.port)
    end if
    ' Two names in turn, so that the player never reads a list that is being replaced.
    m.global.nutubeFile = 1 - m.global.nutubeFile
    path = "tmp:/nutube" + m.global.nutubeFile.ToStr() + ".m3u8"
    if not WriteAsciiFile(path, made.text) then return { error: L("Este video no se puede ver aquí.") }
    return { url: path, error: "" }
end function

function NuT_Segments(p as object) as object
    t = CreateObject("roUrlTransfer")
    kinds = FormatJson(p.kinds)
    r = NuT_Fetch("https://sponsor.ajay.app/api/skipSegments/" + Nu_HashPrefix(p.id) + "?categories=" + t.Escape(kinds), { "User-Agent": "Mozilla/5.0 (Roku)" }, "")
    if r.code <> 200 then return { segments: [], error: "" }
    return { segments: Nu_Segments(ParseJson(r.body), p.id, p.kinds), error: "" }
end function

function NuT_Captions(p as object) as object
    r = NuT_Fetch(p.url + "&fmt=json3", { "User-Agent": Nu_Agent() }, "")
    if r.code <> 200 or r.body = "" then return { pages: {}, error: NuT_Failed(r.code) }
    return { pages: Nu_Captions(ParseJson(r.body)), error: "" }
end function

' ---- Topic pages ----

' Home without an account is a little of each topic, shown as they arrive.
function NuT_Topics(p as object) as object
    shelves = []
    problem = ""
    region = Nu_Region(Str_Of(p.region))
    if region = "" then region = Nu_Region(Str_Of(CreateObject("roDeviceInfo").GetCountryCode()))
    for each topic in Nu_Topics()
        if p.tab = "home" or p.tab = topic.id
            fields = Nu_Field("browseId", topic.page)
            if topic.params <> "" then fields = fields + "," + Nu_Field("params", topic.params)
            r = NuT_Ask("browse", fields, "web", region)
            if r.error <> "" then problem = r.error
            if p.tab = "home"
                found = Nu_Shelves(r.json, 2, 12)
                for each s in found
                    if Instr(1, s.t, topic.t) = 0 then s.t = topic.t + "  ·  " + s.t
                    shelves.Push(s)
                end for
                if found.Count() > 0 and topic.id <> "sports" then m.top.result = { kind: "tab", tab: p.tab, shelves: found, items: [], more: "", error: "", part: true }
            else
                shelves = Nu_Shelves(r.json, 14, 40)
            end if
        end if
    end for
    if shelves.Count() > 0 then problem = ""
    ' A topic with a single row is shown as a page of cards.
    if p.tab <> "home" and shelves.Count() = 1 then return { tab: p.tab, shelves: [], items: shelves[0].items, more: "", error: problem }
    return { tab: p.tab, shelves: shelves, items: [], more: "", error: problem }
end function

function NuT_Details(p as object) as object
    r = NuT_Ask("next", Nu_Field("videoId", p.id), "web")
    out = Nu_Details(r.json)
    out.error = r.error
    return out
end function

' Goes on until the player stops it.
function NuT_Chat(p as object) as object
    token = p.token
    misses = 0
    while token <> "" and misses < 3
        r = NuT_Ask("live_chat/get_live_chat", Nu_Field("continuation", token), "web")
        pause = 8000
        if r.error = ""
            part = Nu_ChatPart(r.json)
            token = part.more
            pause = part.wait
            misses = 0
            if part.lines.Count() > 0 then m.top.result = { kind: "chat", lines: part.lines, error: "" }
        else
            misses = misses + 1
        end if
        r = invalid
        sleep(pause)
    end while
    return { lines: [], over: true, error: "" }
end function

' ---- The account ----

function NuT_TvAgent() as string
    return "Mozilla/5.0 (ChromiumStylePlatform) Cobalt/25.lts.30.1034943-gold (unlike Gecko), Unknown_TV_Unknown_0/Unknown (Unknown, Unknown)"
end function

function NuT_Post(address as string, values as object) as object
    r = NuT_Fetch("https://www.youtube.com/o/oauth2/" + address, { "User-Agent": NuT_TvAgent(), "Content-Type": "application/json" }, FormatJson(values), true)
    data = ParseJson(r.body)
    if not Nu_Obj(data) then data = {}
    return data
end function

' Shows a code, then waits until it has been entered on a phone. Closing the
' panel stops this task.
function NuT_SignIn(p as object) as object
    headers = { "User-Agent": NuT_TvAgent(), "Accept-Language": "en-US" }
    page = NuT_Fetch("https://www.youtube.com/tv", headers, "")
    if page.code <> 200 then return { error: NuT_Failed(page.code) }
    script = NuA_Script(page.body)
    ids = invalid
    if script <> ""
        r = NuT_Fetch("https://www.youtube.com" + script, headers, "")
        if r.code <> 200 then return { error: NuT_Failed(r.code) }
        ids = NuA_Ids(r.body)
    end if
    if ids = invalid then return { error: L("YouTube cambió su inicio de sesión. NuTube necesita una actualización.") }
    uuid = CreateObject("roDeviceInfo").GetRandomUUID()
    code = NuT_Post("device/code", { client_id: ids.id, device_id: uuid, model_name: "ytlr::", scope: "http://gdata.youtube.com https://www.googleapis.com/auth/youtube-paid-content" })
    if Str_Of(code.device_code) = "" or Str_Of(code.user_code) = "" then return { error: L("YouTube no dio un código. Intenta de nuevo.") }
    url = Str_Of(code.verification_url)
    if url = "" then url = "https://www.google.com/device"
    expires = ToInt(code.expires_in, 1800)
    m.top.result = { kind: "code", code: code.user_code, url: url, expires: expires, error: "" }
    pause = ToInt(code.interval, 5)
    if pause < 5 then pause = 5
    clock = CreateObject("roTimespan")
    while clock.TotalSeconds() < expires
        sleep(pause * 1000)
        r = NuT_Post("token", { client_id: ids.id, client_secret: ids.secret, code: code.device_code, grant_type: "http://oauth.net/grant_type/device/1.0" })
        problem = Str_Of(r.error)
        if Str_Of(r.access_token) <> "" and Str_Of(r.refresh_token) <> ""
            acc = { id: ids.id, secret: ids.secret, refresh: r.refresh_token, access: r.access_token, until: NuT_Now() + ToInt(r.expires_in, 3600), name: "", pic: "", key: CreateObject("roDeviceInfo").GetRandomUUID() }
            if not NuA_Add(p.pid, acc) then return { error: L("No se pudo guardar la cuenta.") }
            p.key = acc.key
            q = Chr(34)
            who = NuT_AskOwn(p, "account/accounts_list", q + "accountReadMask" + q + ":{" + q + "returnOwner" + q + ":true}")
            found = NuA_Name(who.json)
            acc = NuA_Get(p.pid)
            if acc <> invalid and Str_Of(acc.key) = p.key
                acc.name = found.name
                acc.pic = found.pic
                NuA_Save(p.pid, acc)
            end if
            return { ok: true, name: found.name, error: "" }
        else if problem = "slow_down"
            pause = pause + 5
        else if problem = "expired_token"
            exit while
        else if problem = "access_denied"
            return { error: L("Se rechazó el inicio de sesión.") }
        else if problem <> "" and problem <> "authorization_pending"
            return { error: L("YouTube no aceptó el inicio de sesión. Intenta de nuevo.") }
        end if
    end while
    return { error: L("El código expiró. Pide uno nuevo para intentarlo otra vez.") }
end function

' A new access token. Only YouTube refusing the sign-in ends it, never a lost connection.
function NuT_Renew(pid as string, key as string) as object
    acc = NuA_Get(pid)
    if acc = invalid then return { token: "", ended: true }
    if Str_Of(acc.key) <> key then return { token: "", ended: false }
    r = NuT_Post("token", { client_id: acc.id, client_secret: acc.secret, refresh_token: acc.refresh, grant_type: "refresh_token" })
    now = NuA_Get(pid)
    ' Signed out, or in as someone else, while waiting.
    if now = invalid then return { token: "", ended: true }
    if Str_Of(now.key) <> key then return { token: "", ended: false }
    if Str_Of(r.access_token) <> ""
        now.access = r.access_token
        now.until = NuT_Now() + ToInt(r.expires_in, 3600)
        NuA_Save(pid, now)
        return { token: now.access, ended: false }
    end if
    if Str_Of(r.error) <> "invalid_grant" then return { token: "", ended: false }
    NuA_End(pid, key)
    return { token: "", ended: true }
end function

' Asks as YouTube's TV app, with the account. The visitor id everything else uses
' stays out of it, so that what's watched here can't be tied to the account by it.
function NuT_AskOwn(p as object, endpoint as string, fields as string) as object
    pid = p.pid
    key = Str_Of(p.key)
    bad = { json: invalid, error: L("No se pudo conectar con YouTube."), signedOut: false }
    if m.global.nutubePause > NuT_Now()
        bad.error = NuT_Busy()
        return bad
    end if
    acc = NuA_Get(pid)
    got = { token: "", ended: acc = invalid }
    ' Only for the sign-in that asked.
    if acc <> invalid and Str_Of(acc.key) = key
        if ToInt(acc.until, 0) - 300 > NuT_Now() then got.token = acc.access else got = NuT_Renew(pid, key)
    end if
    for attempt = 0 to 1
        if got.token = ""
            bad.signedOut = got.ended
            if got.ended then bad.error = L("YouTube cerró tu sesión. Inicia sesión de nuevo para ver tus páginas.")
            return bad
        end if
        if NuA_KeyOf(pid) <> key then return bad
        headers = { "User-Agent": NuT_TvAgent(), "Content-Type": "application/json", "X-Youtube-Client-Name": "7", "X-Youtube-Client-Version": Nu_TvVersion(), "Authorization": "Bearer " + got.token }
        r = NuT_Fetch("https://www.youtube.com/youtubei/v1/" + endpoint + "?prettyPrint=false", headers, Nu_Body(fields, "tv", ""))
        if r.code <> 401 or attempt = 1 then exit for
        got = NuT_Renew(pid, key)
    end for
    if r.code = 429
        NuT_Pause()
        bad.error = NuT_Busy()
        return bad
    end if
    if r.code <> 200
        bad.error = NuT_Failed(r.code)
        return bad
    end if
    data = ParseJson(r.body)
    if not Nu_Obj(data)
        bad.error = L("No se pudo leer la respuesta de YouTube.")
        return bad
    end if
    return { json: data, error: "", signedOut: false }
end function

function NuT_Own(p as object) as object
    pages = { home: "default", subscriptions: "FEsubscriptions", history: "FEhistory", playlists: "FEplaylist_aggregation" }
    r = NuT_AskOwn(p, "browse", Nu_Field("browseId", pages[p.tab]))
    out = NuA_Page(r.json, 100)
    out.tab = p.tab
    ' Elsewhere that menu has other entries, such as removing from the history.
    if p.tab <> "home"
        for each it in out.items
            it.Delete("menu")
        end for
        for each s in out.shelves
            for each it in s.items
                it.Delete("menu")
            end for
        end for
    end if
    out.more = NuA_Next(r.json)
    out.error = r.error
    out.signedOut = r.signedOut
    if r.error <> "" then return out
    if p.tab = "subscriptions"
        out.channels = NuA_Channels(r.json)
        NuT_Subs(Str_Of(p.key), out.channels)
    else if p.tab = "playlists"
        later = false
        lists = []
        for each it in out.items
            if it.kind = "playlist" then lists.Push(it)
            if it.id = "WL" then later = true
        end for
        if not later
            wl = Nu_Item("playlist", "WL", L("Ver más tarde"))
            wl.own = true
            lists.Unshift(wl)
        end if
        out.items = lists
    end if
    return out
end function

sub NuT_Subs(key as string, channels as object)
    ids = key + "|"
    for each c in channels
        ids = ids + c.id + "|"
    end for
    m.global.nutubeSubs = ids
end sub

function NuT_OwnMore(p as object) as object
    r = NuT_AskOwn(p, "browse", Nu_Field("continuation", p.token))
    out = NuA_Page(r.json, 100)
    out.more = NuA_Next(r.json)
    out.from = "browse"
    out.error = r.error
    out.signedOut = r.signedOut
    return out
end function

sub NuT_Saved(p as object, list as string, has as boolean)
    if list <> "" then m.global.nutubeSaved = NuA_Remember(m.global.nutubeSaved, Str_Of(p.key), list, Str_Of(p.id), has, NuT_Now())
end sub

' What the account can do with a video, channel or playlist.
function NuT_Do(p as object) as object
    q = Chr(34)
    target = q + "target" + q + ":{" + Nu_Field("videoId", Str_Of(p.id)) + "}"
    channel = q + "channelIds" + q + ":[" + FormatJson(Str_Of(p.id)) + "]"
    videos = q + "videoIds" + q + ":[" + FormatJson(Str_Of(p.id)) + "]"
    if p.act = "channelof"
        r = NuT_Ask("next", Nu_Field("videoId", Str_Of(p.id)), "web")
        ci = Nu_OwnerOf(r.json)
        if r.error = "" and ci = "" then r.error = L("No se encontró nada.")
        return { act: p.act, id: p.id, ci: ci, error: r.error, signedOut: false }
    end if
    if p.act = "mine"
        ' Whether the account likes the video. Only asked when its details are opened.
        r = NuT_AskOwn(p, "next", Nu_Field("videoId", Str_Of(p.id)))
        return { act: p.act, id: p.id, mine: Str_Of(Nu_Find(r.json, "likeStatus")), error: r.error, signedOut: r.signedOut }
    end if
    if p.act = "commentlike" and Str_Of(p.token) <> ""
        r = NuT_AskOwn(p, "comment/perform_comment_action", q + "actions" + q + ":[" + FormatJson(p.token) + "]")
    else if p.act = "like" or p.act = "dislike" or p.act = "removelike"
        r = NuT_AskOwn(p, "like/" + p.act, target)
    else if p.act = "subscribe" or p.act = "unsubscribe"
        r = NuT_AskOwn(p, "subscription/" + p.act, channel)
        if r.error = "" and NuA_SubsKnown(m.global.nutubeSubs, Str_Of(p.key))
            rest = m.global.nutubeSubs.Replace("|" + p.id + "|", "|")
            if p.act = "subscribe" then rest = rest + p.id + "|"
            m.global.nutubeSubs = rest
        end if
    else if p.act = "subs"
        r = NuT_AskOwn(p, "browse", Nu_Field("browseId", "FEsubscriptions"))
        if r.error = "" then NuT_Subs(Str_Of(p.key), NuA_Channels(r.json))
    else if p.act = "lists"
        r = NuT_AskOwn(p, "playlist/get_add_to_playlist", videos)
        return { act: p.act, id: p.id, lists: NuA_Corrected(NuA_Lists(r.json), m.global.nutubeSaved, Str_Of(p.key), Str_Of(p.id), NuT_Now()), error: r.error, signedOut: r.signedOut }
    else if p.act = "notinterested"
        r = NuT_AskOwn(p, "get_panel", Nu_Field("panelId", "PAcontext_menu") + "," + Nu_Field("params", Str_Of(p.token)))
        if r.error = ""
            token = NuA_Unwanted(r.json)
            if token = "" then r.error = L("YouTube no deja quitar este video.") else r = NuT_AskOwn(p, "feedback", q + "feedbackTokens" + q + ":[" + FormatJson(token) + "]")
        end if
    else if p.act = "deletelist"
        r = NuT_AskOwn(p, "playlist/delete", Nu_Field("playlistId", Str_Of(p.id)))
    else if p.act = "newlist"
        r = NuT_AskOwn(p, "playlist/create", Nu_Field("title", p.title) + "," + videos)
        if r.error = "" then NuT_Saved(p, Str_Of(Nu_At(r.json, "playlistId")), true)
    else
        ' Skip: a video that's there already isn't added twice.
        if p.act = "add" then act = Nu_Field("action", "ACTION_ADD_VIDEO") + "," + Nu_Field("addedVideoId", p.id) + "," + Nu_Field("dedupeOption", "DEDUPE_OPTION_SKIP") else act = Nu_Field("action", "ACTION_REMOVE_VIDEO_BY_VIDEO_ID") + "," + Nu_Field("removedVideoId", p.id)
        r = NuT_AskOwn(p, "browse/edit_playlist", Nu_Field("playlistId", p.list) + "," + q + "actions" + q + ":[{" + act + "}]")
        if r.error = "" then NuT_Saved(p, Str_Of(p.list), p.act = "add")
    end if
    return { act: p.act, id: p.id, error: r.error, signedOut: r.signedOut }
end function
