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
        else if p.kind = "channel" or p.kind = "playlist"
            out = NuT_Browse(p)
        else if p.kind = "more"
            out = NuT_More(p)
        else if p.kind = "newest"
            out = NuT_Newest(p)
        else if p.kind = "related"
            r = NuT_Ask("next", Nu_Field("videoId", p.id), "web")
            out = { items: Nu_Related(r.json), error: r.error }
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
        Dbg_Log("nutube " + Str_Of(p.kind) + " " + Str_Of(e.message))
        out = { error: L("No se pudo leer la respuesta de YouTube.") }
    end try
    if out = invalid then out = { error: "" }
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

function NuT_Ask(endpoint as string, fields as string, client as string) as object
    if m.global.nutubePause > NuT_Now() then return { json: invalid, error: NuT_Busy() }
    visitor = m.global.nutubeVisitor
    headers = { "User-Agent": Nu_Agent(), "Content-Type": "application/json", "X-Youtube-Client-Name": "1", "X-Youtube-Client-Version": Nu_WebVersion() }
    if client = "player"
        headers["X-Youtube-Client-Name"] = "101"
        headers["X-Youtube-Client-Version"] = "1.02"
    end if
    if visitor <> "" then headers["X-Goog-Visitor-Id"] = visitor
    r = NuT_Fetch("https://www.youtube.com/youtubei/v1/" + endpoint + "?prettyPrint=false", headers, Nu_Body(fields, client, visitor))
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
function NuT_Fetch(url as string, headers as object, body as string) as object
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
    if code <> 200 then return { code: code, body: "" }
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

function NuT_Browse(p as object) as object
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
            if p.light = true then return NuT_Light(out)
            return out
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

function NuT_Light(out as object) as object
    r = NuT_Shorter({ url: out.url, id: "first" })
    if r.error = "" then out.play = r.url
    return out
end function

' The H.264-only list, saved where the player can open it.
function NuT_Shorter(p as object) as object
    r = NuT_Fetch(p.url, { "User-Agent": Nu_Agent() }, "")
    if r.code <> 200 then return { error: NuT_Failed(r.code) }
    made = Nu_H264(r.body)
    if made.count = 0 then return { error: L("Este video no se puede ver aquí.") }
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
