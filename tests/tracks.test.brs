' uses: components/Config.brs components/I18n.brs components/Util.brs components/Tracks.brs
sub Main()
    ok = true
    full = MakeSub("en", false, false)
    sdh = MakeSub("en", false, true)
    forced = MakeSub("en", true, false)
    spanish = MakeSub("es", false, false)
    info = { subLang: "en", subLang2: "off", audioLang: "en", forcedSubs: true, originalLang: "en" }

    ok = Check("english audio: no full subtitles", Act(Tracks_PickSub([full, sdh, spanish], info, "eng")), "off") and ok
    ok = Check("english audio: forced ones", Act(Tracks_PickSub([full, forced], info, "eng")), "en forced") and ok
    ok = Check("forced ones may still arrive", Yes(Tracks_PickSub([full], info, "eng").primary), "no") and ok
    ok = Check("japanese audio: full subtitles", Act(Tracks_PickSub([forced, sdh, full], info, "jpn")), "en") and ok
    ok = Check("only with sound descriptions", Act(Tracks_PickSub([sdh], info, "jpn")), "en sdh") and ok
    ok = Check("never forced for foreign audio", Act(Tracks_PickSub([forced], info, "jpn")), "off") and ok
    ok = Check("audio not known yet", Act(Tracks_PickSub([full], info, "")), "wait") and ok
    ok = Check("other language's forced ones", Act(Tracks_PickSub([MakeSub("es", true, false)], info, "eng")), "off") and ok

    info.forcedSubs = false
    ok = Check("setting off: full subtitles", Act(Tracks_PickSub([forced, full], info, "eng")), "en") and ok
    info.forcedSubs = true
    info.subLang2 = "es"
    r = Tracks_PickSub([spanish], info, "jpn")
    ok = Check("second language", Act(r) + " " + Yes(r.primary), "es no") and ok
    info.subLang = "off"
    ok = Check("subtitles off", Act(Tracks_PickSub([full, spanish], info, "eng")), "off") and ok
    ok = Check("subtitles off, forced ones", Act(Tracks_PickSub([full, forced], info, "eng")), "en forced") and ok

    seen = {}
    a = Tracks_SubCard(MakeSub("en", false, false), seen)
    b = Tracks_SubCard(MakeSub("en", false, false), seen)
    ok = Check("same names are numbered", Yes(a.title <> b.title and b.title = a.title + " 2"), "yes") and ok
    c = Tracks_AudioCard({ Language: "eng", Name: "Surround 5.1", Format: "eac3" }, 1)
    ok = Check("audio name", c.title, "Surround 5.1") and ok
    ok = Check("audio format", Yes(Instr(1, c.meta, "Dolby Digital Plus") > 0), "yes") and ok
    ok = Check("Roku made name", Tracks_Name("#uniq:English [Dolby 5.1](2)"), "English [Dolby 5.1]") and ok
    ok = Check("Roku made empty name", Tracks_AudioCard({ Language: "ita", Name: "#uniq:(1)", Format: "eac3" }, 1).title, Lang_Name("ita")) and ok
    own = { sourceType: "internal", langKey: "en", release: "English [SDH]", provider: "x", url: "f1" }
    own2 = { sourceType: "internal", langKey: "en", release: "Other", provider: "x", url: "f2" }
    web = { sourceType: "addon", langKey: "en", release: "", provider: "Web", id: "7", url: "w1" }
    ok = Check("remembered file track", Tracks_FindSub([own2, web, own], Tracks_SubMemo(own)).url, "f1") and ok
    ok = Check("another file, same language", Tracks_FindSub([web, own2], Tracks_SubMemo(own)).url, "f2") and ok
    ok = Check("no file track: the add-on's", Tracks_FindSub([web], Tracks_SubMemo(own)).url, "w1") and ok
    ok = Check("remembered add-on", Tracks_FindSub([own, web], Tracks_SubMemo(web)).url, "w1") and ok
    ok = Check("another episode's add-on", Yes(Tracks_FindSub([own], Tracks_SubMemo(web)) = invalid), "yes") and ok
    ita = { Language: "ita", Name: "#uniq:(1)" }
    eng = { Language: "eng", Name: "Commentary" }
    ok = Check("remembered audio", Tracks_FindAudio([eng, ita], Tracks_AudioMemo(ita)).Language, "ita") and ok
    ok = Check("audio not there", Yes(Tracks_FindAudio([eng], Tracks_AudioMemo(ita)) = invalid), "yes") and ok
    if ok then print "ALL PASSED"
end sub

function MakeSub(lang as string, forced as boolean, sdh as boolean) as object
    return { langKey: lang, forced: forced, sdh: sdh, provider: "Add-on", sourceType: "addon", release: "", format: "SRT" }
end function

function Act(r as object) as string
    if r.act <> "track" then return r.act
    s = r.item.langKey
    if r.item.forced then s = s + " forced"
    if r.item.sdh then s = s + " sdh"
    return s
end function

function Yes(v as boolean) as string
    if v then return "yes"
    return "no"
end function

function Check(name as string, got as string, want as string) as boolean
    if got = want then return true
    print "FAILED "; name; ": got "; got; ", want "; want
    return false
end function
