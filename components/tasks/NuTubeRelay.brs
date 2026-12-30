' Between the Roku's player and YouTube, inside the app. YouTube only sends a video
' to the address that asked for it. In homes with both IPv4 and IPv6 the app asks
' over one and the Roku's player fetches over the other, so every part is refused.
' Here the app fetches the parts too, and the player gets them from this Roku.
sub init()
    m.top.functionName = "execute"
end sub

sub execute()
    m.port = CreateObject("roMessagePort")
    m.files = CreateObject("roFileSystem")
    m.links = []
    m.next = 0
    ' Kept between parts, so that each one doesn't need a new connection to YouTube.
    m.idle = []
    m.agent = m.top.agent
    if m.agent = "" then m.agent = Nu_Agent()
    m.trailerUrl = m.top.trailerUrl
    m.trailerMp4 = m.top.trailerMp4
    if m.trailerUrl <> "" and (Left(m.trailerUrl, 8) <> "https://" or Nu_RelayTarget("/" + Mid(m.trailerUrl, 9)) = "")
        m.top.port = -1
        return
    end if
    listener = Rel_Listen()
    if listener = invalid
        Dbg_Log("nutube relay has no port")
        m.top.port = -1
        return
    end if
    ' What a relay that was cut off left behind.
    for each name in m.files.Find("tmp:/", "^nurelay" + m.top.port.ToStr() + "_")
        DeleteFile("tmp:/" + name)
    end for
    m.top.observeField("quit", m.port)
    while not m.top.quit
        ms = 1000
        for each c in m.links
            if c.stage = "send" then ms = 10
        end for
        msg = wait(ms, m.port)
        if type(msg) = "roUrlEvent" then Rel_Fetched(msg)
        while listener.IsReadable()
            s = listener.Accept()
            if s = invalid then exit while
            s.SetMessagePort(m.port)
            s.NotifyReadable(true)
            m.links.Push({ sock: s, stage: "read", ask: "", clock: CreateObject("roTimespan") })
        end while
        open = []
        for each c in m.links
            try
                Rel_Step(c)
            catch e
                Dbg_Log("nutube relay transfer failed")
                c.stage = "over"
            end try
            if c.stage = "over" then Rel_Drop(c) else open.Push(c)
        end for
        m.links = open
    end while
    for each c in m.links
        Rel_Drop(c)
    end for
    listener.Close()
end sub

function Rel_Listen() as dynamic
    for p = 8900 to 8909
        sock = CreateObject("roStreamSocket")
        sock.SetMessagePort(m.port)
        addr = CreateObject("roSocketAddress")
        ' Only for this Roku, not for the rest of the network.
        addr.SetAddress("127.0.0.1:" + p.ToStr())
        sock.SetAddress(addr)
        sock.NotifyReadable(true)
        sock.Listen(8)
        if sock.eOK()
            m.top.port = p
            return sock
        end if
        sock.Close()
    end for
    return invalid
end function

sub Rel_Step(c as object)
    if c.sock.IsException()
        c.stage = "over"
        return
    end if
    if c.sock.IsReadable()
        got = c.sock.ReceiveStr(8192)
        if got = ""
            ' The player hung up, as it does after a jump.
            if not c.sock.eWouldBlock() then c.stage = "over"
        else if c.stage = "read"
            c.ask = c.ask + got
            if Len(c.ask) > 16384
                c.stage = "over"
            else if Instr(1, c.ask, Chr(13) + Chr(10) + Chr(13) + Chr(10)) > 0
                Rel_Ask(c)
            end if
        end if
    end if
    if c.stage = "read" and c.clock.TotalSeconds() > 10 then c.stage = "over"
    if c.stage = "fetch" and c.clock.TotalSeconds() > 30 then Rel_Say(c, 504, "")
    if c.stage = "send" then Rel_Send(c)
end sub

sub Rel_Ask(c as object)
    words = c.ask.Split(Chr(13))[0].Split(" ")
    url = ""
    if words.Count() > 1
        c.mp4 = m.trailerMp4 and words[1] = "/trailer.mp4"
        c.head = c.mp4 and words[0] = "HEAD"
        if c.mp4 and (c.head or words[0] = "GET")
            url = m.trailerUrl
            c.range = Trailer_RelayRange(c.ask)
        else if not m.trailerMp4 and words[0] = "GET"
            url = Nu_RelayTarget(words[1])
        end if
    end if
    c.ask = ""
    if url = ""
        Rel_Say(c, 404, "")
        return
    end if
    t = invalid
    if not c.mp4 then t = m.idle.Pop()
    if t = invalid
        t = CreateObject("roUrlTransfer")
        t.SetPort(m.port)
        t.SetCertificatesFile("common:/certs/ca-bundle.crt")
        t.EnableEncodings(not c.mp4)
        t.AddHeader("User-Agent", m.agent)
    end if
    m.next = m.next + 1
    c.path = "tmp:/nurelay" + m.top.port.ToStr() + "_" + m.next.ToStr()
    c.list = not c.mp4 and (url = m.trailerUrl or Instr(1, url, "/hls_playlist/") > 0)
    c.t = t
    c.clock.Mark()
    t.SetUrl(url)
    if c.mp4 and Str_Of(c.range) <> "" then t.AddHeader("Range", c.range)
    if c.head then started = t.AsyncHead() else started = t.AsyncGetToFile(c.path)
    if started
        c.stage = "fetch"
    else
        Rel_Say(c, 502, "")
    end if
end sub

sub Rel_Fetched(msg as object)
    for each c in m.links
        if c.stage = "fetch" and c.t <> invalid and c.t.GetIdentity() = msg.GetSourceIdentity()
            code = msg.GetResponseCode()
            if not c.mp4 then m.idle.Push(c.t)
            c.t = invalid
            if c.mp4 and (code = 200 or code = 206 or code = 416)
                Rel_Mp4(c, msg, code)
            else if code <> 200
                Dbg_Log("nutube relay got " + code.ToStr())
                if code < 400 then code = 502
                Rel_Say(c, code, "")
            else if c.list
                text = ReadAsciiFile(c.path)
                if m.trailerUrl <> "" and Left(text, 7) <> "#EXTM3U"
                    Rel_Say(c, 502, "")
                else
                    Rel_Say(c, 200, Nu_RelayText(text, m.top.port))
                end if
            else
                size = ToInt(m.files.Stat(c.path).size, 0)
                Rel_Head(c, 200, "video/mp2t", size)
                c.size = size
                c.stage = "send"
            end if
            return
        end if
    end for
end sub

sub Rel_Mp4(c as object, msg as object, code as integer)
    heads = msg.GetResponseHeaders()
    contentRange = ""
    size = 0
    if type(heads) = "roAssociativeArray"
        for each k in heads
            if LCase(k) = "content-range" then contentRange = Str_Of(heads[k])
            if LCase(k) = "content-length" and c.head then size = ToInt(heads[k], 0)
        end for
    end if
    if not c.head and code <> 416
        info = m.files.Stat(c.path)
        if info <> invalid then size = ToInt(info.size, 0)
    end if
    if contentRange <> "" and not CreateObject("roRegex", "^bytes ([0-9]+-[0-9]+|\*)/[0-9]+$", "i").IsMatch(contentRange) then contentRange = ""
    if code = 206 and contentRange = ""
        Rel_Say(c, 502, "")
        return
    end if
    nl = Chr(13) + Chr(10)
    extra = "Accept-Ranges: bytes" + nl
    if contentRange <> "" then extra = extra + "Content-Range: " + contentRange + nl
    Rel_Head(c, code, "video/mp4", size, extra)
    if not c.head then c.size = size
    c.stage = "send"
end sub

sub Rel_Head(c as object, code as integer, kind as string, size as integer, extra = "" as string)
    nl = Chr(13) + Chr(10)
    reason = "OK"
    if code = 206 then reason = "Partial Content"
    if code = 416 then reason = "Range Not Satisfiable"
    if code >= 400 and code <> 416 then reason = "Error"
    c.bytes = CreateObject("roByteArray")
    c.bytes.FromAsciiString("HTTP/1.1 " + code.ToStr() + " " + reason + nl + "Content-Type: " + kind + nl + "Content-Length: " + size.ToStr() + nl + extra + "Connection: close" + nl + nl)
    c.at = 0
    c.clock.Mark()
    ' How much of the file was read, and its size.
    c.read = 0
    c.size = 0
end sub

' An answer that is already in memory.
sub Rel_Say(c as object, code as integer, text as string)
    body = CreateObject("roByteArray")
    if text <> "" then body.FromAsciiString(text)
    Rel_Head(c, code, "application/vnd.apple.mpegurl", body.Count())
    c.bytes.Append(body)
    c.stage = "send"
end sub

' Sends as much as the player takes now. The file is read in parts to save memory.
sub Rel_Send(c as object)
    ' The player stopped taking it.
    if c.clock.TotalSeconds() > 120
        c.stage = "over"
        return
    end if
    clock = CreateObject("roTimespan")
    while clock.TotalMilliseconds() < 60
        if c.at >= c.bytes.Count()
            if c.read >= c.size
                c.stage = "over"
                return
            end if
            part = 262144
            if c.size - c.read < part then part = c.size - c.read
            c.bytes = CreateObject("roByteArray")
            if not c.bytes.ReadFile(c.path, c.read, part)
                c.stage = "over"
                return
            end if
            c.read = c.read + part
            c.at = 0
        end if
        n = c.sock.Send(c.bytes, c.at, c.bytes.Count() - c.at)
        if n <= 0
            if not c.sock.eWouldBlock() and not c.sock.eOK() then c.stage = "over"
            return
        end if
        c.at = c.at + n
        c.clock.Mark()
    end while
end sub

sub Rel_Drop(c as object)
    if c.t <> invalid then c.t.AsyncCancel()
    c.sock.Close()
    if c.path <> invalid then DeleteFile(c.path)
end sub
