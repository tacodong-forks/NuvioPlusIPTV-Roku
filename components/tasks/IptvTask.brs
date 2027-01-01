sub init()
    m.top.functionName = "execute"
end sub

sub execute()
    mode = m.top.mode
    p = m.top.params
    if p = invalid then p = {}
    if mode = "sourceCheck"
        m.top.result = { ok: Source_CheckDraft(p.row) }
    else if mode = "load"
        m.iptvGen = ToInt(p.gen, 0)
        m.vodTaskPid = Str_Of(p.pid)
        force = Bool_Of(p.force, false)
        r = Iptv_Load(force, p.lists)
        failed = type(r.errors) = "roArray" and r.errors.Count() > 0
        pack = r.pack
        if pack = invalid then pack = { ok: Bool_Of(r.ok, false), errors: r.errors, count: 0 }
        pack.errors = r.errors
        count = ToInt(pack.count, 0)
        if count > 0
            pack.index = Key_Build(Str_Of(pack.keys).Split(Chr(10)))
            groupIndex = {}
            labels = Str_Of(pack.groups).Split(Chr(10))
            for index = 0 to labels.Count() - 1
                name = labels[index]
                if not groupIndex.DoesExist(name) then groupIndex[name] = []
                groupIndex[name].Push(index)
                Task_Yield(index, 300)
            end for
            pack.groupIndex = groupIndex
        end if
        m.top.channels = pack
        pack = invalid
        if count > 0 and App_Lite()
            Dbg_Log("iptv sent " + count.ToStr() + Dbg_Mem())
            clock = CreateObject("roTimespan")
            while not m.top.ack and clock.TotalMilliseconds() < 30000
                sleep(150)
            end while
            Dbg_Log("iptv ack " + clock.TotalMilliseconds().ToStr() + "ms")
            if count > Iptv_BigList() then sleep(3000)
        end if
        Lp_Step("show")
        Source_Check()
        if Bool_Of(r.vodChanged, false) then m.top.vod = { changed: true }
        wanted = r.wanted
        if type(wanted) <> "roAssociativeArray" then wanted = {}
        epgs = r.epgs
        if type(epgs) <> "roArray" then epgs = []
        epgs = Iptv_WithGuides(epgs)
        if Iptv_Stale()
            Dbg_Log("iptv load replaced, stop")
            Lp_Drop()
            return
        end if
        ' On Demand is waiting for its titles, and the guide can take minutes.
        m.vodMayRun = true
        if Bool_Of(p.vodFirst, false) and Vod_Building()
            if Vod_Finish() then m.top.vod = { changed: true }
            Lp_Step("movies")
        end if
        Vod_IfAsked()
        if not Vod_Building() then Vod_CopyTo("tmp:/")
        Stalker_Tidy(epgs)
        if epgs.Count() = 0
            if App_Lite() then Iptv_EpgDrop()
            m.top.result = { mode: "epg", ok: true, count: 0, none: true }
        else
            res = Iptv_Epg(force or Bool_Of(p.forceEpg, false), epgs, wanted, Iptv_RowsText())
            res.mode = "epg"
            m.top.result = res
            Lp_Add("programs", ToInt(res.count, 0))
        end if
        if not Vod_Building() then Vod_Resave()
        Lp_Save()
        wanted = invalid
        r = invalid
        m.vodMayRun = false
        if Vod_Building() and not Iptv_Stale()
            if App_Lite() then Dbg_Log("vod start" + Dbg_Mem())
            if Vod_Finish() then m.top.vod = { changed: true }
            Lp_Step("movies")
        end if
        Lp_End()
        ' -1: nothing was read this time, or a playlist failed and could have had some.
        found = ToInt(m.vodFound, -1)
        if found = 0 and (failed or Bool_Of(m.vodIncomplete, false)) then found = -1
        m.top.vod = { ended: true, found: found }
    else if mode = "guide"
        ids = p.ids
        if type(ids) <> "roArray" then ids = []
        shift = ToInt(p.shift, 0)
        guide = Iptv_Guide(ids, shift)
        none = []
        keys = p.keys
        ' While the guides come in one by one, the next playlist's aren't there yet.
        if type(keys) = "roAssociativeArray" and keys.Count() > 0 and (Bool_Of(p.loading, false) or Iptv_AsksGuide())
            reqs = []
            now = CreateObject("roDateTime").AsSeconds()
            for each id in ids
                if id <> "" and Iptv_Ended(guide[LCase(id)], now) and keys.DoesExist(id) then reqs.Push({ id: LCase(id), key: keys[id] })
            end for
            if reqs.Count() > 0
                got = Iptv_ShortEpg(reqs, shift)
                for each k in got.guide
                    guide[k] = got.guide[k]
                end for
                none = got.none
                Dbg_Log("epg asked=" + reqs.Count().ToStr() + " got=" + got.guide.Count().ToStr())
            end if
        end if
        Marks_Guide(guide)
        m.top.result = { mode: "guide", ok: true, guide: guide, none: none, token: Str_Of(p.token) }
    else if mode = "addonLinks"
        m.top.result = { mode: mode, links: Source_AddonTune(Str_Of(p.ref)) }
    else if mode = "addonLists"
        m.top.result = { mode: mode, list: Source_AddonChoices() }
    else if mode = "stalker"
        m.top.result = Stalker_Work(p)
    else if mode = "history"
        r = Catch_History(p)
        Marks_Programs(r.list)
        r.mode = "history"
        r.token = Str_Of(p.token)
        m.top.result = r
    else if mode = "vodCandidates"
        m.top.result = { mode: "vodCandidates", list: Vod_Candidates(Str_Of(p.query), Str_Of(p.kind)) }
    else if mode = "vodFix"
        Vod_Fix(Str_Of(p.ref), Str_Of(p.id))
        m.top.result = { mode: "vodFix", id: Str_Of(p.id) }
    else if mode = "art"
        titles = p.titles
        if type(titles) <> "roArray" then titles = []
        m.top.result = { mode: "art", art: Iptv_Art(titles) }
    end if
end sub
