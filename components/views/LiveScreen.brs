sub init()
    m.guideGroup = m.top.findNode("guide")
    m.video = m.top.findNode("video")
    m.watch = m.top.findNode("watch")
    m.topStatus = m.top.findNode("topStatus")
    m.clock = m.top.findNode("clock")
    m.artBg = m.top.findNode("artBg")
    m.artImg = m.top.findNode("artImg")
    m.artImg.observeField("loadStatus", "onArtImg")
    m.artBad = {}
    m.artEpg = false
    m.artLogo = m.top.findNode("artLogo")
    m.chLine = m.top.findNode("chLine")
    m.liveBadge = m.top.findNode("liveBadge")
    m.liveText = m.top.findNode("liveText")
    m.infoTitle = m.top.findNode("infoTitle")
    m.infoLine = m.top.findNode("infoLine")
    m.infoTrack = m.top.findNode("infoTrack")
    m.infoBar = m.top.findNode("infoBar")
    m.infoDesc = m.top.findNode("infoDesc")
    m.previewFrame = m.top.findNode("previewFrame")
    m.previewHint = m.top.findNode("previewHint")
    m.dayLabel = m.top.findNode("dayLabel")
    m.times = m.top.findNode("times")
    m.rows = m.top.findNode("rows")
    m.nowLine = m.top.findNode("nowLine")
    m.nowDot = m.top.findNode("nowDot")
    m.nowText = m.top.findNode("nowText")
    m.guideBody = m.top.findNode("guideBody")
    m.gridBody = m.top.findNode("gridBody")
    m.status = m.top.findNode("status")
    m.previewTimer = m.top.findNode("previewTimer")
    m.previewTimer.observeField("fire", "onPreviewTimer")
    m.clockTimer = m.top.findNode("clockTimer")
    m.clockTimer.observeField("fire", "onClockTimer")
    m.watchdog = m.top.findNode("watchdog")
    m.watchdog.observeField("fire", "onWatchdog")
    m.retryTimer = m.top.findNode("retryTimer")
    m.retryTimer.observeField("fire", "onRetryTimer")
    Iptv_FontSizes(m.top, { clock: 21, topStatus: 20, chLine: 19, liveText: 16, infoTitle: 37, infoLine: 21, infoDesc: 20, previewHint: 20, dayLabel: 21, nowText: 20, status: 26, ovGroup: 32, ovHint: 22, gpTitle: 32, gpHint: 22 })
    m.liveText.text = L("EN VIVO")
    m.playSourceOptions = {}
    m.previewHint.text = L("OK reproduce el canal aquí. Otra vez OK lo abre en pantalla completa.")
    m.accent = "0xF5F5F5FF"
    if m.global.hasField("accent") then m.accent = m.global.accent
    ' As on Android TV: 195 minutes across the page.
    m.win = 11700
    m.nowFill = Mui_Mix("0x0D0D0DFF", m.accent, 0.14)
    Live_ClearAll()
    m.view = []
    m.groups = []
    m.groupIdx = 1
    m.sel = 0
    m.top0 = 0
    m.zone = "grid"
    m.guide = {}
    m.guideAsked = {}
    m.loaded = false
    m.loading = false
    m.epgLoading = false
    m.epgReady = false
    m.epgText = ""
    m.epgAt = 0
    m.playingKey = ""
    m.prevKey = ""
    m.mode = "guide"
    m.unlocked = {}
    m.reconnects = 0
    m.reconnectAt = 0
    m.art = {}
    m.artAsked = {}
    m.artWant = []
    Tabs_Early()
    Live_PrefsLoad()
    Live_FavLoad()
    Live_Layout()
    Live_ResetWindow()
    Groups_Init()
    Watch_Init()
    Tabs_Init()
    m.video.observeField("state", "onVideoState")
end sub

sub Live_PrefsLoad()
    m.prefs = Iptv_Prefs()
    m.names = Iptv_Store("Names")
    m.hidden = Iptv_Store("Hidden")
    m.hiddenGroups = Iptv_Store("HiddenGroups")
    m.favGroups = Iptv_Store("FavGroups")
    m.locks = Iptv_Store("Locks")
    m.trackMemory = Iptv_Store("Tracks")
    m.remind = Iptv_ReminderMap()
    Plist_Load()
    Order_Load()
end sub

sub Live_Layout()
    spec = Iptv_SizeSpec(Str_Of(m.prefs.size))
    sig = Str_Of(m.prefs.size) + Bool_Of(m.prefs.nums, true).ToStr() + Bool_Of(m.prefs.logos, true).ToStr() + Bool_Of(m.prefs.names, true).ToStr() + Bool_Of(m.prefs.twoLine, false).ToStr() + Bool_Of(m.prefs.times, true).ToStr()
    if m.layoutSig = sig then return
    m.layoutSig = sig
    m.spec = spec
    nums = Bool_Of(m.prefs.nums, true)
    names = Bool_Of(m.prefs.names, true)
    ' The number goes under the name. It gets its own place beside a two-line name or none.
    m.numUnder = nums and names and not Bool_Of(m.prefs.twoLine, false)
    xx = 11
    m.colNum = -1
    m.colLogo = -1
    m.colName = -1
    if nums and not m.numUnder
        m.colNum = xx
        xx = xx + 72
    end if
    if Bool_Of(m.prefs.logos, true)
        m.colLogo = xx
        xx = xx + spec.logoW + 18
    end if
    m.cw = xx + 40
    if names
        m.colName = xx
        m.cw = 433
        m.nameW = m.cw - xx - 66
    end if
    if m.numUnder then m.colNum = m.colName
    if m.cw < 127 then m.cw = 127
    m.gx0 = 148 + m.cw + 17
    m.gx1 = 1880
    m.pps = (m.gx1 - m.gx0) / m.win
    m.rowY0 = 420
    m.rowStep = spec.step
    m.rowH = spec.h
    m.gridRows = Int((1080 - m.rowY0) / m.rowStep)
    m.drawRows = m.gridRows
    if m.rowY0 + m.gridRows * m.rowStep < 1070 then m.drawRows = m.drawRows + 1
    m.nRows = m.gridRows
    if m.tab = "channels" then m.nRows = 11
    m.dayLabel.width = m.cw
    Live_BuildRows()
    if m.timeLabels <> invalid
        m.times.removeChildrenIndex(m.times.getChildCount(), 0)
        m.timeLabels = invalid
    end if
    Live_ApplyPreviewPref()
end sub

sub Live_ApplyPreviewPref()
    on = Bool_Of(m.prefs.preview, true)
    Live_PlacePreview()
    w = 1046
    if not on then w = 1557
    m.infoLine.width = w
    m.infoDesc.width = w
    m.infoW = w
    if m.mode = "guide"
        m.video.visible = on and m.playingKey <> ""
        if not on and m.playingKey <> "" then Live_StopVideo()
    end if
end sub

function Live_Now() as integer
    return CreateObject("roDateTime").AsSeconds()
end function

sub Live_ResetWindow()
    now = Live_Now()
    m.winStart = now - (now mod 1800)
    m.focusT = now
end sub

sub Live_FavLoad()
    m.favs = {}
    m.favOrder = []
    v = St_Get("iptvFavs_" + St_ActiveProfile().id, invalid)
    if type(v) = "roArray"
        for each k in v
            if not m.favs.DoesExist(k)
                m.favs[k] = true
                m.favOrder.Push(k)
            end if
        end for
    end if
end sub

sub Live_FavToggle(key as string)
    if key = "" then return
    if m.favs.DoesExist(key)
        m.favs.Delete(key)
        out = []
        for each k in m.favOrder
            if k <> key then out.Push(k)
        end for
        m.favOrder = out
    else
        m.favs[key] = true
        m.favOrder.Push(key)
    end if
    pid = Str_Of(St_ActiveProfile().id)
    SCR_LocalMembership(pid, "favs", m.favOrder)
    St_Set("iptvFavs_" + pid, m.favOrder)
end sub

function Live_ProfileChanged() as boolean
    pid = Str_Of(St_ActiveProfile().id)
    if m.loadedPid = invalid then m.loadedPid = pid
    if m.loadedPid = pid then return false
    m.loadedPid = pid
    LiveView_Stop()
    m.liveViewRequest = invalid
    m.loaded = false
    m.guide = {}
    m.guideAsked = {}
    Live_ClearAll()
    m.view = []
    m.keyIndex = invalid
    m.unlocked = {}
    m.startedLast = false
    Live_PrefsLoad()
    Live_Layout()
    Live_FavLoad()
    Live_Load(false)
    return true
end function

function Live_Recent() as object
    v = St_Get("iptvRecent_" + St_ActiveProfile().id, invalid)
    if type(v) = "roArray" then return v
    return []
end function

sub Live_AddRecent(key as string)
    if key = "" or Source_IsExtra(key) then return
    out = [key]
    for each k in Live_Recent()
        if k <> key and out.Count() < 20 then out.Push(k)
    end for
    St_Set("iptvRecent_" + St_ActiveProfile().id, out)
    m.top.event = { action: "channels" }
end sub

function Live_Name(c as object) as string
    if c = invalid then return ""
    if m.names.DoesExist(c.k) then return Str_Shown(Str_Of(m.names[c.k]), true)
    return Str_Shown(Str_Of(c.n), true)
end function

function Live_Number(vp as integer) as string
    if vp < 0 or vp >= m.view.Count() then return ""
    return Plist_Num(m.view[vp]).ToStr()
end function

sub onActive()
    m.global.setField("uiAct", "LiveScreen.onActive")
    if m.top.active then Live_ProfileChanged()
    if m.top.active
        Live_FavLoad()
        m.clockTimer.control = "start"
        onClockTimer()
        if not m.loaded and not m.loading
            Live_Load(false)
        else
            Live_ApplyGroup(false)
            Live_StartLast()
        end if
    else
        m.clockTimer.control = "stop"
        m.previewTimer.control = "stop"
        m.watchdog.control = "stop"
        m.retryTimer.control = "stop"
        LiveSearch_Close()
        Groups_Close()
        Watch_Leave()
        Live_StopVideo()
    end if
end sub

sub Live_StartLast()
    if Bool_Of(m.startedLast, false) or not m.top.active or not m.loaded then return
    m.startedLast = true
    if not Bool_Of(m.prefs.startLast, false) or m.mode = "watch" then return
    recent = Live_Recent()
    if recent.Count() = 0 then return
    Live_PlayKey(Str_Of(recent[0]))
end sub

sub onReload()
    m.global.setField("uiAct", "LiveScreen.onReload")
    m.loaded = false
    m.guide = {}
    m.guideAsked = {}
    if m.top.active or m.top.reload then Live_Load(true)
end sub

sub Live_Load(force as boolean)
    Dbg_Log("live load" + Dbg_Mem())
    m.loading = true
    m.vodBusy = true
    m.loadedPid = Str_Of(St_ActiveProfile().id)
    m.status.text = L("Cargando canales...")
    m.status.visible = Bool_Of(m.prefs.updateBanners, true)
    gen = 0
    if App_Lite()
        gen = ToInt(m.global.iptvGen, 0) + 1
        m.global.setField("iptvGen", gen)
    end if
    if m.loadTask <> invalid and App_Lite()
        m.loadTask.unobserveField("channels")
        m.loadTask.unobserveField("result")
        m.loadTask.unobserveField("progress")
        m.loadTask.unobserveField("vod")
    end if
    m.loadTask = CreateObject("roSGNode", "IptvTask")
    m.loadTask.mode = "load"
    ' Handed over, because the task could read them while they're being saved.
    lists = Iptv_Lists()
    m.playSourceOptions = {}
    for each lst in lists
        if Str_Of(lst.userAgent) <> "" or Str_Of(lst.streamFormat) <> "" then m.playSourceOptions[lst.id] = { userAgent: lst.userAgent, streamFormat: lst.streamFormat }
    end for
    m.loadTask.params = { force: force, gen: gen, pid: m.loadedPid, lists: lists, vodFirst: Bool_Of(m.vodRestoring, false) }
    m.loadTask.observeField("channels", "onChannels")
    m.loadTask.observeField("result", "onEpgDone")
    m.loadTask.observeField("progress", "onEpgProgress")
    m.vodLoadTask = m.loadTask
    m.loadTask.observeField("vod", "onVodReady")
    m.loadTask.control = "RUN"
end sub

sub onVodReady(event as object)
    m.global.setField("uiAct", "LiveScreen.onVodReady")
    task = event.getRoSGNode()
    if m.vodLoadTask = invalid or not task.isSameNode(m.vodLoadTask) then return
    pid = Str_Of(task.params.pid)
    state = event.getData()
    if state = invalid or not Bool_Of(state.ended, false)
        m.vodRestoring = false
        m.vodWanted = false
        m.top.event = { action: "vod", pid: pid }
        return
    end if
    m.vodLoadTask = invalid
    m.vodBusy = false
    if Bool_Of(m.vodWanted, false)
        Live_Restore()
    else if Bool_Of(m.vodRestoring, false)
        m.vodRestoring = false
        m.top.event = { action: "vod", pid: pid }
    end if
    m.top.event = { action: "vodRead", pid: pid, found: ToInt(state.found, -1) }
end sub

' Reads what's still saved and fetches the rest again. Two loads at once would
' write the same files, so it waits for one that's running.
sub Live_Restore()
    m.vodWanted = Bool_Of(m.vodBusy, false) and m.loadedPid = Str_Of(St_ActiveProfile().id)
    if m.vodWanted
        if m.vodLoadTask <> invalid then m.vodLoadTask.vodNow = true
        return
    end if
    m.vodRestoring = true
    Live_Load(false)
end sub

sub onChannels(event as object)
    m.global.setField("uiAct", "LiveScreen.onChannels")
    pt = CreateObject("roTimespan")
    m.lastAct = "onChannels"
    onChannels_Run(event)
    Perf_Log("onChannels", pt)
end sub

sub onChannels_Run(event as object)
    task = event.getRoSGNode()
    if m.loadTask = invalid or not task.isSameNode(m.loadTask)
        task.ack = true
        return
    end if
    if App_Lite() then Dbg_Log("live channels in")
    r = task.channels
    m.loading = false
    m.loaded = true
    Live_Unpack(r)
    m.epgLoading = true
    m.epgReady = false
    m.epgText = ""
    m.epgAt = Live_Now()
    Dbg_Log("live channels " + m.all.Count().ToStr() + Dbg_Mem())
    Live_BuildGroups()
    m.groupIdx = Groups_Initial()
    Live_ApplyGroup(true)
    Dbg_Log("live groups ready" + Dbg_Mem())
    task.ack = true
    errs = r.errors
    if type(errs) = "roArray" and errs.Count() > 0 then m.top.event = { action: "toast", text: L("No se pudo cargar: {n}").Replace("{n}", errs.Join(", ")) }
    m.top.event = { action: "channels", loaded: true }
    if m.pendingPlay <> invalid
        key = m.pendingPlay
        m.pendingPlay = invalid
        Live_PlayKey(key)
    else if not LiveSearch_Pending()
        Live_StartLast()
    end if
end sub

sub onEpgDone(event as object)
    m.global.setField("uiAct", "LiveScreen.onEpgDone")
    pt = CreateObject("roTimespan")
    m.lastAct = "onEpgDone"
    onEpgDone_Run(event)
    Perf_Log("onEpgDone", pt)
end sub

sub onEpgDone_Run(event as object)
    task = event.getRoSGNode()
    if m.loadTask = invalid or not task.isSameNode(m.loadTask) then return
    m.loadTask = invalid
    m.epgLoading = false
    m.epgReady = true
    m.epgText = ""
    r = task.result
    m.top.event = { action: "epg", done: true, fresh: r <> invalid and not Bool_Of(r.cached, false) }
    m.guide = {}
    m.guideAsked = {}
    m.guideMiss = {}
    if r <> invalid and type(r.failed) = "roArray" and r.failed.Count() > 0 and ToInt(r.count, 0) = 0 and not Bool_Of(r.asks, false) then m.top.event = { action: "toast", text: L("No se pudo cargar la guía. Si es un archivo .gz, usa la versión .xml.") }
    if not m.top.active then return
    onClockTimer()
    Live_AskGuide()
    Live_Render()
end sub

sub onEpgProgress(event as object)
    m.global.setField("uiAct", "LiveScreen.onEpgProgress")
    task = event.getRoSGNode()
    if m.loadTask = invalid or not task.isSameNode(m.loadTask) then return
    pr = task.progress
    if pr = invalid then return
    m.epgAt = Live_Now()
    stepName = Str_Of(pr.step)
    if stepName = "ready"
        m.epgReady = true
        m.guide = {}
        m.guideAsked = {}
        m.guideMiss = {}
        Live_AskGuide()
        return
    end if
    n = ToInt(pr.n, 1)
    part = ""
    if n > 1 then part = " " + ToInt(pr.i, 1).ToStr() + "/" + n.ToStr()
    size = "..."
    if ToInt(pr.mb, 0) > 0 then size = " · " + ToInt(pr.mb, 0).ToStr() + " MB"
    if stepName = "get"
        m.epgText = L("Descargando guía") + part + size
    else if stepName = "unzip"
        m.epgText = L("Abriendo guía") + part + size
    else if stepName = "read"
        m.epgText = L("Leyendo guía") + part + " · " + ToInt(pr.pct, 0).ToStr() + "%"
    end if
    Live_ClockText()
end sub

sub Live_ClockText()
    if m.epgLoading and m.epgAt > 0 and Live_Now() - m.epgAt > 600
        m.epgLoading = false
        m.epgReady = true
        m.epgText = ""
        m.top.event = { action: "toast", text: L("La guía tardó demasiado en cargar. Revisa el enlace en Ajustes → TV en vivo.") }
    end if
    if not Bool_Of(m.prefs.updateBanners, true)
        Cjk_Text(m.topStatus, "")
    else if m.epgLoading and m.epgText <> ""
        Cjk_Text(m.topStatus, m.epgText)
    else if m.epgLoading
        Cjk_Text(m.topStatus, L("Cargando guía..."))
    else
        Cjk_Text(m.topStatus, "")
    end if
    m.clock.text = Fmt_Clock(Live_LocalNow())
end sub

sub Live_ClampTop()
    if m.sel < m.top0 then m.top0 = m.sel
    if m.sel > m.top0 + m.nRows - 1 then m.top0 = m.sel - m.nRows + 1
    if m.top0 > m.view.Count() - m.nRows then m.top0 = m.view.Count() - m.nRows
    if m.top0 < 0 then m.top0 = 0
end sub

function Live_Chan(viewPos as integer) as dynamic
    if viewPos < 0 or viewPos >= m.view.Count() then return invalid
    return Live_Rec(m.view[viewPos])
end function

sub Live_Unpack(r as dynamic)
    Live_ClearAll()
    if r = invalid or ToInt(r.count, 0) <= 0 then return
    m.all = Str_Of(r.rows).Split(Chr(10))
    m.allKeys = Str_Of(r.keys).Split(Chr(10))
    m.allGroups = Str_Of(r.groups).Split(Chr(10))
    if type(r.order) = "roArray" then m.gOrder = r.order
    if type(r.counts) = "roAssociativeArray" then m.gCounts = r.counts
    if type(r.lists) = "roArray" then m.gLists = r.lists
    Plist_Names()
    m.keyIndex = r.index
    if type(r.groupIndex) = "roAssociativeArray" then m.gIndex = r.groupIndex
end sub

sub Live_ClearAll()
    m.all = []
    m.allKeys = []
    m.allGroups = []
    m.gOrder = []
    m.gCounts = {}
    m.gLists = []
    m.gIndex = {}
    m.recCache = {}
    m.recCount = 0
    m.keyIndex = []
end sub

function Live_Rec(i as dynamic) as dynamic
    if i = invalid or i < 0 or i >= m.all.Count() then return invalid
    id = i.ToStr()
    if m.recCache = invalid then m.recCache = {}
    hit = m.recCache[id]
    if hit <> invalid then return hit
    f = m.all[i].Split(Chr(9))
    while f.Count() < 7
        f.Push("")
    end while
    c = { k: f[0], n: f[1], g: f[2], l: f[3], u: f[4], e: f[5] }
    if f[6] <> ""
        c.a = []
        for each part in f[6].Split(Chr(1))
            pair = part.Split(Chr(2))
            if pair.Count() >= 2 then c.a.Push({ u: pair[0], n: pair[1] }) else c.a.Push({ u: part, n: "" })
        end for
    end if
    if f.Count() > 7 then c.cu = f[7]
    if ToInt(m.recCount, 0) > 600
        m.recCache = {}
        m.recCount = 0
    end if
    m.recCache[id] = c
    m.recCount = ToInt(m.recCount, 0) + 1
    return c
end function

function Live_Eid(c as object) as string
    e = Str_Of(c.e)
    if e = "" then e = Str_Of(c.n)
    return LCase(e)
end function

sub Live_AskGuide()
    if not m.top.active or not m.loaded then return
    if m.epgLoading and not m.epgReady then return
    now = Live_Now()
    if m.guideTask <> invalid
        if now - ToInt(m.guideStart, now) < 30
            m.guideAgain = true
            return
        end if
        m.guideTask.unobserveField("result")
        m.guideTask = invalid
        if type(m.guideIds) = "roArray"
            for each e in m.guideIds
                m.guideAsked.Delete(e)
            end for
        end if
    end if
    if m.guideMiss = invalid then m.guideMiss = {}
    ids = []
    keys = {}
    first = m.top0 - 6
    if first < 0 then first = 0
    last = m.top0 + m.nRows + 12
    if m.mode = "watch" and Bool_Of(m.ovOpen, false)
        first = ToInt(m.ovTop, 0) - 4
        if first < 0 then first = 0
        last = ToInt(m.ovTop, 0) + 14
    end if
    for i = first to last
        c = Live_Chan(i)
        if c <> invalid
            e = Live_Eid(c)
            if e <> "" and not m.guideAsked.DoesExist(e) and now - ToInt(m.guideMiss[e], 0) > 45
                m.guideAsked[e] = true
                ids.Push(e)
                keys[e] = Str_Of(c.k)
            end if
        end if
    end for
    if m.mode = "watch" and m.playingKey <> "" and Key_Has(m.playingKey)
        e = Live_Eid(Live_Rec(Key_At(m.playingKey)))
        if not m.guideAsked.DoesExist(e) and now - ToInt(m.guideMiss[e], 0) > 45
            m.guideAsked[e] = true
            ids.Push(e)
            keys[e] = m.playingKey
        end if
    end if
    if ids.Count() = 0 then return
    m.guideIds = ids
    m.guideStart = now
    m.guideTask = CreateObject("roSGNode", "IptvTask")
    m.guideTask.mode = "guide"
    m.guideTask.params = { ids: ids, keys: keys, shift: ToInt(m.prefs.epgShift, 0) * 60, loading: m.epgLoading = true }
    m.guideTask.observeField("result", "onGuide")
    m.guideTask.control = "RUN"
end sub

sub onGuide(event as object)
    m.global.setField("uiAct", "LiveScreen.onGuide")
    task = event.getRoSGNode()
    if m.guideTask = invalid or not task.isSameNode(m.guideTask) then return
    m.guideTask = invalid
    r = task.result
    got = {}
    if r <> invalid and type(r.guide) = "roAssociativeArray"
        got = r.guide
        for each k in r.guide
            m.guide[k] = r.guide[k]
        end for
    end if
    if m.guideMiss = invalid then m.guideMiss = {}
    now = Live_Now()
    if type(m.guideIds) = "roArray"
        for each e in m.guideIds
            if not got.DoesExist(e)
                m.guideAsked.Delete(e)
                m.guideMiss[e] = now
            else
                m.guideMiss.Delete(e)
            end if
        end for
    end if
    if r <> invalid and type(r.none) = "roArray"
        for each e in r.none
            m.guideMiss[e] = now + 600
        end for
    end if
    m.guideIds = []
    Stalker_Missing(task.params)
    if not m.top.active then return
    Live_Render()
    if m.mode = "watch"
        Watch_Paint()
        if Bool_Of(m.ovOpen, false) then Overlay_Render()
    end if
    if Bool_Of(m.guideAgain, false)
        m.guideAgain = false
        Live_AskGuide()
    end if
end sub

function Live_Progs(c as object) as dynamic
    return m.guide[Live_Eid(c)]
end function

function Live_At(c as object, t as integer) as dynamic
    progs = Live_Progs(c)
    if type(progs) <> "roArray" then return invalid
    for each pr in progs
        if pr.a <= t and pr.b > t then return pr
    end for
    return invalid
end function

function Live_After(c as object, t as integer) as dynamic
    progs = Live_Progs(c)
    if type(progs) <> "roArray" then return invalid
    for each pr in progs
        if pr.a >= t then return pr
    end for
    return invalid
end function

function Live_Cells(c as object) as object
    winA = m.winStart
    winB = winA + m.win
    out = []
    progs = Live_Progs(c)
    t = winA
    if type(progs) = "roArray"
        for each pr in progs
            if pr.b > winA and pr.a < winB
                if pr.a > t then out.Push({ a: t, b: pr.a, gap: true })
                out.Push({ a: pr.a, b: pr.b, t: pr.t, d: pr.d, i: pr.i, c: pr.c, e: pr.e, live: pr.live, isNew: pr.isNew, gap: false })
                t = pr.b
            end if
        end for
    end if
    if t < winB then out.Push({ a: t, b: winB, gap: true })
    return out
end function

function Live_FocusCell(cells as object) as integer
    for i = 0 to cells.Count() - 1
        if cells[i].a <= m.focusT and cells[i].b > m.focusT then return i
    end for
    if cells.Count() > 0 then return 0
    return -1
end function

sub Live_BuildRows()
    m.rows.removeChildrenIndex(m.rows.getChildCount(), 0)
    spec = m.spec
    m.rowNodes = []
    nameLines = 1
    if Bool_Of(m.prefs.twoLine, false) then nameLines = 2
    for r = 0 to m.drawRows - 1
        g = m.rows.createChild("Group")
        g.translation = [148, m.rowY0 + r * m.rowStep]
        ring = g.createChild("Poster")
        ring.uri = "pkg:/images/card.9.png"
        ring.translation = [-3, -3]
        ring.width = m.cw + 6
        ring.height = m.rowH + 6
        ring.blendColor = m.accent
        ring.visible = false
        bg = g.createChild("Poster")
        bg.uri = "pkg:/images/card.9.png"
        bg.width = m.cw
        bg.height = m.rowH
        bg.blendColor = "0x0D0D0DFF"
        num = g.createChild("Label")
        num.translation = [m.colNum, 0]
        num.width = 58
        num.height = m.rowH
        num.vertAlign = "center"
        if m.numUnder
            num.translation = [m.colNum, Int(m.rowH / 2) + 4]
            num.width = 200
            num.height = Int(m.rowH / 2) - 12
        end if
        Iptv_SetFont(num, spec.num, false)
        num.color = "0x808080FF"
        num.visible = m.colNum >= 0
        logo = g.createChild("Poster")
        logo.translation = [m.colLogo, Int((m.rowH - spec.logoH) / 2)]
        logo.width = spec.logoW
        logo.height = spec.logoH
        logo.loadWidth = spec.logoW * 2
        logo.loadHeight = spec.logoH * 2
        logo.loadDisplayMode = "scaleToFit"
        logo.visible = m.colLogo >= 0
        name = g.createChild("Label")
        name.translation = [m.colName, 0]
        if m.colName >= 0 then name.width = m.nameW
        name.height = m.rowH
        if m.numUnder
            name.translation = [m.colName, 8]
            name.height = Int(m.rowH / 2) - 4
        end if
        name.vertAlign = "center"
        name.maxLines = nameLines
        name.wrap = nameLines > 1
        Iptv_SetFont(name, spec.name, false)
        name.color = "0xFFFFFFFF"
        name.visible = m.colName >= 0
        star = g.createChild("Poster")
        star.translation = [m.cw - 34, Int(m.rowH / 2) - 11]
        star.width = 22
        star.height = 22
        star.uri = "pkg:/images/ic_star.png"
        star.blendColor = Mui_Color("star")
        past = g.createChild("Poster")
        past.translation = [m.cw - 62, Int(m.rowH / 2) - 11]
        past.width = 22
        past.height = 22
        past.uri = "pkg:/images/ic_replay.png"
        past.blendColor = Mui_Color("dim")
        cellsG = g.createChild("Group")
        cellsG.translation = [m.gx0 - 148, 0]
        focus = cellsG.createChild("Poster")
        focus.uri = "pkg:/images/card.9.png"
        focus.height = m.rowH + 8
        focus.blendColor = m.accent
        focus.visible = false
        m.rowNodes.Push({ g: g, ring: ring, bg: bg, logo: logo, num: num, name: name, star: star, past: past, focus: focus, cellsG: cellsG, cells: [] })
    end for
end sub

function Live_CellNode(row as object, idx as integer) as object
    spec = m.spec
    while row.cells.Count() <= idx
        g = row.cellsG.createChild("Group")
        bg = g.createChild("Poster")
        bg.uri = "pkg:/images/card.9.png"
        bg.height = m.rowH
        title = g.createChild("Label")
        title.maxLines = 1
        Iptv_SetFont(title, spec.title, false)
        tm = g.createChild("Label")
        tm.maxLines = 1
        Iptv_SetFont(tm, spec.time, false)
        if Bool_Of(m.prefs.times, true)
            gap = Int((m.rowH - spec.title - spec.time - 14) / 2)
            if gap < 2 then gap = 2
            title.translation = [22, gap]
            title.height = spec.title + 8
            title.vertAlign = "center"
            tm.translation = [22, gap + spec.title + 8]
            tm.height = spec.time + 6
        else
            title.translation = [22, 0]
            title.height = m.rowH
            title.vertAlign = "center"
            tm.visible = false
        end if
        bell = g.createChild("Poster")
        bell.uri = "pkg:/images/ic_bell.png"
        bell.width = 20
        bell.height = 20
        bell.visible = false
        prog = g.createChild("Rectangle")
        prog.height = 4
        prog.translation = [14, m.rowH - 7]
        prog.color = m.accent
        prog.visible = false
        row.cells.Push({ g: g, bg: bg, prog: prog, title: title, tm: tm, bell: bell, ty: title.translation[1], th: title.height })
    end while
    return row.cells[idx]
end function

function Live_Clock(t as integer) as string
    d = CreateObject("roDateTime")
    d.FromSeconds(t)
    d.ToLocalTime()
    return Fmt_Clock(d)
end function

function Live_Span(a as integer, b as integer) as string
    return Live_Clock(a) + " – " + Live_Clock(b)
end function

function Live_DayWord(t as integer) as string
    d = CreateObject("roDateTime")
    d.FromSeconds(t)
    d.ToLocalTime()
    today = CreateObject("roDateTime")
    today.ToLocalTime()
    if d.GetDayOfMonth() = today.GetDayOfMonth() then return L("Hoy")
    tomorrow = CreateObject("roDateTime")
    tomorrow.FromSeconds(today.AsSeconds() + 86400)
    if d.GetDayOfMonth() = tomorrow.GetDayOfMonth() then return L("Mañana")
    return L("Ayer")
end function

sub Live_Render()
    Top_Paint()
    if m.tab = "channels"
        Chans_Render()
        return
    end if
    Live_RenderTimes()
    now = Live_Now()
    showTimes = Bool_Of(m.prefs.times, true)
    for r = 0 to m.drawRows - 1
        row = m.rowNodes[r]
        vp = m.top0 + r
        c = Live_Chan(vp)
        if c = invalid
            row.g.visible = false
        else
            row.g.visible = true
            focusedRow = m.zone = "grid" and vp = m.sel
            if m.colLogo >= 0 then row.logo.uri = Str_Of(c.l)
            row.num.text = Live_Number(vp)
            if row.name.visible then Cjk_Text(row.name, Live_Name(c))
            row.star.visible = m.favs.DoesExist(c.k)
            row.past.visible = Str_Of(c.cu) <> "" and m.colName >= 0
            row.focus.visible = false
            row.ring.visible = c.k = m.playingKey and Bool_Of(m.prefs.markPlaying, true)
            if focusedRow
                row.bg.blendColor = "0x242424FF"
            else
                row.bg.blendColor = "0x0D0D0DFF"
            end if
            cells = Live_Cells(c)
            fi = -1
            if focusedRow then fi = Live_FocusCell(cells)
            for i = 0 to cells.Count() - 1
                cell = cells[i]
                node = Live_CellNode(row, i)
                a = cell.a
                if a < m.winStart then a = m.winStart
                b = cell.b
                if b > m.winStart + m.win then b = m.winStart + m.win
                x = Int((a - m.winStart) * m.pps)
                w = Int((b - m.winStart) * m.pps) - x - 9
                if w < 6 then w = 6
                node.g.visible = true
                node.g.translation = [x, 0]
                node.bg.width = w
                reminded = not cell.gap and m.remind.DoesExist(c.k + "|" + cell.a.ToStr())
                node.bell.visible = reminded and w > 60
                node.bell.translation = [w - 32, 10]
                if reminded then node.title.width = w - 76 else node.title.width = w - 40
                node.tm.width = w - 40
                showText = w > 56
                node.title.visible = showText
                node.tm.visible = showText and showTimes and w > 120
                if cell.gap
                    if showText
                        if type(Live_Progs(c)) = "roArray" then Cjk_Text(node.title, L("Sin información")) else Cjk_Text(node.title, Live_Name(c))
                    end if
                    node.tm.text = ""
                    node.title.translation = [22, 0]
                    node.title.height = m.rowH
                else
                    node.title.translation = [22, node.ty]
                    node.title.height = node.th
                    if showText then Cjk_Text(node.title, Str_Of(cell.t))
                    node.tm.text = Live_Span(cell.a, cell.b)
                end if
                Marks_Cell(node, cell, w)
                node.bell.blendColor = Mui_Color("star")
                onNow = not cell.gap and cell.a <= now and cell.b > now
                node.title.color = "0xFFFFFFFF"
                node.tm.color = Mui_Color("dim")
                node.prog.visible = onNow and w > 40
                if onNow
                    done = Int((now - m.winStart) * m.pps) - x - 14
                    if done > w - 28 then done = w - 28
                    if done < 0 then done = 0
                    node.prog.width = done
                end if
                if i = fi
                    row.focus.visible = true
                    row.focus.translation = [x - 4, -4]
                    row.focus.width = w + 8
                    node.bg.blendColor = Mui_Color("focus")
                    node.tm.color = "0xD1D1D1FF"
                else if onNow
                    node.bg.blendColor = m.nowFill
                else
                    node.bg.blendColor = Mui_Color("sheer")
                    if cell.gap or cell.b <= now then node.title.color = Mui_Color("dim")
                end if
            end for
            for i = cells.Count() to row.cells.Count() - 1
                row.cells[i].g.visible = false
            end for
        end if
    end for
    if Bool_Of(m.prefs.nowLine, true) and now >= m.winStart and now < m.winStart + m.win and m.view.Count() > 0
        shown = m.view.Count() - m.top0
        if shown > m.drawRows then shown = m.drawRows
        x = m.gx0 + Int((now - m.winStart) * m.pps) - 1
        m.nowLine.visible = true
        m.nowLine.height = shown * m.rowStep
        m.nowLine.translation = [x, m.rowY0]
        m.nowDot.visible = true
        m.nowText.text = Live_Clock(now)
        m.nowDot.translation = [x - 40, 368]
    else
        m.nowLine.visible = false
        m.nowDot.visible = false
    end if
    Order_Paint()
    Live_RenderInfo()
end sub

sub Live_RenderTimes()
    if m.timeLabels = invalid
        m.timeLabels = []
        for k = 0 to Int(m.win / 1800)
            lb = m.times.createChild("Label")
            lb.translation = [m.gx0 + Int(k * 1800 * m.pps) - 31, 362]
            lb.height = 44
            lb.width = 140
            lb.vertAlign = "center"
            Iptv_SetFont(lb, 21, false)
            lb.color = Mui_Color("dim")
            m.timeLabels.Push(lb)
        end for
    end if
    now = Live_Now()
    for k = 0 to m.timeLabels.Count() - 1
        t = m.winStart + k * 1800
        m.timeLabels[k].text = Live_Clock(t)
        ' The clock on the red line needs the room.
        m.timeLabels[k].visible = Abs(t - now) * m.pps > 96
    end for
    m.dayLabel.text = Live_DayWord(m.winStart)
end sub

function Live_Left(b as integer, now as integer) as string
    mins = Int((b - now + 59) / 60)
    if mins >= 60
        h = Int(mins / 60)
        mm = mins mod 60
        if mm = 0 then return L("Quedan {h} h").Replace("{h}", h.ToStr())
        return L("Quedan {h} h {m} min").Replace("{h}", h.ToStr()).Replace("{m}", mm.ToStr())
    end if
    return L("Quedan {n} min").Replace("{n}", mins.ToStr())
end function

sub Live_RenderInfo()
    c = Live_Chan(m.sel)
    if c = invalid
        Cjk_Text(m.infoTitle, "")
        Cjk_Text(m.infoLine, "")
        Cjk_Text(m.infoDesc, "")
        Cjk_Text(m.chLine, "")
        m.artLogo.uri = ""
        m.artImg.uri = ""
        m.liveBadge.visible = false
        m.liveText.visible = false
        m.infoTrack.visible = false
        m.infoBar.visible = false
        Marks_Info(invalid, false, 0)
        return
    end if
    now = Live_Now()
    cell = invalid
    cells = Live_Cells(c)
    fi = Live_FocusCell(cells)
    if fi >= 0 then cell = cells[fi]
    name = Live_Name(c)
    head = name
    if Bool_Of(m.prefs.nums, true) then head = Live_Number(m.sel) + "   " + name
    if Str_Of(c.g) <> "" then head = head + "  ·  " + Str_Group(Str_Of(c.g))
    info = Catch_Unpack(Str_Of(c.cu), Str_Of(c.u))
    if info <> invalid then head = head + "  ·  " + L("Repetición: {n} d").Replace("{n}", info.days.ToStr())
    m.chLine.width = m.infoW
    Cjk_Text(m.chLine, head)
    icon = ""
    if cell = invalid or cell.gap
        Cjk_Text(m.infoTitle, name)
        isLive = cell <> invalid and cell.a <= now and cell.b > now
        Cjk_Text(m.infoLine, "")
        if type(Live_Progs(c)) = "roArray"
            Cjk_Text(m.infoDesc, L("Sin información del programa."))
        else if m.epgLoading and not m.epgReady
            Cjk_Text(m.infoDesc, L("Leyendo guía") + "...")
        else
            Cjk_Text(m.infoDesc, L("Este canal no tiene guía."))
        end if
        m.infoTrack.visible = false
        m.infoBar.visible = false
    else
        isLive = cell.a <= now and cell.b > now
        Cjk_Text(m.infoTitle, Str_Of(cell.t))
        meta = [Live_DayWord(cell.a) + "  " + Live_Span(cell.a, cell.b)]
        if isLive then meta.Push(Live_Left(cell.b, now))
        if Str_Of(cell.e) <> "" then meta.Push(Str_Of(cell.e))
        if Str_Of(cell.c) <> "" then meta.Push(Str_Of(cell.c))
        Cjk_Text(m.infoLine, meta.Join("   ·   "))
        Cjk_Text(m.infoDesc, Str_Of(cell.d))
        icon = Str_Of(cell.i)
        if isLive
            m.infoTrack.visible = true
            m.infoBar.visible = true
            m.infoBar.width = Int(425 * (now - cell.a) / (cell.b - cell.a))
        else
            m.infoTrack.visible = false
            m.infoBar.visible = false
        end if
    end if
    fromEpg = false
    if cell <> invalid and not cell.gap
        art = Live_ArtFor(Str_Of(cell.t), name)
        if art <> invalid and Str_Of(art.p) <> ""
            icon = Str_Of(art.p)
        else if icon <> ""
            fromEpg = true
        end if
    end if
    if icon <> "" and m.artBad.DoesExist(icon) then icon = ""
    m.artLogo.uri = Str_Of(c.l)
    if icon <> ""
        m.artEpg = fromEpg
        if fromEpg then m.artImg.loadDisplayMode = "scaleToFit" else m.artImg.loadDisplayMode = "scaleToZoom"
        if m.artImg.uri <> icon then m.artImg.uri = icon
        m.artImg.visible = true
        m.artLogo.visible = false
        if fromEpg and m.artImg.loadStatus = "ready" then onArtImg()
    else
        m.artImg.uri = ""
        m.artImg.visible = false
        m.artLogo.visible = true
        m.artLogo.uri = Str_Of(c.l)
    end if
    m.liveBadge.visible = isLive
    m.liveText.visible = isLive
    m.infoTitle.width = 0
    tw = Int(m.infoTitle.boundingRect().width)
    if tw > m.infoW - 240
        tw = m.infoW - 240
        m.infoTitle.width = tw
    end if
    m.liveBadge.translation = [323 + tw + 16, 164]
    m.liveText.translation = [323 + tw + 16, 164]
    Marks_Info(cell, isLive, 323 + tw + 16)
end sub

sub onClockTimer()
    m.global.setField("uiAct", "LiveScreen.onClockTimer")
    Live_ClockText()
    if m.mode = "watch"
        Watch_Paint()
        if Bool_Of(m.ovOpen, false) then Overlay_Render()
    end if
    if m.top.active and m.mode = "guide" and m.loaded then Live_Render()
end sub

function Live_LocalNow() as object
    d = CreateObject("roDateTime")
    d.ToLocalTime()
    return d
end function

' As on Android TV, moving around doesn't change the channel. What was on last
' starts again when the page opens.
sub Live_SchedulePreview()
    Stalker_DaySoon()
    m.previewTimer.control = "stop"
    if m.mode <> "guide" or m.playingKey <> "" or not Bool_Of(m.prefs.preview, true) then return
    m.previewTimer.control = "start"
end sub

sub onPreviewTimer()
    m.global.setField("uiAct", "LiveScreen.onPreviewTimer")
    if m.mode <> "guide" or m.zone = "search" or not m.top.active or m.playingKey <> "" or not Bool_Of(m.prefs.preview, true) then return
    for each k in Live_Recent()
        if Key_Has(k) and not m.hidden.DoesExist(k)
            c = Live_Rec(Key_At(k))
            if c <> invalid and Groups_VisibleKey(k)
                Live_PlayChannel(c, true)
                Live_Render()
                return
            end if
        end if
    end for
end sub

sub Live_PlayChannel(c as object, preview as boolean)
    m.altFails = 0
    m.reconnects = 0
    Live_PlayAlt(c, 0)
end sub

function Live_Alts(c as object) as object
    if type(c.a) = "roArray" and c.a.Count() > 0 then return c.a
    return [{ u: Str_Of(c.u), n: Str_Of(c.n) }]
end function

sub Live_PlayAlt(c as object, idx as integer)
    alts = Live_Alts(c)
    if idx < 0 or idx >= alts.Count() then idx = 0
    if m.playingKey <> "" and m.playingKey <> c.k and m.mode = "watch" then m.prevKey = m.playingKey
    m.playingKey = c.k
    m.altIdx = idx
    m.attempt = 0
    m.retryTimer.control = "stop"
    m.tracksApplied = false
    ' Off leaves captions as the Roku has them, and undoes only what this setting turned on.
    if Bool_Of(m.prefs.watchCaptions, false)
        if m.capsBefore = invalid then m.capsBefore = Str_Of(m.video.globalCaptionMode)
        m.video.globalCaptionMode = "On"
    else if m.capsBefore <> invalid
        if m.capsBefore <> "" then m.video.globalCaptionMode = m.capsBefore
        m.capsBefore = invalid
    end if
    Live_StartUrl(Live_SourceUrl(c.k, Str_Of(alts[idx].u)), Live_Name(c))
    if m.video.hasField("mute") then m.video.mute = false
end sub

sub Live_StartUrl(url as string, title as string)
    Source_LiveCancel()
    if Stalker_Open(url, title) then return
    if Source_LiveAsk(url, title) then return
    content = CreateObject("roSGNode", "ContentNode")
    content.url = Source_LiveUrl(url)
    content.title = title
    content.live = true
    low = LCase(url)
    if Form_IsRaw(low)
        content.streamFormat = "ts"
    else if Instr(1, low, ".mp4") > 0
        content.streamFormat = "mp4"
    else if Instr(1, low, ".mpd") > 0
        content.streamFormat = "dash"
    else if Instr(1, low, ".m3u8") > 0 or Instr(1, low, ".ts") = 0
        content.streamFormat = "hls"
    end if
    ua = "VLC/3.0.20 LibVLC/3.0.20"
    cut = Instr(1, m.playingKey, ":")
    if cut > 1
        lst = m.playSourceOptions[Left(m.playingKey, cut - 1)]
        if lst <> invalid and Str_Of(lst.userAgent) <> "" then ua = lst.userAgent
    end if
    content.HttpHeaders = Source_LiveHeaders(["User-Agent: " + ua])
    if m.stalkerHeads <> invalid then content.HttpHeaders = m.stalkerHeads
    Sound_Take()
    m.video.control = "stop"
    m.video.content = content
    m.video.control = "play"
    m.video.visible = true
    m.previewHint.visible = false
    m.lastPos = -1
    m.frozen = 0
    m.buffering = 0
    m.watchdog.control = "start"
end sub

sub Live_StopVideo()
    m.video.control = "stop"
    m.video.content = invalid
    m.playingKey = ""
    Source_LiveStop()
    Stalker_Cancel()
    Stalker_ClearCookie()
    m.watchdog.control = "stop"
    m.retryTimer.control = "stop"
    m.previewHint.visible = Bool_Of(m.prefs.preview, true) and m.tab = "guide"
end sub

function Live_PlayingChan() as dynamic
    if m.playingKey = "" or not Key_Has(m.playingKey) then return invalid
    return Live_Rec(Key_At(m.playingKey))
end function

sub onVideoState()
    m.global.setField("uiAct", "LiveScreen.onVideoState")
    st = m.video.state
    ' A Roku says "finished" after an error too: that one was handled already.
    after = Bool_Of(m.hadError, false)
    m.hadError = st = "error" or (after and st = "finished")
    if st = "error" or (st = "finished" and m.playingKey <> "" and not after)
        Live_Trouble(st = "error")
    else if st = "playing"
        if m.formRaw <> invalid then Form_Learn(m.playingKey, m.formRaw)
        m.video.visible = true
        m.buffering = 0
        Source_LiveOk()
        Live_ApplyTracks()
        if m.mode = "watch"
            m.watchMsg.text = ""
            Watch_Paint()
        end if
    end if
end sub

sub Live_Trouble(isError as boolean)
    c = Live_PlayingChan()
    if c = invalid then return
    alts = Live_Alts(c)
    idx = ToInt(m.altIdx, 0)
    if idx >= alts.Count() then idx = 0
    m.attempt = ToInt(m.attempt, 0) + 1
    alt = Str_Of(alts[idx].u)
    noDecoder = isError and Form_NoDecoder(m.video.errorStr)
    if noDecoder and Bool_Of(m.formRaw, false) then Form_Learn(c.k, true)
    if isError and m.attempt = 1 and not noDecoder and Live_SourceFormat(c.k) = ""
        other = Form_Other(alt)
        if other = "" and Stalker_Again(alt) then other = alt
        if other <> ""
            Live_StartUrl(other, Live_Name(c))
            return
        end if
    end if
    if Source_LiveNext(isError)
        Live_StartUrl(Live_SourceUrl(c.k, alt), Live_Name(c))
        return
    end if
    now = Live_Now()
    if now - m.reconnectAt > 90 then m.reconnects = 0
    if Bool_Of(m.prefs.reconnect, true) and m.reconnects < 2 and not noDecoder
        m.reconnects = m.reconnects + 1
        m.reconnectAt = now
        if m.mode = "watch"
            m.watchMsg.text = L("Reconectando...")
            Watch_ShowBar()
        end if
        m.retryTimer.control = "stop"
        m.retryTimer.control = "start"
        return
    end if
    if m.mode = "watch" and Bool_Of(m.prefs.backup, true) and alts.Count() > 1 and ToInt(m.altFails, 0) < alts.Count() - 1
        m.altFails = ToInt(m.altFails, 0) + 1
        m.reconnects = 0
        Live_PlayAlt(c, (idx + 1) mod alts.Count())
        m.watchMsg.text = ""
        Watch_ShowBar()
        return
    end if
    if m.mode = "watch" and Sprobe_Next() then return
    m.watchdog.control = "stop"
    if m.mode = "watch"
        Watch_Error(Live_FailText(noDecoder))
    else
        m.previewHint.visible = true
        m.previewHint.text = Live_FailText(noDecoder)
        m.video.visible = false
    end if
end sub

function Live_FailText(noDecoder as boolean) as string
    if noDecoder then return L("Tu Roku no admite el formato de este canal.")
    return L("No se pudo reproducir este canal.")
end function

sub onRetryTimer()
    m.global.setField("uiAct", "LiveScreen.onRetryTimer")
    c = Live_PlayingChan()
    if c = invalid then return
    keep = m.reconnects
    Live_PlayAlt(c, ToInt(m.altIdx, 0))
    m.reconnects = keep
end sub

sub onWatchdog()
    m.global.setField("uiAct", "LiveScreen.onWatchdog")
    if m.playingKey = "" or m.video.content = invalid then return
    st = m.video.state
    if st = "buffering"
        m.buffering = ToInt(m.buffering, 0) + 1
        if m.buffering >= 6
            m.buffering = 0
            Live_Trouble(false)
        end if
    else if st = "playing"
        m.buffering = 0
        vpos = m.video.position
        if vpos = m.lastPos
            m.frozen = ToInt(m.frozen, 0) + 1
            if m.frozen >= 4
                m.frozen = 0
                Live_Trouble(false)
            end if
        else
            m.frozen = 0
        end if
        m.lastPos = vpos
    end if
end sub

sub Live_ApplyTracks()
    if Bool_Of(m.tracksApplied, false) or not Bool_Of(m.prefs.rememberTracks, true) then return
    m.tracksApplied = true
    mem = m.trackMemory[m.playingKey]
    if type(mem) <> "roAssociativeArray" then return
    lang = Str_Of(mem.audio)
    if lang <> ""
        tracks = m.video.availableAudioTracks
        if type(tracks) = "roArray"
            for each t in tracks
                if Str_Of(t.Language) = lang or Str_Of(t.Name) = lang
                    m.video.audioTrack = Str_Of(t.Track)
                    exit for
                end if
            end for
        end if
    end if
    sub1 = Str_Of(mem.subs)
    if sub1 = "off"
        m.video.globalCaptionMode = "Off"
    else if sub1 <> ""
        tracks = m.video.availableSubtitleTracks
        if type(tracks) = "roArray"
            for each t in tracks
                if Str_Of(t.Language) = sub1 or Str_Of(t.Description) = sub1
                    m.video.globalCaptionMode = "On"
                    m.video.subtitleTrack = Str_Of(t.TrackName)
                    exit for
                end if
            end for
        end if
    end if
end sub

sub Live_RememberTrack(kind as string, value as string)
    if m.playingKey = "" or not Bool_Of(m.prefs.rememberTracks, true) then return
    mem = m.trackMemory[m.playingKey]
    if type(mem) <> "roAssociativeArray" then mem = {}
    mem[kind] = value
    m.trackMemory[m.playingKey] = mem
    Iptv_SaveStore("Tracks", m.trackMemory)
end sub

sub Live_PlayKey(key as string)
    if not m.loaded
        m.pendingPlay = key
        if not m.loading then Live_Load(false)
        return
    end if
    Source_AddExtra(key)
    if not Key_Has(key) then return
    idx = Key_At(key)
    if not Groups_VisibleKey(key) then return
    vp = LiveView_Pos(idx)
    if vp < 0 and (m.viewBuild <> invalid or m.groupIdx <> Groups_Find("all"))
        if m.groupIdx <> Groups_Find("all")
            m.groupIdx = Groups_Find("all")
            Live_ApplyGroup(false)
        end if
        if m.viewBuild <> invalid then m.liveViewRequest = { kind: "play", key: key }
        return
    end if
    if vp < 0 then return
    m.sel = vp
    m.zone = "grid"
    Live_ClampTop()
    Live_ResetWindow()
    Live_AskGuide()
    Live_Render()
    Watch_Start()
end sub

sub onCommand()
    m.global.setField("uiAct", "LiveScreen.onCommand")
    cmd = m.top.command
    if cmd = invalid then return
    action = Str_Of(cmd.action)
    key = Str_Of(cmd.key)
    if Order_Command(action, cmd) then return
    if action = "fav"
        Live_FavToggle(key)
        Live_BuildGroups()
        Live_ApplyGroup(false)
        if m.mode = "watch" then Watch_Paint()
        m.top.event = { action: "channels" }
    else if action = "play"
        m.srcRow = cmd.row
        Sprobe_Keep(cmd)
        Live_PlayKey(key)
    else if action = "playlists"
        m.top.event = Plist_Ask()
    else if action = "playlist"
        Plist_Set(key)
    else if action = "search"
        LiveSearch_Open()
    else if action = "find"
        LiveSearch_Find(key, ToInt(cmd.at, 0))
    else if action = "load"
        if not m.loaded and not Bool_Of(m.loading, false) then Live_Load(false)
    else if action = "restore"
        Live_Restore()
    else if action = "refresh"
        onReload()
    else if action = "screen"
        Screen_Save("live", Str_Of(cmd.mode))
        if m.mode = "watch" then Screen_Apply(m.video, Str_Of(cmd.mode), true)
    else if action = "audio"
        m.video.audioTrack = Str_Of(cmd.track)
        tracks = m.video.availableAudioTracks
        if type(tracks) = "roArray"
            for each t in tracks
                if Str_Of(t.Track) = Str_Of(cmd.track)
                    lang = Str_Of(t.Language)
                    if lang = "" then lang = Str_Of(t.Name)
                    Live_RememberTrack("audio", lang)
                end if
            end for
        end if
    else if action = "captions"
        m.video.globalCaptionMode = Str_Of(cmd.mode)
        di = CreateObject("roDeviceInfo")
        if Str_Of(cmd.mode) = "On" or Str_Of(di.GetCaptionsMode()) = "On" then di.SetCaptionsMode(Str_Of(cmd.mode))
        if Str_Of(cmd.track) <> "" then m.video.subtitleTrack = Str_Of(cmd.track)
        if Str_Of(cmd.mode) = "Off"
            Live_RememberTrack("subs", "off")
        else
            tracks = m.video.availableSubtitleTracks
            if type(tracks) = "roArray"
                for each t in tracks
                    if Str_Of(t.TrackName) = Str_Of(cmd.track)
                        lang = Str_Of(t.Language)
                        if lang = "" then lang = Str_Of(t.Description)
                        Live_RememberTrack("subs", lang)
                    end if
                end for
            end if
        end if
    else if action = "focus"
        if m.mode = "watch" then Watch_Paint()
    else if action = "prefs"
        old = Str_Of(m.prefs.epgShift)
        oldPin = Str_Of(m.prefs.pin)
        Live_PrefsLoad()
        if oldPin <> Str_Of(m.prefs.pin) then m.unlocked = {}
        Live_Layout()
        if old <> Str_Of(m.prefs.epgShift)
            m.guide = {}
            m.guideAsked = {}
        end if
        if m.loaded
            Live_BuildGroups()
            Live_ApplyGroup(false)
        end if
        m.barTimer.duration = Watch_BarSecs()
    else if action = "rename"
        names = Iptv_Store("Names")
        nm = Str_Of(cmd.name).Trim()
        if nm = "" then names.Delete(key) else names[key] = nm
        Iptv_SaveStore("Names", names)
        m.names = names
        Live_Render()
        if m.mode = "watch" then Watch_Paint()
        m.top.event = { action: "channels" }
    else if action = "hide"
        hid = Iptv_Store("Hidden")
        if hid.DoesExist(key) then hid.Delete(key) else hid[key] = true
        Iptv_SaveStore("Hidden", hid)
        m.hidden = hid
        Live_BuildGroups()
        Live_ApplyGroup(false)
    else if action = "visibilityChanged"
        m.hidden = Iptv_Store("Hidden")
        m.hiddenGroups = Iptv_Store("HiddenGroups")
        Live_BuildGroups()
        Live_ApplyGroup(false)
        if cmd.reopen = true then Groups_EmitVisibility(ToInt(cmd.at, 0))
    else if action = "unhideAll"
        Iptv_SaveStore("Hidden", {})
        Iptv_SaveStore("HiddenGroups", {})
        m.hidden = {}
        m.hiddenGroups = {}
        Live_BuildGroups()
        Live_ApplyGroup(false)
    else if action = "membershipPage"
        LiveMembership_Page(cmd)
    else if action = "receivedMembership"
        if m.loadedPid <> Str_Of(St_ActiveProfile().id) then return
        Live_FavLoad()
        Live_BuildGroups()
        Live_ApplyGroup(false)
        m.top.event = { action: "channels" }
    else if action = "customChanged" or action = "bulkFavorites"
        if action = "bulkFavorites"
            Order_SaveFavs(LiveMembership_Checked(m.favOrder, cmd.edits))
            Live_FavLoad()
        end if
        Live_BuildGroups()
        Live_ApplyGroup(false)
    else if action = "group"
        Groups_Command(cmd)
    else if action = "reminders"
        m.remind = Iptv_ReminderMap()
        Live_Render()
        if m.mode = "watch" and m.bar.visible then Watch_ShowBar()
    else if action = "alt"
        if Str_Of(cmd.key) = "" or Str_Of(cmd.key) = m.playingKey then Bar_Backup(ToInt(cmd.idx, 0))
    else if action = "reloadStream"
        if Str_Of(cmd.key) = m.playingKey then Bar_Backup(ToInt(m.altIdx, 0))
    else if action = "stop"
        m.previewTimer.control = "stop"
        Watch_Leave()
        Live_StopVideo()
    else if action = "previous"
        if m.mode = "watch" then Watch_Previous()
    else if action = "unlock"
        m.groupAllowed = {}
        m.unlocked[LiveAccess_Key(Str_Of(cmd.src), Str_Of(cmd.group))] = true
        Groups_Pick(Groups_FindLabel(Str_Of(cmd.group), Str_Of(cmd.src)))
    end if
end sub

function Live_HomeData(arg = invalid as dynamic) as object
    out = { recent: [], favs: [] }
    if Live_ProfileChanged() then return out
    if not m.loaded and not Bool_Of(m.loading, false) then Live_Load(false)
    if not m.loaded or m.keyIndex = invalid then return out
    now = Live_Now()
    for each k in Live_Recent()
        if Groups_VisibleKey(k) then out.recent.Push(Live_HomeItem(Live_Rec(Key_At(k)), now))
    end for
    for each k in m.favOrder
        if Groups_VisibleKey(k) then out.favs.Push(Live_HomeItem(Live_Rec(Key_At(k)), now))
    end for
    return out
end function

function Live_HomeItem(c as object, now as integer) as object
    pr = Live_At(c, now)
    item = { k: c.k, n: Live_Name(c), l: Str_Of(c.l), g: Str_Of(c.g), now: "", d: "", pct: -1, left: "", next: "", num: Key_At(c.k) + 1 }
    if pr <> invalid
        item.now = Str_Of(pr.t)
        item.d = Str_Of(pr.d)
        span = pr.b - pr.a
        if span < 1 then span = 1
        item.pct = Int(100 * (now - pr.a) / span)
        item.left = Live_Left(pr.b, now)
        nx = Live_After(c, pr.b)
        if nx <> invalid then item.next = Live_Clock(nx.a) + "  " + Str_Of(nx.t)
        art = Live_ArtFor(Str_Of(pr.t), Live_Name(c))
        if art <> invalid and Str_Of(art.p) <> ""
            item.art = Str_Of(art.p)
            item.backdrop = Str_Of(art.b)
        else if Str_Of(pr.i) <> "" and not m.artBad.DoesExist(Str_Of(pr.i))
            item.art = Str_Of(pr.i)
        end if
    end if
    return item
end function

function Live_Options() as object
    c = invalid
    if m.mode = "watch" or m.zone = "card" then c = Live_PlayingChan() else c = Live_Chan(m.sel)
    grp = ""
    if m.groups.Count() > m.groupIdx then grp = Str_Of(m.groups[m.groupIdx].label)
    if c = invalid then return { action: "options", key: "", name: "", fav: false, watch: false, group: grp }
    custom = ""
    if m.groups[m.groupIdx] <> invalid and m.groups[m.groupIdx].id = "custom" then custom = grp
    audio = []
    subs = []
    if m.mode = "watch"
        tracks = m.video.availableAudioTracks
        if type(tracks) = "roArray"
            for each t in tracks
                label = Str_Of(t.Name)
                if label = "" then label = Str_Of(t.Language)
                if label = "" then label = Str_Of(t.Track)
                audio.Push({ id: Str_Of(t.Track), label: label })
            end for
        end if
        tracks = m.video.availableSubtitleTracks
        if type(tracks) = "roArray"
            for each t in tracks
                label = Str_Of(t.Description)
                if label = "" then label = Str_Of(t.Language)
                subs.Push({ id: Str_Of(t.TrackName), label: label })
            end for
        end if
    end if
    feeds = []
    stream = invalid
    if m.mode = "watch"
        feeds = Live_FeedRows(c)
        stream = Live_StreamDetails()
    end if
    pickKind = ""
    pickSrc = ""
    current = m.groups[m.groupIdx]
    if current <> invalid
        if current.id = "g" or current.id = "all" then pickKind = current.id
        pickSrc = Str_Of(current.src)
        if current.id = "all" and Plist_Now() <> invalid then pickSrc = m.plist
    end if
    return Order_Options({ action: "options", pickKind: pickKind, pickGroup: grp, pickSrc: pickSrc, feeds: feeds, feedIndex: ToInt(m.altIdx, 0), stream: stream, key: c.k, name: Live_Name(c), original: Str_Of(c.n), renamed: m.names.DoesExist(c.k), fav: m.favs.DoesExist(c.k), hidden: m.hidden.DoesExist(c.k), watch: m.mode = "watch", audio: audio, subs: subs, captions: m.video.globalCaptionMode, group: Str_Of(c.g), custom: custom, alts: Live_Alts(c).Count(), prev: m.prevKey <> "", screen: Screen_Mode("live"), catchup: Live_CatchInfo(c), prog: Live_CatchNow(c) }, c)
end function

function Live_CatchInfo(c as object) as dynamic
    if Str_Of(c.cu) = "" then return invalid
    return { cu: c.cu, url: Str_Of(c.u), id: Live_Eid(c), key: c.k, name: Live_Name(c), logo: Str_Of(c.l), shift: ToInt(m.prefs.epgShift, 0) * 60 }
end function

function Live_CatchNow(c as object) as dynamic
    now = Live_Now()
    pr = Live_At(c, now)
    if pr = invalid or not Catch_Can(Catch_Unpack(Str_Of(c.cu), Str_Of(c.u)), pr.a, now) then return invalid
    return { a: pr.a, b: pr.b, t: Str_Of(pr.t) }
end function

function Live_Replay(c as object, pr as object) as boolean
    if not Catch_Can(Catch_Unpack(Str_Of(c.cu), Str_Of(c.u)), pr.a, Live_Now()) then return false
    m.top.event = { action: "replay", catchup: Live_CatchInfo(c), prog: { a: pr.a, b: pr.b, t: Str_Of(pr.t) } }
    return true
end function

function onKeyEvent(key as string, press as boolean) as boolean
    m.global.setField("uiAct", "LiveScreen.onKeyEvent")
    if m.order <> invalid then return Order_Key(key, press)
    if not press then return false
    if key <> "options" and m.global.passStar then m.global.passStar = false
    if m.zone = "search" then return LiveSearch_Key(key)
    if m.zone = "groups" then return Groups_Key(key)
    if m.mode = "watch" then return Watch_Key(key)
    if key = "options" and m.global.passStar
        m.global.passStar = false
        return false
    end if
    if m.zone = "top" then return Top_Key(key)
    if key = "options"
        if m.loaded then m.top.event = Live_Options()
        return true
    end if
    if m.tab = "channels" then return Chans_Key(key)
    return Live_GridKey(key)
end function

function Live_GridKey(key as string) as boolean
    c = Live_Chan(m.sel)
    if key = "up" and m.sel <= 0
        Top_Enter()
        return true
    end if
    if c = invalid
        if key = "left"
            Groups_Open()
            return true
        end if
        if key = "back"
            m.top.event = { action: "nav" }
            return true
        end if
        return true
    end if
    cells = Live_Cells(c)
    fi = Live_FocusCell(cells)
    if key = "up" or key = "down"
        stepBy = 1
        if key = "up" then stepBy = -1
        n = m.view.Count()
        m.sel = m.sel + stepBy
        if m.sel < 0 then m.sel = n - 1
        if m.sel >= n then m.sel = 0
        Live_ClampTop()
        Live_AskGuide()
        Live_SchedulePreview()
        Live_Render()
        return true
    else if key = "rewind" or key = "fastforward"
        jump = m.nRows
        if key = "rewind" then jump = -jump
        m.sel = m.sel + jump
        if m.sel < 0 then m.sel = 0
        if m.sel > m.view.Count() - 1 then m.sel = m.view.Count() - 1
        Live_ClampTop()
        Live_AskGuide()
        Live_SchedulePreview()
        Live_Render()
        return true
    else if key = "right"
        if fi >= 0
            cell = cells[fi]
            if cell.b < m.winStart + m.win and fi + 1 < cells.Count()
                m.focusT = cells[fi + 1].a
            else if m.winStart < Live_Now() + 79200
                m.winStart = m.winStart + 1800
                if cell.b <= m.winStart + m.win and cell.b > m.focusT then m.focusT = cell.b
                if m.focusT < m.winStart then m.focusT = m.winStart
            end if
            Live_Render()
        end if
        return true
    else if key = "left"
        base = Live_Now() - (Live_Now() mod 1800)
        if fi > 0 and cells[fi].a > m.winStart
            prev = cells[fi - 1]
            m.focusT = prev.a
            if m.focusT < m.winStart then m.focusT = m.winStart
            if m.focusT < Live_Now() and prev.b > Live_Now() then m.focusT = Live_Now()
            Live_Render()
        else if m.winStart > base
            m.winStart = m.winStart - 1800
            if fi >= 0 and cells[fi].a < m.winStart + m.win and cells[fi].a >= m.winStart then m.focusT = cells[fi].a
            if m.focusT >= m.winStart + m.win then m.focusT = m.winStart + m.win - 1
            if m.focusT < m.winStart + 1 and fi >= 0 and cells[fi].a < m.winStart then m.focusT = m.winStart
            if m.winStart = base and m.focusT < Live_Now() then m.focusT = Live_Now()
            Live_Render()
        else
            Groups_Open()
        end if
        return true
    else if (key = "OK" or key = "play") and m.tab = "channels"
        if key = "OK" then Live_Tune(c) else Watch_Start()
        return true
    else if key = "OK" or key = "play"
        now = Live_Now()
        if key = "OK" and fi >= 0 and not cells[fi].gap and cells[fi].a > now
            cell = cells[fi]
            m.top.event = { action: "remind", key: c.k, channel: Live_Name(c), logo: Str_Of(c.l), title: Str_Of(cell.t), a: cell.a, b: cell.b, set: m.remind.DoesExist(c.k + "|" + cell.a.ToStr()) }
            return true
        end if
        if key = "OK" and fi >= 0 and not cells[fi].gap and cells[fi].b <= now and Live_Replay(c, cells[fi]) then return true
        if key = "OK" then Live_Tune(c) else Watch_Start()
        return true
    else if key = "back"
        if m.winStart > Live_Now() - (Live_Now() mod 1800)
            Live_ResetWindow()
            Live_Render()
        else
            Groups_Open()
        end if
        return true
    end if
    return false
end function

sub onArtImg()
    m.global.setField("uiAct", "LiveScreen.onArtImg")
    st = m.artImg.loadStatus
    if not m.artEpg or m.artImg.uri = "" then return
    bad = st = "failed"
    if st = "ready" and m.artImg.bitmapWidth > 0 and m.artImg.bitmapWidth * 10 > m.artImg.bitmapHeight * 9 then bad = true
    if st = "ready" and m.artImg.bitmapHeight > 0 and m.artImg.bitmapHeight < 200 then bad = true
    if bad
        m.artBad[m.artImg.uri] = true
        m.artImg.visible = false
        m.artLogo.visible = true
    end if
end sub

function Live_ArtFor(title as string, chan = "" as string) as dynamic
    if title = "" or not Bool_Of(m.prefs.tmdbArt, true) then return invalid
    if chan <> "" and Instr(1, LCase(chan), LCase(title.Trim())) = 1 then return invalid
    a = m.art[title]
    if type(a) = "roAssociativeArray"
        if Str_Of(a.p) = "" then return invalid
        return a
    end if
    if not m.artAsked.DoesExist(title)
        m.artAsked[title] = true
        m.artWant.Push(title)
        Live_AskArt()
    end if
    return invalid
end function

sub Live_AskArt()
    if m.artTask <> invalid or m.artWant.Count() = 0 then return
    batch = []
    while m.artWant.Count() > 0 and batch.Count() < 10
        batch.Push(m.artWant.Shift())
    end while
    m.artTask = CreateObject("roSGNode", "IptvTask")
    m.artTask.mode = "art"
    m.artTask.params = { titles: batch }
    m.artTask.observeField("result", "onArt")
    m.artTask.control = "RUN"
end sub

sub onArt(event as object)
    m.global.setField("uiAct", "LiveScreen.onArt")
    task = event.getRoSGNode()
    if m.artTask = invalid or not task.isSameNode(m.artTask) then return
    m.artTask = invalid
    r = task.result
    found = false
    if r <> invalid and type(r.art) = "roAssociativeArray"
        for each t in r.art
            m.art[t] = r.art[t]
            if Str_Of(r.art[t].p) <> "" then found = true
        end for
    end if
    if found
        if m.mode = "guide" and m.loaded and m.tab = "guide" then Live_RenderInfo()
        m.top.event = { action: "channels" }
    end if
    Live_AskArt()
end sub

function Live_OptionsData(arg = invalid as dynamic) as object
    return Live_Options()
end function


function Live_SourceFormat(key as string) as string
    cut = Instr(1, key, ":")
    if cut > 1
        src = m.playSourceOptions[Left(key, cut - 1)]
        if src <> invalid then return Str_Of(src.streamFormat)
    end if
    return ""
end function

function Live_SourceUrl(key as string, url as string) as string
    if Live_SourceFormat(key) <> "" then return url
    return Form_First(key, url)
end function
