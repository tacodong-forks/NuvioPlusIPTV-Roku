' Original-language text for a title that MetaTask is loading from TMDB.

function Ol_Url(url as string) as string
    if not Ol_On() then return url
    return url.Replace("append_to_response=images,", "append_to_response=images,translations,")
end function

' d is TMDB's answer; merged already has the metadata-language text. Text the
' Roku can't draw is left as it was.
sub Ol_Apply(merged as object, d as object, media as string, tmdbId as string, key as string, locale as string, artwork as boolean)
    original = Str_Of(d.original_language)
    langs = Ol_Languages()
    if not Ol_Applies(langs, original, locale) then return
    merged.origKey = Ol_TitleKey(tmdbId, media = "tv")
    merged.origOn = false
    if Ol_IsOff(merged.origKey) then return
    merged.origOn = true
    base = "https://api.themoviedb.org/3/" + media + "/" + tmdbId
    origins = []
    if type(d.origin_country) = "roArray" then origins = d.origin_country
    producers = []
    if type(d.production_countries) = "roArray"
        for each c in d.production_countries
            if type(c) = "roAssociativeArray" then producers.Push(Str_Of(c.iso_3166_1))
        end for
    end if
    translations = []
    if type(d.translations) = "roAssociativeArray" and type(d.translations.translations) = "roArray"
        for each t in d.translations.translations
            if type(t) = "roAssociativeArray" and type(t.data) = "roAssociativeArray"
                title = Str_Of(t.data.title)
                if title = "" then title = Str_Of(t.data.name)
                translations.Push({ language: Str_Of(t.iso_639_1), region: Str_Of(t.iso_3166_1), title: title, overview: Str_Of(t.data.overview) })
            end if
        end for
    end if
    originalTitle = Str_Of(d.original_title)
    if originalTitle = "" then originalTitle = Str_Of(d.original_name)
    text = Ol_Text(langs, original, originalTitle, origins, producers, translations, locale)
    changed = false
    chinese = Ol_IsChinese(LCase(original).Split("-")[0])
    if text.title <> "" and text.title <> Str_Of(merged.name)
        if not Str_HasForeign(text.title, chinese)
            merged.name = text.title
            changed = true
        end if
        if artwork
            r = Http_FetchJson(base + "/images?api_key=" + key + "&include_image_language=" + Ol_LogoLanguages(original).Join(","), 8000)
            logos = []
            if type(r) = "roAssociativeArray" and type(r.logos) = "roArray"
                for each pic in r.logos
                    if type(pic) = "roAssociativeArray" then logos.Push({ path: Str_Of(pic.file_path), language: Str_Of(pic.iso_639_1), region: Str_Of(pic.iso_3166_1), rating: pic.vote_average })
                end for
            end if
            path = Ol_PickLogo(logos, original, locale)
            if path <> ""
                merged.logo = "https://image.tmdb.org/t/p/w500" + Left(path, Len(path) - 4) + ".png"
                changed = true
            end if
        end if
    end if
    if text.overview <> "" and not Str_HasForeign(text.overview, chinese)
        merged.description = text.overview
        changed = true
    end if
    ' No season requests for text that can't be drawn.
    if media = "tv" and Ol_CanDraw(original)
        if Ol_Episodes(merged, base, key, Ol_EpisodeLocale(langs, original, Str_Of(origins[0]), locale), chinese) then changed = true
    end if
    ' No button for a title that looks the same either way.
    if not changed
        merged.origKey = ""
        merged.origOn = false
    end if
end sub

function Ol_Episodes(merged as object, base as string, key as string, lang as string, chinese as boolean) as boolean
    if lang = "" or type(merged.videos) <> "roArray" then return false
    seasons = {}
    urls = []
    for each v in merged.videos
        s = ToInt(v.season, -1).ToStr()
        if ToInt(v.season, -1) >= 0 and not seasons.DoesExist(s) and urls.Count() < 12
            seasons[s] = true
            urls.Push(base + "/season/" + s + "?api_key=" + key + "&language=" + lang)
        end if
    end for
    found = {}
    for each sd in Http_FetchJsonAll(urls, 15000)
        if type(sd) = "roAssociativeArray" and type(sd.episodes) = "roArray"
            for each e in sd.episodes
                if type(e) = "roAssociativeArray" then found[ToInt(e.season_number, 0).ToStr() + ":" + ToInt(e.episode_number, 0).ToStr()] = { name: Str_Of(e.name).Trim(), overview: Str_Of(e.overview).Trim() }
            end for
        end if
    end for
    changed = false
    for each v in merged.videos
        info = found[ToInt(v.season, -1).ToStr() + ":" + ToInt(v.episode, -1).ToStr()]
        if info <> invalid
            if info.name <> "" and not Str_HasForeign(info.name, chinese)
                v.name = info.name
                changed = true
            end if
            if info.overview <> "" and not Str_HasForeign(info.overview, chinese)
                v.overview = info.overview
                changed = true
            end if
        end if
    end for
    return changed
end function
