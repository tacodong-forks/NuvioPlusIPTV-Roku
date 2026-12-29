' Which subtitle starts on its own, and what the audio and subtitle menus show.
' The rules follow Android TV (tryAutoSelectPreferredSubtitleFromAvailableTracks).
' Needs I18n.brs and Util.brs in the same component.

' act: "track" (with item), "off", or "wait" while the audio isn't known yet.
' primary: nothing better can turn up when more subtitles arrive.
function Tracks_PickSub(items as object, info as object, audioLang as string) as object
    original = Str_Of(info.originalLang)
    first = Lang_Resolve(Str_Of(info.subLang), original)
    second = Lang_Resolve(Str_Of(info.subLang2), original)
    audio = Lang_Norm(audioLang)
    useForced = Bool_Of(info.forcedSubs, true)
    if useForced
        if audio = "" or audio = "und" then return { act: "wait", primary: false }
        target = ""
        if first <> ""
            ' Already hearing the subtitle language: only the foreign parts need text.
            if Lang_Matches(audio, first) then target = first
        else
            heard = Lang_Resolve(Str_Of(info.audioLang), original)
            if heard = "" then heard = Lang_Norm(Lang_Device())
            if Lang_Matches(audio, heard) then target = audio
        end if
        if target <> ""
            best = Tracks_Best(items, target, true)
            if best <> invalid then return { act: "track", item: best, primary: true }
            return { act: "off", primary: false }
        end if
    end if
    if first = "" then return { act: "off", primary: true }
    best = Tracks_Best(items, first, false)
    if best <> invalid then return { act: "track", item: best, primary: true }
    if second <> ""
        best = Tracks_Best(items, second, false)
        if best <> invalid then return { act: "track", item: best, primary: false }
    end if
    return { act: "off", primary: false }
end function

' The closest language first, then one without sound descriptions, then list order.
function Tracks_Best(items as object, wanted as string, forced as boolean) as dynamic
    best = invalid
    bestScore = 0
    for each t in items
        score = Lang_MatchScore(Str_Of(t.langKey), wanted) * 2
        if score > 0 and Bool_Of(t.forced, false) = forced
            if not Bool_Of(t.sdh, false) then score = score + 1
            if score > bestScore
                bestScore = score
                best = t
            end if
        end if
    end for
    return best
end function

' One card in the subtitle column. seen numbers the ones that would look the same.
function Tracks_SubCard(t as object, seen as object) as object
    title = Str_Of(t.release)
    meta = []
    if t.sourceType = "internal"
        if title <> "" then meta.Push(title)
        title = Lang_Name(Str_Of(t.langKey))
        meta.Push(L("Integrado"))
    else if title = ""
        title = Str_Of(t.provider)
    else
        meta.Push(Str_Of(t.provider))
    end if
    tags = []
    if Bool_Of(t.forced, false) then tags.Push(L("Forzados"))
    if Bool_Of(t.sdh, false) then tags.Push("SDH")
    meta.Append(tags)
    key = title + "|" + meta.Join("|")
    n = ToInt(seen[key], 0) + 1
    seen[key] = n
    if n > 1 then title = title + " " + n.ToStr()
    return { title: title, meta: meta.Join("  ·  "), badge: Str_Of(t.format) }
end function

function Tracks_AudioCard(t as object, number as integer) as object
    code = Str_Of(t.Language)
    lang = ""
    if code <> "" and Lang_Norm(code) <> "und" then lang = Lang_Name(code)
    title = Str_Of(t.Name).Trim()
    if title = "" then title = Str_Of(t.Description).Trim()
    if title = "" or LCase(title) = LCase(code) then title = lang
    if title = "" then title = L("Pista ") + number.ToStr()
    meta = []
    if lang <> "" and LCase(lang) <> LCase(title) then meta.Push(lang)
    fmt = Tracks_Codec(Str_Of(t.Format))
    if fmt <> "" and Instr(1, LCase(title), LCase(fmt)) = 0 then meta.Push(fmt)
    return { title: title, meta: meta.Join("  ·  "), badge: "" }
end function

function Tracks_Codec(raw as string) as string
    f = LCase(raw.Trim())
    if f = "" then return ""
    if Instr(1, f, "eac3") > 0 or Instr(1, f, "ec-3") > 0 or Instr(1, f, "e-ac-3") > 0 then return "Dolby Digital Plus"
    if Instr(1, f, "ac3") > 0 or Instr(1, f, "ac-3") > 0 then return "Dolby Digital"
    if Instr(1, f, "truehd") > 0 then return "Dolby TrueHD"
    if Left(f, 3) = "aac" then return "AAC"
    if Left(f, 3) = "dts" then return "DTS"
    return UCase(raw.Trim())
end function
