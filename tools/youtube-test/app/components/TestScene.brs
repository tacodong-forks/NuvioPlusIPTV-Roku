' Plays a few YouTube videos one after another, skips around in them, and shows how each one went.
sub init()
    m.video = m.top.findNode("video")
    m.bar = m.top.findNode("bar")
    m.board = m.top.findNode("board")
    m.tick = m.top.findNode("tick")
    m.tick.observeField("fire", "onTick")
    m.tests = [
        { name: "1080p video", id: "dQw4w9WgXcQ", modes: ["all", "h264"], live: false }
        { name: "4K video, any quality", id: "LXb3EKWsInQ", modes: ["all", "h264"], live: false }
        { name: "4K video, 4K only", id: "LXb3EKWsInQ", modes: ["uhd"], live: false }
        { name: "Live channel", id: "gCNeDWCI0vo", modes: ["all", "h264"], live: true }
    ]
    m.phase = "idle"
    m.lastState = ""
    m.results = []
    m.top.findNode("device").text = DeviceLine()
    ShowBoard("YouTube playback test", "Press OK to start. It takes about 5 minutes and runs by itself. Please leave the remote alone.")
    m.top.setFocus(true)
end sub

function DeviceLine() as string
    d = CreateObject("roDeviceInfo")
    v = d.GetOSVersion()
    text = d.GetModelDisplayName() + " (" + d.GetModel() + "), Roku OS " + v.major + "." + v.minor + ", picture " + d.GetVideoMode()
    vp9 = d.CanDecodeVideo({ Codec: "vp9" })
    can = "no"
    if type(vp9) = "roAssociativeArray" and vp9.result = true then can = "yes"
    return text + ", VP9 " + can
end function

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    if key = "OK" and (m.phase = "idle" or m.phase = "finished")
        m.results = []
        m.testAt = 0
        m.modeAt = 0
        m.tick.control = "start"
        StartAttempt()
        return true
    end if
    if key = "right" and m.phase <> "idle" and m.phase <> "finished"
        EndAttempt("Skipped with the remote")
        return true
    end if
    return false
end function

sub StartAttempt()
    test = m.tests[m.testAt]
    mode = test.modes[m.modeAt]
    m.run = { name: test.name, mode: mode, live: test.live, start: -1, best: 0, codec: "", played: 0.0, watched: 0.0, waits: 0, seeks: [], fail: "" }
    m.variants = []
    m.board.visible = false
    m.bar.visible = true
    m.top.findNode("now").text = "Test " + (m.testAt + 1).ToStr() + " of " + m.tests.Count().ToStr() + ": " + test.name + ModeText(mode)
    SetPhase("lookup")
    m.task = CreateObject("roSGNode", "LookupTask")
    m.task.videoId = test.id
    m.task.mode = mode
    m.task.observeField("result", "onLookup")
    m.task.control = "RUN"
end sub

function ModeText(mode as string) as string
    if mode = "h264" then return " (H.264 only)"
    return ""
end function

sub SetPhase(name as string)
    m.phase = name
    m.clock = CreateObject("roTimespan")
end sub

function Elapsed() as float
    return m.clock.TotalMilliseconds() / 1000
end function

sub onLookup()
    if m.phase <> "lookup" then return
    r = m.task.result
    if r.error <> ""
        EndAttempt(r.error)
        return
    end if
    m.variants = r.variants
    content = CreateObject("roSGNode", "ContentNode")
    content.url = r.url
    content.streamFormat = "hls"
    content.live = m.run.live
    content.HttpCertificatesFile = "common:/certs/ca-bundle.crt"
    content.HttpHeaders = ["User-Agent: " + r.agent]
    m.video.content = content
    m.video.visible = true
    SetPhase("starting")
    m.video.control = "play"
end sub

sub onTick()
    if m.phase = "idle" or m.phase = "finished" then return
    now = Elapsed()
    state = m.video.state
    at = m.video.position
    if m.phase = "lookup"
        if now > 50 then EndAttempt("The lookup took too long")
    else if m.phase = "between"
        if now > 2 then NextAttempt()
    else if state = "error"
        EndAttempt("Player error " + m.video.errorCode.ToStr() + " " + m.video.errorMsg + " " + m.video.errorStr)
    else if state = "finished"
        EndAttempt("The video ended early")
    else if m.phase = "starting"
        if state = "playing" and Moved(at)
            m.run.start = now
            Watch("watch1", at)
        else if now > 30
            EndAttempt("Did not start within 30 seconds")
        end if
    else if Left(m.phase, 5) = "watch"
        ReadQuality()
        if state = "buffering" and m.lastState <> "buffering" then m.run.waits = m.run.waits + 1
        length = 25
        if m.phase = "watch2" then length = 15
        if m.phase = "watch3" then length = 10
        if now >= length
            m.run.played = m.run.played + at - m.from
            m.run.watched = m.run.watched + now
            if m.run.live or m.phase = "watch3"
                EndAttempt("")
            else if m.phase = "watch1"
                SeekTo("seek1", 150)
            else
                SeekTo("seek2", 40)
            end if
        end if
    else if Left(m.phase, 4) = "seek"
        if state = "playing" and Abs(at - m.target) < 12 and Moved(at)
            m.run.seeks.Push(now)
            if m.phase = "seek1"
                Watch("watch2", at)
            else
                Watch("watch3", at)
            end if
        else if now > 20
            EndAttempt("Froze after skipping to " + m.target.ToStr() + " s")
        end if
    end if
    m.lastState = state
    if m.phase <> "finished" then m.top.findNode("info").text = m.phase + "   " + state + "   " + Round1(at) + " s   " + Quality(m.run)
end sub

' True once the position has gone forward since this phase began, so a frozen picture doesn't count as playing.
function Moved(at as float) as boolean
    if m.seen = invalid or at < m.seen
        m.seen = at
        return false
    end if
    return at > m.seen + 0.4
end function

sub Watch(phase as string, at as float)
    m.from = at
    m.seen = invalid
    SetPhase(phase)
end sub

sub SeekTo(phase as string, target as integer)
    m.target = target
    m.seen = invalid
    SetPhase(phase)
    m.video.seek = target
end sub

sub ReadQuality()
    seg = m.video.streamingSegment
    if type(seg) <> "roAssociativeArray" then return
    if seg.height <> invalid and seg.height > m.run.best
        m.run.best = seg.height
        m.run.codec = UCase(m.video.videoFormat)
    end if
    if seg.segBitrateBps = invalid then return
    for each v in m.variants
        if v.bandwidth = seg.segBitrateBps and v.height >= m.run.best
            m.run.best = v.height
            m.run.codec = v.codec
        end if
    end for
end sub

function Quality(r as object) as string
    if r.best = 0 then return "quality unknown"
    return r.best.ToStr() + "p " + r.codec
end function

function Round1(n as float) as string
    tenths = Int(n * 10 + 0.5)
    return Int(tenths / 10).ToStr() + "." + (tenths mod 10).ToStr()
end function

sub EndAttempt(fail as string)
    r = m.run
    r.fail = fail.Trim()
    r.ok = r.fail = "" and r.watched > 0 and r.played >= r.watched * 0.9
    if r.fail = "" and not r.ok then r.fail = "Kept stopping"
    m.results.Push(r)
    print "YTTEST "; Headline(r); " | "; Details(r)
    m.video.control = "stop"
    m.seen = invalid
    SetPhase("between")
end sub

sub NextAttempt()
    m.video.content = invalid
    m.video.visible = false
    last = m.results[m.results.Count() - 1]
    if not last.ok and last.fail <> "Skipped with the remote" and m.modeAt < m.tests[m.testAt].modes.Count() - 1
        m.modeAt = m.modeAt + 1
    else
        m.modeAt = 0
        m.testAt = m.testAt + 1
    end if
    if m.testAt >= m.tests.Count()
        m.tick.control = "stop"
        SetPhase("finished")
        ShowBoard("Results", "Please take a photo of this screen. Press OK to run it again.")
        print "YTTEST DONE "; m.top.findNode("device").text
    else
        StartAttempt()
    end if
end sub

function Headline(r as object) as string
    word = "FAILED"
    if r.ok then word = "WORKS"
    return word + "   " + r.name + ModeText(r.mode)
end function

function Details(r as object) as string
    parts = []
    if r.fail <> "" then parts.Push(r.fail)
    if r.start >= 0 then parts.Push("started in " + Round1(r.start) + " s")
    if r.watched > 0
        parts.Push("best " + Quality(r))
        parts.Push("played " + Round1(r.played) + " of " + Round1(r.watched) + " s")
        parts.Push("pauses " + r.waits.ToStr())
    end if
    for each s in r.seeks
        parts.Push("skip " + Round1(s) + " s")
    end for
    return parts.Join(", ")
end function

sub ShowBoard(title as string, hint as string)
    m.bar.visible = false
    m.board.visible = true
    m.top.findNode("title").text = title
    m.top.findNode("hint").text = hint
    rows = m.top.findNode("rows")
    rows.removeChildrenIndex(rows.getChildCount(), 0)
    for each r in m.results
        row = rows.createChild("LayoutGroup")
        head = row.createChild("Label")
        head.width = 1720
        head.font = "font:MediumBoldSystemFont"
        head.text = Headline(r)
        head.color = "#FF6B6B"
        if r.ok then head.color = "#5BD68A"
        line = row.createChild("Label")
        line.width = 1720
        line.font = "font:SmallestSystemFont"
        line.color = "#C8C8D0"
        line.text = Details(r)
    end for
end sub
