' uses: components/Util.brs components/I18n.brs components/OrigLang.brs components/OrigLangData.brs
' The cases in fixtures/original-language.json are a copy of nuvio-fork-features'
' features/multi-language/fixtures/original-language.json (spec version 2).
sub Main()
    m.pref = {}
    f = ParseJson(ReadAsciiFile("pkg:/tests/fixtures/original-language.json"))
    ok = Check("fixtures", type(f), "roAssociativeArray")
    n = 0
    for each c in f.applies
        n = n + 1
        ok = Check("applies " + FormatJson(c), Ol_Applies(c.languages, Str_Of(c.originalLanguage), c.locale), c.expected) and ok
    end for
    for each c in f.episodeLocale
        n = n + 1
        ok = Check("episodes " + FormatJson(c), Ol_EpisodeLocale(c.languages, Str_Of(c.originalLanguage), Str_Of(c.originCountry), c.locale), Str_Of(c.expected)) and ok
    end for
    for each c in f.text
        n = n + 1
        got = Ol_Text(c.languages, Str_Of(c.originalLanguage), Str_Of(c.originalTitle), c.originCountries, c.productionCountries, c.translations, c.locale)
        if c.expected = invalid
            ok = Check(c.note, got = invalid, true) and ok
        else if got = invalid
            ok = Check(c.note, "invalid", "text") and ok
        else
            ok = Check(c.note + " (title)", got.title, Str_Of(c.expected.title)) and ok
            ok = Check(c.note + " (overview)", got.overview, Str_Of(c.expected.overview)) and ok
        end if
    end for
    for each c in f.logoLanguages
        n = n + 1
        ok = Check("logo languages", Ol_LogoLanguages(c.originalLanguage).Join(","), c.expected.Join(",")) and ok
    end for
    for each c in f.pickLogo
        n = n + 1
        ok = Check("logo " + c.originalLanguage + " " + c.locale, Ol_PickLogo(c.logos, c.originalLanguage, c.locale), Str_Of(c.expected)) and ok
    end for
    for each c in f.titleKey
        n = n + 1
        ok = Check("title key", Ol_TitleKey(c.tmdbId, c.isSeries), c.expected) and ok
    end for
    ok = Check("cases", n, f.applies.Count() + f.episodeLocale.Count() + f.text.Count() + f.logoLanguages.Count() + f.pickLogo.Count() + f.titleKey.Count()) and n > 45 and ok

    ok = Check("codes", Ol_Codes(" ZH, ja, zh, zh-TW, yue ").Join(", "), "ja, zh") and ok
    ok = Check("no codes", Ol_Codes("").Count(), 0) and ok
    ok = Check("flip on", Ol_Flip(["tv:1"], "movie:1").Join(","), "tv:1,movie:1") and ok
    ok = Check("flip off", Ol_Flip(["tv:1", "movie:1"], "tv:1").Join(","), "movie:1") and ok
    ok = Check("Korean isn't drawn, Polish and Russian are", not Ol_CanDraw("ko") and Ol_CanDraw("pl") and Ol_CanDraw("ru"), true) and ok

    ' Sync: a device without the option changes nothing, any name replaces all three
    p = { tmdbOriginal: true, tmdbOriginalOnly: "ja", tmdbOriginalOff: "tv:1" }
    Ol_FromSync({ tmdb_language: "en" }, p)
    ok = Check("kept", p.tmdbOriginal and p.tmdbOriginalOnly = "ja" and p.tmdbOriginalOff = "tv:1", true) and ok
    Ol_FromSync({ tmdb_original_language_only: ["zh", "KO"] }, p)
    ok = Check("replaced", not p.tmdbOriginal and p.tmdbOriginalOnly = "ko, zh" and p.tmdbOriginalOff = "", true) and ok
    out = {}
    Ol_ToSync(out, "tmdbOriginal", true)
    Ol_ToSync(out, "tmdbOriginalOff", "tv:1, movie:2")
    ok = Check("sent", FormatJson(out), FormatJson({ tmdb_prefer_original_language: true, tmdb_original_language_opt_out: ["tv:1", "movie:2"] })) and ok

    Ol_FillSync(out, { tmdbOriginal: false, tmdbOriginalOnly: "ja", tmdbOriginalOff: "tv:5" })
    ok = Check("all three sent, the account's kept", FormatJson(out), FormatJson({ tmdb_prefer_original_language: true, tmdb_original_language_only: ["ja"], tmdb_original_language_opt_out: ["tv:1", "movie:2"] })) and ok
    out = { tmdb_language: "de" }
    Ol_FillSync(out, { tmdbOriginal: true })
    ok = Check("none there: stay out", out.Count(), 1) and ok

    remote = {}
    Ol_Unset(remote)
    ok = Check("nothing in the account counts as off", remote.tmdbOriginal = false and remote.tmdbOriginalOnly = "" and remote.tmdbOriginalOff = "", true) and ok
    remote = { tmdbOriginal: true, tmdbOriginalOnly: "ja", tmdbOriginalOff: "" }
    Ol_Unset(remote)
    ok = Check("the account's own stay", remote.tmdbOriginal and remote.tmdbOriginalOnly = "ja", true) and ok

    ' A whole title, without the logo request
    d = { original_language: "fr", original_title: "Le Film", production_countries: [{ iso_3166_1: "FR" }], translations: { translations: [{ iso_639_1: "fr", iso_3166_1: "FR", data: { title: "", overview: "Une histoire." } }] } }
    a = { name: "The Movie", description: "A story." }
    Ol_Apply(a, d, "movie", "9", "k", "en-US", false)
    ok = Check("off by default", a.name + a.description + Str_Of(a.origKey), "The MovieA story.") and ok
    m.pref = { tmdbOriginal: true }
    Ol_Apply(a, d, "movie", "9", "k", "en-US", false)
    ok = Check("on", a.name + "|" + a.description + "|" + a.origKey + "|" + a.origOn.ToStr(), "Le Film|Une histoire.|movie:9|true") and ok
    m.pref.tmdbOriginalOff = "tv:3, movie:9"
    b = { name: "The Movie", description: "A story." }
    Ol_Apply(b, d, "movie", "9", "k", "en-US", false)
    ok = Check("switched back", b.name + "|" + b.origKey + "|" + b.origOn.ToStr(), "The Movie|movie:9|false") and ok
    m.pref.tmdbOriginalOff = ""
    d.original_language = "ko"
    d.original_title = Chr(54620) + Chr(44397)
    b = { name: "The Movie", description: "A story." }
    Ol_Apply(b, d, "movie", "9", "k", "en-US", false)
    ok = Check("text the Roku can't draw", b.name + "|" + b.origKey, "The Movie|") and ok
    zh = Chr(31616) + Chr(20307) + " / " + Chr(32321) + Chr(39636)
    overview = zh + Chr(12290)
    kana = Chr(12354)
    ok = Check("without font, Chinese still filtered", not Ol_CanDraw("zh") and not Ol_CanDraw("cn") and Str_HasForeign(zh), true) and ok
    ok = Check("without font, glyph cleanup unchanged", Str_Glyphs("Title " + zh, true), "Title") and ok
    m.global = { hasCjk: true }
    ok = Check("with font, both Chinese codes enabled", Ol_CanDraw("zh-TW") and Ol_CanDraw("cn"), true) and ok
    ok = Check("Chinese and punctuation render", not Str_HasForeign(overview) and Str_Glyphs(overview, true) = overview, true) and ok
    ok = Check("uncovered Han still filtered", Str_HasForeign(Chr(40869)) and Str_Glyphs(Chr(40869), true) = "", true) and ok
    ok = Check("other scripts still filtered", not Ol_CanDraw("ja") and not Ol_CanDraw("ko") and not Ol_CanDraw("th") and not Ol_CanDraw("ar") and Str_HasForeign(zh + kana) and Str_HasForeign(zh + Chr(54620)), true) and ok
    ok = Check("opt-in cleaner preserves existing callers", Str_Glyphs("Title " + zh), "Title") and ok
    d = { original_language: "cn", original_title: zh, origin_country: ["HK"], translations: { translations: [{ iso_639_1: "zh", iso_3166_1: "HK", data: { overview: overview } }] } }
    b = { name: "The Movie", description: "A story." }
    Ol_Apply(b, d, "movie", "9", "k", "en-US", false)
    ok = Check("Chinese globe changes text", b.name = zh and b.description = overview and b.origOn, true) and ok
    m.pref.tmdbOriginalOff = "movie:9"
    b = { name: "The Movie", description: "A story." }
    Ol_Apply(b, d, "movie", "9", "k", "en-US", false)
    ok = Check("Chinese globe switches back", b.name = "The Movie" and b.description = "A story." and not b.origOn, true) and ok
    m.pref.tmdbOriginalOff = ""
    d.original_language = "ja"
    b = { name: "The Movie", description: "A story." }
    Ol_Apply(b, d, "movie", "9", "k", "en-US", false)
    ok = Check("Japanese original in Han only is still filtered", b.name = "The Movie" and b.origKey = "", true) and ok
    d.original_language = "cn"
    m.seasons = [{ episodes: [{ season_number: 1, episode_number: 1, name: zh, overview: overview }, { season_number: 1, episode_number: 2, name: zh + Chr(54620), overview: overview }] }]
    b = { name: "The Show", videos: [{ season: 1, episode: 1 }, { season: 1, episode: 2, name: "Fallback" }] }
    Ol_Apply(b, d, "tv", "9", "k", "en-US", false)
    ok = Check("Chinese original episodes and per-field fallback", b.videos[0].name = zh and b.videos[0].overview = overview and b.videos[1].name = "Fallback" and b.videos[1].overview = overview, true) and ok
    if ok then print "ALL PASSED"
end sub

function St_Pref(name as string) as dynamic
    return m.pref[name]
end function

function Http_FetchJson(url as string, timeoutMs as integer) as dynamic
    return invalid
end function

function Http_FetchJsonAll(urls as object, timeoutMs as integer) as object
    if m.seasons <> invalid then return m.seasons
    return []
end function

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if got = want then return true
    print "FAILED "; name; ": got "; got; ", want "; want
    return false
end function
