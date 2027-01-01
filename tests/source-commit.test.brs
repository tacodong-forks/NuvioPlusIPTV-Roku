' uses: components/Util.brs components/I18n.brs components/Config.brs components/ForkConfig.brs components/Store.brs components/IptvLists.brs components/SetupSync.brs components/Source.brs components/SourceSync.brs components/Stalker.brs components/StalkerSync.brs components/SourceWeb.brs components/SourceDraft.brs components/IptvPrefs.brs
sub Main()
    pid = Iptv_Pid()
    tv = { id: "tv", type: "m3u", owner: pid, name: "TV", url: "http://tv.example/list.m3u", on: true }
    external = { id: "other", type: "m3u", owner: "other-profile", name: "Other", url: "http://other.example/list.m3u", on: true }
    St_Set("iptvLists", [tv, external])
    phone = Source_WebCommit("addIptv", { type: "stalker", name: "Portal", server: "http://portal.example/c/", mac: "02:00:00:00:00:05" })
    if not Check("phone add", phone.ok) then return
    portal = phone.savedIptv[1].id
    phone = Source_WebCommit("iptvExtra", { id: portal, sports: true })
    saved = StoredLists()
    ok = Check("two quick phone saves: registry", saved.Count() = 3 and saved[portal].sportsonly = true and saved.tv.name = "TV")

    ' TV applies its own edit while the next phone request is waiting on the render thread.
    pending = { id: portal, epg: "http://guide.example/epg.xml" }
    lists = Iptv_Lists()
    for each lst in lists
        if lst.id = "tv" then lst.name = "TV edit"
    end for
    Iptv_SaveLists(lists)
    phone = Source_WebCommit("iptvEpg", pending)
    saved = StoredLists()
    ok = Check("queued phone save preserves TV edit", phone.ok and saved[portal].epg = pending.epg and saved.tv.name = "TV edit") and ok

    ' Setup Sync re-merges its response against the then-current list before saving.
    s = SSync_Merge([], Iptv_All(), pid, "[]", [])
    pending = { id: portal }
    synced = { id: "cloud", type: "addon", name: "Cloud addon", url: "http://addon.example", addontype: "tv", addoncat: "test" }
    cloud = Left(s.text, Len(s.text) - 1) + "," + SSync_ToCloud(synced, synced.id) + "]"
    merged = SSync_Merge(s.base, Iptv_All(), pid, cloud, [])
    if not Check("cloud commit", merged.ok and merged.localChanged and not merged.remoteChanged) then return
    St_Set("iptvLists", merged.all)
    phone = Source_WebCommit("toggleIptv", pending)
    saved = StoredLists()
    ok = Check("queued phone save preserves synced and other profile playlists", phone.ok and saved[portal].on = false and saved.cloud.name = "Cloud addon" and saved.other.owner = "other-profile" and saved.tv.name = "TV edit") and ok
    before = saved.tv
    before.unknown = "keep"
    St_Set("iptvLists", [before, saved[portal], saved.other, saved.cloud])
    phone = Source_WebCommit("iptvExtra", { id: "tv", url: "http://invalid.example/replacement" })
    ok = Check("unvalidated change keeps old URL", not phone.ok and StoredLists().tv.url = before.url) and ok
    phone = Source_WebCommit("iptvExtra", { id: "tv", name: "Renamed", builtInGuide: false, guideShift: "15", userAgent: "Fixture Agent" })
    after = StoredLists().tv
    ok = Check("options patch preserves ID and unknown fields", phone.ok and after.unknown = "keep" and after.name = "Renamed" and after.builtInGuide = false and after.guideShift = 15 and after.userAgent = "Fixture Agent") and ok
    Iptv_SetPref("pin", "1234")
    Iptv_SetPref("lock_logins", true)
    ok = Check("locked phone editor rejects write", not Source_WebCommit("iptvExtra", { id: "tv", name: "Cannot change" }).ok) and ok
    ok = Check("locked phone add rejects write", not Source_WebCommit("addIptv", { url: before.url }).ok) and ok
    if ok then print "ALL PASSED"
end sub

function StoredLists() as object
    out = {}
    sec = CreateObject("roRegistrySection", "nuviotv")
    list = ParseJson(sec.Read("iptvLists"))
    if type(list) = "roArray"
        for each item in list
            out[item.id] = item
        end for
    end if
    return out
end function

function Check(label as string, ok as boolean) as boolean
    if not ok then print "FAILED "; label
    return ok
end function
