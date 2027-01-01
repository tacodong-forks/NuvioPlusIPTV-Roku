' uses: components/Util.brs components/SetupSync.brs components/SetupSyncLeagues.brs components/SetupSyncSections.brs components/SetupFavorites.brs components/tasks/SetupSyncTask.brs components/Store.brs components/Config.brs components/I18n.brs components/Source.brs components/SourceSync.brs components/Stalker.brs components/StalkerSync.brs
sub Main()
    a = "cloud|epg|News"
    b = "cloud||Two"
    c = "cloud|same|Ambiguous"
    d = "cloud||No fallback"
    cloud = SSC_Favorites(SSync_Members("{" + SR_Entry("favorites_p2", [a, b, c, d, a]) + "}"), "n2")
    SR_Check(cloud.favs.Count() = 4 and cloud.groups = invalid, "duplicate and missing")
    SR_Check(SSC_Favorites(SSync_Members("{" + SR_Entry("favorites_p2", [a]) + "}"), "n1").favs = invalid, "profile suffix")
    for each bad in ["v2", "json"]
        text = ("{" + SR_Entry("favorites", [a]) + "}").Replace(SSync_Raw("str"), SSync_Raw(bad))
        SR_Check(SSC_Favorites(SSync_Members(text), "n1").favs = invalid, "unknown format")
    end for
    aliases = { local: "cloud" }
    rows = [SR_Row("local:1", "epg", "News"), SR_Row("local:2", "", "Two"), SR_Row("local:3", "same", "Ambiguous"), SR_Row("local:4", "same", "Ambiguous"), SR_Row("local:5", "some-id", "No fallback")]
    for i = 1 to 20000
        rows.Push(SR_Row("local:z" + i.ToStr(), "epg", "Other"))
    end for
    projected = SCF_Project(rows, cloud, aliases)
    SR_Check(projected.favs[a] = "local:1" and projected.favs[b] = "local:2" and projected.favs[c] = "" and projected.favs[d] = "", "exact, ambiguous, fallback and large list")
    r = SCF_Favs(["mine", "local:2"], {}, projected.favs)
    SR_Check(r.local.Join(",") = "mine,local:2,local:1", "add without duplicates")
    missing = SCF_Favs(r.local, r.base, {})
    SR_Check(missing.local.Join(",") = "mine,local:2", "removed elsewhere, duplicate kept")
    veto = SCF_Favs(["mine", "local:2"], r.base, projected.favs)
    SR_Check(veto.local.Join(",") = "mine,local:2" and veto.base[a] = "", "removed here")
    g = { id: "custom", name: "Mine", keys: [a, a, b] }
    projected = SCF_Project(rows, { favs: invalid, groups: [g] }, aliases)
    group = SCF_Groups({}, {}, projected.groups)
    SR_Check(group.local.custom.keys.Join(",") = "local:1,local:2", "group membership")
    SR_Check(SCF_Groups(group.local, group.base, {}).local.Count() = 0, "group removed elsewhere")
    SR_Check(SCF_Groups({}, group.base, projected.groups).local.Count() = 0, "group removed here")
    changed = { custom: { name: "Edited", keys: ["local:1"] } }
    SR_Check(SCF_Groups(changed, group.base, {}).local.custom.name = "Edited", "locally edited group")
    who = { uid: "A", pid: "n1", epoch: "before" }
    SR_Check(SSC_Current(who, who) and not SSC_Current(who, invalid), "sign-out")
    SR_Check(not SSC_Current(who, { uid: "A", pid: "n2", epoch: "after" }), "profile switch")
    SR_Check(not SSC_Current(who, { uid: "A", pid: "n1", epoch: "after" }), "switched away and back")
    SR_Upload()
    print "ALL PASSED"
end sub

function SR_Row(id as string, tvg as string, title as string) as string
    return [id, title, "Group", "", "stream", "guide", "", "", tvg, title].Join(Chr(9))
end function

function SR_Entry(key as string, list as object) as string
    return SSync_Raw(key) + ":{" + SSync_Raw("t") + ":" + SSync_Raw("str") + "," + SSync_Raw("v") + ":" + SSync_Wrap(FormatJson(list)) + "}"
end function

sub SR_Check(ok as boolean, label as string)
    if ok then return
    print "FAILED " + label
    stop
end sub

sub SR_Upload()
    ' Capture the actual Task call sequence. Neither mode may serialize the
    ' receive fields or issue a second upload. Unknown sibling bytes must stay.
    fav = SR_Entry("favorites", ["cloud|epg|News"])
    grp = SR_Entry("custom_groups", [{ id: "custom:fixture", name: "Group", keys: ["cloud|epg|News"] }])
    sport = SSync_Raw("sports") + ":" + FormatJson({t: "str", v: FormatJson({region: "US", hiddenLeagues: ["league"]})})
    m.body = "{" + SSync_Raw("revision") + ":7," + SSync_Raw("data") + ":{" + fav + "," + grp + "," + sport + "}}"
    p = { uid: "fixture", pid: "n1", base: [], all: [{ id: "mine", type: "m3u", name: "Test", url: "https://fixture.invalid/list", owner: "n1", on: true }], gone: [], leagues: ["league"], leagueBase: [], playlists: true, sports: true, receiveFavorites: false, receiveAliases: {} }
    m.calls = []
    off = SSync_Once(p, SR_Request)
    baseline = m.calls
    SR_Check(off.ok and baseline.Count() = 2 and baseline[1].method = "PUT", "fixture uploads playlists and leagues")
    SR_Check(Instr(1, baseline[1].body, fav) > 0 and Instr(1, baseline[1].body, grp) > 0, "remote receive bytes preserved")
    SR_Check(Instr(1, baseline[1].body, SSync_Raw("playlists")) > 0 and Instr(1, baseline[1].body, sport) = 0, "both upload sections changed")
    p.receiveFavorites = true
    m.calls = []
    got = SSync_Once(p, SR_Request)
    SR_Check(got.ok and got.receive.cloud.favs.Count() = 1, "existing request receives favorites")
    SR_Check(FormatJson(m.calls) = FormatJson(baseline), "playlist and league request bytes unchanged")
    p.playlists = false
    p.sports = false
    m.calls = []
    got = SSync_Once(p, SR_Request)
    SR_Check(got.ok and m.calls.Count() = 1 and m.calls[0].method = "GET", "receive alone makes no write")
end sub

function SR_Request(method as string, p as object, body as string) as object
    m.calls.Push({method: method, body: body})
    return {ok: true, why: "", code: 200, body: m.body}
end function

function Sp_Region() as string
    return "US"
end function

function Sp_Data() as object
    return { leagues: [{ id: "league", regions: ["US"] }] }
end function
