' Measures every playlist and guide load, so different Rokus can be compared.
' The last 10 are kept in one small file: http://ROKU:8888/perf shows them, and the
' log in Diagnostics gets one line for each. They hold sizes, times and free memory,
' never names, addresses or accounts. A load costs about 30 memory readings and a
' few small writes.

function Lp_File() as string
    return "cachefs:/live_perf.json"
end function

' Field and step names are all lowercase: JSON that was read back tells cases apart.

function Lp_Keep() as integer
    return 10
end function

function Lp_StepNames() as object
    return ["cache", "download", "parse", "merge", "pack", "save", "show", "guide-download", "guide-unzip", "guide-read", "movies"]
end function

' Free memory in MB, or -1 if this Roku doesn't say.
function Lp_FreeMb() as integer
    try
        mon = CreateObject("roAppMemoryMonitor")
        if mon <> invalid
            avail = mon.GetChannelAvailableMemory()
            if avail <> invalid and avail > 0 then return Int(avail / 1024)
        end if
    catch e
        return -1
    end try
    return -1
end function

sub Lp_Begin(lists as object)
    mark = Lm_Marker()
    if mark <> invalid and mark.seen = true then Lp_Put(mark.rec)
    free = Lp_FreeMb()
    at = CreateObject("roDateTime").AsSeconds()
    rec = { id: at.ToStr() + "-" + Rnd(99999).ToStr(), at: at, method: "normal", xtream: 0, m3u: 0, found: 0, shown: 0, listkb: 0, guidekb: 0, plainkb: 0, programs: 0, failed: 0, newlist: false, newguide: false, ms: {}, total: 0, free: free, low: free, lowstep: "start", phase: "channels", ended: true }
    if App_Lite() then rec.method = "light"
    for each lst in lists
        if lst.on <> false
            if Str_Of(lst.type) = "xtream" then rec.xtream = rec.xtream + 1 else rec.m3u = rec.m3u + 1
        end if
    end for
    m.lp = { rec: rec, clock: CreateObject("roTimespan"), last: 0 }
    Lm_Begin(rec, Iptv_Sig(Iptv_All()))
end sub

' Ends a step: the time since the previous one is added to it.
sub Lp_Step(name as string)
    if m.lp = invalid then return
    rec = m.lp.rec
    now = m.lp.clock.TotalMilliseconds()
    rec.ms[name] = ToInt(rec.ms[name], 0) + now - m.lp.last
    rec.total = now
    rec.laststep = name
    m.lp.last = now
    if name = "save" then rec.newlist = true
    if name = "guide-download" then rec.newguide = true
    if name = "show" then rec.phase = "guide"
    Lp_Low()
    Lm_Mark(rec)
end sub

sub Lp_Low()
    if m.lp = invalid then return
    free = Lp_FreeMb()
    rec = m.lp.rec
    if free < 0 or (rec.low >= 0 and free >= rec.low) then return
    wasLow = Lm_IsLow(rec)
    rec.low = free
    rec.lowstep = Str_Of(rec.laststep)
    if Lm_IsLow(rec) and not wasLow then Lm_Mark(rec)
end sub

sub Lp_Add(field as string, n as integer)
    if m.lp <> invalid and n > 0 then m.lp.rec[field] = ToInt(m.lp.rec[field], 0) + n
end sub

sub Lp_AddFile(field as string, path as string)
    if m.lp = invalid then return
    st = CreateObject("roFileSystem").Stat(path)
    if st <> invalid and st.size <> invalid then Lp_Add(field, Int(st.size / 1024))
end sub

' Loads that only read what was already saved are not kept.
sub Lp_Save()
    if m.lp = invalid then return
    rec = m.lp.rec
    if not rec.newlist and not rec.newguide then return
    Lp_Put(rec)
end sub

sub Lp_End()
    if m.lp = invalid then return
    rec = m.lp.rec
    Lp_Save()
    Lm_End(rec)
    m.lp = invalid
    if rec.newlist or rec.newguide then Dbg_Log("live perf " + Lp_Lines(rec).Join("  "))
end sub

sub Lp_Drop()
    if m.lp <> invalid then Lm_Unmark(m.lp.rec)
    m.lp = invalid
end sub

function Lp_All() as object
    raw = ReadAsciiFile(Lp_File())
    list = invalid
    if raw <> "" then list = ParseJson(raw)
    if type(list) <> "roArray" then return []
    return list
end function

sub Lp_Put(rec as object)
    WriteAsciiFile(Lp_File(), FormatJson(Lp_Insert(Lp_All(), rec)))
end sub

' Newest first; a record with the same id is replaced.
function Lp_Insert(list as object, rec as object) as object
    out = [rec]
    for each old in list
        if type(old) = "roAssociativeArray" and Str_Of(old.id) <> Str_Of(rec.id) and out.Count() < Lp_Keep() then out.Push(old)
    end for
    return out
end function

function Lp_Secs(ms as dynamic) as string
    tenths = Int((ToInt(ms, 0) + 50) / 100)
    return Int(tenths / 10).ToStr() + "." + (tenths mod 10).ToStr()
end function

function Lp_Mb(n as dynamic) as string
    if ToInt(n, -1) < 0 then return "unknown"
    return ToInt(n, 0).ToStr() + " MB"
end function

function Lp_Lines(rec as object) as object
    d = CreateObject("roDateTime")
    d.FromSeconds(ToInt(rec.at, 0))
    d.ToLocalTime()
    iso = d.ToISOString()
    text = Left(iso, 10) + " " + Mid(iso, 12, 5) + "  " + Str_Of(rec.method) + "  xtream=" + ToInt(rec.xtream, 0).ToStr() + " m3u=" + ToInt(rec.m3u, 0).ToStr()
    if rec.ended = false then text = text + "  DID NOT FINISH, last finished step: " + Str_Of(rec.laststep) + " (" + Str_Of(rec.exit) + ")"
    if ToInt(rec.failed, 0) > 0 then text = text + "  playlists that failed: " + ToInt(rec.failed, 0).ToStr()
    lines = [text]
    text = "channels=" + ToInt(rec.found, 0).ToStr() + " shown=" + ToInt(rec.shown, 0).ToStr() + " playlist=" + ToInt(rec.listkb, 0).ToStr() + "KB guide=" + ToInt(rec.guidekb, 0).ToStr() + "KB"
    if ToInt(rec.plainkb, 0) > 0 then text = text + " unzipped=" + ToInt(rec.plainkb, 0).ToStr() + "KB"
    lines.Push(text + " programs=" + ToInt(rec.programs, 0).ToStr())
    parts = []
    ms = rec.ms
    if type(ms) <> "roAssociativeArray" then ms = {}
    for each name in Lp_StepNames()
        if ms.DoesExist(name) then parts.Push(name + "=" + Lp_Secs(ms[name]))
    end for
    lines.Push("seconds: " + parts.Join(" ") + " total=" + Lp_Secs(rec.total))
    lines.Push("free memory: start=" + Lp_Mb(rec.free) + " lowest=" + Lp_Mb(rec.low) + " (after " + Str_Of(rec.lowstep) + ")")
    return lines
end function

function Lp_Device() as string
    dev = CreateObject("roDeviceInfo")
    os = dev.GetOSVersion()
    text = "Roku " + Str_Of(dev.GetModelDisplayName()) + " (" + Str_Of(dev.GetModel()) + ")"
    if type(os) = "roAssociativeArray" then text = text + "  os=" + Str_Of(os.major) + "." + Str_Of(os.minor) + "." + Str_Of(os.revision)
    text = text + chr(10) + "free memory now=" + Lp_Mb(Lp_FreeMb())
    try
        mon = CreateObject("roAppMemoryMonitor")
        text = text + "  used=" + Str_Any(mon.GetMemoryLimitPercent()) + "%  limits: "
        limit = mon.GetChannelMemoryLimit()
        if type(limit) = "roAssociativeArray" then text = text + FormatJson(limit) else text = text + Str_Any(limit)
    catch e
        text = text + "  limits: unknown"
    end try
    return text
end function

function Lp_Mode() as string
    now = "normal"
    if App_Lite() then now = "light"
    state = Lm_State()
    text = "loading method now=" + now + "  setting=" + Lm_Choice()
    if App_LiteZip() then text = text + " (Lite zip: always light)"
    if state.light then text = text + "  Automatic picks light: " + Str_Of(state.why)
    return text + "  cut short in a row=" + ToInt(state.fails, 0).ToStr() + "  low memory in a row=" + ToInt(state.lows, 0).ToStr()
end function

' What GET /perf answers.
function Lp_Text() as string
    nl = Chr(10)
    text = "Nuvio " + App_Version() + nl + Lp_Device() + nl + Lp_Mode() + nl + nl
    list = Lp_All()
    if list.Count() = 0 then return text + "No playlist has been loaded yet." + nl
    for each rec in list
        if type(rec) = "roAssociativeArray" then text = text + Lp_Lines(rec).Join(nl + "  ") + nl + nl
    end for
    return text
end function
