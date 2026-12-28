' Titles, descriptions, episode text and logos in a title's original language.
' The rules are OriginalLanguage in tacodong/nuvio-fork-features (features/multi-language);
' tests/original-language.test.brs runs its cases.
' languages: codes the option is limited to, [] for all, invalid when it doesn't apply.
' locale: the metadata language, from Tmdb_Lang().

function Orig_IsChinese(code as string) as boolean
    return code = "zh" or code = "cn"
end function

' Chinese always can, to pick the script.
function Orig_Applies(languages as dynamic, original as dynamic, locale as string) as boolean
    orig = LCase(Str_Of(original))
    if languages = invalid or orig.Trim() = "" then return false
    allowed = orig.Split("-")[0]
    if Orig_IsChinese(allowed) then allowed = "zh"
    picked = languages.Count() = 0
    for each code in languages
        if code = allowed then picked = true
    end for
    return picked and (Orig_IsChinese(orig) or orig <> LCase(locale.Split("-")[0]))
end function

function Orig_ChineseRegions(original as string, locale as string) as object
    mainland = ["CN", "SG", "TW", "HK"]
    hongKong = ["HK", "TW", "CN"]
    parts = locale.Split("-")
    if Orig_IsChinese(LCase(parts[0])) and parts.Count() > 1
        region = UCase(parts[1])
        if region = "TW" then return ["TW", "HK", "CN", "SG"]
        if region = "HK" then return hongKong
        if region = "CN" or region = "SG" then return mainland
    end if
    if original = "cn" then return hongKong
    return mainland
end function

' The language= for the extra season request, or invalid when episodes stay as they are.
function Orig_EpisodeLocale(languages as dynamic, original as dynamic, country as dynamic, locale as string) as dynamic
    if not Orig_Applies(languages, original, locale) then return invalid
    orig = LCase(original)
    if Orig_IsChinese(orig) then return "zh-" + Orig_ChineseRegions(orig, locale)[0]
    if Str_Of(country).Trim() <> "" then return orig + "-" + UCase(country)
    return orig
end function

' t: { originalLanguage, originalTitle, originCountries, productionCountries, translations: [{ language, region, title, overview }] }
' Returns { title, overview }, "" for what stays, or invalid when the option doesn't apply.
function Orig_Text(languages as dynamic, t as object, locale as string) as dynamic
    if not Orig_Applies(languages, t.originalLanguage, locale) then return invalid
    orig = LCase(t.originalLanguage)
    found = invalid
    if Orig_IsChinese(orig)
        other = "zh"
        if orig = "zh" then other = "cn"
        for each region in Orig_ChineseRegions(orig, locale)
            if found = invalid then found = Orig_Translation(t.translations, orig, region)
            if found = invalid then found = Orig_Translation(t.translations, other, region)
        end for
    else
        country = ""
        if t.originCountries.Count() > 0 then country = Str_Of(t.originCountries[0])
        if country = "" and t.productionCountries.Count() > 0 then country = Str_Of(t.productionCountries[0])
        found = Orig_Translation(t.translations, orig, country)
        if found = invalid then found = Orig_Translation(t.translations, orig, invalid)
    end if
    if found = invalid then found = {}
    out = { title: Str_Of(found.title), overview: Str_Of(found.overview) }
    if out.title.Trim() = "" then out.title = Str_Of(t.originalTitle)
    if out.title.Trim() = "" then out.title = ""
    if out.overview.Trim() = "" then out.overview = ""
    return out
end function

' region: invalid for any.
function Orig_Translation(list as object, language as string, region as dynamic) as dynamic
    for each t in list
        if Str_Of(t.language) = language
            if region = invalid then return t
            if Str_Of(t.region) = region then return t
        end if
    end for
    return invalid
end function

function Orig_LogoLanguages(original as string) as object
    if Orig_IsChinese(LCase(original)) then return ["zh", "cn"]
    return [LCase(original)]
end function

' logos: [{ path, language, region, rating }]. Chinese by region first, then by rating; the first one wins a tie.
function Orig_PickLogo(logos as object, original as string, locale as string) as string
    orig = LCase(original)
    langs = Orig_LogoLanguages(orig)
    regions = []
    if Orig_IsChinese(orig) then regions = Orig_ChineseRegions(orig, locale)
    best = ""
    bestRank = 0
    bestRating = 0.0
    for each logo in logos
        mine = false
        for each code in langs
            if Str_Of(logo.language) = code then mine = true
        end for
        if mine and Str_Of(logo.path).Trim() <> ""
            rank = regions.Count()
            for i = regions.Count() - 1 to 0 step -1
                if Str_Of(logo.region) = regions[i] then rank = i
            end for
            rating = 0.0
            if logo.rating <> invalid then rating = logo.rating
            if best = "" or rank < bestRank or (rank = bestRank and rating > bestRating)
                best = logo.path
                bestRank = rank
                bestRating = rating
            end if
        end if
    end for
    return best
end function

' What a title switched back with the globe is remembered under.
function Orig_TitleKey(tmdbId as string, series as boolean) as string
    if series then return "tv:" + tmdbId
    return "movie:" + tmdbId
end function

' "ZH, ja, zh-TW" or a list -> ["ja", "zh"]
function Orig_Codes(value as dynamic) as object
    if IsStr(value) then value = value.Split(",")
    out = []
    if type(value) <> "roArray" then return out
    re = CreateObject("roRegex", "^[a-z]{2}$", "")
    seen = {}
    for each v in value
        code = LCase(Str_Of(v).Trim())
        if re.IsMatch(code) and not seen.DoesExist(code)
            seen[code] = true
            out.Push(code)
        end if
    end for
    out.Sort()
    return out
end function

function Orig_Strings(value as dynamic) as object
    out = []
    if type(value) = "roArray"
        for each v in value
            if Str_Of(v) <> "" then out.Push(v)
        end for
    end if
    return out
end function

' The languages to pick from: the shared list's two-letter codes.
function Orig_Choices() as object
    out = []
    for each e in Lang_Catalog()
        if Len(e.code) = 2 then out.Push(e)
    end for
    return out
end function

' Roku's own font has no letters for these, so their episode text isn't worth asking for.
' Str_HasForeign decides for each title and description.
function Orig_NoLetters(original as string) as boolean
    return Instr(1, " am ar bn bo cn dv dz fa gu he hi ii ja ka km kn ko lo ml mr my ne or pa ps sa sd si ta te th ti ug ur yi zh ", " " + LCase(original) + " ") > 0
end function

' ---- Settings of the active profile: origTitles, origLangs ("ja, zh") and origBack (title keys)

function Orig_Settings() as object
    s = { on: Bool_Of(St_Pref("origTitles"), false), langs: Orig_Codes(St_Pref("origLangs")), back: Orig_Strings(St_Pref("origBack")), tag: "" }
    if s.on then s.tag = "on " + s.langs.Join(",") + " " + s.back.Join(",")
    return s
end function

' ---- Account sync, in tmdb_settings. Other apps use the same names.

function Orig_SyncNames() as object
    return [["origTitles", "tmdb_prefer_original_language"], ["origLangs", "tmdb_original_language_only"], ["origBack", "tmdb_original_language_opt_out"]]
end function

' Apps without the option leave all three out: keep ours then. If any is there, it replaces all three.
sub Orig_SyncRead(prefs as object, tm as object)
    found = false
    for each pair in Orig_SyncNames()
        if tm.DoesExist(pair[1]) then found = true
    end for
    if not found then return
    prefs["origTitles"] = Bool_Of(tm["tmdb_prefer_original_language"], false)
    prefs["origLangs"] = Orig_Codes(tm["tmdb_original_language_only"]).Join(", ")
    prefs["origBack"] = Orig_Strings(tm["tmdb_original_language_opt_out"])
end sub

' Sends all three when one was changed here, with the account's value for the ones that weren't.
function Orig_SyncWrite(f as object, prefs as object, touched as object) as boolean
    mine = false
    for each pair in Orig_SyncNames()
        if touched.DoesExist(pair[0]) then mine = true
    end for
    if not mine then return false
    if type(f["tmdb_settings"]) <> "roAssociativeArray" then f["tmdb_settings"] = {}
    tm = f["tmdb_settings"]
    v = {}
    Orig_SyncRead(v, tm)
    for each pair in Orig_SyncNames()
        if touched.DoesExist(pair[0]) or not v.DoesExist(pair[0]) then v[pair[0]] = prefs[pair[0]]
    end for
    tm["tmdb_prefer_original_language"] = Bool_Of(v["origTitles"], false)
    tm["tmdb_original_language_only"] = Orig_Codes(v["origLangs"])
    tm["tmdb_original_language_opt_out"] = Orig_Strings(v["origBack"])
    return true
end function
