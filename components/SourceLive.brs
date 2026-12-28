' The live player's side of backup servers and Sports-only playlists.

' ---- Backup servers ----

' The address to open, on the server in use or the one being tried.
function Source_LiveUrl(url as string) as string
    who = m.playingKey + "|" + ToInt(m.altIdx, 0).ToStr()
    if m.srcWho <> who
        m.srcWho = who
        m.srcTry = 0
        m.srcDone = false
    end if
    routes = Source_Routes(url)
    if m.srcTry >= routes.Count() then m.srcTry = 0
    m.srcUrl = routes[m.srcTry]
    m.srcHosts = routes.Count()
    return m.srcUrl
end function

' True if another server should be tried now: the channel never started here and
' the provider didn't refuse the login.
function Source_LiveNext(isError as boolean) as boolean
    if ToInt(m.srcHosts, 0) < 2 or m.srcDone or m.lastPos >= 0 then return false
    if isError and Source_Refused(Str_Of(m.video.errorStr)) then return false
    m.srcTry = m.srcTry + 1
    ' All of them tried once: back to the first, and the usual retries go on.
    if m.srcTry < m.srcHosts then return true
    m.srcTry = 0
    m.srcDone = true
    return false
end function

function Source_Refused(text as string) as boolean
    return CreateObject("roRegex", "\b(401|403)\b", "").IsMatch(text)
end function

' It plays: its server is the one to use from now on.
sub Source_LiveOk()
    if ToInt(m.srcTry, 0) = 0 or m.srcUrl = invalid then return
    Source_Use(m.srcUrl)
    m.srcTry = 0
end sub

sub Source_LiveStop()
    m.srcWho = invalid
    m.srcLinkFor = invalid
    Source_LiveCancel()
    Source_DropExtra()
end sub

sub Source_LiveCancel()
    if m.srcAsk = invalid then return
    m.srcAsk.unobserveField("result")
    m.srcAsk.control = "STOP"
    m.srcAsk = invalid
end sub

' ---- Sports only ----

' Sports sends the channel along. It is added after the last one while it plays,
' where groups and lists don't look.
sub Source_AddExtra(key as string)
    row = Str_Of(m.srcRow)
    if m.keyIndex = invalid or row = "" then return
    if not m.keyIndex.DoesExist(key)
        if Left(row, Len(key) + 1) <> key + Chr(9) then return
        if m.playingKey = Str_Of(m.srcExtra) then m.playingKey = ""
        Source_DropExtra()
        m.all.Push(row)
        m.allKeys.Push(key)
        m.allGroups.Push("")
        m.keyIndex[key] = m.all.Count() - 1
        m.srcExtra = key
    end if
    if key = Str_Of(m.srcExtra) then m.view = [m.keyIndex[key]]
end sub

function Source_ExtraCount() as integer
    n = m.allKeys.Count()
    if Str_Of(m.srcExtra) = "" or n = 0 then return 0
    if m.allKeys[n - 1] <> m.srcExtra then return 0
    return 1
end function

function Source_IsExtra(key as string) as boolean
    return key <> "" and key = Str_Of(m.srcExtra)
end function

sub Source_DropExtra()
    if Str_Of(m.srcExtra) = "" then return
    if Source_ExtraCount() = 1
        at = m.all.Count() - 1
        m.all.Pop()
        m.allKeys.Pop()
        m.allGroups.Pop()
        m.keyIndex.Delete(m.srcExtra)
        if m.recCache <> invalid then m.recCache.Delete(at.ToStr())
        if m.view.Count() = 1 and m.view[0] = at then m.view = []
    end if
    if m.prevKey = m.srcExtra then m.prevKey = ""
    m.srcExtra = ""
end sub

' ---- Channels of an addon ----

' Asks the addon for the link of the channel being opened. True while it does.
function Source_LiveAsk(url as string, title as string) as boolean
    if Left(url, 10) <> "addon-ref:" then return false
    m.video.control = "stop"
    m.video.content = invalid
    m.watchdog.control = "stop"
    m.srcHosts = 0
    m.srcAskFor = { key: m.playingKey, url: url, title: title }
    m.srcAsk = CreateObject("roSGNode", "IptvTask")
    m.srcAsk.mode = "addonLinks"
    m.srcAsk.params = { ref: url }
    m.srcAsk.observeField("result", "onSourceLinks")
    m.srcAsk.control = "RUN"
    return true
end function

sub onSourceLinks(event as object)
    m.global.setField("uiAct", "LiveScreen.onSourceLinks")
    task = event.getRoSGNode()
    if m.srcAsk = invalid or not task.isSameNode(m.srcAsk) then return
    m.srcAsk = invalid
    ask = m.srcAskFor
    if ask.key <> m.playingKey or ask.key = "" then return
    links = task.result.links
    if links.Count() = 0
        Live_Trouble(true)
        return
    end if
    ' A later try of the same channel takes the next link.
    if m.srcLinkFor <> ask.url
        m.srcLinkFor = ask.url
        m.srcLink = -1
    end if
    m.srcLink = (m.srcLink + 1) mod links.Count()
    m.srcHeaders = links[m.srcLink].headers
    Live_StartUrl(links[m.srcLink].url, ask.title)
    m.srcHeaders = invalid
end sub

function Source_LiveHeaders(usual as object) as object
    if type(m.srcHeaders) <> "roArray" or m.srcHeaders.Count() = 0 then return usual
    for each h in m.srcHeaders
        if LCase(Left(h, 11)) = "user-agent:" then return m.srcHeaders
    end for
    out = []
    out.Append(usual)
    out.Append(m.srcHeaders)
    return out
end function
