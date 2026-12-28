' Portal channels in Live TV: links made when a channel opens, and their guide.
' All of the portal's work is in IptvTask; this only asks and shows the answer.

' True if the address is a portal's: a task makes the link, then it plays.
function Stalker_Open(url as string, title as string) as boolean
    if Bool_Of(m.stalkerReady, false)
        m.stalkerReady = false
        return false
    end if
    Stalker_Cancel()
    if Left(url, 8) <> "stalker:"
        Stalker_ClearCookie()
        m.stalkerHeads = invalid
        return false
    end if
    m.video.control = "stop"
    m.video.content = invalid
    Stalker_ClearCookie()
    m.watchdog.control = "stop"
    m.srcHosts = 0
    m.stalkerFor = { key: m.playingKey, idx: ToInt(m.altIdx, 0), title: title, hls: ToInt(m.attempt, 0) = 0 }
    m.stalkerLink = CreateObject("roSGNode", "IptvTask")
    m.stalkerLink.mode = "stalker"
    m.stalkerLink.params = { what: "link", url: url }
    m.stalkerLink.observeField("result", "onStalkerLink")
    m.stalkerLink.control = "RUN"
    return true
end function

sub Stalker_Cancel()
    if m.stalkerLink = invalid then return
    m.stalkerLink.unobserveField("result")
    m.stalkerLink.control = "STOP"
    m.stalkerLink = invalid
end sub

sub onStalkerLink(event as object)
    m.global.setField("uiAct", "LiveScreen.onStalkerLink")
    task = event.getRoSGNode()
    if m.stalkerLink = invalid or not task.isSameNode(m.stalkerLink) then return
    m.stalkerLink = invalid
    r = task.result
    f = m.stalkerFor
    if r = invalid or m.playingKey = "" or m.playingKey <> f.key or ToInt(m.altIdx, 0) <> f.idx then return
    if not Bool_Of(r.ok, false)
        m.stalkerRaw = false
        before = m.reconnects
        fails = ToInt(m.altFails, 0)
        Live_Trouble(false)
        ' Out of tries: say why.
        if m.reconnects = before and ToInt(m.altFails, 0) = fails and Str_Of(r.text) <> ""
            if m.mode = "watch" then m.watchMsg.text = Str_Of(r.text) else m.previewHint.text = Str_Of(r.text)
        end if
        return
    end if
    url = Str_Of(r.url)
    if f.hls then url = Stalker_Hls(url)
    m.stalkerRaw = url <> Str_Of(r.url)
    m.stalkerHeads = ["User-Agent: " + Stalker_Agent()]
    if Str_Of(r.mac) <> "" then Stalker_Cookie(r)
    m.stalkerReady = true
    Live_StartUrl(url, f.title)
end sub

' The portal's own address gets the MAC, as a set-top box would send it.
sub Stalker_Cookie(r as object)
    try
        original = m.video.getHttpAgent()
        agent = CreateObject("roHttpAgent")
        agent.SetCertificatesFile("common:/certs/ca-bundle.crt")
        agent.EnableCookies()
        till = CreateObject("roDateTime")
        till.FromSeconds(till.AsSeconds() + 86400)
        if agent.AddCookies([{ Version: 0, Domain: r.host, Path: "/", Name: "mac", Value: r.mac, Expires: till, Secure: Left(LCase(r.url), 8) = "https://" }])
            if m.video.setHttpAgent(agent)
                m.stalkerCookie = true
                m.stalkerAgent = original
                return
            end if
        end if
        Dbg_Log("stalker cookie not set")
    catch e
        Dbg_Log("stalker cookie not set")
    end try
end sub

sub Stalker_ClearCookie()
    if not Bool_Of(m.stalkerCookie, false) then return
    agent = m.stalkerAgent
    if agent = invalid
        agent = CreateObject("roHttpAgent")
        agent.SetCertificatesFile("common:/certs/ca-bundle.crt")
    end if
    m.video.setHttpAgent(agent)
    m.stalkerCookie = false
    m.stalkerAgent = invalid
end sub

' The HLS form of the link didn't open: once more with the link as it came.
function Stalker_Again(url as string) as boolean
    if Left(url, 8) <> "stalker:" or not Bool_Of(m.stalkerRaw, false) then return false
    m.stalkerRaw = false
    return true
end function

' ---- Guide ----

function Stalker_Of(c as dynamic) as string
    if c = invalid then return ""
    for each alt in Live_Alts(c)
        if Left(Str_Of(alt.u), 8) = "stalker:" then return Str_Of(alt.u)
    end for
    return ""
end function

function Stalker_Until(progs as dynamic) as integer
    if type(progs) <> "roArray" or progs.Count() = 0 then return 0
    return progs[progs.Count() - 1].b
end function

' After the stored guide was read: ask the portal for the channels it didn't have,
' six at a time.
sub Stalker_Missing(params as dynamic)
    if type(params) <> "roAssociativeArray" or type(params.keys) <> "roAssociativeArray" or m.keyIndex = invalid then return
    now = Live_Now()
    if m.stalkerAsked = invalid then m.stalkerAsked = {}
    if m.stalkerQueue = invalid then m.stalkerQueue = []
    fresh = []
    for each e in params.keys
        k = params.keys[e]
        if Instr(1, k, ":") > 0 and m.keyIndex.DoesExist(k)
            u = Stalker_Of(Live_Rec(m.keyIndex[k]))
            if u <> "" and Stalker_Until(m.guide[e]) < now + 7200 and now - ToInt(m.stalkerAsked[e], 0) > 600 then fresh.Push({ e: e, u: u })
        end if
    end for
    if fresh.Count() = 0 then return
    fresh.Append(m.stalkerQueue)
    while fresh.Count() > 48
        fresh.Pop()
    end while
    m.stalkerQueue = fresh
    Stalker_NextBatch()
end sub

sub Stalker_NextBatch()
    if m.stalkerGuide <> invalid or m.stalkerQueue = invalid then return
    now = Live_Now()
    reqs = []
    while reqs.Count() < 6 and m.stalkerQueue.Count() > 0
        q = m.stalkerQueue.Shift()
        ref = Stalker_Unpack(q.u)
        if now - ToInt(m.stalkerAsked[q.e], 0) > 600 and not Stalker_Paused(ref.lid)
            m.stalkerAsked[q.e] = now
            reqs.Push(q)
        end if
    end while
    if reqs.Count() > 0 then Stalker_AskGuide("next", reqs)
end sub

' A portal that failed is left alone for five minutes.
function Stalker_Paused(lid as string) as boolean
    if m.stalkerPause = invalid then m.stalkerPause = {}
    return Live_Now() < ToInt(m.stalkerPause[lid], 0)
end function

sub Stalker_AskGuide(what as string, reqs as object)
    m.stalkerGuide = CreateObject("roSGNode", "IptvTask")
    m.stalkerGuide.mode = "stalker"
    m.stalkerGuide.params = { what: what, reqs: reqs, shift: ToInt(m.prefs.epgShift, 0) * 60 }
    m.stalkerGuide.observeField("result", "onStalkerGuide")
    m.stalkerGuide.control = "RUN"
end sub

sub onStalkerGuide(event as object)
    m.global.setField("uiAct", "LiveScreen.onStalkerGuide")
    task = event.getRoSGNode()
    if m.stalkerGuide = invalid or not task.isSameNode(m.stalkerGuide) then return
    m.stalkerGuide = invalid
    r = task.result
    if r <> invalid
        if m.stalkerPause = invalid then m.stalkerPause = {}
        now = Live_Now()
        for each lid in r.down
            m.stalkerPause[lid] = now + 300
        end for
        for each e in r.guide
            m.guide[e] = r.guide[e]
            ' Ends soon: look again later.
            if Stalker_Until(r.guide[e]) < now + 10800 then m.guideAsked.Delete(e) else m.guideAsked[e] = true
        end for
        for each e in r.none
            m.guideMiss[e] = now + 600
        end for
        Live_Render()
        if m.mode = "watch"
            Watch_Paint()
            if Bool_Of(m.ovOpen, false) then Overlay_Render()
        end if
    end if
    Stalker_NextBatch()
end sub

' Resting on a channel brings the rest of its day.
sub Stalker_DaySoon()
    if m.stalkerTimer = invalid
        m.stalkerTimer = CreateObject("roSGNode", "Timer")
        m.stalkerTimer.duration = 1.5
        m.stalkerTimer.observeField("fire", "onStalkerDay")
    end if
    m.stalkerTimer.control = "stop"
    m.stalkerTimer.control = "start"
end sub

sub onStalkerDay()
    m.global.setField("uiAct", "LiveScreen.onStalkerDay")
    if m.mode <> "guide" or not m.top.active or not m.loaded then return
    c = Live_Chan(m.sel)
    u = Stalker_Of(c)
    if u = "" then return
    if m.stalkerGuide <> invalid
        Stalker_DaySoon()
        return
    end if
    e = Live_Eid(c)
    now = Live_Now()
    if m.stalkerDays = invalid then m.stalkerDays = {}
    if Stalker_Until(m.guide[e]) > now + 43200 or now - ToInt(m.stalkerDays[e], 0) < 1800 or Stalker_Paused(Stalker_Unpack(u).lid) then return
    m.stalkerDays[e] = now
    Stalker_AskGuide("day", [{ e: e, u: u }])
end sub
