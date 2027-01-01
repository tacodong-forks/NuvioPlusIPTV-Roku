sub init()
    m.top.functionName = "execute"
end sub

sub execute()
    if type(m.top.person) = "roAssociativeArray" and m.top.person.Count() > 0
        m.top.personResult = Person_Fetch(m.top.person)
        return
    end if
    if type(m.top.episodeComments) = "roAssociativeArray" and m.top.episodeComments.Count() > 0
        EpComments_Fetch(m.top.episodeComments)
        return
    end if
    kind = m.top.kind
    id = m.top.metaId
    iptvRef = ""
    if Vod_IsRef(id)
        iptvRef = id
        if Vod_Find(id).Count() = 0
            m.top.meta = { id: id, kind: kind, detailLoadFailed: true }
            return
        end if
        resolved = ""
        if m.top.withComments or m.top.match then resolved = Vod_Resolve(id, LCase(kind))
        if resolved = ""
            meta = Vod_Meta(id, LCase(kind), m.top.withComments)
            if Str_Of(meta.poster) = "" then meta.Delete("poster")
            m.top.meta = Str_CleanDeep(meta, true)
            return
        end if
        id = resolved
    end if
    origId = id
    if LCase(Left(id, 5)) = "tmdb:"
        key = Key_Tmdb(St_Integrations())
        if key <> ""
            media = "movie"
            if LCase(kind) <> "movie" then media = "tv"
            num = Mid(id, 6).Split(":")[0]
            ext = Http_FetchJson("https://api.themoviedb.org/3/" + media + "/" + num + "/external_ids?api_key=" + key, 8000)
            if type(ext) = "roAssociativeArray" and Left(Str_Of(ext.imdb_id), 2) = "tt" then id = ext.imdb_id
        end if
    end if
    urls = []
    for each entry in m.top.manifests
        if Addon_Supports(entry.manifest, "meta", kind, id)
            urls.Push(Addon_ResourceUrl(entry.base, "meta", kind, id))
        end if
    end for
    if Left(id, 2) = "tt" then urls.Push(Addon_ResourceUrl("https://v3-cinemeta.strem.io", "meta", kind, id))
    results = Http_FetchJsonAll(urls, 15000)
    merged = { id: id, kind: kind }
    loaded = false
    addonPoster = ""
    for each data in results
        if type(data) = "roAssociativeArray" and type(data.meta) = "roAssociativeArray"
            Meta_Merge(merged, data.meta)
            if addonPoster = "" then addonPoster = Str_Of(data.meta.poster)
            if data.meta.Count() > 0 then loaded = true
        end if
    end for
    imdb = Addon_ImdbId(merged.raw)
    if imdb = "" and Left(id, 2) = "tt" then imdb = id
    merged.imdb = imdb
    merged.Delete("raw")
    integ = St_Integrations()
    if integ.tmdbEnabled and Key_Tmdb(integ) <> ""
        if Tmdb_Enrich(merged, integ, kind, origId) then loaded = true
    end if
    if Str_Of(merged.logo) = "" then merged.logo = Img_Logo(merged.imdb)
    if Str_Of(merged.background) = "" then merged.background = Img_Background(merged.imdb)
    if Str_Of(merged.logo) <> "" then merged.logo = Img_Sized(Str_Of(merged.logo), "w500")
    if Str_Of(merged.background) <> "" then merged.background = Img_Sized(Str_Of(merged.background), "w1280")
    if Str_Of(merged.poster) <> "" then merged.poster = Img_Sized(Str_Of(merged.poster), "w500")
    if integ.mdbEnabled and Mdb_Ready(integ) and merged.imdb <> ""
        merged.ratings = Mdb_Ratings(integ, kind, merged.imdb)
    end if
    More_Source(merged, integ, kind)
    if IsStr(merged.name) and Str_HasForeign(merged.name)
        one = [{ id: id, kind: kind, title: merged.name, original: merged.name }]
        if Str_Of(merged.imdb) <> "" then one[0].id = merged.imdb
        Names_Translate(one)
        merged.name = one[0].title
    end if
    if iptvRef <> ""
        prefs = St_Get("iptvPrefs_" + Vod_Pid(), {})
        preferAddon = true
        if type(prefs) = "roAssociativeArray" then preferAddon = Bool_Of(prefs.on_demand_addon_posters, true)
        if preferAddon and addonPoster <> ""
            merged.poster = addonPoster
        else
            provider = Vod_Find(iptvRef)
            if provider.Count() > 0 then merged.poster = provider[0].logo
        end if
        merged.iptv = iptvRef
        Vod_Link(iptvRef, [Str_Of(merged.imdb), origId])
    end if
    merged.detailLoadFailed = not loaded
    merged = Str_CleanDeep(merged, true)
    m.top.meta = merged
    if m.top.withComments and Bool_Of(integ.traktComments, true) and Key_TraktId(integ) <> "" and Str_Of(merged.imdb) <> ""
        comments = Trakt_Comments(integ, kind, merged.imdb)
        if comments.Count() > 0 and Bool_Of(integ.traktTranslate, true) then Comments_Translate(comments)
        m.top.comments = Str_CleanDeep(comments)
    end if
end sub

function Tmdb_Enrich(merged as object, integ as object, kind as string, id as string) as boolean
    key = Key_Tmdb(integ)
    lang = Tmdb_Lang()
    lang2 = LCase(Left(lang, 2))
    media = "movie"
    if LCase(kind) <> "movie" then media = "tv"
    tmdbId = ""
    if LCase(Left(id, 5)) = "tmdb:"
        tmdbId = Mid(id, 6)
        cut = Instr(1, tmdbId, ":")
        if cut > 0 then tmdbId = Left(tmdbId, cut - 1)
    else if merged.imdb <> ""
        found = Http_FetchJson("https://api.themoviedb.org/3/find/" + merged.imdb + "?external_source=imdb_id&api_key=" + key, 10000)
        if type(found) = "roAssociativeArray"
            list = found.movie_results
            if media = "tv" then list = found.tv_results
            if type(list) = "roArray" and list.Count() > 0 then tmdbId = Str_Any(list[0].id)
            if tmdbId = "" and media = "movie" and type(found.tv_results) = "roArray" and found.tv_results.Count() > 0
                media = "tv"
                tmdbId = Str_Any(found.tv_results[0].id)
            end if
        end if
    end if
    if tmdbId = "" then return false
    url = "https://api.themoviedb.org/3/" + media + "/" + tmdbId + "?api_key=" + key + "&language=" + lang + "&append_to_response=images,external_ids,videos,credits,recommendations&include_image_language=" + lang2 + ",en,null&include_video_language=" + lang2 + ",en"
    d = Http_FetchJson(Ol_Url(url), 12000)
    if type(d) <> "roAssociativeArray" then return false
    title = Str_Of(d.title)
    if title = "" then title = Str_Of(d.name)
    if title <> "" and (Str_Glyphs(title, true).Trim() <> "" or Str_Glyphs(Str_Of(merged.name), true).Trim() = "") then merged.name = title
    if Str_Of(d.overview) <> "" then merged.description = d.overview
    if integ.tmdbArtwork
        if Str_Of(d.backdrop_path) <> "" then merged.background = "https://image.tmdb.org/t/p/w1280" + d.backdrop_path
        if Str_Of(d.poster_path) <> "" then merged.poster = "https://image.tmdb.org/t/p/w500" + d.poster_path
        logo = Tmdb_Logo(d.images, lang2)
        if logo <> "" then merged.logo = logo
    end if
    if type(d.genres) = "roArray" and d.genres.Count() > 0
        genres = []
        for each g in d.genres
            if genres.Count() < 3 and type(g) = "roAssociativeArray" then genres.Push(Str_Of(g.name))
        end for
        merged.genres = genres
    end if
    date = Str_Of(d.release_date)
    if date = "" then date = Str_Of(d.first_air_date)
    if date <> "" and Str_Of(merged.releaseInfo) = "" then merged.releaseInfo = Left(date, 4)
    runtime = ToInt(d.runtime, 0)
    if runtime = 0 and type(d.episode_run_time) = "roArray" and d.episode_run_time.Count() > 0 then runtime = ToInt(d.episode_run_time[0], 0)
    if runtime > 0 then merged.runtime = runtime.ToStr() + L(" min")
    if merged.imdb = "" and type(d.external_ids) = "roAssociativeArray" then merged.imdb = Str_Of(d.external_ids.imdb_id)
    merged.originalLanguage = Str_Of(d.original_language)
    Tmdb_Credits(merged, d, media)
    Tmdb_More(merged, d, media, key, lang)
    merged.tmdbId = tmdbId
    if type(d.videos) = "roAssociativeArray" and type(d.videos.results) = "roArray"
        local = []
        other = []
        region = UCase(Mid(lang, 4, 2))
        for each pass in [1, 2]
            for each kindWanted in ["Trailer", "Teaser"]
                for each v in d.videos.results
                    if type(v) = "roAssociativeArray" and LCase(Str_Of(v.site)) = "youtube" and Str_Of(v.type) = kindWanted and Str_Of(v.key) <> "" and LCase(Str_Of(v.iso_639_1)) = lang2 and lang2 <> "en"
                        sameRegion = region <> "" and UCase(Str_Of(v.iso_3166_1)) = region
                        if ((pass = 1 and sameRegion) or (pass = 2 and not sameRegion)) and local.Count() < 3 then local.Push(v.key)
                    end if
                end for
            end for
        end for
        for each kindWanted in ["Trailer", "Teaser"]
            for each v in d.videos.results
                if type(v) = "roAssociativeArray" and LCase(Str_Of(v.site)) = "youtube" and Str_Of(v.type) = kindWanted and Str_Of(v.key) <> ""
                    if LCase(Str_Of(v.iso_639_1)) = lang2 and lang2 <> "en"
                    else if other.Count() < 2
                        other.Push(v.key)
                    end if
                end if
            end for
        end for
        merged.trailerLocal = local
        if type(merged.trailerYt) <> "roArray" then merged.trailerYt = []
        for each k in other
            merged.trailerYt.Push(k)
        end for
    end if
    if media = "tv" and type(d.seasons) = "roArray"
        if type(merged.seasonPosters) <> "roAssociativeArray" then merged.seasonPosters = {}
        for each s in d.seasons
            if type(s) = "roAssociativeArray" and Str_Of(s.poster_path) <> ""
                k = "s" + ToInt(s.season_number, -1).ToStr()
                if not merged.seasonPosters.DoesExist(k) then merged.seasonPosters[k] = "https://image.tmdb.org/t/p/w342" + s.poster_path
            end if
        end for
    end if
    if media = "tv" then Tmdb_Episodes(merged, key, lang, tmdbId, d)
    Ol_Apply(merged, d, media, tmdbId, key, lang, integ.tmdbArtwork)
    return true
end function

sub Season_Posters(target as object, meta as object)
    found = {}
    extras = meta.app_extras
    if type(extras) = "roAssociativeArray"
        for each list in [extras.seasonPosters, extras.seasonPosterByNumber]
            if found.Count() = 0 and type(list) = "roAssociativeArray"
                for each k in list
                    n = ToInt(k.Trim(), -1)
                    if n.ToStr() <> k.Trim() then n = -1
                    if n >= 0 and Str_Of(list[k]).Trim() <> "" then found["s" + n.ToStr()] = Str_Of(list[k]).Trim()
                end for
            end if
        end for
        list = extras.seasonPosters
        if found.Count() = 0 and type(list) = "roArray" and list.Count() > 0
            numbers = Season_Numbers(meta.videos)
            positive = []
            for each n in numbers
                if n > 0 then positive.Push(n)
            end for
            order = []
            if numbers.Count() = list.Count()
                order = numbers
            else if positive.Count() = list.Count()
                order = positive
            else if positive.Count() > 0 and list.Count() = positive.Count() + 1 and Str_Of(list[0]) = ""
                order = [0]
                order.Append(positive)
            else
                for i = 1 to list.Count()
                    order.Push(i)
                end for
            end if
            for i = 0 to list.Count() - 1
                url = Str_Of(list[i]).Trim()
                if url <> "" then found["s" + order[i].ToStr()] = url
            end for
        end if
    end if
    if type(meta.videos) = "roArray"
        for each v in meta.videos
            if type(v) = "roAssociativeArray"
                url = Str_Of(v.seasonPoster).Trim()
                if url = "" then url = Str_Of(v.season_poster_path).Trim()
                k = "s" + ToInt(v.season, -1).ToStr()
                if url <> "" and not found.DoesExist(k) then found[k] = url
            end if
        end for
    end if
    if found.Count() = 0 then return
    if type(target.seasonPosters) <> "roAssociativeArray" then target.seasonPosters = {}
    for each k in found
        if not target.seasonPosters.DoesExist(k) then target.seasonPosters[k] = found[k]
    end for
end sub

function Season_Numbers(videos as dynamic) as object
    seen = {}
    out = []
    if type(videos) <> "roArray" then return out
    for each v in videos
        if type(v) = "roAssociativeArray"
            n = ToInt(v.season, -1)
            if n >= 0 and not seen.DoesExist(n.ToStr())
                seen[n.ToStr()] = true
                idx = out.Count()
                for i = 0 to out.Count() - 1
                    if n < out[i]
                        idx = i
                        exit for
                    end if
                end for
                out.Push(n)
                j = out.Count() - 1
                while j > idx
                    out[j] = out[j - 1]
                    j = j - 1
                end while
                out[idx] = n
            end if
        end if
    end for
    return out
end function

sub Tmdb_More(merged as object, d as object, media as string, key as string, lang as string)
    kind = "movie"
    if media = "tv" then kind = "series"
    more = []
    if type(d.recommendations) = "roAssociativeArray" and type(d.recommendations.results) = "roArray"
        for each r in d.recommendations.results
            if more.Count() >= 15 then exit for
            it = Tmdb_Card(r, kind)
            if it <> invalid then more.Push(it)
        end for
    end if
    if more.Count() > 0 then merged.moreLike = more
    col = d.belongs_to_collection
    if media = "movie" and type(col) = "roAssociativeArray" and Str_Any(col.id) <> ""
        c = Http_FetchJson("https://api.themoviedb.org/3/collection/" + Str_Any(col.id) + "?api_key=" + key + "&language=" + lang, 8000)
        if type(c) = "roAssociativeArray" and type(c.parts) = "roArray"
            parts = []
            for each r in c.parts
                if type(r) = "roAssociativeArray" and Str_Of(r.release_date) <> "" then parts.Push(r)
            end for
            parts.SortBy("release_date")
            items = []
            for each r in parts
                it = Tmdb_Card(r, "movie")
                if it <> invalid then items.Push(it)
            end for
            if items.Count() > 1
                name = Str_Of(c.name)
                if name = "" then name = Str_Of(col.name)
                merged.collection = { name: name, items: items }
            end if
        end if
    end if
    merged.companies = Tmdb_Orgs(d.production_companies)
    if media = "tv" then merged.networks = Tmdb_Orgs(d.networks)
end sub

sub More_Source(merged as object, integ as object, kind as string)
    source = Str_Of(St_Pref("moreSource"))
    imdb = Str_Of(merged.imdb)
    if Left(imdb, 2) <> "tt" or (source <> "trakt" and source <> "simkl") then return
    series = LCase(kind) <> "movie"
    more = []
    if source = "trakt" and Key_TraktId(integ) <> ""
        path = "movies"
        if series then path = "shows"
        h = { "trakt-api-version": "2", "trakt-api-key": Key_TraktId(integ) }
        list = Http_Request("GET", "https://api.trakt.tv/" + path + "/" + imdb + "/related?limit=15", h, invalid, 10000).json
        if type(list) = "roArray"
            for each r in list
                if type(r) = "roAssociativeArray" and type(r.ids) = "roAssociativeArray" and Left(Str_Of(r.ids.imdb), 2) = "tt"
                    more.Push(More_Card(Str_Of(r.ids.imdb), Str_Of(r.title), Str_Any(r.year), kind, ""))
                end if
            end for
        end if
    else if source = "simkl" and Key_SimklId(integ) <> ""
        q = "client_id=" + Key_SimklId(integ)
        found = Http_Request("GET", "https://api.simkl.com/search/id?imdb=" + imdb + "&" + q, {}, invalid, 10000).json
        sid = ""
        stype = "movies"
        if series then stype = "tv"
        if type(found) = "roArray" and found.Count() > 0 and type(found[0].ids) = "roAssociativeArray"
            sid = Str_Any(found[0].ids.simkl)
            if LCase(Str_Of(found[0]["type"])) = "anime" then stype = "anime"
        end if
        if sid <> ""
            d = Http_Request("GET", "https://api.simkl.com/" + stype + "/" + sid + "?extended=full&" + q, {}, invalid, 10000).json
            if type(d) = "roAssociativeArray" and type(d.users_recommendations) = "roArray"
                for each r in d.users_recommendations
                    if more.Count() >= 15 then exit for
                    if type(r) = "roAssociativeArray" and type(r.ids) = "roAssociativeArray" and Left(Str_Of(r.ids.imdb), 2) = "tt"
                        poster = ""
                        if Str_Of(r.poster) <> "" then poster = "https://simkl.in/posters/" + Str_Of(r.poster) + "_m.jpg"
                        more.Push(More_Card(Str_Of(r.ids.imdb), Str_Of(r.title), Str_Any(r.year), kind, poster))
                    end if
                end for
            end if
        end if
    end if
    if more.Count() > 0 then merged.moreLike = more
end sub

function More_Card(imdb as string, name as string, year as string, kind as string, poster as string) as object
    if poster = "" then poster = "https://images.metahub.space/poster/medium/" + imdb + "/img"
    k = "movie"
    if LCase(kind) <> "movie" then k = "series"
    return { id: imdb, kind: k, name: name, year: Left(year, 4), poster: poster, background: "https://images.metahub.space/background/medium/" + imdb + "/img" }
end function

function Tmdb_Card(r as dynamic, kind as string) as dynamic
    if type(r) <> "roAssociativeArray" or Str_Of(r.poster_path) = "" then return invalid
    name = Str_Of(r.title)
    if name = "" then name = Str_Of(r.name)
    date = Str_Of(r.release_date)
    if date = "" then date = Str_Of(r.first_air_date)
    back = ""
    if Str_Of(r.backdrop_path) <> "" then back = "https://image.tmdb.org/t/p/w1280" + r.backdrop_path
    return { id: "tmdb:" + Str_Any(r.id), kind: kind, name: name, year: Left(date, 4), poster: "https://image.tmdb.org/t/p/w342" + r.poster_path, background: back }
end function

function Tmdb_Orgs(list as dynamic) as object
    out = []
    if type(list) <> "roArray" then return out
    for each c in list
        if out.Count() >= 8 then exit for
        if type(c) = "roAssociativeArray" and Str_Of(c.name) <> ""
            logo = ""
            path = Str_Of(c.logo_path)
            if path <> "" then logo = "https://image.tmdb.org/t/p/w185" + path.Replace(".svg", ".png")
            out.Push({ id: Str_Any(c.id), name: Str_Of(c.name), logo: logo })
        end if
    end for
    return out
end function

function Tmdb_Logo(images as dynamic, lang2 as string) as string
    if type(images) <> "roAssociativeArray" or type(images.logos) <> "roArray" then return ""
    best = ""
    fallback = ""
    for each entry in images.logos
        if type(entry) = "roAssociativeArray" and IsStr(entry.file_path)
            code = Str_Of(entry.iso_639_1)
            if code = lang2 and best = "" then best = entry.file_path
            if code = "en" and fallback = "" then fallback = entry.file_path
            if fallback = "" and code = "" then fallback = entry.file_path
        end if
    end for
    if best = "" then best = fallback
    if best = "" then return ""
    return "https://image.tmdb.org/t/p/w500" + Left(best, Len(best) - 4) + ".png"
end function

sub Tmdb_Credits(merged as object, d as object, media as string)
    credits = d.credits
    if type(credits) <> "roAssociativeArray" then return
    cast = []
    if type(credits.cast) = "roArray"
        for each c in credits.cast
            if cast.Count() >= 16 then exit for
            if type(c) = "roAssociativeArray" and Str_Of(c.name) <> ""
                photo = ""
                if Str_Of(c.profile_path) <> "" then photo = "https://image.tmdb.org/t/p/w185" + c.profile_path
                cast.Push({ id: Str_Any(c.id), name: Str_Of(c.name), role: Str_Of(c.character), photo: photo })
            end if
        end for
    end if
    if cast.Count() > 0 then merged.cast = cast
    people = []
    if media = "tv" and type(d.created_by) = "roArray"
        for each c in d.created_by
            if type(c) = "roAssociativeArray" and people.Count() < 3 then people.Push(Str_Of(c.name))
        end for
        if people.Count() > 0 then merged.creators = people
    else if type(credits.crew) = "roArray"
        for each c in credits.crew
            if type(c) = "roAssociativeArray" and Str_Of(c.job) = "Director" and people.Count() < 3 then people.Push(Str_Of(c.name))
        end for
        if people.Count() > 0 then merged.directors = people
    end if
end sub

sub Tmdb_Episodes(merged as object, key as string, lang as string, tmdbId as string, show as object)
    numbers = []
    if type(show.seasons) = "roArray"
        for each s in show.seasons
            if type(s) = "roAssociativeArray"
                n = ToInt(s.season_number, -1)
                if n >= 0 and numbers.Count() < 12 then numbers.Push(n)
            end if
        end for
    end if
    if numbers.Count() = 0 then return
    urls = []
    for each n in numbers
        urls.Push("https://api.themoviedb.org/3/tv/" + tmdbId + "/season/" + n.ToStr() + "?api_key=" + key + "&language=" + lang)
    end for
    seasons = Http_FetchJsonAll(urls, 15000)
    byKey = {}
    built = []
    imdb = Str_Of(merged.imdb)
    for each sd in seasons
        if type(sd) = "roAssociativeArray" and type(sd.episodes) = "roArray"
            for each e in sd.episodes
                if type(e) = "roAssociativeArray"
                    sn = ToInt(e.season_number, 0)
                    en = ToInt(e.episode_number, 0)
                    still = ""
                    if Str_Of(e.still_path) <> "" then still = "https://image.tmdb.org/t/p/w780" + e.still_path
                    rating = ""
                    if ToInt(e.vote_count, 0) > 0 then rating = Rating_Text(e.vote_average)
                    info = { name: Str_Of(e.name), overview: Str_Of(e.overview), thumbnail: still, released: Str_Of(e.air_date), runtime: ToInt(e.runtime, 0), rating: rating }
                    byKey["s" + sn.ToStr() + "e" + en.ToStr()] = info
                    if imdb <> "" then built.Push({ id: imdb + ":" + sn.ToStr() + ":" + en.ToStr(), season: sn, episode: en, name: info.name, title: "", overview: info.overview, description: "", released: info.released, thumbnail: still, runtime: info.runtime, rating: rating, ratingSrc: "TMDB" })
                end if
            end for
        end if
    end for
    if type(merged.videos) = "roArray" and merged.videos.Count() > 0
        for each v in merged.videos
            k = "s" + ToInt(v.season, -1).ToStr() + "e" + ToInt(v.episode, -1).ToStr()
            info = byKey[k]
            if info <> invalid
                if info.name <> "" then v.name = info.name
                if info.overview <> "" then v.overview = info.overview
                if info.thumbnail <> "" then v.thumbnail = info.thumbnail
                if info.runtime > 0 then v.runtime = info.runtime
                if Str_Of(v.released) = "" then v.released = info.released
                if Rating_Text(v.rating) = "" and info.rating <> ""
                    v.rating = info.rating
                    v.ratingSrc = "TMDB"
                end if
            end if
        end for
    else if built.Count() > 0
        merged.videos = built
    end if
end sub

function Mdb_Ratings(integ as object, kind as string, imdb as string) as object
    media = "movie"
    if LCase(kind) <> "movie" then media = "show"
    path = "/imdb/" + media + "/" + imdb
    data = Mdb_Get(path, integ, 10000, path + "/").json
    if type(data) <> "roAssociativeArray" then return []
    return Mdb_Row(data.ratings, integ.mdbShow)
end function

sub Meta_Merge(target as object, meta as object)
    if target.raw = invalid then target.raw = meta
    if Addon_ImdbId(target.raw) = "" and Addon_ImdbId(meta) <> "" then target.raw = meta
    fields = ["name", "description", "poster", "background", "logo", "releaseInfo", "runtime", "imdbRating"]
    for each f in fields
        current = Str_Any(target[f])
        incoming = Str_Any(meta[f])
        if incoming <> ""
            if current = "" or (f = "name" and Str_Glyphs(current, true).Trim() = "" and Str_Glyphs(incoming, true).Trim() <> "") then target[f] = incoming
        end if
    end for
    if target.genres = invalid and type(meta.genres) = "roArray" and meta.genres.Count() > 0
        genres = []
        for each g in meta.genres
            if IsStr(g) and genres.Count() < 3 then genres.Push(g)
        end for
        target.genres = genres
    end if
    if target.cast = invalid and type(meta.cast) = "roArray" and meta.cast.Count() > 0
        cast = []
        for each c in meta.cast
            if IsStr(c) and cast.Count() < 16 then cast.Push({ name: c, role: "", photo: "" })
        end for
        if cast.Count() > 0 then target.cast = cast
    end if
    if target.directors = invalid and type(meta.director) = "roArray" and meta.director.Count() > 0
        people = []
        for each c in meta.director
            if IsStr(c) and people.Count() < 3 then people.Push(c)
        end for
        if people.Count() > 0 then target.directors = people
    end if
    if target.videos = invalid and type(meta.videos) = "roArray" and meta.videos.Count() > 0
        videos = []
        for each v in meta.videos
            if type(v) = "roAssociativeArray" and IsStr(v.id)
                videos.Push({
                    id: v.id
                    season: v.season
                    episode: v.episode
                    name: Str_Of(v.name)
                    title: Str_Of(v.title)
                    overview: Str_Of(v.overview)
                    description: Str_Of(v.description)
                    released: Str_Of(v.released)
                    thumbnail: Str_Of(v.thumbnail)
                    rating: Rating_Text(v.rating)
                    ratingSrc: "IMDb"
                })
            end if
        end for
        target.videos = videos
    end if
    if type(target.trailerYt) <> "roArray" then target.trailerYt = []
    if type(target.trailerUrls) <> "roArray" then target.trailerUrls = []
    for each list in [meta.trailers, meta.trailerStreams]
        if type(list) = "roArray"
            for each t in list
                if type(t) = "roAssociativeArray"
                    yt = Str_Of(t.ytId)
                    if yt = "" then yt = Str_Of(t.source)
                    url = Str_Of(t.url)
                    if url <> "" and Instr(1, url, "youtu") = 0 and target.trailerUrls.Count() < 3
                        target.trailerUrls.Push(url)
                    else if url <> "" and yt = ""
                        yt = url
                    end if
                    if yt <> "" and target.trailerYt.Count() < 3 then target.trailerYt.Push(yt)
                end if
            end for
        end if
    end for
    Season_Posters(target, meta)
    hints = meta.behaviorHints
    if type(hints) = "roAssociativeArray" and target.defaultVideoId = invalid
        if IsStr(hints.defaultVideoId) then target.defaultVideoId = hints.defaultVideoId
    end if
end sub

function Trakt_Comments(integ as object, kind as string, imdb as string) as object
    media = "movies"
    if LCase(kind) <> "movie" then media = "shows"
    headers = { "trakt-api-version": "2", "trakt-api-key": Key_TraktId(integ) }
    r = Http_Request("GET", "https://api.trakt.tv/" + media + "/" + imdb + "/comments/likes?limit=20", headers, invalid, 10000)
    return Comments_Parse(r.json)
end function

function Comments_Parse(raw as dynamic) as object
    out = []
    if type(raw) <> "roArray" then return out
    for each c in raw
        if type(c) = "roAssociativeArray"
            text = Str_Of(c.comment).Trim()
            if text <> ""
                user = ""
                if type(c.user) = "roAssociativeArray"
                    user = Str_Of(c.user.name)
                    if user = "" then user = Str_Of(c.user.username)
                end if
                if user = "" then user = "Trakt"
                rating = 0
                if type(c.user_stats) = "roAssociativeArray" then rating = ToInt(c.user_stats.rating, 0)
                out.Push({ id: Str_Any(c.id), user: user, text: text, spoiler: Bool_Of(c.spoiler, false) or Instr(1, LCase(text), "[spoiler]") > 0, review: Bool_Of(c.review, false), likes: ToInt(c.likes, 0), rating: rating, date: Left(Str_Of(c.created_at), 10) })
            end if
        end if
    end for
    return out
end function

function Comments_Lang() as string
    ui = ""
    if m.global <> invalid and m.global.hasField("uiLang") then ui = LCase(Str_Of(m.global.uiLang))
    if ui = "" or ui = "auto" then ui = LCase(Left(CreateObject("roDeviceInfo").GetCurrentLocale(), 2))
    if ui = "" then ui = "en"
    return Left(ui, 2)
end function

sub Comments_Translate(list as object)
    lang = Comments_Lang()
    port = CreateObject("roMessagePort")
    jobs = {}
    failed = []
    for i = 0 to list.Count() - 1
        if i >= 12 then exit for
        c = list[i]
        t = CreateObject("roUrlTransfer")
        t.SetUrl("https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl=" + lang + "&dt=t")
        t.SetPort(port)
        t.SetCertificatesFile("common:/certs/ca-bundle.crt")
        t.AddHeader("Content-Type", "application/x-www-form-urlencoded;charset=UTF-8")
        t.AddHeader("User-Agent", "Mozilla/5.0")
        if t.AsyncPostFromString("q=" + Left(Str_Of(c.text), 1800).EncodeUriComponent())
            jobs[Stri(t.GetIdentity()).Trim()] = { t: t, index: i }
        end if
    end for
    clock = CreateObject("roTimespan")
    while jobs.Count() > 0 and clock.TotalMilliseconds() < 9000
        msg = wait(500, port)
        if type(msg) = "roUrlEvent"
            key = Stri(msg.GetSourceIdentity()).Trim()
            job = jobs[key]
            if job <> invalid
                jobs.Delete(key)
                if msg.GetResponseCode() <> 200
                    failed.Push(job.index)
                else
                    data = ParseJson(msg.GetString())
                    if type(data) = "roArray" and data.Count() > 2 and type(data[0]) = "roArray"
                        source = LCase(Left(Str_Of(data[2]), 2))
                        if source <> "" and source <> lang
                            out = ""
                            for each seg in data[0]
                                if type(seg) = "roArray" and seg.Count() > 0 and IsStr(seg[0]) then out = out + seg[0]
                            end for
                            if out.Trim() <> ""
                                c = list[job.index]
                                c.original = c.text
                                c.text = out.Trim()
                                c.translated = true
                            end if
                        end if
                    end if
                end if
            end if
        end if
    end while
    for each key in jobs
        jobs[key].t.AsyncCancel()
        failed.Push(jobs[key].index)
    end for
    if failed.Count() > 0 then Comments_Fallback(list, failed, lang)
end sub

sub Comments_Fallback(list as object, failed as object, lang as string)
    port = CreateObject("roMessagePort")
    jobs = {}
    for each index in failed
        c = list[index]
        t = CreateObject("roUrlTransfer")
        t.SetUrl("https://clients5.google.com/translate_a/t?client=dict-chrome-ex&sl=auto&tl=" + lang + "&q=" + Left(Str_Of(c.text), 1500).EncodeUriComponent())
        t.SetPort(port)
        t.SetCertificatesFile("common:/certs/ca-bundle.crt")
        t.AddHeader("User-Agent", "Mozilla/5.0")
        if t.AsyncGetToString() then jobs[Stri(t.GetIdentity()).Trim()] = { t: t, index: index }
    end for
    clock = CreateObject("roTimespan")
    while jobs.Count() > 0 and clock.TotalMilliseconds() < 6000
        msg = wait(500, port)
        if type(msg) = "roUrlEvent"
            key = Stri(msg.GetSourceIdentity()).Trim()
            job = jobs[key]
            if job <> invalid
                jobs.Delete(key)
                data = invalid
                if msg.GetResponseCode() = 200 then data = ParseJson(msg.GetString())
                text = ""
                source = ""
                if type(data) = "roArray" and data.Count() > 0
                    first = data[0]
                    if IsStr(first)
                        text = first
                    else if type(first) = "roArray" and first.Count() > 0 and IsStr(first[0])
                        text = first[0]
                        if first.Count() > 1 then source = LCase(Left(Str_Of(first[1]), 2))
                    end if
                end if
                if text.Trim() <> "" and source <> lang
                    c = list[job.index]
                    if text.Trim() <> Str_Of(c.text).Trim()
                        c.original = c.text
                        c.text = text.Trim()
                        c.translated = true
                    end if
                end if
            end if
        end if
    end while
    for each key in jobs
        jobs[key].t.AsyncCancel()
    end for
end sub

sub EpComments_Fetch(ep as object)
    integ = St_Integrations()
    headers = { "trakt-api-version": "2", "trakt-api-key": Key_TraktId(integ) }
    page = ToInt(ep.page, 1)
    path = "/movies/"
    if ep.kind <> "movie" then path = "/shows/"
    path = path + Str_Of(ep.imdb).EncodeUriComponent()
    if ToInt(ep.episode, 0) > 0 then path = path + "/seasons/" + ToInt(ep.season, 0).ToStr() + "/episodes/" + ToInt(ep.episode, 0).ToStr()
    response = Http_Request("GET", "https://api.trakt.tv" + path + "/comments/likes?limit=20&page=" + page.ToStr(), headers, invalid, 10000)
    if response.code = 404
        m.top.episodeCommentsResult = { list: [], failed: false, more: false }
        return
    end if
    failed = response.code <> 200 or type(response.json) <> "roArray"
    comments = Comments_Parse(response.json)
    total = page
    if type(response.headers) = "roAssociativeArray"
        for each k in response.headers
            if LCase(k) = "x-pagination-page-count" then total = ToInt(response.headers[k], page)
        end for
    end if
    if comments.Count() > 0 and Bool_Of(integ.traktTranslate, true) then Comments_Translate(comments)
    m.top.episodeCommentsResult = { list: Str_CleanDeep(comments), failed: failed, more: not failed and page < total }

end sub

function Person_Fetch(person as object) as object
    key = Key_Tmdb(St_Integrations())
    if key = "" then return { failed: true }
    query = "?api_key=" + key + "&language=" + Tmdb_Lang()
    api = "https://api.themoviedb.org/3"
    id = ToInt(person.id, 0)
    if id <= 0
        data = Http_FetchJson(api + "/search/person" + query + "&query=" + Str_Of(person.name).EncodeUriComponent(), 10000)
        if type(data) <> "roAssociativeArray" or type(data.results) <> "roArray" then return { failed: true }
        for each hit in data.results
            if LCase(Str_Of(hit.name)) = LCase(Str_Of(person.name))
                id = ToInt(hit.id, 0)
                exit for
            end if
        end for
    end if
    if id <= 0 then return { failed: true }
    data = Http_FetchJson(api + "/person/" + id.ToStr() + query + "&append_to_response=combined_credits", 12000)
    if type(data) <> "roAssociativeArray" or ToInt(data.id, 0) <= 0 then return { failed: true }
    credits = data.combined_credits
    if type(credits) <> "roAssociativeArray" then credits = {}
    credits = Person_Credits(credits, Str_Of(data.known_for_department))
    movies = false
    series = false
    for each credit in credits
        if credit.kind = "movie" then movies = true else series = true
    end for
    photo = Str_Of(data.profile_path)
    if photo <> "" then photo = "https://image.tmdb.org/t/p/w342" + photo
    return Str_CleanDeep({ name: Str_Of(data.name), photo: photo, bio: Str_Of(data.biography), bioPages: Person_BioPages(Str_Of(data.biography)), born: Str_Of(data.birthday), died: Str_Of(data.deathday), credits: credits, hasMovies: movies, hasSeries: series })
end function
