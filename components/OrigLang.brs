' Titles, descriptions, episode text and logos in a title's original language.
' The rules are nuvio-fork-features' multi-language spec, version 2.
'
' languages is the "Original languages" setting: [] means every language,
' invalid means the option doesn't apply. locale is the metadata language.

function Ol_Codes(text as string) as object
    seen = {}
    out = []
    re = CreateObject("roRegex", "^[a-z][a-z]$", "")
    for each part in LCase(text).Split(",")
        code = part.Trim()
        if re.IsMatch(code) and not seen.DoesExist(code)
            seen[code] = true
            out.Push(code)
        end if
    end for
    out.Sort()
    return out
end function

function Ol_IsChinese(code as string) as boolean
    return code = "zh" or code = "cn"
end function

function Ol_Applies(languages as dynamic, original as string, locale as string) as boolean
    if languages = invalid or original.Trim() = "" then return false
    code = LCase(original)
    base = code.Split("-")[0]
    if Ol_IsChinese(base) then base = "zh"
    ok = languages.Count() = 0
    for each lang in languages
        if lang = base then ok = true
    end for
    return ok and (Ol_IsChinese(code) or code <> LCase(locale.Split("-")[0]))
end function

function Ol_Regions(original as string, locale as string) as object
    mainland = ["CN", "SG", "TW", "HK"]
    hongKong = ["HK", "TW", "CN"]
    parts = locale.Split("-")
    if Ol_IsChinese(LCase(parts[0])) and parts.Count() > 1
        region = UCase(parts[1])
        if region = "TW" then return ["TW", "HK", "CN", "SG"]
        if region = "HK" then return hongKong
        if region = "CN" or region = "SG" then return mainland
    end if
    if original = "cn" then return hongKong
    return mainland
end function

' The language for the extra season request, or "" when episodes stay as they are.
function Ol_EpisodeLocale(languages as dynamic, original as string, country as string, locale as string) as string
    if not Ol_Applies(languages, original, locale) then return ""
    code = LCase(original)
    if Ol_IsChinese(code) then return "zh-" + Ol_Regions(code, locale)[0]
    if country.Trim() <> "" then return code + "-" + UCase(country)
    return code
end function

' translations: [{ language, region, title, overview }]. invalid when the option
' doesn't apply. An empty part means the metadata-language text stays.
function Ol_Text(languages as dynamic, original as string, originalTitle as string, origins as object, producers as object, translations as object, locale as string) as dynamic
    if not Ol_Applies(languages, original, locale) then return invalid
    code = LCase(original)
    pick = invalid
    if Ol_IsChinese(code)
        other = "zh"
        if code = "zh" then other = "cn"
        for each region in Ol_Regions(code, locale)
            for each lang in [code, other]
                if pick = invalid then pick = Ol_Find(translations, lang, region)
            end for
        end for
    else
        country = ""
        if origins.Count() > 0 then country = Str_Of(origins[0])
        if country = "" and producers.Count() > 0 then country = Str_Of(producers[0])
        if country <> "" then pick = Ol_Find(translations, code, country)
        if pick = invalid then pick = Ol_Find(translations, code, "")
    end if
    out = { title: "", overview: "" }
    if pick <> invalid
        if Str_Of(pick.title).Trim() <> "" then out.title = pick.title
        if Str_Of(pick.overview).Trim() <> "" then out.overview = pick.overview
    end if
    if out.title = "" and originalTitle.Trim() <> "" then out.title = originalTitle
    return out
end function

function Ol_Find(translations as object, lang as string, region as string) as dynamic
    for each t in translations
        if Str_Of(t.language) = lang and (region = "" or Str_Of(t.region) = region) then return t
    end for
    return invalid
end function

function Ol_LogoLanguages(original as string) as object
    code = LCase(original)
    if Ol_IsChinese(code) then return ["zh", "cn"]
    return [code]
end function

' logos: [{ path, language, region, rating }]. By region for Chinese, then by
' rating; the first one wins a tie.
function Ol_PickLogo(logos as object, original as string, locale as string) as string
    code = LCase(original)
    langs = Ol_LogoLanguages(code)
    regions = []
    if Ol_IsChinese(code) then regions = Ol_Regions(code, locale)
    best = ""
    bestRank = 0
    bestRating = 0.0
    for each logo in logos
        mine = false
        for each lang in langs
            if Str_Of(logo.language) = lang then mine = true
        end for
        if mine and Str_Of(logo.path).Trim() <> ""
            rank = regions.Count()
            for i = regions.Count() - 1 to 0 step -1
                if regions[i] = Str_Of(logo.region) then rank = i
            end for
            rating = 0.0
            if logo.rating <> invalid then rating = rating + logo.rating
            if best = "" or rank < bestRank or (rank = bestRank and rating > bestRating)
                best = logo.path
                bestRank = rank
                bestRating = rating
            end if
        end if
    end for
    return best
end function

function Ol_TitleKey(tmdbId as string, series as boolean) as string
    if series then return "tv:" + tmdbId
    return "movie:" + tmdbId
end function

' Languages in a writing system the Roku's font can't draw. Their logos are
' pictures, so those still work.
function Ol_CanDraw(original as string) as boolean
    code = LCase(original).Split("-")[0]
    if Ol_IsChinese(code) then return Cjk_Available()
    for each c in ["ja", "ko", "th", "ar", "he", "iw", "fa", "ur", "ps", "hi", "mr", "ne", "bn", "pa", "gu", "ta", "te", "kn", "ml", "si", "km", "lo", "my", "bo", "ka", "am", "dz", "ug", "yi", "sd"]
        if c = code then return false
    end for
    return true
end function

' --- Settings. Lists are saved as text ("ja, ko", "tv:1, movie:2").

function Ol_On() as boolean
    return Bool_Of(St_Pref("tmdbOriginal"), false)
end function

function Ol_Languages() as dynamic
    if not Ol_On() then return invalid
    return Ol_Codes(Str_Of(St_Pref("tmdbOriginalOnly")))
end function

function Ol_List(text as string) as object
    out = []
    for each part in text.Split(",")
        if part.Trim() <> "" then out.Push(part.Trim())
    end for
    return out
end function

function Ol_IsOff(key as string) as boolean
    for each k in Ol_List(Str_Of(St_Pref("tmdbOriginalOff")))
        if k = key then return true
    end for
    return false
end function

function Ol_Flip(list as object, key as string) as object
    out = []
    had = false
    for each k in list
        if k = key then had = true else out.Push(k)
    end for
    if not had then out.Push(key)
    ' Settings are small: forget the oldest choices.
    while out.Count() > 80
        out.Shift()
    end while
    return out
end function

function Ol_SyncNames() as object
    return { tmdbOriginal: "tmdb_prefer_original_language", tmdbOriginalOnly: "tmdb_original_language_only", tmdbOriginalOff: "tmdb_original_language_opt_out" }
end function

' A device without the option syncs TMDB settings without its three names: then
' nothing changes here. If any of them is there, all three are replaced.
sub Ol_FromSync(tm as object, prefs as object)
    names = Ol_SyncNames()
    any = false
    for each k in names
        if tm[names[k]] <> invalid then any = true
    end for
    if not any then return
    prefs["tmdbOriginal"] = Bool_Of(tm[names.tmdbOriginal], false)
    only = tm[names.tmdbOriginalOnly]
    if type(only) = "roArray" then only = only.Join(",")
    prefs["tmdbOriginalOnly"] = Ol_Codes(Str_Of(only)).Join(", ")
    off = tm[names.tmdbOriginalOff]
    if type(off) = "roArray" then off = off.Join(",")
    prefs["tmdbOriginalOff"] = Ol_List(Str_Of(off)).Join(", ")
end sub

' True if the setting is one of these three.
function Ol_ToSync(tm as object, k as string, v as dynamic) as boolean
    names = Ol_SyncNames()
    if not names.DoesExist(k) then return false
    if IsBool(v) then tm[names[k]] = v else tm[names[k]] = Ol_List(Str_Of(v))
    return true
end function

' Whoever reads one of the three replaces all three, so none may be missing.
sub Ol_FillSync(tm as dynamic, prefs as object)
    if type(tm) <> "roAssociativeArray" then return
    names = Ol_SyncNames()
    any = false
    for each k in names
        if tm[names[k]] <> invalid then any = true
    end for
    if not any then return
    if tm[names.tmdbOriginal] = invalid then Ol_ToSync(tm, "tmdbOriginal", Bool_Of(prefs["tmdbOriginal"], false))
    for each k in ["tmdbOriginalOnly", "tmdbOriginalOff"]
        if tm[names[k]] = invalid then Ol_ToSync(tm, k, Str_Of(prefs[k]))
    end for
end sub

' An account that has none of the three yet counts as off, so that turning the
' option on here still gets sent.
sub Ol_Unset(remote as object)
    if remote["tmdbOriginal"] <> invalid then return
    remote["tmdbOriginal"] = false
    remote["tmdbOriginalOnly"] = ""
    remote["tmdbOriginalOff"] = ""
end sub
