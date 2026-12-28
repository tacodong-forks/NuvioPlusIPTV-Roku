' The original-language part of loading a title, for MetaTask.
' Nothing here asks for or changes anything while the option is off.
' Results, all left out when they don't apply:
'   origKey     the title's key: the option applies to it, so its page gets the globe
'   origOn      it shows in its original language
'   origTitle   the title to show. name stays as it was: streams and lists use it
'   origText    description is the original one
'   origLogo    logo is the original one
'   origHidden  some text has letters Roku can't draw, so it stayed as it was

' Reads the settings once, so a change while loading can't mix two versions.
function Orig_Begin() as string
    m.orig = Orig_Settings()
    return m.orig.tag
end function

function Orig_Append() as string
    if m.orig.on then return ",translations"
    return ""
end function

sub Orig_Apply(merged as object, d as object, media as string, tmdbId as string, key as string, lang as string, integ as object)
    original = Str_Of(d.original_language)
    if not m.orig.on or not Orig_Applies(m.orig.langs, original, lang) then return
    merged.origKey = Orig_TitleKey(tmdbId, media = "tv")
    for each k in m.orig.back
        if k = merged.origKey then return
    end for
    merged.origOn = true
    origins = Orig_Strings(d.origin_country)
    text = Orig_Text(m.orig.langs, Orig_Details(d, origins), lang)
    if text.title <> "" and text.title <> Str_Of(merged.name)
        for each name in [text.title, Str_Of(d.original_title), Str_Of(d.original_name)]
            if Str_Of(merged.origTitle) = "" and name.Trim() <> "" and not Str_HasForeign(name) then merged.origTitle = name
        end for
        if Str_Of(merged.origTitle) = "" then merged.origHidden = true
        if integ.tmdbArtwork
            logo = Orig_FindLogo(d.images, original, media, tmdbId, key, lang)
            if logo <> ""
                merged.logo = logo
                merged.origLogo = true
            end if
        end if
    end if
    if text.overview <> ""
        if Str_HasForeign(text.overview)
            merged.origHidden = true
        else
            merged.description = text.overview
            merged.origText = true
        end if
    end if
    ' Only a title's page and the player show episodes, and both use what the page loaded.
    if media = "tv" and m.top.withComments
        country = ""
        if origins.Count() > 0 then country = origins[0]
        Orig_Episodes(merged, d, original, Orig_EpisodeLocale(m.orig.langs, original, country, lang), tmdbId, key, lang)
    end if
end sub

' TMDB's details in the shape Orig_Text reads.
function Orig_Details(d as object, origins as object) as object
    t = { originalLanguage: d.original_language, originalTitle: Str_Of(d.original_title), originCountries: origins, productionCountries: [], translations: [] }
    if t.originalTitle = "" then t.originalTitle = Str_Of(d.original_name)
    if type(d.production_countries) = "roArray"
        for each c in d.production_countries
            if type(c) = "roAssociativeArray" then t.productionCountries.Push(Str_Of(c.iso_3166_1))
        end for
    end if
    list = invalid
    if type(d.translations) = "roAssociativeArray" then list = d.translations.translations
    if type(list) = "roArray"
        for each e in list
            if type(e) = "roAssociativeArray" and type(e.data) = "roAssociativeArray"
                title = Str_Of(e.data.title)
                if title = "" then title = Str_Of(e.data.name)
                t.translations.Push({ language: Str_Of(e.iso_639_1), region: Str_Of(e.iso_3166_1), title: title, overview: Str_Of(e.data.overview) })
            end if
        end for
    end if
    return t
end function

function Orig_FindLogo(images as dynamic, original as string, media as string, tmdbId as string, key as string, lang as string) as string
    langs = Orig_LogoLanguages(original)
    ' The details already came with the metadata language's and English logos.
    have = true
    for each code in langs
        if code <> "en" and code <> LCase(Left(lang, 2)) then have = false
    end for
    if not have then images = Http_FetchJson("https://api.themoviedb.org/3/" + media + "/" + tmdbId + "/images?api_key=" + key + "&include_image_language=" + langs.Join(","), 8000)
    if type(images) <> "roAssociativeArray" or type(images.logos) <> "roArray" then return ""
    logos = []
    for each e in images.logos
        if type(e) = "roAssociativeArray" then logos.Push({ path: e.file_path, language: e.iso_639_1, region: e.iso_3166_1, rating: e.vote_average })
    end for
    path = Orig_PickLogo(logos, original, lang)
    if path = "" then return ""
    return "https://image.tmdb.org/t/p/w500" + Left(path, Len(path) - 4) + ".png"
end function

' One more request per season. A few at a time, keeping only the text, so a cheap Roku
' never holds two copies of a long show.
sub Orig_Episodes(merged as object, d as object, original as string, locale as dynamic, tmdbId as string, key as string, lang as string)
    if locale = invalid or locale = lang or type(merged.videos) <> "roArray" or type(d.seasons) <> "roArray" then return
    if Orig_NoLetters(original)
        merged.origHidden = true
        return
    end if
    videos = {}
    for each v in merged.videos
        if type(v) = "roAssociativeArray" then videos[ToInt(v.season, -1).ToStr() + ":" + ToInt(v.episode, -1).ToStr()] = v
    end for
    urls = []
    for each s in d.seasons
        ' As many seasons as Tmdb_Episodes loads.
        if type(s) = "roAssociativeArray" and ToInt(s.season_number, -1) >= 0 and urls.Count() < 12
            urls.Push("https://api.themoviedb.org/3/tv/" + tmdbId + "/season/" + ToInt(s.season_number, 0).ToStr() + "?api_key=" + key + "&language=" + locale)
        end if
    end for
    while urls.Count() > 0
        batch = []
        while batch.Count() < 4 and urls.Count() > 0
            batch.Push(urls.Shift())
        end while
        for each season in Http_FetchJsonAll(batch, 15000)
            if type(season) = "roAssociativeArray" and type(season.episodes) = "roArray"
                for each e in season.episodes
                    if type(e) = "roAssociativeArray"
                        v = videos[ToInt(e.season_number, 0).ToStr() + ":" + ToInt(e.episode_number, 0).ToStr()]
                        if v <> invalid
                            if Str_Of(e.name).Trim() <> "" and not Str_HasForeign(e.name) then v.name = e.name
                            if Str_Of(e.overview).Trim() <> "" and not Str_HasForeign(e.overview) then v.overview = e.overview
                        end if
                    end if
                end for
            end if
        end for
    end while
end sub
