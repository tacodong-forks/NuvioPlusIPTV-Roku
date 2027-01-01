' uses: components/Util.brs components/I18n.brs components/Config.brs components/ForkConfig.brs components/Store.brs components/IptvLists.brs components/SetupSync.brs components/Source.brs components/SourceSync.brs components/Stalker.brs components/StalkerSync.brs
sub Main()
    ok = true
    xt = J("{'id':'p1','name':'Strong','url':'','enabled':true,'userAgent':'','xtreamServer':'http://strong.example:80','xtreamUsername':'me','xtreamPassword':'secret','importLive':true,'importVod':true,'catchupTimezone':'Europe/London','guidesOff':['g1']}")
    m3 = J("{'id':'p2','name':'Free','url':'http://free.example/list.m3u','enabled':true}")
    st = J("{'id':'p3','name':'Portal','sourceType':'stalker','stalkerConfig':{'mac':'x'}}")

    ' Android's entries read as this app's playlists
    a = SSync_Item(xt)
    ok = Check("xtream", FormatJson(a.src), J("{'name':'Strong','pass':'secret','server':'http://strong.example:80','type':'xtream','url':'','user':'me'}")) and ok
    ok = Check("m3u", SSync_Item(m3).src.type, "m3u") and ok
    ok = Check("stalker", SSync_Item(st).src = invalid, true) and ok
    ok = Check("off", SSync_Item(m3.Replace("true", "false")).off, true) and ok
    ok = Check("not live", SSync_Item(xt.Replace(J("'importLive':true"), J("'importLive':false"))).off, true) and ok

    ' JSON as text
    odd = J("{ 'Key':1, 'key':{'t':'s','v':['a, ]}','b\\'c','\ud83d\ude00é\\\\'],'n':12345678901234567890,'d':1.10,'e':-0.0,'f':1E+400}, 'E':[] , 'n':null}")
    f = SSync_Members(odd)
    ok = Check("members", f.Count(), 4) and ok
    ok = Check("key case", f[0].k + f[1].k, "Keykey") and ok
    ok = Check("value kept", f[1].v, J("{'t':'s','v':['a, ]}','b\\'c','\ud83d\ude00é\\\\'],'n':12345678901234567890,'d':1.10,'e':-0.0,'f':1E+400}")) and ok
    ok = Check("empty ones", SSync_Members(" {} ").Count() + SSync_Members("[ ]").Count(), 0) and ok
    for each bad in ["", "{", "[1,]", "[,1]", "[1] x", "{'a'}", "{'a':}", "{'a':1", "['a", "[1]'b'", "7"]
        ok = Check("bad " + bad, SSync_Members(J(bad)) = invalid, true) and ok
    end for
    inner = J("['a\\'b','c\\\\d','\u00e9\\n', 'é😀']")
    ok = Check("wrapped", SSync_Unwrap(SSync_Wrap(inner)), inner) and ok
    ok = Check("escapes", SSync_Unwrap(J("'\u005b\u0022\u003d\ud83d\ude00\\\\n\/\u0022\u005d\n'").Replace("\\\\n", "\\n")), J("['=\ud83d\ude00\n/']") + Chr(10)) and ok
    ok = Check("control character refused", SSync_Unwrap(J("'a\u0000b'")) = invalid, true) and ok

    ' The saved setup keeps every other key exactly
    data = "{" + J("'Favorites':{'t':'s','v':['a','\u00e9']},'favorites':{'t':'l','v':12345678901234567890},'playlists':{'v':") + SSync_Wrap("[" + m3 + "]") + J(",'t':'str','x':1},'z':{'t':'f','v':1.10}}")
    got = SSync_ReadPlaylists(data)
    ok = Check("list read", got.text, "[" + m3 + "]") and ok
    ok = Check("nothing changed, nothing different", SSync_WithPlaylists(data, got.text), data) and ok
    ok = Check("only the list changes", SSync_WithPlaylists(data, "[" + xt + "]"), data.Replace(SSync_Wrap("[" + m3 + "]"), SSync_Wrap("[" + xt + "]"))) and ok
    ok = Check("first list", SSync_ReadPlaylists(SSync_WithPlaylists("{}", "[" + xt + "]")).text, "[" + xt + "]") and ok
    ok = Check("list missing", SSync_ReadPlaylists("{}").ok, true) and ok
    for each bad in ["'not json'", "'[1,2'", "null", "'{}'", "5"]
        ok = Check("unreadable list " + bad, SSync_ReadPlaylists(J("{'playlists':{'t':'str','v':" + bad + "}}")).ok, false) and ok
    end for
    ok = Check("list as JSON", SSync_ReadPlaylists("{" + J("'playlists':{'v':[") + m3 + "]}}").text, "[" + m3 + "]") and ok
    body = J("{'revision':123456789012,'data':") + data + "}"
    ok = Check("reply", SSync_ReadReply(body).data, data) and ok
    ok = Check("save", SSync_Body(SSync_ReadReply(body).revision, "TV", "id", data), J("{'baseRevision':123456789012,'device':'TV','deviceId':'id','data':") + data + "}") and ok
    ok = Check("cut short", SSync_ReadReply(Left(body, Len(body) - 1)).ok, false) and ok

    ' A Roku with no playlists takes the saved ones
    r = SSync_Merge([], [], "A", L3(xt, m3, st), [])
    ok = Check("taken", Ids(r.all), "p1 p2") and ok
    ok = Check("taken: owner", r.all[0].owner, "A") and ok
    ok = Check("taken: nothing to save", r.remoteChanged, false) and ok
    ok = Check("taken: text as it was", r.text, L3(xt, m3, st)) and ok
    base = r.base
    p1 = r.all[0]
    p2 = r.all[1]
    r = SSync_Merge(base, r.all, "A", r.text, [])
    ok = Check("again: nothing", r.localChanged or r.remoteChanged, false) and ok

    ' First sync: the same playlist isn't doubled, and keeps its id here
    mine = { id: "src-1", type: "xtream", name: "Strong", server: "HTTP://strong.example/", user: "me", pass: "secret", epg: "http://epg", on: true, owner: "A", shared: true }
    other = { id: "src-2", type: "m3u", name: "Mine", url: "mine.example/a.m3u", on: true, owner: "A" }
    r = SSync_Merge([], [mine, other], "A", "[" + xt + "]", [])
    ok = Check("matched", Ids(r.all), "src-1 src-2") and ok
    ok = Check("matched: saved id", r.all[0].sid, "p1") and ok
    ok = Check("matched: own fields", r.all[0].epg + r.all[0].shared.ToStr(), "http://epgtrue") and ok
    kept = SSync_Members(r.text)
    ok = Check("matched: saved", kept.Count(), 2) and ok
    ok = Check("matched: untouched", kept[0].v, xt) and ok
    ok = Check("added", Saved(kept[1].v, "id") + " " + Saved(kept[1].v, "url") + " " + Saved(kept[1].v, "importLive") + " " + Saved(kept[1].v, "enabled"), "src-2 http://mine.example/a.m3u true true") and ok
    r = SSync_Merge(r.base, r.all, "A", r.text, [])
    ok = Check("matched: settled", r.localChanged or r.remoteChanged, false) and ok

    ' Adds and removals carry over in both directions
    p4 = { id: "p4", type: "m3u", name: "New here", url: "http://four.example", on: true, owner: "A" }
    p5 = J("{'id':'p5','name':'New there','url':'http://five.example'}")
    r = SSync_Merge(base, [p1, p4], "A", "[" + [xt, m3, st, p5].Join(",") + "]", ["p2", "old"])
    ok = Check("both ways here", Ids(r.all), "p1 p4 p5") and ok
    ok = Check("both ways there", SavedIds(r.text), "p1 p3 p5 p4") and ok
    ok = Check("removal is done", r.gone.Join(" "), "old") and ok
    r = SSync_Merge(base, [p1, p2], "A", L3(xt, m3, st), ["p2"])
    ok = Check("removal still being saved", Ids(r.all) + r.gone.Join(" "), "p1 p2p2") and ok
    readd = { id: "new", type: "m3u", name: "Free", url: p2.url, on: true, owner: "A" }
    r = SSync_Merge(base, [p1, readd], "A", L3(xt, m3, st), ["p2"])
    ok = Check("removed and added again", r.all[1].sid + r.gone.Count().ToStr() + r.remoteChanged.ToStr(), "p20false") and ok
    r = SSync_Merge(base, [p1, p2], "A", "[" + xt + "]", [])
    ok = Check("removed there", Ids(r.all) + r.remoteChanged.ToStr(), "p1false") and ok

    ' Missing here without anyone removing it: brought back, never removed there
    r = SSync_Merge(base, [], "A", L3(xt, m3, st), [])
    ok = Check("missing is not removed", Ids(r.all) + r.remoteChanged.ToStr(), "p1 p2false") and ok

    ' Edits
    here = SSync_Copy(p1)
    here.pass = "new"
    r = SSync_Merge(base, [here, p2], "A", L3(xt, m3, st), [])
    ok = Check("changed here", r.text, L3(xt.Replace("secret", "new"), m3, st)) and ok
    there = xt.Replace("Strong", "Strong 2")
    p1.epg = "http://epg"
    r = SSync_Merge(base, [p1, p2], "A", L3(there, m3, st), [])
    ok = Check("changed there", r.all[0].name + r.all[0].epg + r.remoteChanged.ToStr(), "Strong 2http://epgfalse") and ok
    r = SSync_Merge(base, [here, p2], "A", L3(there, m3, st), [])
    ok = Check("changed on both: saved copy wins", r.all[0].name + r.all[0].pass, "Strong 2secret") and ok

    ' A new playlist in Android's shape, there and back
    raw = SSync_ToCloud({ type: "xtream", name: "", server: "s/get.php?x=1", user: "u", pass: "p\'é" + Chr(34) }, "src-9")
    ok = Check("shape", Saved(raw, "sourceType") + Saved(raw, "name") + Saved(raw, "xtreamServer") + Saved(raw, "importVod"), "xtreamXtreamhttp://sfalse") and ok
    ok = Check("password", SSync_Item(raw).src.pass, "p\'é" + Chr(34)) and ok

    ' Fields only other apps use survive an edit
    extra = xt.Replace(J("'importVod'"), J("'dispatcharr':true,'Big':12345678901234567890,'importVod'"))
    r = SSync_Merge(base, [here, p2], "A", L3(extra, m3, st), [])
    ok = Check("other fields", r.text, L3(extra.Replace("secret", "new"), m3, st)) and ok

    ' Backup servers, lineup and Sports only, under the other apps' names
    full = extra.Replace(J("'dispatcharr'"), J("'xtreamBackupHosts':['http://two.example',' ','HTTP://three.example:80/'],'lineupM3uUrl':'http://l','sportsOnly':true,'dispatcharr'"))
    r = SSync_Merge([], [], "A", "[" + full + "]", [])
    got = r.all[0]
    ok = Check("settings: taken", got.backups.Join(" ") + " " + got.lineup + " " + got.sportsonly.ToStr() + " " + got.on.ToStr(), "http://two.example http://three.example http://l true true") and ok
    ok = Check("settings: nothing to save", r.remoteChanged, false) and ok
    again = SSync_Merge(r.base, r.all, "A", r.text, [])
    ok = Check("settings: settled", again.localChanged or again.remoteChanged, false) and ok
    here2 = SSync_Copy(got)
    here2.name = "Renamed"
    again = SSync_Merge(r.base, [here2], "A", r.text, [])
    ok = Check("settings: another edit leaves them as they were", again.text, "[" + full.Replace("Strong", "Renamed") + "]") and ok
    here2 = SSync_Copy(got)
    here2.backups = ["http://four.example"]
    here2.Delete("lineup")
    here2.Delete("sportsonly")
    again = SSync_Merge(r.base, [here2], "A", r.text, [])
    ok = Check("settings: changed here", again.text, "[" + full.Replace(J("['http://two.example',' ','HTTP://three.example:80/']"), J("['http://four.example']")).Replace("http://l", "").Replace(J("'sportsOnly':true"), J("'sportsOnly':false")) + "]") and ok
    again = SSync_Merge(r.base, r.all, "A", "[" + extra + "]", [])
    ok = Check("settings: cleared there", again.all[0].DoesExist("backups") or again.all[0].DoesExist("lineup") or again.all[0].DoesExist("sportsonly"), false) and ok
    ' Set there before this app knew these: the fingerprint it had then still counts.
    r = SSync_Merge(base, [p1, p2], "A", L3(full, m3, st), [])
    ok = Check("settings: arrive in an older setup", r.all[0].lineup + r.remoteChanged.ToStr(), "http://lfalse") and ok
    ok = Check("settings: none, old fingerprint", SSync_Print(p2), base[1].h) and ok
    raw = SSync_ToCloud({ type: "xtream", name: "N", server: "s", user: "u", pass: "p", backups: ["b.example"], sportsonly: true, lineup: "http://l/é" }, "n1")
    ok = Check("settings: new playlist", Saved(raw, "sportsOnly") + Saved(raw, "lineupM3uUrl") + FormatJson(SSync_Field(SSync_Members(raw), "xtreamBackupHosts")), J("truehttp://l/é['http://b.example']")) and ok
    raw = SSync_ToCloud({ type: "m3u", name: "N", url: "http://m", backups: ["b.example"], lineup: "x" }, "n2")
    ok = Check("settings: a plain playlist has none", Instr(1, raw, "sportsOnly") + Instr(1, raw, "xtreamBackupHosts") + Instr(1, raw, "lineupM3uUrl"), 0) and ok
    sports = m3.Replace(J("'enabled'"), J("'sportsOnly':true,'enabled'"))
    mark = SSync_Copy(p2)
    mark.on = false
    mark.syncoff = "off"
    r = SSync_Merge([{ i: "p2", h: SSync_Print(p2) }], [mark], "A", "[" + sports + "]", [])
    ok = Check("sports only: was off, now on", r.all[0].on.ToStr() + r.all[0].sportsonly.ToStr(), "truetrue") and ok

    ' An addon's channel list, as Android saves it
    add = J("{'id':'a1','name':'World','sourceType':'addon','url':'https://add.example/key','addonType':'tv','addonCatalog':'all','guideNameMatch':false}")
    r = SSync_Merge([], [], "A", "[" + add + "]", [])
    ok = Check("addon: taken", r.all[0].type + r.all[0].url + r.all[0].addontype + r.all[0].addoncat, "addonhttps://add.example/keytvall") and ok
    again = SSync_Merge(r.base, r.all, "A", r.text, [])
    ok = Check("addon: settled", again.localChanged or again.remoteChanged or again.text <> "[" + add + "]", false) and ok
    raw = SSync_ToCloud(r.all[0], "a2")
    ok = Check("addon: there and back", Saved(raw, "sourceType") + FormatJson(SSync_Item(raw).src), "addon" + FormatJson(SSync_Item(add).src)) and ok
    two = SSync_Copy(r.all[0])
    two.id = "b"
    two.addoncat = "other"
    ok = Check("addon: another of its lists", SSync_Merge([], [two], "A", "[" + add + "]", []).all.Count(), 2) and ok

    ' Profiles: each syncs its own, others' are never touched or sent
    theirs = { id: "p1", type: "m3u", name: "Kid", url: "http://kid.example", on: true, owner: "B" }
    r = SSync_Merge([], [theirs], "A", "[" + xt + "]", [])
    ok = Check("other profile kept", r.all[0].name + r.all[0].owner, "KidB") and ok
    ok = Check("other profile not sent", r.text + r.remoteChanged.ToStr(), "[" + xt + "]false") and ok
    ok = Check("own copy", r.all[1].sid + r.all[1].owner + (r.all[1].id <> "p1").ToStr(), "p1Atrue") and ok
    r = SSync_Merge(r.base, r.all, "A", "[]", [])
    ok = Check("removed there: only this profile's", Ids(r.all) + r.all[0].owner, "p1B") and ok
    sharing = { id: "k", type: "m3u", name: "Free", url: "http://free.example/list.m3u", on: true, owner: "B", shared: true }
    r = SSync_Merge([], [sharing], "A", "[" + m3 + "]", [])
    ok = Check("already shared with this profile", Ids(r.all) + r.remoteChanged.ToStr(), "kfalse") and ok

    ' Turned off
    off = SSync_Copy(p2)
    off.on = false
    r = SSync_Merge(base, [p1, off], "A", L3(xt, m3, st), [])
    ok = Check("off here is not removed", r.text + r.all[1].on.ToStr() + r.localChanged.ToStr(), L3(xt, m3, st) + "falsefalse") and ok
    m3off = m3.Replace("true", "false")
    r = SSync_Merge(base, [p1, p2], "A", L3(xt, m3off, st), [])
    ok = Check("off there: off here", Ids(r.all) + r.all[1].on.ToStr() + r.remoteChanged.ToStr(), "p1 p2falsefalse") and ok
    again = SSync_Merge(r.base, r.all, "A", L3(xt, m3, st), [])
    ok = Check("on there: on here", again.all[1].on.ToStr() + Str_Of(again.all[1].syncoff), "true") and ok
    r.all[1].on = true
    again = SSync_Merge(r.base, r.all, "A", L3(xt, m3off, st), [])
    ok = Check("turned on by hand: stays on", again.all[1].on.ToStr() + again.localChanged.ToStr(), "truefalse") and ok
    r = SSync_Merge(base, [p1, off], "A", L3(xt, m3off, st), [])
    r = SSync_Merge(r.base, r.all, "A", L3(xt, m3, st), [])
    ok = Check("turned off by hand: stays off", r.all[1].on, false) and ok
    ok = Check("off there: not added", SSync_Merge([], [], "A", "[" + m3off + "]", []).all.Count(), 0) and ok
    changed = J("{'id':'p2','sourceType':'stalker','stalkerConfig':{'mac':'x'}}")
    r = SSync_Merge(base, [p1, p2], "A", "[" + xt + "," + changed + "]", [])
    ok = Check("became another kind: both kept", Ids(r.all) + SavedIds(r.text) + r.remoteChanged.ToStr(), "p1 p2p1 p2false") and ok

    ' Entries nobody understands stay
    strange = J("[7,'x',{'name':'no id','url':'http://n'},") + m3 + "]"
    r = SSync_Merge([], [p4], "A", strange, [])
    ok = Check("strange entries", Left(r.text, Len(strange) - 1), Left(strange, Len(strange) - 1)) and ok
    ok = Check("ids differ by case", Ids(SSync_Merge([], [], "A", "[" + m3 + "," + m3.Replace("p2", "P2").Replace("free", "f2") + "]", []).all), "p2 P2") and ok

    ' Who may sync
    token = "h.eyJzdWIiOiJ1c2VyLTEifQ.s"
    ok = Check("account", SSync_Uid(token), "user-1") and ok
    integ = { nuvioUrl: "https://nuvio.test", nuvioAccess: token }
    ok = Check("can", SSync_CanUse(integ, "https://sync.test", "https://nuvio.test/"), true) and ok
    ok = Check("no address", SSync_CanUse(integ, "", "https://nuvio.test"), false) and ok
    ok = Check("custom server", SSync_CanUse(integ, "https://sync.test", "https://other.test"), false) and ok
    integ.nuvioAccess = ""
    ok = Check("signed out", SSync_CanUse(integ, "https://sync.test", "https://nuvio.test"), false) and ok
    ok = Check("off until turned on", SSync_State("user-1", "A").on, false) and ok
    SSync_SaveState("user-1", "A", { on: true, base: base })
    ok = Check("on for one profile", SSync_State("user-1", "A").on.ToStr() + SSync_State("user-1", "B").on.ToStr() + SSync_State("user-2", "A").on.ToStr(), "truefalsefalse") and ok
    ok = Check("old state keeps sharing enabled", SSync_State("user-1", "A").playlists and SSync_State("user-1", "A").sports, true) and ok
    SSync_SaveState("user-1", "B", { on: true, base: [], playlists: false, sports: true })
    ok = Check("separate profile sharing choices", not SSync_State("user-1", "B").playlists and SSync_State("user-1", "A").playlists, true) and ok
    ok = Check("agreement kept", FormatJson(SSync_State("user-1", "A").base), FormatJson(base)) and ok
    ' Something stored that isn't a list must not count as "no playlists"
    ok = Check("nothing stored", SSync_Local().Count(), 0) and ok
    St_Section().Write("iptvLists", "{}")
    ok = Check("unreadable list", SSync_Local() = invalid, true) and ok

    ' A single setup across all four source types, preserving raw future data.
    portal = J("{'id':'mag','name':'Portal','sourceType':'stalker','sportsOnly':true,'stalkerConfig':{'portalUrl':'http://portal.example/c/','mac':'02:00:00:00:00:02','future':1.2300}}")
    addon = J("{'id':'addon','name':'Addon','sourceType':'addon','url':'http://addon.example','addonType':'tv','addonCatalog':'tv-fixture','futureAddon':['unknown']}")
    mixed = "[" + xt + "," + m3 + "," + portal + "," + addon + "]"
    outer = "{" + J("'playlists':{'t':'array','futureWrapper':1.10,'v':") + mixed + J("},'futureSetup':{'large':12345678901234567890}}")
    pulled = SSync_Merge([], [], "A", SSync_ReadPlaylists(outer).text, [])
    ok = Check("mixed import", Ids(pulled.all), "p1 p2 mag addon") and ok
    ok = Check("mixed portal Sports-only", Source_SportsOnly(pulled.all[2]), true) and ok
    ok = Check("mixed addon catalog", pulled.all[3].addoncat, "tv-fixture") and ok
    pulled.all[0].backups = ["http://backup.example"]
    pulled.all[1].name = "Local M3U edit"
    pulled.all[2].mac = "02:00:00:00:00:03"
    pulled.all[3].name = "Local addon edit"
    pushed = SSync_Merge(pulled.base, pulled.all, "A", mixed, [])
    saved = SSync_WithPlaylists(outer, pushed.text)
    ok = Check("mixed push", pushed.remoteChanged and not pushed.localChanged, true) and ok
    for each field in ["'futureWrapper':1.10", "'future':1.2300", "'futureAddon':['unknown']", "'futureSetup':{'large':12345678901234567890}"]
        ok = Check("unknown kept " + field, Instr(1, saved, J(field)) > 0, true) and ok
    end for
    fresh = SSync_Merge([], [], "A", SSync_ReadPlaylists(saved).text, [])
    ok = Check("backups round trip", Source_Backups(fresh.all[0]).Join(" "), "http://backup.example") and ok
    ok = Check("M3U round trip", fresh.all[1].name, "Local M3U edit") and ok
    ok = Check("portal round trip", fresh.all[2].mac, "02:00:00:00:00:03") and ok
    ok = Check("addon round trip", fresh.all[3].name, "Local addon edit") and ok
    fresh.all[2].shared = true
    fresh.all[2].shareto = ["B"]
    guest = SSync_Merge([], fresh.all, "B", "[" + portal.Replace("00:02", "00:03") + "]", [])
    ok = Check("shared portal not copied into guest", Ids(guest.all), "p1 p2 mag addon") and ok
    ok = Check("portal still Sports-only for guest", Iptv_Visible(guest.all[2], "B") and Source_SportsOnly(guest.all[2]), true) and ok
    for each broken in ["{ }", "[unreadable]", "[1,]"]
        stopped = SSync_Merge(fresh.base, fresh.all, "A", broken, ["mag"])
        ok = Check("unreadable merge changes nothing " + broken, stopped.ok or stopped.localChanged or stopped.remoteChanged, false) and ok
    end for

    if ok then print "ALL PASSED"
end sub

' JSON written with ' for the quotes, and \\ for one backslash
function J(text as string) as string
    return text.Replace("\\", "\").Replace("'", Chr(34))
end function

function L3(a as string, b as string, c as string) as string
    return "[" + a + "," + b + "," + c + "]"
end function

function Ids(list as object) as string
    out = []
    for each lst in list
        out.Push(lst.id)
    end for
    return out.Join(" ")
end function

function SavedIds(text as string) as string
    out = []
    for each e in SSync_Members(text)
        out.Push(SSync_Item(e.v).id)
    end for
    return out.Join(" ")
end function

function Saved(raw as string, key as string) as string
    v = SSync_Field(SSync_Members(raw), key)
    if IsBool(v) then return v.ToStr()
    return Str_Any(v)
end function

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if got = want then return true
    print "FAILED "; name; ": got "; got; ", want "; want
    return false
end function
