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
    if ok then print "ALL PASSED"
end sub

function St_Pref(name as string) as dynamic
    return m.pref[name]
end function

function Http_FetchJson(url as string, timeoutMs as integer) as dynamic
    return invalid
end function

function Http_FetchJsonAll(urls as object, timeoutMs as integer) as object
    return []
end function

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if got = want then return true
    print "FAILED "; name; ": got "; got; ", want "; want
    return false
end function
