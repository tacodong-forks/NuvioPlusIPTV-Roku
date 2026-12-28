' uses: components/Util.brs components/I18n.brs components/Config.brs components/Store.brs components/OriginalLanguage.brs components/OriginalMeta.brs components/tasks/MetaTask.brs
' TMDB is made up: Http_FetchJson below answers from m.web and notes what was asked.
sub Main()
    m.ok = true
    m.top = { withComments: true }
    m.stIsTask = false
    m.web = {}
    show = { id: 7, name: "The Heist", original_name: "La casa", original_language: "es", overview: "In English", origin_country: ["ES"], production_countries: [], seasons: [{ season_number: 0 }, { season_number: 1 }]
        images: { logos: [{ file_path: "/en.png", iso_639_1: "en", iso_3166_1: "US", vote_average: 5 }] }
        translations: { translations: [{ iso_639_1: "es", iso_3166_1: "MX", data: { name: "La casa MX", overview: "Mx" } }, { iso_639_1: "es", iso_3166_1: "ES", data: { name: "La casa de papel", overview: "En español" } }] } }
    m.web["/tv/7?"] = show
    m.web["/tv/7/season/1?api_key=k&language=en-US"] = Season("Episode", "English text")
    m.web["/tv/7/season/1?api_key=k&language=es-ES"] = Season("Episodio", "")
    m.web["/tv/7/images"] = { logos: [{ file_path: "/es.svg", iso_639_1: "es", iso_3166_1: "ES", vote_average: 1 }] }
    St_SetPref("tmdbLanguage", "en-US")

    ' Off: the same requests and text as before
    r = Load("tv", "tmdb:7")
    details = "https://api.themoviedb.org/3/tv/7?api_key=k&language=en-US&append_to_response=images,external_ids,videos,credits,recommendations&include_image_language=en,en,null&include_video_language=en,en"
    seasons = " https://api.themoviedb.org/3/tv/7/season/0?api_key=k&language=en-US https://api.themoviedb.org/3/tv/7/season/1?api_key=k&language=en-US"
    Same("off: requests", m.asked.Join(" "), details + seasons)
    Same("off: text", Shown(r), "The Heist|In English|en.png|Episode 1/English text")
    names = []
    for each k in r
        if LCase(Left(k, 4)) = "orig" and LCase(k) <> "originallanguage" then names.Push(LCase(k) + "=" + r[k])
    end for
    Same("off: nothing added", names.Join(" "), "origtag=")

    ' On
    St_SetPref("origTitles", true)
    r = Load("tv", "tmdb:7")
    Same("on: text", Shown(r), "La casa de papel|En español|es.png|Episodio 1/English text")
    Same("on: name kept for finding streams", r.name, "The Heist")
    Same("on: key", r.origKey, "tv:7")
    Same("on: translations come with the details", m.asked[0], details.Replace("recommendations", "recommendations,translations"))
    Same("on: requests", m.asked.Count(), 6)
    m.top.withComments = false
    r = Load("tv", "tmdb:7")
    Same("on Home: no episodes", Shown(r), "La casa de papel|En español|es.png|Episode 1/English text")
    m.top.withComments = true
    r = Load("tv", "tmdb:7", false)
    Same("without TMDB images", r.logo = invalid, true)

    ' Limited to other languages, or switched back
    St_SetPref("origLangs", "ja, ko")
    r = Load("tv", "tmdb:7")
    Same("another language: text", Shown(r), "The Heist|In English|en.png|Episode 1/English text")
    Same("another language: no globe, no more requests", Str_Of(r.origKey) + m.asked.Count().ToStr(), "3")
    St_SetPref("origLangs", "es")
    tag = r.origTag
    St_SetPref("origBack", ["movie:7"])
    Same("a movie with the same number", Shown(Load("tv", "tmdb:7")), "La casa de papel|En español|es.png|Episodio 1/English text")
    St_SetPref("origBack", ["tv:7"])
    r = Load("tv", "tmdb:7")
    Same("switched back: text", Shown(r), "The Heist|In English|en.png|Episode 1/English text")
    Same("switched back: still has the globe", r.origKey, "tv:7")
    Same("switched back: told apart", r.origTag <> tag, true)

    ' Letters Roku can't draw: only the logo changes, and seasons aren't asked for twice
    St_SetPref("origLangs", "")
    St_SetPref("origBack", [])
    show.original_language = "ko"
    show.original_name = "종이의 집"
    show.origin_country = ["KR"]
    show.translations.translations = [{ iso_639_1: "ko", iso_3166_1: "KR", data: { name: "", overview: "한국어 줄거리" } }]
    m.web["/tv/7/images"] = { logos: [{ file_path: "/ko.png", iso_639_1: "ko", iso_3166_1: "KR", vote_average: 1 }] }
    r = Load("tv", "tmdb:7")
    Same("Korean: text", Shown(r), "The Heist|In English|ko.png|Episode 1/English text")
    Same("Korean: said so", r.origHidden, true)
    Same("Korean: requests", m.asked.Count(), 4)

    ' An English movie, for someone who reads Spanish: its logos already came
    m.web["/movie/8?"] = { id: 8, title: "Tiburón", original_title: "Jaws", original_language: "en", overview: "Un tiburón", production_countries: [{ iso_3166_1: "US" }]
        images: { logos: [{ file_path: "/es.png", iso_639_1: "es", vote_average: 9 }, { file_path: "/low.png", iso_639_1: "en", vote_average: 1 }, { file_path: "/top.png", iso_639_1: "en", vote_average: 2.5 }] } }
    St_SetPref("tmdbLanguage", "es-MX")
    r = Load("movie", "tmdb:8")
    Same("movie", Shown(r), "Jaws|Un tiburón|top.png|")
    Same("movie: one request", m.asked.Count(), 1)
    if m.ok then print "ALL PASSED"
end sub

function Season(name as string, text as string) as object
    return { episodes: [{ season_number: 1, episode_number: 1, name: name + " 1", overview: text }] }
end function

function Load(kind as string, id as string, artwork = true as boolean) as object
    m.asked = []
    merged = { id: id, kind: kind, imdb: "", origTag: Orig_Begin() }
    if kind = "tv" then merged.videos = [{ id: "a", season: 1, episode: 1, name: "Addon" }]
    Tmdb_Enrich(merged, { tmdbKey: "k", tmdbArtwork: artwork }, kind, id)
    return merged
end function

function Shown(r as object) as string
    title = Str_Of(r.origTitle)
    if title = "" then title = r.name
    logo = Str_Of(r.logo).Split("/")
    episode = ""
    if r.videos <> invalid then episode = r.videos[0].name + "/" + r.videos[0].overview
    return [title, r.description, logo[logo.Count() - 1], episode].Join("|")
end function

function Http_FetchJson(url as string, timeoutMs as integer) as dynamic
    m.asked.Push(url)
    for each part in m.web
        if Instr(1, url, "/3" + part) > 0 then return ParseJson(FormatJson(m.web[part]))
    end for
    return invalid
end function

function Http_FetchJsonAll(urls as object, timeoutMs as integer) as object
    out = []
    for each url in urls
        out.Push(Http_FetchJson(url, timeoutMs))
    end for
    return out
end function

sub Same(name as string, got as dynamic, want as dynamic)
    if got = want then return
    m.ok = false
    print "FAILED "; name; ": got "; got; ", want "; want
end sub
