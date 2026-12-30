' Everything Music asks the network for: YouTube Music's own pages, without an
' account. What it shares with NuTube comes from the task it extends.
sub init()
    m.top.functionName = "MuT_Run"
end sub

sub MuT_Run()
    p = m.top.params
    out = invalid
    try
        if p.kind = "home"
            out = MuT_Home()
        else if p.kind = "search"
            out = MuT_Search(p)
        else if p.kind = "suggest"
            r = MuT_Ask("music/get_search_suggestions", Nu_Field("input", p.query))
            out = { items: Mu_Suggestions(r.json), error: "" }
        else if p.kind = "more"
            r = MuT_Ask(p.from, Nu_Field("continuation", p.token))
            out = Mu_Rest(r.json)
            out.error = r.error
        else if p.kind = "artist"
            r = MuT_Ask("browse", Nu_Field("browseId", p.id))
            out = Mu_Artist(r.json)
            out.error = r.error
        else if p.kind = "album" or p.kind = "playlist"
            r = MuT_Ask("browse", Nu_Field("browseId", p.id))
            out = Mu_List(r.json)
            out.error = r.error
        else if p.kind = "radio"
            q = Chr(34)
            r = MuT_Ask("next", Nu_Field("videoId", p.id) + "," + Nu_Field("playlistId", "RDAMVM" + p.id) + "," + q + "isAudioOnly" + q + ":true")
            out = { items: Mu_Radio(r.json), error: r.error }
        else if p.kind = "sound"
            out = MuT_Sound(p)
        else if p.kind = "lyrics"
            out = MuT_Lyrics(p)
            out.id = p.id
        end if
    catch e
        Dbg_Log("music " + Str_Of(p.kind) + " " + Str_Of(e.message))
        out = { error: L("No se pudo leer la respuesta de YouTube.") }
    end try
    if out = invalid then out = { error: "" }
    if out.error = invalid then out.error = ""
    if type(out.items) <> "roArray" then out.items = []
    if type(out.shelves) <> "roArray" then out.shelves = []
    out.kind = p.kind
    m.top.result = out
end sub

function MuT_Ask(endpoint as string, fields as string) as object
    if m.global.nutubePause > NuT_Now() then return { json: invalid, error: NuT_Busy() }
    q = Chr(34)
    version = "1.20261201.01.00"
    visitor = m.global.nutubeVisitor
    headers = { "User-Agent": Nu_Agent(), "Content-Type": "application/json", "Origin": "https://music.youtube.com", "Referer": "https://music.youtube.com/", "X-Youtube-Client-Name": "67", "X-Youtube-Client-Version": version }
    who = "'clientName':'WEB_REMIX','clientVersion':'" + version + "','hl':'" + Nu_Lang() + "','gl':'US'"
    if visitor <> ""
        headers["X-Goog-Visitor-Id"] = visitor
        who = who + ",'visitorData':'" + visitor + "'"
    end if
    body = "{" + fields + ("," + "'context':{'client':{" + who + "}}}").Replace("'", q)
    r = NuT_Fetch("https://music.youtube.com/youtubei/v1/" + endpoint + "?prettyPrint=false", headers, body)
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

' Without an account YouTube Music's start page is short, so new releases and the
' charts go under it. Each part is shown as it arrives.
function MuT_Home() as object
    shelves = []
    seen = {}
    problem = ""
    more = ""
    for each step1 in ["FEmusic_home", "more", "FEmusic_new_releases", "FEmusic_charts"]
        r = invalid
        if step1 <> "more"
            r = MuT_Ask("browse", Nu_Field("browseId", step1))
        else if more <> ""
            r = MuT_Ask("browse", Nu_Field("continuation", more))
        end if
        if r <> invalid
            if r.error <> "" then problem = r.error
            if step1 = "FEmusic_home" then more = Mu_More(r.json)
            fresh = []
            for each s in Mu_Shelves(r.json)
                ' The same releases come under slightly different names.
                key = s.items[0].kind + s.items[0].id
                if not seen.DoesExist(key)
                    seen[key] = true
                    fresh.Push(s)
                    shelves.Push(s)
                end if
            end for
            if fresh.Count() > 0 and step1 <> "FEmusic_charts" then m.top.result = { kind: "home", shelves: fresh, items: [], error: "", part: true }
        end if
    end for
    if shelves.Count() > 0 then problem = ""
    return { shelves: shelves, error: problem }
end function

function MuT_Search(p as object) as object
    any = "AWoSEAUQAxAJEAQQChAOEBAQFRAR"
    filters = { songs: "EgWKAQII" + any, videos: "EgWKAQIQ" + any, albums: "EgWKAQIY" + any, artists: "EgWKAQIg" + any, playlists: "EgeKAQQoADgBahIQBRADEAkQBBAKEA4QEBAVEBE=" }
    fields = Nu_Field("query", p.query)
    if filters.DoesExist(p.tab) then fields = fields + "," + Nu_Field("params", filters[p.tab])
    r = MuT_Ask("search", fields)
    out = { items: [], more: "", error: r.error, from: "search" }
    if r.json = invalid then return out
    out.items = Mu_Items(r.json.contents)
    if filters.DoesExist(p.tab) then out.more = Mu_More(r.json.contents)
    return out
end function

' The address of a song's sound, without its picture, through the app: YouTube
' refuses the Roku's own player in some homes (NuTubeRelay.brs).
function MuT_Sound(p as object) as object
    r = NuT_Play({ id: p.id, top: 0, light: false, relay: invalid, sound: true })
    if r.error <> "" then return { id: p.id, error: r.error }
    if r.live = true then return { id: p.id, error: L("Los videos en vivo no se pueden escuchar en Música.") }
    list = NuT_Fetch(r.url, { "User-Agent": Nu_Agent() }, "")
    if list.code <> 200 then return { id: p.id, error: NuT_Failed(list.code) }
    url = Mu_Sound(list.body)
    if url = "" then return { id: p.id, error: L("Esta canción no se puede escuchar aquí.") }
    clock = CreateObject("roTimespan")
    while p.relay.port = 0 and clock.TotalMilliseconds() < 4000
        sleep(50)
    end while
    if p.relay.port > 0 then url = Nu_RelayText(url, p.relay.port)
    return { id: p.id, url: url, length: r.length, ci: r.channelId, error: "" }
end function

' A song's lyrics: LRCLIB's timed ones, else the text YouTube Music shows, else
' LRCLIB's text. Only the song's name and artist leave the Roku.
function MuT_Lyrics(p as object) as object
    title = MuL_Name(p.title)
    artist = MuL_Artist(p.artist)
    seconds = p.seconds
    failed = false
    pick = invalid
    for each query in ["track_name=" + title.EncodeUriComponent() + "&artist_name=" + artist.EncodeUriComponent(), "q=" + (title + " " + artist).Trim().EncodeUriComponent()]
        if pick = invalid
            r = Http_Request("GET", "https://lrclib.net/api/search?" + query, { "User-Agent": "NuvioIPTV-Roku" }, invalid, 8000)
            if r.code <> 200 then failed = true
            pick = MuL_Pick(r.json, title, seconds)
        end if
    end for
    if pick <> invalid and pick.timed
        out = MuL_Parse(pick.text, true)
        out.source = "LRCLIB"
        if out.status = "ready" then return out
        pick = invalid
    end if
    r = MuT_Ask("next", Nu_Field("videoId", p.id))
    id = MuL_PageId(r.json)
    if id <> ""
        r = MuT_Ask("browse", Nu_Field("browseId", id))
        shelf = Nu_Find(r.json, "musicDescriptionShelfRenderer")
        if Nu_Obj(shelf)
            out = MuL_Parse(Nu_Text(shelf.description), false)
            out.source = Nu_Text(shelf.footer)
            if out.source = "" then out.source = "YouTube Music"
            if out.status = "ready" then return out
        end if
    end if
    if r.error <> "" then failed = true
    if pick <> invalid
        out = MuL_Parse(pick.text, false)
        out.source = "LRCLIB"
        if out.status = "ready" then return out
    end if
    if failed then return { status: "failed" }
    return { status: "empty" }
end function
