' uses: components/Util.brs components/I18n.brs components/Config.brs components/Store.brs components/Account.brs components/OriginalLanguage.brs
sub Main()
    m.ok = true
    ' Where this app's own language code (from upstream) answers differently. It stays, because
    ' changing it would change saved settings and which audio and subtitles get picked.
    m.known = {
        ' Not set means the app's language here.
        requestCode: { "": "en-US", "zh-Hant-TW": "zh" }
        ' "und" is this app's "unknown". It keeps Portugal's and Spain's variants apart, drops
        ' regions it has no use for, and reads track names in Lang_Variant instead.
        normalize: { "": "und", " ": "und", "fil": "fil", "Brazilian Portuguese": "brazilian portuguese", "Portuguese (Portugal)": "pt-pt", "Castellano": "es-es", "English [Forced]": "english [forced]", "Malayalam SDH": "malayalam sdh", "Lao Vietnamese": "lao vietnamese", "Vietnamese Lao": "vietnamese lao", "Hindi Dutch": "hindi dutch", "Dutch Hindi": "dutch hindi", "de-AT": "de", "ger-CH": "de" }
    }
    m.known.normalize["English  " + Chr(9) + " SDH"] = "english  " + Chr(9) + " sdh"
    f = Fixture("original-language")
    for each c in f.applies
        Check("applies", c, Orig_Applies(c.languages, c.originalLanguage, c.locale))
    end for
    for each c in f.episodeLocale
        Check("episodeLocale", c, Orig_EpisodeLocale(c.languages, c.originalLanguage, c.originCountry, c.locale))
    end for
    for each c in f.text
        got = Orig_Text(c.languages, c, c.locale)
        if got <> invalid and c.expected <> invalid
            ' "" here is the fixture's null
            for each k in ["title", "overview"]
                if c.expected[k] = invalid then c.expected[k] = ""
                Same("text " + k + ": " + c.note, got[k], c.expected[k])
            end for
        else
            Same("text: " + c.note, got = invalid, c.expected = invalid)
        end if
    end for
    for each c in f.logoLanguages
        Check("logoLanguages", c, Orig_LogoLanguages(c.originalLanguage))
    end for
    for each c in f.pickLogo
        if c.expected = invalid then c.expected = ""
        Check("pickLogo", c, Orig_PickLogo(c.logos, c.originalLanguage, c.locale))
    end for
    for each c in f.titleKey
        Check("titleKey", c, Orig_TitleKey(c.tmdbId, c.isSeries))
    end for

    f = Fixture("tmdb-language")
    for each c in f.originalLanguageCodes
        Check("originalLanguageCodes", c, Orig_Codes(c.input))
    end for
    for each c in f.requestCode
        St_SetPref("tmdbLanguage", Str_Of(c.input))
        Known("requestCode", c, Tmdb_Lang())
    end for
    f = Fixture("language-codes")
    for each c in f.normalize
        Known("normalize", c, Lang_Norm(Str_Of(c.input)))
    end for
    f = Fixture("language-catalog")
    Same("languages to pick", Codes(Orig_Choices()), Codes(f.tmdbOriginal.choices))
    ' The same, except that upstream sorts by English name and also has Spanish (Mexico).
    Same("metadata languages", Codes(Lang_Catalog()).Replace(" es-mx", ""), Codes(f.tmdbMetadata.choices))

    ' Syncing: an app without the option leaves the three names out, and ours stay
    mine = { origTitles: true, origLangs: "ja, ko", origBack: ["tv:1"] }
    Orig_SyncRead(mine, { tmdb_language: "de", tmdb_enabled: true })
    Same("all missing: kept", Three(mine), "true/ja, ko/tv:1")
    Orig_SyncRead(mine, { tmdb_original_language_only: [" ZH", "fr", "zh-TW"] })
    Same("one there: all replaced", Three(mine), "false/fr, zh/")
    Orig_SyncRead(mine, { tmdb_prefer_original_language: true, tmdb_original_language_opt_out: ["movie:2", "tv:3"] })
    Same("two there: all replaced", Three(mine), "true//movie:2 tv:3")
    f = { tmdb_settings: { tmdb_language: "de" } }
    Same("nothing changed here: nothing sent", Orig_SyncWrite(f, mine, { tmdbLanguage: true }), false)
    Same("nothing changed here: names stay out", f.tmdb_settings.Count(), 1)
    Same("changed here", Orig_SyncWrite(f, mine, { origTitles: true }), true)
    Same("changed here: all sent", Sent(f), "[true,[],[" + Q("movie:2") + "," + Q("tv:3") + "]]")
    Same("changed here: the rest stays", f.tmdb_settings.tmdb_language, "de")
    f = { tmdb_settings: { tmdb_prefer_original_language: true, tmdb_original_language_opt_out: ["tv:9"] } }
    Orig_SyncWrite(f, { origTitles: false, origLangs: "ja", origBack: [] }, { origLangs: true })
    Same("only the changed one replaces the account's", Sent(f), "[true,[" + Q("ja") + "],[" + Q("tv:9") + "]]")
    f = {}
    Orig_SyncWrite(f, { origTitles: true }, { origTitles: true })
    Same("no TMDB settings in the account yet", Sent(f), "[true,[],[]]")

    ' The whole way through the account's format and back
    raw = { tmdb_settings: { tmdb_language: { "type": "string", value: "de" } } }
    f = Nuvio_Decode(raw)
    Orig_SyncWrite(f, mine, { origBack: true })
    Nuvio_Encode(raw, f, Nuvio_Decode(raw))
    Same("sent as a list", raw.tmdb_settings["tmdb_original_language_opt_out"]["type"], "string_set")
    Same("sent as a switch", raw.tmdb_settings["tmdb_prefer_original_language"]["type"], "boolean")
    got = { origTitles: false }
    Nuvio_MapFeatures(got, Nuvio_Decode(ParseJson(FormatJson(raw))), {}, "p", false, false)
    Same("read back", Three(got), Three(mine))
    got = { origTitles: true, origLangs: "ja", origBack: ["tv:1"] }
    Nuvio_MapFeatures(got, { tmdb_settings: { tmdb_language: "fr" } }, {}, "p", false, false)
    Same("another app's sync", got.tmdbLanguage + " " + Three(got), "fr true/ja/tv:1")
    if m.ok then print "ALL PASSED"
end sub

function Three(p as object) as string
    return FormatJson(p.origTitles) + "/" + p.origLangs + "/" + p.origBack.Join(" ")
end function

function Sent(f as object) as string
    tm = f.tmdb_settings
    return FormatJson([tm["tmdb_prefer_original_language"], tm["tmdb_original_language_only"], tm["tmdb_original_language_opt_out"]])
end function

function Q(text as string) as string
    return Chr(34) + text + Chr(34)
end function

function Codes(list as object) as string
    out = []
    for each e in list
        out.Push(LCase(e.code))
    end for
    out.Sort()
    return out.Join(" ")
end function

function Fixture(name as string) as object
    return ParseJson(ReadAsciiFile("pkg:/shared/nuvio-fork-features/features/multi-language/fixtures/" + name + ".json"))
end function

sub Known(name as string, c as object, got as dynamic)
    differs = m.known[name][Str_Of(c.input)]
    if differs <> invalid
        Same(name + " differs from the shared rule: " + Str_Of(c.input), got = c.expected, false)
        c.expected = differs
    end if
    Check(name, c, got)
end sub

sub Check(name as string, c as object, got as dynamic)
    want = c.expected
    c.Delete("expected")
    Same(name + " " + FormatJson(c), FormatJson([got]), FormatJson([want]))
end sub

sub Same(name as string, got as dynamic, want as dynamic)
    if got = want then return
    m.ok = false
    print "FAILED "; name; ": got "; got; ", want "; want
end sub
