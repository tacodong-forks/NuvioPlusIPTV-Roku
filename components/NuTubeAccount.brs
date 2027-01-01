' NuTube: the YouTube account of a profile. It signs in the way a TV does, with a
' code entered on a phone. The sign-in stays in this Roku's settings space: it
' isn't synced, saved in files or written to the log.

function NuA_Key(pid as string) as string
    return "nutubeAccount_" + pid
end function

function NuA_Get(pid as string) as dynamic
    sec = NuA_Vault(pid)
    if sec.Exists("current")
        key = sec.Read("current")
        return NuA_Read(pid, key)
    end if
    return NuA_Legacy(pid)
end function

function NuA_Vault(pid as string) as object
    return CreateObject("roRegistrySection", "youtube_local_" + pid)
end function

function NuA_Legacy(pid as string) as dynamic
    sec = CreateObject("roRegistrySection", "nuviotv")
    if not sec.Exists(NuA_Key(pid)) then return invalid
    acc = ParseJson(sec.Read(NuA_Key(pid)))
    if type(acc) <> "roAssociativeArray" or Str_Of(acc.refresh) = "" then return invalid
    if sec.Exists("nutubeOut_" + pid) and sec.Read("nutubeOut_" + pid) = Str_Of(acc.key) then return invalid
    return acc
end function

function NuA_Read(pid as string, key as string) as dynamic
    if key = "" then return invalid
    sec = NuA_Vault(pid)
    if sec.Exists("a_" + key)
        acc = ParseJson(sec.Read("a_" + key))
        if type(acc) = "roAssociativeArray" and Str_Of(acc.refresh) <> "" then return acc
    end if
    acc = NuA_Legacy(pid)
    if acc <> invalid and Str_Of(acc.key) = key then return acc
    return invalid
end function

' Only noncredential fields leave this helper for the picker.
function NuA_Accounts(pid as string) as object
    sec = NuA_Vault(pid)
    current = NuA_KeyOf(pid)
    ids = []
    old = NuA_Legacy(pid)
    if old <> invalid then ids.Push(Str_Of(old.key))
    for each name in sec.GetKeyList()
        if Left(name, 2) = "a_" then ids.Push(Mid(name, 3))
    end for
    out = []
    for each key in ids
        acc = NuA_Read(pid, key)
        if acc <> invalid then out.Push({ key: key, name: Str_Of(acc.name), pic: Str_Of(acc.pic), active: current = key })
    end for
    return out
end function

function NuA_Select(pid as string, key as string) as boolean
    if NuA_Read(pid, key) = invalid then return false
    sec = NuA_Vault(pid)
    return sec.Write("current", key) and sec.Flush()
end function

function NuA_Add(pid as string, acc as object) as boolean
    sec = NuA_Vault(pid)
    name = "a_" + Str_Of(acc.key)
    if not sec.Write(name, FormatJson(acc)) then return false
    if NuA_Select(pid, acc.key) then return true
    sec.Delete(name)
    sec.Flush()
    return false
end function

' Every sign-in has a key of its own, so that an answer or a menu from an earlier
' one is never used with the next.
function NuA_KeyOf(pid as string) as string
    acc = NuA_Get(pid)
    if acc = invalid then return ""
    return Str_Of(acc.key)
end function

' Ends one sign-in, but not a newer one.
sub NuA_End(pid as string, key as string)
    if key = "" then return
    vault = NuA_Vault(pid)
    acc = NuA_Legacy(pid)
    if acc <> invalid and Str_Of(acc.key) = key
        sec = CreateObject("roRegistrySection", "nuviotv")
        sec.Write("nutubeOut_" + pid, key)
        sec.Delete(NuA_Key(pid))
        sec.Flush()
    end if
    vault.Delete("a_" + key)
    vault.Flush()
end sub

' The account's channels are one text, "key|id|id|": tables are slow to copy
' between the app's threads. Without the right key they aren't known yet.
function NuA_SubsKnown(subs as dynamic, key as string) as boolean
    return key <> "" and Left(Str_Of(subs), Len(key) + 1) = key + "|"
end function

function NuA_Subscribed(subs as dynamic, key as string, id as string) as boolean
    return NuA_SubsKnown(subs, key) and Instr(Len(key) + 1, subs, "|" + id + "|") > 0
end function

sub NuA_Save(pid as string, acc as object)
    ' Renewals never create accounts or change the selected account.
    if NuA_Read(pid, Str_Of(acc.key)) = invalid then return
    sec = NuA_Vault(pid)
    name = "a_" + Str_Of(acc.key)
    if not sec.Exists(name)
        sec = CreateObject("roRegistrySection", "nuviotv")
        name = NuA_Key(pid)
    end if
    sec.Write(name, FormatJson(acc))
    sec.Flush()
end sub

' ---- The TV app's own id, read from YouTube's page for TVs ----

function NuA_Script(page as string) as string
    text = page.Replace("\/", "/")
    a = Instr(1, text, "/s/_/kabuki/_/js/")
    ' The page also has the address written in another way, which doesn't work.
    while a > 0
        b = Instr(a, text, "/m=base")
        if b = 0 then return ""
        found = Mid(text, a, b - a + 7)
        if CreateObject("roRegex", "^[\w/.=,+%-]+$", "").IsMatch(found) then return found
        a = Instr(a + 10, text, "/s/_/kabuki/_/js/")
    end while
    return ""
end function

function NuA_Ids(script as string) as dynamic
    q = Chr(34)
    rx = CreateObject("roRegex", "clientId:" + q + "([\w-]+\.apps\.googleusercontent\.com)" + q + ",\w+:" + q + "([\w-]+)" + q, "")
    at = Instr(1, script, ".apps.googleusercontent.com")
    ' Only the text around each address: the whole file is over a million letters.
    while at > 0
        a = at - 120
        if a < 1 then a = 1
        hit = rx.Match(Mid(script, a, 320))
        if hit.Count() > 2 then return { id: hit[1], secret: hit[2] }
        at = Instr(at + 27, script, ".apps.googleusercontent.com")
    end while
    return invalid
end function

' ---- Its pages. YouTube sends a TV "tiles" instead of the web page's lists. ----

' The words under a tile, cut where YouTube puts a dot or an empty piece. A count of
' views is only a number after a "play" picture, so it gets its word here.
function NuA_Words(info as object, live as boolean) as object
    out = []
    if type(info.lines) <> "roArray" then return out
    for each line in info.lines
        part = ""
        played = false
        items = Nu_At(line, "lineRenderer.items")
        if type(items) = "roArray"
            for each it in items
                piece = Nu_At(it, "lineItemRenderer.text")
                text = Nu_Text(piece).Replace(Chr(160), " ").Trim()
                if Nu_Obj(piece) and (text = "" or text = "•" or text = "·")
                    if part <> "" then out.Push(part)
                    part = ""
                else if text <> ""
                    if played then text = NuA_Views(piece, text, live)
                    played = false
                    if part <> "" then part = part + " "
                    part = part + text
                else if Instr(1, Str_Of(Nu_At(it, "lineItemRenderer.icon.iconType")), "PLAY") > 0
                    played = true
                end if
            end for
        end if
        if part <> "" then out.Push(part)
    end for
    return out
end function

' "86K" as "86K views". Small numbers and live streams use YouTube's own words.
function NuA_Views(piece as object, text as string, live as boolean) as string
    said = Str_Of(Nu_At(piece, "accessibility.accessibilityData.label"))
    if said <> "" and (live or text.ToInt().ToStr() = text) then return said
    if live then return text
    return text + " " + L("visualizaciones")
end function

' invalid for Shorts, menus and what hasn't started yet.
function NuA_Tile(v as dynamic) as dynamic
    info = Nu_At(v, "metadata.tileMetadataRenderer")
    if not Nu_Obj(info) then return invalid
    id = Str_Of(v.contentId)
    title = Nu_Text(info.title)
    if id = "" or title = "" then return invalid
    head = Nu_At(v, "header.tileHeaderRenderer")
    marks = Nu_At(head, "thumbnailOverlays")
    style = ""
    length = ""
    for each s in Nu_All(marks, "thumbnailOverlayTimeStatusRenderer", [])
        if style = "" and Nu_Obj(s)
            style = Str_Of(s.style)
            length = Nu_Text(s.text)
        end if
    end for
    words = NuA_Words(info, Instr(1, style, "LIVE") > 0)
    pic = Nu_Picture(Nu_At(head, "thumbnail.thumbnails"), 320)
    kind = Str_Of(v.contentType)
    if kind = "TILE_CONTENT_TYPE_VIDEO"
        id = Str_Of(Nu_At(v, "onSelectCommand.watchEndpoint.videoId"))
        short = Instr(1, style, "SHORTS") > 0
        if id = "" and short then id = Str_Of(Nu_At(Nu_Find(v, "reelWatchEndpoint"), "videoId"))
        if id = "" or Instr(1, style, "UPCOMING") > 0 then return invalid
        it = Nu_Item("video", id, title)
        it.short = short
        if words.Count() > 0 then it.c = Left(words.Shift(), 120)
        it.live = Instr(1, style, "LIVE") > 0
        if not it.live and Nu_IsClock(length) then it.l = length
        it.p = Nu_Thumb(id)
        ' What asks for YouTube's own menu of it.
        held = Nu_At(v, "onLongPressCommand.showEngagementPanelEndpoint")
        if Str_Of(Nu_At(held, "identifier.tag")) = "PAcontext_menu" then it.menu = Str_Of(Nu_At(held, "globalConfiguration.params"))
        ' How much of it the account has watched, in percent.
        seen = ToInt(Nu_Find(marks, "percentDurationWatched"), 0)
        if seen > 0
            it.at = seen
            it.d = 100
        end if
    else if kind = "TILE_CONTENT_TYPE_PLAYLIST"
        if Left(id, 2) = "VL" then id = Mid(id, 3)
        it = Nu_Item("playlist", id, title)
        it.l = Left(length, 32)
        it.p = pic
        ' Asked for with the account, because it may be private.
        it.own = true
    else if kind = "TILE_CONTENT_TYPE_CHANNEL" and Left(id, 2) = "UC"
        it = Nu_Item("channel", id, title)
        it.p = pic
    else
        return invalid
    end if
    it.n = Left(Nu_Join(words), 160)
    return it
end function

function NuA_Tiles(node as dynamic, limit as integer) as object
    out = []
    seen = {}
    for each v in Nu_All(node, "tileRenderer", [])
        if out.Count() >= limit then exit for
        it = NuA_Tile(v)
        if it <> invalid
            if not seen.DoesExist(it.kind + it.id)
                seen[it.kind + it.id] = true
                out.Push(it)
            end if
        end if
    end for
    return out
end function

' "Not interested" in that menu: the only entry that tells YouTube something right
' away. "Don't recommend channel" asks first, so its own is deeper. "" without one.
function NuA_Unwanted(reply as dynamic) as string
    for each row in Nu_All(reply, "listItemViewModel", [])
        token = Str_Of(Nu_At(row, "rendererContext.commandContext.onTap.innertubeCommand.feedbackEndpoint.feedbackToken"))
        if token <> "" then return token
    end for
    return ""
end function

' Titled rows, then everything else as one list: { shelves: [{ t, items }], items }.
function NuA_Page(reply as dynamic, limit as integer) as object
    out = { shelves: [], items: [] }
    loose = []
    shelves = Nu_All(reply, "shelfRenderer", [])
    for each s in shelves
        if Nu_Obj(s)
            title = Nu_Text(Nu_At(s, "headerRenderer.shelfHeaderRenderer.avatarLockup.avatarLockupRenderer.title"))
            if title = "" then title = Nu_Text(Nu_At(s, "headerRenderer.shelfHeaderRenderer.title"))
            if title = ""
                loose.Push(s.content)
            else if out.shelves.Count() < 14
                items = NuA_Tiles(s.content, 20)
                if items.Count() > 0 then out.shelves.Push({ t: Left(title, 80), items: items })
            end if
        end if
    end for
    ' History and playlists come without shelves.
    if shelves.Count() = 0 then loose = reply
    out.items = NuA_Tiles(loose, limit)
    return out
end function

' What asks for the page's next part. A single row's own "more" doesn't count.
function NuA_Next(reply as dynamic) as string
    best = { rank: 99, token: "" }
    NuA_NextWalk(reply, best)
    return best.token
end function

sub NuA_NextWalk(node as dynamic, best as object)
    if type(node) = "roArray"
        for each entry in node
            NuA_NextWalk(entry, best)
        end for
        return
    end if
    if type(node) <> "roAssociativeArray" then return
    names = ["sectionListRenderer", "sectionListContinuation", "gridRenderer", "gridContinuation", "playlistVideoListRenderer", "playlistVideoListContinuation"]
    for i = 0 to 5
        if i < best.rank and Nu_Obj(node[names[i]])
            token = Str_Of(Nu_At(node[names[i]], "continuations.0.nextContinuationData.continuation"))
            if token <> ""
                best.rank = i
                best.token = token
            end if
        end if
    end for
    for each k in node
        v = node[k]
        if type(v) = "roArray" or type(v) = "roAssociativeArray" then NuA_NextWalk(v, best)
    end for
end sub

' The channels the account follows are the tabs down the side of YouTube's page.
' Each address is the same, with the channel packed into its last part.
function NuA_ChannelOf(side as object) as string
    id = Str_Of(Nu_At(side, "endpoint.browseEndpoint.browseId"))
    if Left(id, 2) = "UC" then return id
    packed = Str_Of(Nu_At(side, "endpoint.browseEndpoint.params"))
    if packed = "" then return ""
    packed = packed.DecodeUriComponent().Replace("-", "+").Replace("_", "/")
    while Len(packed) mod 4 <> 0
        packed = packed + "="
    end while
    ba = CreateObject("roByteArray")
    ba.FromBase64String(packed)
    text = ""
    for each b in ba
        if b > 32 and b < 127 then text = text + Chr(b) else text = text + " "
    end for
    hit = CreateObject("roRegex", "UC[\w-]{22}", "").Match(text)
    if hit.Count() = 0 then return ""
    return hit[0]
end function

function NuA_Channels(reply as dynamic) as object
    out = []
    seen = {}
    for each side in Nu_All(reply, "tabRenderer", [])
        if Nu_Obj(side)
            id = NuA_ChannelOf(side)
            title = Nu_Text(side.title)
            if id <> "" and title <> "" and not seen.DoesExist(id)
                seen[id] = true
                it = Nu_Item("channel", id, title)
                it.p = Nu_Picture(Nu_At(side, "thumbnail.thumbnails"), 160)
                out.Push(it)
            end if
        end if
    end for
    return out
end function

' The account's playlists, and whether each one has the video: [{ id, t, has }].
function NuA_Lists(reply as dynamic) as object
    out = []
    for each v in Nu_All(reply, "playlistAddToOptionRenderer", [])
        if Nu_Obj(v) and Str_Of(v.playlistId) <> "" then out.Push({ id: v.playlistId, t: Left(Nu_Text(v.title), 80), has: Str_Of(v.containsSelectedVideos) = "ALL" })
    end for
    return out
end function

' For some seconds after a change YouTube still answers with the old lists. So this
' app's own changes of the last ten minutes, kept as text, count for more: [{ k: account, l: list, i: video, h: has, at }].
function NuA_Remember(saved as dynamic, key as string, list as string, id as string, has as boolean, now as longinteger) as string
    out = [{ k: key, l: list, i: id, h: has, at: now }]
    for each one in NuA_Remembered(saved, now)
        if out.Count() < 30 and not (one.k = key and one.l = list and one.i = id) then out.Push(one)
    end for
    return FormatJson(out)
end function

function NuA_Remembered(saved as dynamic, now as longinteger) as object
    out = []
    if Str_Of(saved) = "" then return out
    for each one in ParseJson(saved)
        if now - one.at < 600 then out.Push(one)
    end for
    return out
end function

function NuA_Corrected(lists as object, saved as dynamic, key as string, id as string, now as longinteger) as object
    for each one in NuA_Remembered(saved, now)
        if one.k = key and one.i = id
            for each list in lists
                if list.id = one.l then list.has = one.h
            end for
        end if
    end for
    return lists
end function

function NuA_Name(reply as dynamic) as object
    found = invalid
    for each it in Nu_All(reply, "accountItem", [])
        if Nu_Obj(it)
            if found = invalid or it.isSelected = true then found = it
        end if
    end for
    if found = invalid then return { name: "", pic: "" }
    return { name: Left(Nu_Text(found.accountName), 60), pic: Nu_Picture(Nu_At(found, "accountPhoto.thumbnails"), 88) }
end function

' ---- Topic pages, for everyone ----

function Nu_Topics() as object
    return [
        { id: "live", t: L("En vivo"), page: "UC4R8DWoMoI7CAwX8_LjQHig", params: "" },
        { id: "music", t: L("Música"), page: "UC-9-kyTW8ZkZNDHQJ6FgpwQ", params: "" },
        { id: "gaming", t: L("Videojuegos"), page: "UCOpNcN46UbXVtpKMrmU4Abg", params: "Egh0cmVuZGluZw==" },
        { id: "news", t: L("Noticias"), page: "UCYfdidRxbB8Qhf0Nx7ioOYw", params: "" },
        { id: "sports", t: L("Deportes"), page: "UCEgdi0XIXXZ-qJOFPf4JSKw", params: "" }
    ]
end function

' A topic's titled rows. Those without videos are left out.
function Nu_Shelves(reply as dynamic, limit as integer, most as integer) as object
    out = []
    list = Nu_All(reply, "richShelfRenderer", [])
    if list.Count() = 0 then list = Nu_All(reply, "shelfRenderer", [])
    for each s in list
        if out.Count() >= limit then exit for
        if Nu_Obj(s)
            found = { items: [], more: "", seen: {}, limit: most }
            if s.contents <> invalid then Nu_Walk(s.contents, found) else Nu_Walk(s.content, found)
            items = []
            for each it in found.items
                if it.kind = "video" then items.Push(it)
            end for
            title = Nu_Text(s.title)
            if title <> "" and items.Count() > 0 then out.Push({ t: Left(title, 80), items: items })
        end if
    end for
    return out
end function

' ---- What goes with a video ----

' "0:00 Intro" lines of a description: [{ at, t }]. YouTube wants three or more, from 0:00.
function Nu_Chapters(text as string) as object
    out = []
    rx = CreateObject("roRegex", "^\W*((?:\d{1,2}:)?\d{1,2}:\d{2})\W+(.+)$", "")
    for each line in text.Split(Chr(10))
        hit = rx.Match(line.Trim())
        if hit.Count() > 2
            at = 0
            for each n in hit[1].Split(":")
                at = at * 60 + n.ToInt()
            end for
            if out.Count() = 0
                if at = 0 then out.Push({ at: at, t: Left(hit[2].Trim(), 80) })
            else if at > out.Peek().at and out.Count() < 100
                out.Push({ at: at, t: Left(hit[2].Trim(), 80) })
            end if
        end if
    end for
    if out.Count() < 3 then return []
    return out
end function

' Where a video's page says its comments are.
function Nu_CommentsToken(reply as dynamic) as string
    for each s in Nu_All(reply, "itemSectionRenderer", [])
        if Nu_Obj(s) and Str_Of(s.sectionIdentifier) = "comment-item-section" then return Nu_Token(s)
    end for
    return ""
end function

' ---- YouTube's list of versions ----

' The number YouTube calls a version by: a wide 1920x960 film is still 1080p.
function Nu_Height(line as string) as integer
    size = Nu_Attr(line, "RESOLUTION").Split("x")
    if size.Count() < 2 then return 0
    w = size[0].ToInt()
    h = size[1].ToInt()
    if w < h then return w
    wide = Int(w * 9 / 16 + 0.5)
    if wide > h then return wide
    return h
end function

' YouTube lists each sound twice, the poor one (group 233) first, and the Roku
' stays with that one. Every picture gets the good one (group 234) instead.
function Nu_GoodSound(text as string) as string
    q = Chr(34)
    if Instr(1, text, "GROUP-ID=" + q + "234" + q) = 0 then return text
    ' Unless the poor list has a language that the good one lacks.
    if text.Split("GROUP-ID=" + q + "233" + q).Count() > text.Split("GROUP-ID=" + q + "234" + q).Count() then return text
    out = []
    for each line in text.Split(Chr(10))
        if Left(line, 13) <> "#EXT-X-MEDIA:" or Instr(1, line, "GROUP-ID=" + q + "233" + q) = 0
            if Instr(1, line, "AUDIO=" + q + "233" + q) > 0 then line = line.Replace("AUDIO=" + q + "233" + q, "AUDIO=" + q + "234" + q).Replace("mp4a.40.5", "mp4a.40.2")
            out.Push(line)
        end if
    end for
    return out.Join(Chr(10))
end function

' The list with only what's wanted: up to a height (0 is any), H.264 only or not,
' and the video's own sound as the default. Subtitles go, because NuTube draws its own.
function Nu_Versions(text as string, top as integer, light as boolean) as object
    lines = Nu_GoodSound(text.Replace(Chr(13), "")).Split(Chr(10))
    best = {}
    lowest = 0
    fits = false
    for each line in lines
        if Left(line, 13) = "#EXT-X-MEDIA:" and Instr(1, line, "TYPE=AUDIO") > 0
            group = Nu_Attr(line, "GROUP-ID")
            rank = Nu_SoundRank(line)
            if best[group] = invalid
                best[group] = { rank: rank, line: line }
            else if rank < best[group].rank
                best[group] = { rank: rank, line: line }
            end if
        else if Left(line, 18) = "#EXT-X-STREAM-INF:"
            h = Nu_Height(line)
            if light and Instr(1, line, "avc1.") = 0 then h = 0
            if h > 0 and h <= top then fits = true
            if h > 0 and (lowest = 0 or h < lowest) then lowest = h
        end if
    end for
    ' Nothing that low: the lowest there is.
    if top > 0 and not fits then top = lowest
    q = Chr(34)
    subs = CreateObject("roRegex", ",?SUBTITLES=" + q + "[^" + q + "]*" + q, "")
    def = CreateObject("roRegex", ",?DEFAULT=(YES|NO)", "")
    first = []
    out = []
    count = 0
    skip = false
    for each line in lines
        if Left(line, 18) = "#EXT-X-STREAM-INF:"
            h = Nu_Height(line)
            skip = light and Instr(1, line, "avc1.") = 0
            if top > 0 and h > top then skip = true
            if not skip
                count = count + 1
                out.Push(subs.ReplaceAll(line, "").Replace("INF:,", "INF:"))
            end if
        else if Left(line, 1) <> "#" and line.Trim() <> ""
            if not skip then out.Push(line)
            skip = false
        else if Left(line, 13) = "#EXT-X-MEDIA:" and Instr(1, line, "TYPE=AUDIO") > 0
            mine = best[Nu_Attr(line, "GROUP-ID")].line = line
            bare = def.ReplaceAll(line, "").Replace("MEDIA:,", "MEDIA:")
            ' The first one in the list is the one a player falls back to.
            if mine then first.Push(bare + ",DEFAULT=YES") else out.Push(bare + ",DEFAULT=NO")
        else if Instr(1, line, "TYPE=SUBTITLES") = 0 and line.Trim() <> "" and Left(line, 7) <> "#EXTM3U"
            out.Push(line)
        end if
    end for
    return { text: "#EXTM3U" + Chr(10) + first.Join(Chr(10)) + Chr(10) + out.Join(Chr(10)) + Chr(10), count: count }
end function

function Nu_TabOrder(saved as dynamic, hidden as dynamic, includeHidden = false as boolean) as object
    base = [{ id: "home", t: L("Inicio") }, { id: "subscriptions", t: L("Suscripciones") }, { id: "history", t: L("Historial") }, { id: "playlists", t: L("Listas") }]
    base.Append(Nu_Topics())
    if type(saved) <> "roArray" then saved = []
    if type(hidden) <> "roArray" then hidden = []
    labels = {}
    for each entry in base
        labels[entry.id] = entry
    end for
    omit = {}
    for each id in hidden
        if IsStr(id) and id <> "home" then omit[id] = true
    end for
    out = []
    for each id in saved
        if IsStr(id) and labels.DoesExist(id)
            if includeHidden or not omit.DoesExist(id) then out.Push(labels[id])
            labels.Delete(id)
        end if
    end for
    for each entry in base
        if labels.DoesExist(entry.id) and (includeHidden or not omit.DoesExist(entry.id)) then out.Push(entry)
    end for
    return out
end function

function Nu_VisibleTab(id as string, prefs as object) as string
    for each entry in Nu_TabOrder(prefs.tabOrder, prefs.hiddenTabs)
        if entry.id = id then return id
    end for
    return "home"
end function

function Nu_PosterColumns(value as dynamic, rail as boolean) as integer
    n = ToInt(value, 5)
    if n < 3 or n > 5 then n = 5
    if rail then n = n - 1
    return n
end function
