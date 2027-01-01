' uses: components/Util.brs components/KeyIndex.brs components/I18n.brs components/Config.brs components/ForkConfig.brs components/Store.brs components/IptvLists.brs components/IptvPrefs.brs components/Iptv.brs components/Catch.brs components/CatchData.brs components/VodBuild.brs components/SetupSync.brs components/Source.brs components/SourceSync.brs components/SourceLoad.brs components/SourceLive.brs components/SourceUi.brs components/SourceWeb.brs components/Addon.brs components/SourceAddon.brs components/SourceDraft.brs components/Stalker.brs components/StalkerSync.brs
sub Main()
    ok = true

    ' Addresses
    ok = Check("host", Source_Host(" HTTP://Two.Example:80/ "), "http://two.example") and ok
    ok = Check("host with a path", Source_Host("two.example:8080/tv/"), "http://two.example:8080/tv") and ok
    ok = Check("whole address pasted", Source_Host("http://two.example/get.php"), "http://two.example") and ok
    for each bad in ["", "http://", "http://u:p@two.example", "two.example/get.php?username=u", "two example", "ftp://two.example"]
        ok = Check("no host: " + bad, Source_Host(bad), "") and ok
    end for
    ok = Check("list", Source_HostList(["two.example", "", "HTTP://TWO.example/", "one.example", 5, "three.example"], "http://one.example:80/").Join(" "), "http://two.example http://three.example") and ok
    ok = Check("five at most", Source_HostList(["a.x", "b.x", "c.x", "d.x", "e.x", "f.x"], "m.x").Count(), 5) and ok
    ok = Check("url", Source_CleanUrl(" lists.example/a.m3u ") + Source_CleanUrl("http://"), "http://lists.example/a.m3u") and ok

    ' Which server is used
    m.global = FakeGlobal()
    xt = { id: "x1", type: "xtream", name: "Main", server: "http://one.example:8080/", user: "me@x", pass: "p w", on: true, backups: ["http://two.example", "http://three.example/tv"] }
    plain = { id: "x2", type: "xtream", name: "Other", server: "http://four.example", user: "u", pass: "p", on: true }
    Source_Publish([xt, plain])
    ok = Check("only logins with backups", Source_Logins().Count(), 1) and ok
    live = "http://one.example:8080/live/me@x/p w/7.m3u8"
    ok = Check("main first", Source_Routes(live).Join(" | "), live + " | http://two.example/live/me@x/p w/7.m3u8 | http://three.example/tv/live/me@x/p w/7.m3u8") and ok
    ok = Check("nobody else's address", Source_Routes("http://one.example:8080/live/you/p/7.m3u8").Count(), 1) and ok
    ok = Check("another server", Source_Url("http://four.example/live/u/p/1.m3u8"), "http://four.example/live/u/p/1.m3u8") and ok
    api = "http://one.example:8080/player_api.php?username=me%40x&password=p%20w"
    Source_Use(Source_Routes(api)[1])
    ok = Check("moved on", Source_Url(live), "http://two.example/live/me@x/p w/7.m3u8") and ok
    ok = Check("the api too", Source_Url(api + "&action=get_live_streams"), "http://two.example/player_api.php?username=me%40x&password=p%20w&action=get_live_streams") and ok
    Source_Publish([xt])
    ok = Check("a reload keeps it", Source_Logins()[0].at, 1) and ok
    at = Source_Attempts([{ url: live, fmt: "hls" }, { url: live + "?b", fmt: "ts" }, { url: live + "?c", fmt: "" }])
    ok = Check("ways to open", at.Count(), 7) and ok
    ok = Check("server in use first", Left(at[2].url, 19) + " " + Left(at[3].url, 24) + " " + at[4].fmt, "http://two.example/ http://one.example:8080/ ts") and ok
    xt.backups = ["http://three.example/tv"]
    Source_Publish([xt])
    ok = Check("other servers: start over", Source_Logins()[0].at, 0) and ok
    ok = Check("refused is an answer", FormatJson([Source_Down(401), Source_Down(403), Source_Down(404), Source_Down(200)]), "[false,false,false,false]") and ok
    ok = Check("down", FormatJson([Source_Down(0), Source_Down(-6), Source_Down(502)]), "[true,true,true]") and ok

    ' Trying servers in the player
    m.playingKey = "x1:7"
    m.altIdx = 0
    m.lastPos = -1
    m.video = { errorStr: "" }
    ok = Check("player: main", Source_LiveUrl(live), live) and ok
    ok = Check("player: next", Source_LiveNext(true), true) and ok
    ok = Check("player: backup", Left(Source_LiveUrl(live), 24), "http://three.example/tv/") and ok
    Source_LiveOk()
    ok = Check("player: it stays", Source_Logins()[0].at, 1) and ok
    m.playingKey = "x1:8"
    Source_LiveUrl(live)
    m.video.errorStr = "error code: 403"
    ok = Check("player: refused", Source_LiveNext(true), false) and ok
    m.video.errorStr = ""
    ok = Check("player: other one", Source_LiveNext(true), true) and ok
    Source_LiveUrl(live)
    ok = Check("player: all tried", Source_LiveNext(true), false) and ok
    Source_LiveUrl(live)
    ok = Check("player: once each", Source_LiveNext(true), false) and ok
    Source_Publish([])
    ok = Check("no backups, no change", Source_Routes(live).Count(), 1) and ok

    ' A lineup
    ch = []
    ch.Push({ k: "x1:1", n: "UK | BBC One", l: "a", g: "UK", e: "bbc1.uk", t: "bbc1.uk", s: "x1", u: "u1", cu: "cu1" })
    ch.Push({ k: "x1:2", n: "Sky  Sport", l: "b", g: "UK", e: "", t: "", s: "x1", u: "u2" })
    ch.Push({ k: "x1:3", n: "Twice", l: "", g: "UK", e: "same", t: "same", s: "x1", u: "u3" })
    ch.Push({ k: "x1:4", n: "Twice", l: "", g: "UK", e: "same", t: "same", s: "x1", u: "u4" })
    path = "tmp:/lineup.m3u"
    q = Chr(34)
    text = "#EXTM3U|#EXTINF:-1 group-title='Sport' tvg-logo='L',Sky|http://gone.example/live/me@x/p w/2.ts|#EXTINF:-1 tvg-id='bbc1.uk' group-title='News',BBC 1|http://proxy.example/a|#EXTINF:-1 group-title='Sport',sky sport|http://proxy.example/b|#EXTINF:-1 tvg-id='same',Twice|http://proxy.example/c|#EXTINF:-1,Third|http://one.example:8080/u/p/3|#EXTINF:-1,Foreign|http://else.example/u/p/4|#EXTINF:-1 tvg-id='new' tvg-name='UK | BBC One',One|http://proxy.example/d|#EXTINF:-1,Film|http://one.example:8080/movie/u/p/1.mp4|"
    parts = text.Replace("'", q).Split("|http")
    text = parts.Join(Chr(10) + "http").Replace("|#EXT", Chr(10) + "#EXT").Replace("|" + Chr(10), Chr(10))
    WriteAsciiFile(path, text)
    entries = []
    m.srcNames = true
    Iptv_ParseM3u(path, xt, entries, [])
    m.srcNames = false
    got = Source_ApplyLineup(entries, ch, "http://one.example:8080", "me@x", "p w")
    keys = []
    for each c in got
        keys.Push(c.k + "=" + c.n)
    end for
    ok = Check("lineup", keys.Join(", "), "x1:2=Sky, x1:1=BBC 1, x1:2|lineup#2=sky sport, x1:3=Third, x1:1|lineup#2=One") and ok
    ok = Check("lineup: its look, the account's address", got[0].l + got[0].g + got[0].u + " " + got[1].g + got[1].l + got[1].u + got[1].cu, "LSportu2 Newsau1cu1") and ok
    ok = Check("lineup: twice is not merged", Iptv_Merge(got).Count(), 5) and ok
    ok = Check("stream id", Source_StreamId("2|lineup#2") + Source_StreamId("7"), "27") and ok
    ok = Check("no lineup, no channels", Source_ApplyLineup([], ch, "s", "u", "p").Count(), 0) and ok

    ' Sports only: kept apart, and its guide wanted
    free = { id: "f", type: "m3u", name: "Free", url: "http://f", on: true }
    hub = { id: "h", type: "m3u", name: "Hub", url: "http://h", on: true, sportsonly: true }
    m.vod = { total: 0, groups: [], xtream: [] }
    shown = []
    Source_ParseM3u(path, hub, shown, [])
    ok = Check("sports only: not shown", shown.Count(), 0) and ok
    ok = Check("sports only: no movies, theirs kept", m.vod.total = 0 and m.vod.groups.Count() = 0, true) and ok
    pack = Iptv_Pack({ ok: true, errors: [], channels: shown })
    errors = []
    Source_Finish(pack, errors)
    ok = Check("sports only: guide", pack.wanted.DoesExist("bbc1.uk") and pack.count = 0, true) and ok
    rows = Source_SportsRows().Split(Chr(10))
    ok = Check("sports only: for Sports", rows.Count(), 7) and ok
    Source_Finish(pack, errors)
    ok = Check("sports only: switched off", Source_SportsRows(), "") and ok
    ok = Check("no settings, same signature", Iptv_Sig([free]), "v5,f|http://f||||true") and ok
    ok = Check("settings change it", Iptv_Sig([hub]) <> Iptv_Sig([{ id: "h", url: "http://h" }]), true) and ok

    ' Its channel in the player while a game plays
    m.all = ["a" + Chr(9) + "A"]
    m.allKeys = ["a"]
    m.allGroups = ["G"]
    m.keyIndex = Key_Build(["a"])
    m.view = [0]
    m.recCache = {}
    m.playingKey = ""
    m.srcRow = Source_Row({ k: "h:1", n: "Game", g: "", l: "", u: "http://h/1", e: "e", alts: "", cu: "" })
    Source_AddExtra("h:1")
    ok = Check("player: added", Key_At("h:1") = 1 and m.view[0] = 1 and Source_ExtraCount() = 1 and Source_IsExtra("h:1"), true) and ok
    Source_AddExtra("h:1")
    ok = Check("player: once", m.all.Count(), 2) and ok
    Source_LiveStop()
    ok = Check("player: gone after", m.all.Count() = 1 and m.view.Count() = 0 and not Key_Has("h:1") and Source_ExtraCount() = 0, true) and ok

    ' Channels of an addon
    man = ParseJson("{'catalogs':[{'type':'tv','id':'all','name':'World TV (tv)','extra':[{'name':'genre','isRequired':true,'options':['US',' UK ','US']},{'name':'skip'}]},{'type':'tv','id':'r','name':'Replays'},{'type':'tv','id':'s','name':'Find','extra':[{'name':'search','isRequired':true}]},{'type':'movie','id':'m','name':'Films'},{'type':'channel','id':'c','extraSupported':['genre'],'genres':['News']}]}".Replace("'", q))
    lists = Source_AddonLists(man)
    ok = Check("addon: lists", lists.Count().ToStr() + lists[0].name + lists[1].name, "2World TVc") and ok
    ok = Check("addon: groups", Source_AddonGroups(lists[0].cat).Join("|") + " " + Source_AddonGroups(lists[1].cat).Join("|"), "US|UK News") and ok
    pl = { id: "ad", type: "addon", name: "World TV", url: "http://add.example/key?x=1", addontype: "tv", addoncat: "all" }
    got = []
    seen = {}
    page = ParseJson("[{'id':'us:1','type':'tv','name':'One','logo':'http://l'},{'id':'us:1','name':'Again'},{'id':'2','name':'Two','poster':'x','genres':['Kids']},{'name':'none'}]".Replace("'", q))
    ok = Check("addon: page", Source_AddonPage(page, pl, "", seen, got), 2) and ok
    ok = Check("addon: channel", got[0].k + " " + got[0].g + " " + got[0].l + " " + got[1].g + " " + got[1].l, "ad:us:1 World TV http://l Kids ") and ok
    ok = Check("addon: what to ask", got[0].u, "addon-ref:http://add.example/key/stream/tv/us%3A1.json?x=1") and ok
    links = Source_AddonLinks(ParseJson("{'streams':[{'name':'Support us','url':'http://a'},{'infoHash':'x'},{'url':'http://b','behaviorHints':{'proxyHeaders':{'request':{'Referer':'http://r'}}}},{'url':'http://b'}]}".Replace("'", q)))
    ok = Check("addon: links", links.Count().ToStr() + links[0].url + links[0].headers.Join(","), "1http://bReferer: http://r") and ok

    ' The phone page
    lst = { type: "xtream", server: "http://one.example" }
    ok = Check("page", Source_WebApply(lst, { sports: true, backups: "two.example, three.example", lineup: "l.example/a.m3u" }), "") and ok
    state = Source_WebState(lst)
    ok = Check("page: saved", state.sports and state.backups.Count() = 2 and state.lineup = "http://l.example/a.m3u", true) and ok
    ok = Check("page: bad address", Source_WebApply(lst, { backups: "http://u:p@x" }) <> "", true) and ok
    Source_WebApply(lst, { sports: false, backups: "", lineup: "" })
    ok = Check("page: cleared", FormatJson(lst), "{'server':'http://one.example','type':'xtream'}".Replace("'", q)) and ok

    ok = Check("unchanged default format", Source_StreamFormat("http://example.test/a.ts?x=1", ""), "http://example.test/a.ts?x=1") and ok
    ok = Check("explicit HLS keeps query", Source_StreamFormat("http://example.test/a.ts?x=1", "m3u8"), "http://example.test/a.m3u8?x=1") and ok
    ok = Check("opaque stream does not change", Source_StreamFormat("http://example.test/a?x=1", "m3u8"), "http://example.test/a?x=1") and ok
    ok = Check("legacy guide override unchanged", Iptv_GuideUrls({epg: "http://guide.test/a"}, {list: ["http://guide.test/b"]}).Count(), 1) and ok
    ok = Check("explicit built-in guide adds provider XMLTV", Iptv_GuideUrls({epg: "http://guide.test/a", builtInGuide: true}, {list: ["http://guide.test/b"]}).Count(), 2) and ok
    sep = Chr(9)
    matched = ["addon:1", "Example Channel", "Example Group", "", "", ""].Join(sep)
    unmatched = ["addon:1", "Example Channel", "Example Group", "", "", "addon-unmatched:addon:1"].Join(sep)
    ok = Check("add-on guide option skips name index", Iptv_EpgNames(unmatched, {}).names.Count(), 0) and ok
    ok = Check("default add-on still matches by name", Iptv_EpgNames(matched, {}).names.Count() > 0, true) and ok
    if ok then print "ALL PASSED" else print "FAILED"
end sub

function FakeGlobal() as object
    return {
        sourceLogins: []
        hasField: function(name as string) as boolean
            return m.DoesExist(name)
        end function
        setField: function(name as string, value as dynamic) as boolean
            m[name] = value
            return true
        end function
    }
end function

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if type(got) = type(want) or (IsStr(got) and IsStr(want))
        if got = want then return true
    else if FormatJson(got) = FormatJson(want)
        return true
    end if
    print "not ok: "; name; " got "; FormatJson(got); " want "; FormatJson(want)
    return false
end function
