' NuTube: turns YouTube's replies into short lists, with nothing that needs the
' network or the screen. YouTube wraps videos differently on each page, so this
' looks for the pieces wherever they sit and skips what it doesn't recognise.

function Nu_Agent() as string
    return "Mozilla/5.0 (Macintosh; Intel Mac OS X 15_7_3) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Safari/605.1.15"
end function

' The request body. Written out by hand because YouTube's names are case sensitive.
function Nu_Body(fields as string, client as string, visitor as string, region = "US" as string) as string
    q = Chr(34)
    who = "'clientName':'WEB','clientVersion':'" + Nu_WebVersion() + "','hl':'" + Nu_Lang() + "','gl':'US'"
    if client = "player" then who = "'clientName':'VISIONOS','clientVersion':'1.02','deviceMake':'Apple','deviceModel':'RealityDevice17,1','osName':'visionOS','osVersion':'26.5.23O471','hl':'en','gl':'US'"
    if client = "tv" then who = "'clientName':'TVHTML5','clientVersion':'" + Nu_TvVersion() + "','hl':'" + Nu_Lang() + "','gl':'US'"
    if client = "web" and Nu_Region(region) <> "" then who = who.Replace("'gl':'US'", "'gl':'" + region + "'")
    if visitor <> "" then who = who + ",'visitorData':'" + visitor + "'"
    return "{" + fields + ("," + "'context':{'client':{" + who + "}}}").Replace("'", q)
end function

function Nu_WebVersion() as string
    return "2.20261201.00.00"
end function

function Nu_TvVersion() as string
    return "7.20261201.00.00"
end function

' The app's language, so YouTube writes views and ages in it.
function Nu_Lang() as string
    if m.global <> invalid and m.global.hasField("nutubeLang") then return m.global.nutubeLang
    return "en"
end function

function Nu_Field(name as string, value as string) as string
    return Chr(34) + name + Chr(34) + ":" + FormatJson(value)
end function

function Nu_Obj(v as dynamic) as boolean
    return type(v) = "roAssociativeArray"
end function

' Follows a path of names and positions; invalid when a step is missing.
function Nu_At(node as dynamic, path as string) as dynamic
    for each stepName in path.Split(".")
        if type(node) = "roAssociativeArray"
            node = node[stepName]
        else if type(node) = "roArray"
            node = node[stepName.ToInt()]
        else
            return invalid
        end if
    end for
    return node
end function

' The first value stored under a name, anywhere inside.
function Nu_Find(node as dynamic, name as string) as dynamic
    if type(node) = "roAssociativeArray"
        if node[name] <> invalid then return node[name]
        for each k in node
            found = Nu_Find(node[k], name)
            if found <> invalid then return found
        end for
    else if type(node) = "roArray"
        for each entry in node
            found = Nu_Find(entry, name)
            if found <> invalid then return found
        end for
    end if
    return invalid
end function

function Nu_Text(v as dynamic) as string
    if IsStr(v) then return v
    if type(v) <> "roAssociativeArray" then return ""
    if type(v.runs) = "roArray"
        out = ""
        for each piece in v.runs
            if type(piece) = "roAssociativeArray" then out = out + Str_Of(piece.text)
        end for
        return out
    end if
    if IsStr(v.simpleText) then return v.simpleText
    return Str_Of(v.content)
end function

' The channel of the video a "next" reply is about.
function Nu_OwnerOf(reply as dynamic) as string
    id = Str_Of(Nu_At(Nu_Find(reply, "videoOwnerRenderer"), "navigationEndpoint.browseEndpoint.browseId"))
    if Left(id, 2) = "UC" then return id
    return ""
end function

' Small enough for a card, to save memory: the address says the size.
function Nu_Thumb(id as string) as string
    return "https://i.ytimg.com/vi/" + id + "/mqdefault.jpg"
end function

' The first picture that is wide enough, or the last one.
function Nu_Picture(list as dynamic, wide as integer) as string
    url = ""
    if type(list) = "roArray"
        for each p in list
            if type(p) = "roAssociativeArray" and Str_Of(p.url) <> ""
                url = p.url
                if ToInt(p.width, 0) >= wide then exit for
            end if
        end for
    end if
    if Left(url, 2) = "//" then url = "https:" + url
    return url
end function

function Nu_Join(parts as object) as string
    out = []
    for each p in parts
        if p <> "" then out.Push(p)
    end for
    return out.Join("  ·  ")
end function

' kind: video, channel or playlist. t title, c channel, ci channel id,
' n views and age, l length, live, p picture.
function Nu_Item(kind as string, id as string, title as string) as object
    return { kind: kind, id: id, t: Left(title, 240), c: "", ci: "", n: "", l: "", live: false, p: "" }
end function

function Nu_FromVideo(v as object) as dynamic
    id = Str_Of(v.videoId)
    if id = "" or v.upcomingEventData <> invalid then return invalid
    it = Nu_Item("video", id, Nu_Text(v.title))
    owner = v.ownerText
    if owner = invalid then owner = v.longBylineText
    if owner = invalid then owner = v.shortBylineText
    it.c = Nu_Text(owner)
    it.ci = Str_Of(Nu_Find(owner, "browseId"))
    views = v.shortViewCountText
    if views = invalid then views = v.viewCountText
    it.n = Nu_Join([Nu_Text(views), Nu_Text(v.publishedTimeText)])
    marks = FormatJson([v.badges, v.thumbnailOverlays])
    it.live = Instr(1, marks, "LIVE_NOW") > 0 or Instr(1, marks, Chr(34) + "LIVE" + Chr(34)) > 0
    if not it.live
        it.l = Nu_Text(v.lengthText)
        ' Some lists only have it on the picture.
        if it.l = "" then it.l = Nu_Text(Nu_At(v, "thumbnailOverlays.0.thumbnailOverlayTimeStatusRenderer.text"))
        if not Nu_IsClock(it.l) then it.l = ""
    end if
    it.short = Instr(1, marks, "SHORTS") > 0
    it.p = Nu_Thumb(id)
    return it
end function

function Nu_FromLockup(v as object) as dynamic
    kind = Str_Of(v.contentType)
    id = Str_Of(v.contentId)
    if id = "" then return invalid
    isVideo = Right(kind, 6) = "_VIDEO"
    if not isVideo and Right(kind, 9) <> "_PLAYLIST" and Right(kind, 8) <> "_PODCAST" then return invalid
    info = Nu_At(v, "metadata.lockupMetadataViewModel")
    if not Nu_Obj(info) then return invalid
    lines = []
    rows = Nu_At(info, "metadata.contentMetadataViewModel.metadataRows")
    if type(rows) = "roArray"
        for each row in rows
            parts = []
            if Nu_Obj(row) and type(row.metadataParts) = "roArray"
                for each part in row.metadataParts
                    if Nu_Obj(part) then parts.Push(Nu_Text(part.text))
                end for
            end if
            if parts.Count() > 0 then lines.Push(parts)
        end for
    end if
    if isVideo then it = Nu_Item("video", id, Nu_Text(info.title)) else it = Nu_Item("playlist", id, Nu_Text(info.title))
    badge = ""
    for each b in Nu_All(v.contentImage, "thumbnailBadgeViewModel", [])
        if Nu_Obj(b)
            if Instr(1, Str_Of(b.badgeStyle), "LIVE") > 0 then it.live = true
            if LCase(Str_Of(b.text)) = "upcoming" then return invalid
            if badge = "" then badge = Str_Of(b.text)
        end if
    end for
    ' The first line is the channel, except on a channel's own page.
    if isVideo
        it.p = Nu_Thumb(id)
        if not it.live and Nu_IsClock(badge) then it.l = badge
        line = invalid
        if lines.Count() > 1
            it.c = lines[0].Join(", ")
            it.ci = Nu_ChannelIn(info)
            line = lines[1]
        else if lines.Count() = 1
            line = lines[0]
        end if
        if line <> invalid then it.n = Nu_Join(line)
    else
        it.l = badge
        it.ci = Nu_ChannelIn(info)
        ' On a channel's own page the first line only says what it is.
        if it.ci <> "" and lines.Count() > 0 and lines[0].Count() > 1 then it.c = lines[0][0]
        pic = Nu_At(v, "contentImage.collectionThumbnailViewModel.primaryThumbnail.thumbnailViewModel.image.sources")
        it.p = Nu_Picture(pic, 300)
    end if
    return it
end function

function Nu_ChannelIn(node as dynamic) as string
    for each id in Nu_All(node, "browseId", [])
        if Left(Str_Of(id), 2) = "UC" then return id
    end for
    return ""
end function

function Nu_All(node as dynamic, name as string, out as object) as object
    if type(node) = "roAssociativeArray"
        for each k in node
            if k = name then out.Push(node[k]) else Nu_All(node[k], name, out)
        end for
    else if type(node) = "roArray"
        for each entry in node
            Nu_All(entry, name, out)
        end for
    end if
    return out
end function

function Nu_IsClock(text as string) as boolean
    return CreateObject("roRegex", "^[0-9]+(:[0-9]{2})+$", "").IsMatch(text)
end function

function Nu_FromShort(v as object) as dynamic
    id = Str_Of(Nu_At(Nu_Find(v, "reelWatchEndpoint"), "videoId"))
    if id = "" then id = Str_Of(v.videoId)
    title = Nu_Text(v.headline)
    if title = "" then title = Str_Of(Nu_At(v, "overlayMetadata.primaryText.content"))
    if id = "" or title = "" then return invalid
    it = Nu_Item("video", id, title)
    it.short = true
    it.p = Nu_Thumb(id)
    return it
end function

function Nu_FromChannel(v as object) as dynamic
    id = Str_Of(v.channelId)
    if id = "" then return invalid
    it = Nu_Item("channel", id, Nu_Text(v.title))
    ' YouTube puts the subscribers in the video count's place.
    it.n = Nu_Text(v.videoCountText)
    it.p = Nu_Picture(Nu_At(v, "thumbnail.thumbnails"), 160)
    return it
end function

' Everything in a reply, in page order, each once: { items, more }.
function Nu_Parse(reply as dynamic, limit = 100 as integer) as object
    out = { items: [], more: "", seen: {}, limit: limit }
    if Nu_Obj(reply)
        for each part in ["contents", "onResponseReceivedCommands", "onResponseReceivedActions", "onResponseReceivedEndpoints"]
            if reply[part] <> invalid then Nu_Walk(reply[part], out)
        end for
    end if
    return { items: out.items, more: out.more }
end function

sub Nu_Walk(node as dynamic, out as object)
    if out.items.Count() >= out.limit and out.more <> "" then return
    if type(node) = "roArray"
        for each entry in node
            Nu_Walk(entry, out)
        end for
        return
    end if
    if type(node) <> "roAssociativeArray" then return
    for each k in node
        v = node[k]
        if type(v) = "roArray" or type(v) = "roAssociativeArray"
            it = invalid
            if k = "videoRenderer" or k = "gridVideoRenderer" or k = "compactVideoRenderer" or k = "playlistVideoRenderer"
                if out.items.Count() < out.limit then it = Nu_FromVideo(v)
            else if k = "shortsLockupViewModel" or k = "reelItemRenderer"
                if out.items.Count() < out.limit then it = Nu_FromShort(v)
            else if k = "lockupViewModel"
                if out.items.Count() < out.limit then it = Nu_FromLockup(v)
            else if k = "channelRenderer"
                if out.items.Count() < out.limit then it = Nu_FromChannel(v)
            else if k = "continuationItemRenderer" or k = "continuationItemViewModel"
                if out.more = "" and v.trigger = "CONTINUATION_TRIGGER_ON_ITEM_SHOWN" then out.more = Nu_Token(v)
            else if k <> "header"
                Nu_Walk(v, out)
            end if
            if it <> invalid and it.t <> "" and out.items.Count() < out.limit and not out.seen.DoesExist(it.kind + it.id)
                out.seen[it.kind + it.id] = true
                it.c = Left(it.c, 120)
                it.n = Left(it.n, 160)
                it.l = Left(it.l, 32)
                it.p = Left(it.p, 2048)
                out.items.Push(it)
            end if
        end if
    end for
end sub

function Nu_Token(node as dynamic) as string
    for each c in Nu_All(node, "continuationCommand", [])
        found = Nu_Find(c, "token")
        if IsStr(found) then return found
    end for
    return ""
end function

' What the related list of a video's page holds; the rest of that page is comments.
function Nu_Related(reply as dynamic) as object
    side = Nu_At(reply, "contents.twoColumnWatchNextResults.secondaryResults")
    out = []
    for each it in Nu_Parse({ contents: side }, 24).items
        if it.kind = "video" then out.Push(it)
    end for
    return out
end function

' A channel's or playlist's name and picture.
function Nu_Head(reply as dynamic) as object
    head = Nu_At(reply, "metadata.channelMetadataRenderer")
    if Nu_Obj(head)
        info = Nu_Join(Nu_Parts(Nu_At(reply, "header.pageHeaderRenderer.content.pageHeaderViewModel.metadata.contentMetadataViewModel.metadataRows")))
        pic = Nu_Picture(Nu_At(head, "avatar.thumbnails"), 160)
        ' The address ends in the size: ask for a small one.
        at = Instr(1, pic, "=s")
        if at > 0 then pic = Left(pic, at - 1) + "=s176-c-k-c0x00ffffff-no-rj"
        return { t: Str_Of(head.title), p: pic, n: info }
    end if
    return { t: Str_Of(Nu_At(reply, "metadata.playlistMetadataRenderer.title")), p: "", n: "" }
end function

function Nu_Parts(rows as dynamic) as object
    out = []
    for each part in Nu_All(rows, "metadataParts", [])
        if type(part) = "roArray"
            for each p in part
                if Nu_Obj(p) then out.Push(Nu_Text(p.text))
            end for
        end if
    end for
    return out
end function

' What the player needs, or YouTube's reason when it can't play.
' bot: YouTube wants proof of a person, which a new visitor id may solve.
function Nu_Playback(reply as dynamic) as object
    out = { url: "", error: "", bot: false, title: "", channel: "", channelId: "", live: false, length: 0, captions: [], about: "", sounds: 0, board: "", top: 0 }
    if not Nu_Obj(reply) then return out
    url = Nu_At(reply, "streamingData.hlsManifestUrl")
    if not IsStr(url) or url = ""
        reason = Nu_Text(Nu_At(reply, "playabilityStatus.reason"))
        if reason = "" then reason = Nu_Text(Nu_At(reply, "playabilityStatus.messages.0"))
        out.error = reason
        out.bot = Str_Of(Nu_At(reply, "playabilityStatus.status")) = "LOGIN_REQUIRED" and CreateObject("roRegex", "\bbot\b", "i").IsMatch(reason)
        return out
    end if
    out.url = url
    info = reply.videoDetails
    if Nu_Obj(info)
        out.title = Str_Of(info.title)
        out.channel = Str_Of(info.author)
        out.channelId = Str_Of(info.channelId)
        out.live = Bool_Of(info.isLive, false)
        out.length = Str_Of(info.lengthSeconds).ToInt()
        out.about = Left(Str_Of(info.shortDescription), 5000)
    end if
    out.board = Str_Of(Nu_At(reply, "storyboards.playerStoryboardSpecRenderer.spec"))
    ' The best picture there is of it, 0 when YouTube doesn't say.
    all = Nu_At(reply, "streamingData.adaptiveFormats")
    if type(all) = "roArray"
        for each f in all
            if Nu_Obj(f)
                h = Str_Of(f.qualityLabel).ToInt()
                if h > out.top then out.top = h
            end if
        end for
    end if
    sounds = Nu_At(reply, "captions.playerCaptionsTracklistRenderer.audioTracks")
    if type(sounds) = "roArray" then out.sounds = sounds.Count()
    tracks = Nu_At(reply, "captions.playerCaptionsTracklistRenderer.captionTracks")
    if type(tracks) = "roArray"
        for each t in tracks
            if Nu_Obj(t) and Str_Of(t.baseUrl) <> "" then out.captions.Push({ url: t.baseUrl, lang: Str_Of(t.languageCode), auto: Str_Of(t.kind) = "asr", name: Nu_Text(t.name) })
        end for
    end if
    return out
end function

' ---- The lists of versions ----

function Nu_Attr(line as string, name as string) as string
    q = Chr(34)
    hit = CreateObject("roRegex", "[:,]" + name + "=(" + q + "[^" + q + "]*" + q + "|[^,]*)", "").Match(line)
    if hit.Count() < 2 then return ""
    return hit[1].Replace(q, "").Trim()
end function

' How much a sound should be the one that plays: 0 is best. Dubbed videos have no
' default and list the dubs first. YouTube marks the original in the track's id
' ("en.4") and name; 2 describes the picture, 3 is a dub and 10 an automatic one.
function Nu_SoundRank(line as string) as integer
    kind = ""
    parts = Nu_Attr(line, "YT-EXT-AUDIO-CONTENT-ID").Split(".")
    if parts.Count() > 1 then kind = parts.Peek()
    name = LCase(Nu_Attr(line, "NAME"))
    if kind = "4" or Instr(1, name, "original") > 0 then return 0
    if Nu_Attr(line, "DEFAULT") = "YES" then return 1
    if kind = "2" or Instr(1, name, "descript") > 0 then return 5
    if LCase(Left(Nu_Attr(line, "LANGUAGE"), 2)) <> "en" then return 4
    if kind = "10" or Instr(1, name, "auto") > 0 then return 3
    return 2
end function

' ---- The relay ----

' The same list with its addresses going through the app.
function Nu_RelayText(text as string, port as integer) as string
    return text.Replace("https://", "http://127.0.0.1:" + port.ToStr() + "/")
end function

' The YouTube address the player asked the relay for, or nothing for any other.
function Nu_RelayTarget(path as string) as string
    host = path.Split("/")[1]
    if Left(path, 1) <> "/" or not IsStr(host) then return ""
    if not CreateObject("roRegex", "^[a-z0-9.-]+\.googlevideo\.com$", "i").IsMatch(host) then return ""
    return "https:/" + path
end function

' ---- The newest videos of a followed channel ----

function Nu_Feed(xml as string, limit as integer) as object
    out = []
    parts = xml.Split("<entry>")
    name = Nu_Between(parts[0], "<title>", "</title>")
    for i = 1 to parts.Count() - 1
        if out.Count() >= limit then exit for
        e = parts[i]
        id = Nu_Between(e, "<yt:videoId>", "</yt:videoId>")
        ' Shorts are left out of NuTube.
        if id <> "" and Instr(1, e, "youtube.com/shorts/") = 0
            it = Nu_Item("video", id, Nu_Plain(Nu_Between(e, "<title>", "</title>")))
            it.c = Nu_Plain(name)
            it.ci = Nu_Between(e, "<yt:channelId>", "</yt:channelId>")
            it.at = Nu_Between(e, "<published>", "</published>")
            it.p = Nu_Thumb(id)
            out.Push(it)
        end if
    end for
    return out
end function

function Nu_Between(text as string, a as string, b as string) as string
    at = Instr(1, text, a)
    if at = 0 then return ""
    from = at + Len(a)
    last = Instr(from, text, b)
    if last = 0 then return ""
    return Mid(text, from, last - from)
end function

function Nu_Plain(text as string) as string
    return text.Replace("&lt;", "<").Replace("&gt;", ">").Replace("&quot;", Chr(34)).Replace("&#39;", "'").Replace("&amp;", "&")
end function

' Newest first, with a limit.
function Nu_Newest(items as object, limit as integer) as object
    items.SortBy("at", "r")
    out = []
    for each it in items
        if out.Count() < limit then out.Push(it)
    end for
    return out
end function

' ---- SponsorBlock ----

function Nu_SponsorKinds() as object
    return ["sponsor", "selfpromo", "interaction", "intro", "outro", "preview", "music_offtopic", "filler"]
end function

' Only these first characters are sent, so the service can't tell which video it is.
function Nu_HashPrefix(id as string) as string
    bytes = CreateObject("roByteArray")
    bytes.FromAsciiString(id)
    digest = CreateObject("roEVPDigest")
    digest.Setup("sha256")
    return Left(LCase(digest.Process(bytes)), 4)
end function

' This video's parts to skip, from a reply that also covers other videos.
function Nu_Segments(reply as dynamic, id as string, kinds as object) as object
    out = []
    if type(reply) <> "roArray" then return out
    wanted = {}
    for each k in kinds
        wanted[k] = true
    end for
    for each entry in reply
        if Nu_Obj(entry) and Str_Of(entry.videoID) = id and type(entry.segments) = "roArray"
            for each s in entry.segments
                act = Str_Of(s.actionType)
                if (act = "" or act = "skip") and wanted.DoesExist(Str_Of(s.category)) and type(s.segment) = "roArray" and s.segment.Count() > 1
                    if s.segment[1] > s.segment[0] then out.Push({ a: s.segment[0], b: s.segment[1], kind: s.category })
                    if out.Count() >= 200 then exit for
                end if
            end for
            exit for
        end if
    end for
    out.SortBy("a")
    return out
end function

' The part to jump past now, or invalid. Each is skipped once, so going back
' into one to watch it isn't fought.
function Nu_SkipAt(segments as object, at as dynamic) as dynamic
    for each s in segments
        if at >= s.a and at < s.b - 0.4 and s.done <> true
            s.done = true
            return s
        end if
    end for
    return invalid
end function

' ---- Captions ----

' YouTube's captions as short texts, one for each minute, so that a long video
' doesn't fill the screen's memory. Each line: start, end (ms), text.
function Nu_Captions(reply as dynamic) as object
    cues = []
    events = Nu_At(reply, "events")
    if type(events) = "roArray"
        for each e in events
            text = ""
            if Nu_Obj(e) and type(e.segs) = "roArray"
                for each s in e.segs
                    if Nu_Obj(s) then text = text + Str_Of(s.utf8)
                end for
            end if
            text = text.Trim()
            if text <> ""
                a = ToInt(e.tStartMs, 0)
                last = cues.Peek()
                if last <> invalid and last.a = a
                    last.t = last.t + Chr(11) + text.Replace(Chr(10), Chr(11))
                else
                    ' Automatic captions keep a line up while the next is spoken.
                    if last <> invalid and last.b > a then last.b = a
                    cues.Push({ a: a, b: a + ToInt(e.dDurationMs, 0), t: text.Replace(Chr(10), Chr(11)) })
                end if
            end if
        end for
    end if
    pages = {}
    bytes = 0
    for each c in cues
        if c.b > c.a and c.a >= 0
            ' An individual line must not fill a page or span hundreds of them.
            if c.b - c.a > 120000 then c.b = c.a + 120000
            line = c.a.ToStr() + Chr(9) + c.b.ToStr() + Chr(9) + Left(c.t.Replace(Chr(9), " "), 512)
            for p = Int(c.a / 60000) to Int((c.b - 1) / 60000)
                bytes = bytes + Len(line) + 24
                if bytes > 400000 then return pages
                k = p.ToStr()
                if pages[k] = invalid then pages[k] = line else pages[k] = pages[k] + Chr(10) + line
            end for
        end if
    end for
    return pages
end function

' The lines of one minute, ready for Nu_CaptionAt.
function Nu_CaptionPage(pages as dynamic, page as integer) as object
    out = []
    if type(pages) <> "roAssociativeArray" then return out
    text = pages[page.ToStr()]
    if text = invalid then return out
    for each line in text.Split(Chr(10))
        f = line.Split(Chr(9))
        if f.Count() > 2 then out.Push({ a: f[0].ToInt(), b: f[1].ToInt(), t: f[2].Replace(Chr(11), Chr(10)) })
    end for
    return out
end function

function Nu_CaptionAt(lines as object, ms as integer) as string
    for each c in lines
        if ms >= c.a and ms < c.b then return c.t
    end for
    return ""
end function

' The place of the track for a language ("en" also takes "en-GB"), or -1.
' Written captions win over automatic ones.
function Nu_PickTrack(tracks as object, lang as string) as integer
    want = LCase(lang)
    if want = "" then return -1
    base = want.Split("-")[0]
    best = -1
    top = 0
    for i = 0 to tracks.Count() - 1
        have = LCase(tracks[i].lang)
        if have.Split("-")[0] = base
            score = 1
            if not tracks[i].auto then score = 2
            if not tracks[i].auto and have = want then score = 3
            if score > top
                top = score
                best = i
            end if
        end if
    end for
    return best
end function

function Nu_Clock(seconds as dynamic) as string
    s = Int(seconds)
    if s < 0 then s = 0
    h = Int(s / 3600)
    mm = Int(s / 60) mod 60
    ss = s mod 60
    out = Right("0" + ss.ToStr(), 2)
    if h > 0 then return h.ToStr() + ":" + Right("0" + mm.ToStr(), 2) + ":" + out
    return mm.ToStr() + ":" + out
end function

' ---- Lists kept on this Roku ----

' Puts a video first in the history, once.
function Nu_AddFirst(list as object, item as object, limit as integer) as object
    out = [item]
    for each old in list
        if out.Count() < limit and Nu_Obj(old) and Str_Of(old.id) <> item.id then out.Push(old)
    end for
    return out
end function

function Nu_Without(list as object, id as string) as object
    out = []
    for each old in list
        if Nu_Obj(old) and Str_Of(old.id) <> id then out.Push(old)
    end for
    return out
end function

function Nu_IndexOf(list as object, id as string) as integer
    for i = 0 to list.Count() - 1
        if Str_Of(list[i].id) = id then return i
    end for
    return -1
end function

' Where to start again: not for the first seconds, nor when it was almost over.
function Nu_ResumeAt(entry as dynamic) as integer
    if not Nu_Obj(entry) then return 0
    at = ToInt(entry.at, 0)
    total = ToInt(entry.d, 0)
    if at < 20 or total <= 0 or at > total * 0.95 then return 0
    return at
end function

' What YouTube suggests for a search, eight at most.
function Nu_Suggestions(body as string) as object
    out = []
    data = ParseJson(body)
    if type(data) <> "roArray" or data.Count() < 2 or type(data[1]) <> "roArray" then return out
    for each q in data[1]
        if IsStr(q) and q.Trim() <> "" and out.Count() < 8 then out.Push(q.Trim())
    end for
    return out
end function

function Nu_ShortsQueue(items as object, seed as object) as object
    out = []
    seen = {}
    for each it in items
        if it.short <> true or seen.DoesExist(it.id) then continue for
        seen[it.id] = true
        out.Push(it)
    end for
    if not seen.DoesExist(seed.id) then out.Push(seed)
    return out
end function

function Nu_MostlyWatched(at as dynamic, total as dynamic) as boolean
    n = ToInt(total, 0)
    return n > 0 and ToInt(at, 0) >= n * 0.9
end function

function Nu_Region(text as string) as string
    code = UCase(text.Trim())
    if CreateObject("roRegex", "^[A-Z]{2}$", "").IsMatch(code) then return code
    return ""
end function

function Nu_Keyword(raw as string) as string
    return LCase(Left(raw.Trim(), 60))
end function

function Nu_KeywordBlocked(it as object, words as dynamic) as boolean
    if it.kind <> "video" or type(words) <> "roArray" then return false
    text = LCase(Str_Of(it.t) + " " + Str_Of(it.c))
    for each raw in words
        word = Nu_Keyword(Str_Of(raw))
        if word <> "" and Instr(1, text, word) > 0 then return true
    end for
    return false
end function

function Nu_CanPreview(it as dynamic) as boolean
    if not Nu_Obj(it) then return false
    return it.kind = "video" and Str_Of(it.id) <> "" and it.live <> true and it.short <> true
end function

function Nu_Branding(id as string, data as dynamic) as object
    out = { title: "", thumb: "" }
    if not Nu_Obj(data) or not Nu_BrandingId(id) then return out
    if type(data.titles) = "roArray"
        for each entry in data.titles
            if Nu_Obj(entry) and entry.original <> true and Str_Of(entry.title).Trim() <> ""
                out.title = Left(entry.title.Replace(">", "").Trim(), 180)
                exit for
            end if
        end for
    end if
    if type(data.thumbnails) = "roArray"
        num = CreateObject("roRegex", "^[0-9]+([.][0-9]+)?$", "")
        for each entry in data.thumbnails
            if not Nu_Obj(entry) or entry.original = true then continue for
            stamp = FormatJson(entry.timestamp)
            if Len(stamp) <= 20 and num.IsMatch(stamp)
                out.thumb = "https://dearrow-thumb.ajay.app/api/v1/getThumbnail?videoID=" + id + "&time=" + stamp
                exit for
            end if
        end for
    end if
    return out
end function

function Nu_BrandingId(id as string) as boolean
    return CreateObject("roRegex", "^[A-Za-z0-9_-]{11}$", "").IsMatch(id)
end function
