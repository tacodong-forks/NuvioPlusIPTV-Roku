' Finds a video's stream the way NuTube would: YouTube's own player reply, with nothing to decode.
sub init()
    m.top.functionName = "execute"
end sub

sub execute()
    m.top.result = Lookup(m.top.videoId, m.top.mode)
end sub

function Lookup(id as string, mode as string) as object
    agent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 15_7_3) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Safari/605.1.15"
    q = Chr(34)
    page = Fetch("https://www.youtube.com/watch?v=" + id + "&hl=en", { "User-Agent": agent, "Accept-Language": "en-US,en;q=0.9" }, "")
    if page.code <> 200 then return { error: "YouTube page: HTTP " + page.code.ToStr() }
    found = CreateObject("roRegex", q + "VISITOR_DATA" + q + ":" + q + "([^" + q + "]+)" + q, "").Match(page.body)
    if found.Count() < 2 then return { error: "No visitor id in YouTube's page" }

    ' Written out by hand because YouTube's names are case sensitive.
    client = "'clientName':'VISIONOS','clientVersion':'1.02','deviceMake':'Apple','deviceModel':'RealityDevice17,1','osName':'visionOS','osVersion':'26.5.23O471','hl':'en','gl':'US'"
    body = "{'videoId':'" + id + "','contentCheckOk':true,'racyCheckOk':true,'context':{'client':{" + client + "}}}"
    body = body.Replace("'", q)
    headers = { "User-Agent": agent, "Content-Type": "application/json", "X-Youtube-Client-Name": "101", "X-Youtube-Client-Version": "1.02", "X-Goog-Visitor-Id": found[1], "Origin": "https://www.youtube.com" }
    reply = Fetch("https://www.youtube.com/youtubei/v1/player?prettyPrint=false", headers, body)
    data = ParseJson(reply.body)
    if type(data) <> "roAssociativeArray" then return { error: "YouTube lookup: HTTP " + reply.code.ToStr() }
    status = data.playabilityStatus
    if type(status) = "roAssociativeArray" and status.status <> "OK"
        reason = ""
        if status.reason <> invalid then reason = status.reason
        return { error: "YouTube said " + status.status + " " + reason }
    end if
    if type(data.streamingData) <> "roAssociativeArray" or data.streamingData.hlsManifestUrl = invalid then return { error: "YouTube gave no stream" }
    url = data.streamingData.hlsManifestUrl

    master = Fetch(url, { "User-Agent": agent }, "")
    if master.code <> 200 then return { error: "Stream list: HTTP " + master.code.ToStr() }
    out = { url: url, agent: agent, variants: Playlist_Variants(master.body), error: "" }
    if mode <> "all"
        made = Playlist_Filter(master.body, mode)
        if made.count = 0 then return { error: "No " + mode + " version of this video" }
        path = "tmp:/" + id + "-" + mode + ".m3u8"
        if not WriteAsciiFile(path, made.text) then return { error: "Could not save the shorter list" }
        out.url = path
    end if
    return out
end function

function Fetch(url as string, headers as object, body as string) as object
    port = CreateObject("roMessagePort")
    t = CreateObject("roUrlTransfer")
    t.SetUrl(url)
    t.SetPort(port)
    t.SetCertificatesFile("common:/certs/ca-bundle.crt")
    t.EnableEncodings(true)
    t.RetainBodyOnError(true)
    for each name in headers
        t.AddHeader(name, headers[name])
    end for
    if body = ""
        ok = t.AsyncGetToString()
    else
        ok = t.AsyncPostFromString(body)
    end if
    if not ok then return { code: 0, body: "" }
    msg = wait(15000, port)
    if type(msg) <> "roUrlEvent"
        t.AsyncCancel()
        return { code: 0, body: "" }
    end if
    return { code: msg.GetResponseCode(), body: msg.GetString() }
end function
