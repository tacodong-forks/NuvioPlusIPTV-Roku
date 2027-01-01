' Public Music pages and signed-in library reads; NuTube owns TV authentication.
sub init()
    m.top.functionName = "MuT_Run"
end sub

sub MuT_Run()
    p = m.top.params
    out = invalid
    try
        if p.kind = "home"
            out = MuT_Home()
        else if p.kind = "discover" or p.kind = "curate"
            out = MuT_Curate(p)
        else if p.kind = "explore"
            out = MuT_Explore()
        else if p.kind = "mood"
            fields = Nu_Field("browseId", p.id)
            if p.params <> "" then fields += "," + Nu_Field("params", p.params)
            r = MuT_Ask("browse", fields)
            out = { shelves: Mu_Shelves(r.json), error: r.error }
            if out.shelves.Count() = 0 then out.items = Mu_Items(Nu_At(r.json, "contents"))
        else if p.kind = "accountdo"
            out = NuT_Do(p)
        else if p.kind = "own" or p.kind = "ownmore"
            out = MuT_Library(p)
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
        end if
    catch e
        if p.kind <> "own" and p.kind <> "ownmore" and p.kind <> "accountdo" and p.kind <> "curate" then Dbg_Log("music " + Str_Of(p.kind) + " " + Str_Of(e.message))
        out = { error: L("No se pudo leer la respuesta de YouTube.") }
        if p.kind = "lyrics" then out.status = "failed"
    end try
    if out = invalid then out = { error: "" }
    if out.error = invalid then out.error = ""
    if type(out.items) <> "roArray" then out.items = []
    if type(out.shelves) <> "roArray" then out.shelves = []
    out.kind = p.kind
    if p.kind = "lyrics" then out.id = p.id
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

' Keep Explore releases and charts out of Home.
function MuT_Home() as object
    shelves = []
    seen = {}
    problem = ""
    more = ""
    for each step1 in ["FEmusic_home", "more"]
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
            if fresh.Count() > 0 and step1 = "FEmusic_home" then m.top.result = { kind: "home", shelves: fresh, items: [], error: "", part: true }
        end if
    end for
    if shelves.Count() > 0 then problem = ""
    return { shelves: shelves, error: problem }
end function

function MuT_Curate(p as object) as object
    recent = Mu_SongsOf(p.recent)
    out = { shelves: [], error: "" }
    if p.kind = "curate" and Str_Of(p.key) <> ""
        liked = MuT_Library({ kind: "own", pid: p.pid, key: p.key, id: "VLLM", tab: "", expected: "song" })
        if liked.error = ""
            forgotten = Mu_Forgotten(liked.items, recent, CreateObject("roDateTime").AsSeconds(), 30)
            if forgotten.Count() > 0 then out.shelves.Push({ t: L("Favoritos olvidados"), items: forgotten })
        end if
    end if
    if recent.Count() = 0 then return out
    seeds = []
    for each it in recent
        if Nu_IndexOf(seeds, it.id) < 0 then seeds.Push(it)
        if seeds.Count() >= 2 then exit for
    end for
    radio = []
    artists = []
    for each seed in seeds
        r = MuT_Ask("next", Nu_Field("videoId", seed.id) + "," + Nu_Field("playlistId", "RDAMVM" + seed.id))
        songs = Mu_Radio(r.json)
        radio.Append(songs)
        if p.kind = "curate" and songs.Count() > 0
            mix = {}
            mix.Append(seed)
            mix.mix = true
            mix.kind = "mix"
            out.shelves.Push({ t: L("Tus mezclas diarias"), items: [mix] })
        end if
    end for
    if p.kind = "curate"
        picks = Mu_Curate(recent, radio, false)
        if picks.Count() > 0 then out.shelves.Unshift({ t: L("Selección rápida"), items: picks })
    else
        fresh = Mu_Curate(recent, radio, true)
        if fresh.Count() > 0 then out.shelves.Push({ t: L("Descubrimiento semanal"), items: fresh })
        heardArtists = {}
        for each it in recent
            if Str_Of(it.ai) <> "" then heardArtists[it.ai] = true
        end for
        for each it in fresh
            if Str_Of(it.ai) = "" or heardArtists.DoesExist(it.ai) then continue for
            heardArtists[it.ai] = true
            artists.Push(Mu_Item("artist", it.ai, it.a))
            if artists.Count() >= 10 then exit for
        end for
        releases = []
        looked = {}
        for each seed in recent
            artist = Str_Of(seed.ai)
            if artist = "" or looked.DoesExist(artist) then continue for
            looked[artist] = true
            r = MuT_Ask("browse", Nu_Field("browseId", artist))
            for each shelf in Mu_Shelves(r.json)
                for each it in shelf.items
                    if it.kind = "album" and Nu_IndexOf(releases, it.id) < 0 then releases.Push(it)
                    if releases.Count() >= 12 then exit for
                end for
                if releases.Count() >= 12 then exit for
            end for
            if looked.Count() >= 2 or releases.Count() >= 12 then exit for
        end for
        if releases.Count() > 0 then out.shelves.Push({ t: L("Radar de lanzamientos"), items: releases })
        if artists.Count() > 0 then out.shelves.Push({ t: L("También te pueden gustar"), items: artists })
    end if
    return out
end function

function MuT_Explore() as object
    r = MuT_Ask("browse", Nu_Field("browseId", "FEmusic_moods_and_genres"))
    shelves = Mu_Moods(r.json)
    if shelves.Count() > 0 then m.top.result = { kind: "explore", shelves: shelves, items: [], error: "", part: true }
    problem = r.error
    seen = {}
    for each id in ["FEmusic_new_releases_albums", "FEmusic_new_releases", "FEmusic_charts"]
        fields = Nu_Field("browseId", id)
        if id = "FEmusic_charts" then fields += "," + Nu_Field("params", "sgYPRkVtdXNpY19leHBsb3Jl")
        r = MuT_Ask("browse", fields)
        if problem = "" then problem = r.error
        for each row in Mu_Shelves(r.json)
            key = row.items[0].kind + row.items[0].id
            if seen.DoesExist(key) then continue for
            seen[key] = true
            shelves.Push(row)
        end for
    end for
    if shelves.Count() > 0 then problem = ""
    return { shelves: shelves, error: problem }
end function

function MuT_Library(p as object) as object
    if p.kind = "ownmore"
        fields = Nu_Field("continuation", p.token)
    else
        pages = { playlists: "FEmusic_liked_playlists", songs: "FEmusic_liked_videos", albums: "FEmusic_liked_albums", artists: "FEmusic_library_landing" }
        id = p.id
        if p.tab <> "" then id = pages[p.tab]
        fields = Nu_Field("browseId", id)
    end if
    if p.expected = "artist-detail" or p.expected = "album-detail"
        ' Public detail has the richer Music renderers. The card/list of saved
        ' collections is still tied to the account and never written out.
        if p.key = "" or NuA_KeyOf(p.pid) <> p.key then return { signedOut: true }
        r = MuT_Ask("browse", fields)
        if p.expected = "artist-detail"
            out = Mu_Artist(r.json)
            for each row in out.shelves
                for each it in row.items
                    if it.kind = "song" then it.own = true
                end for
            end for
        else if p.kind = "ownmore"
            out = Mu_Rest(r.json)
        else
            out = Mu_List(r.json)
        end if
        if out.items <> invalid
            for each it in out.items
                it.own = true
            end for
        end if
        out.error = r.error
        return out
    end if
    r = NuT_AskOwn(p, "browse", fields)
    out = Mu_TvMusicPage(r.json, p.expected)
    tokens = 0
    if out.more <> "" then tokens = 1
    Dbg_Log("music library tiles=" + out.tiles.ToStr() + " items=" + out.items.Count().ToStr() + " continuations=" + tokens.ToStr())
    out.error = r.error
    out.signedOut = r.signedOut
    if p.id = "VLLM" and p.tab = ""
        for each it in out.items
            it.liked = true
        end for
    else if p.expected = "playlist"
        out.items = Nu_Without(out.items, "VLLM")
    end if
    return out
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
    url = Mu_Sound(list.body, Str_Of(p.quality))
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
            pick = MuL_Pick(r.json, title, seconds, artist)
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
