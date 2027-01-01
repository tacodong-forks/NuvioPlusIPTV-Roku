' Music: turns YouTube Music's replies into short lists, and the rules of the
' queue, with nothing that needs the network or the screen. It skips what it
' doesn't recognise. Needs Util.brs and NuTube.brs.

' kind: song, album, artist or playlist. t title, a artist or second line, ai the
' artist's id, al album, ali its id, l length, p picture, v a video rather than a song of the catalogue.
function Mu_Item(kind as string, id as string, title as string) as object
    return { kind: kind, id: id, t: Left(title, 240), a: "", ai: "", al: "", ali: "", l: "", p: "", v: false }
end function

function Mu_KindOf(id as string) as string
    if Left(id, 6) = "MPREb_" then return "album"
    if Left(id, 2) = "VL" then return "playlist"
    if Left(id, 2) = "UC" then return "artist"
    return ""
end function

' The last picture of the first list, which is the largest one.
function Mu_Pic(node as dynamic) as string
    list = Nu_Find(node, "thumbnails")
    if type(list) <> "roArray" or list.Count() = 0 then return ""
    url = Str_Of(Nu_At(list.Peek(), "url"))
    if Left(url, 2) = "//" then url = "https:" + url
    return Left(url, 2048)
end function

' The same picture at the size it's drawn: these addresses say it.
function Mu_Sized(url as string, size as integer) as string
    ' A video's usual picture has black bars; these two don't.
    video = CreateObject("roRegex", "/vi/([^/]+)/", "").Match(url)
    if video.Count() > 1 and Instr(1, url, "i.ytimg.com") > 0
        name = "mqdefault"
        if size > 400 then name = "hq720"
        return "https://i.ytimg.com/vi/" + video[1] + "/" + name + ".jpg"
    end if
    n = size.ToStr()
    out = CreateObject("roRegex", "=w[0-9]+-h[0-9]+", "").Replace(url, "=w" + n + "-h" + n)
    if out = url then out = CreateObject("roRegex", "=s[0-9]+", "").Replace(url, "=s" + n)
    return out
end function

function Mu_Runs(node as dynamic) as object
    runs = Nu_At(node, "runs")
    if type(runs) = "roArray" then return runs
    return []
end function

' Sorts a line such as "Daft Punk • Discovery • 3:47" by what each part links to.
sub Mu_Credits(it as object, runs as object)
    names = []
    for each r in runs
        if Nu_Obj(r)
            id = Str_Of(Nu_At(r, "navigationEndpoint.browseEndpoint.browseId"))
            kind = Mu_KindOf(id)
            text = Str_Of(r.text)
            if kind = "artist"
                names.Push(text)
                if it.ai = "" then it.ai = id
            else if kind = "album"
                it.al = text
                it.ali = id
            else if Nu_IsClock(text.Trim())
                it.l = text.Trim()
            end if
        end if
    end for
    if names.Count() > 0 then it.a = names.Join(", ")
end sub

' Who it's by when nothing links to them. In a mixed search the first part only
' says what it is ("Song • Conte"), and the last ones are plays and length.
function Mu_By(text as string) as string
    parts = []
    for each p in text.Split(" • ")
        if not Nu_IsClock(p.Trim()) then parts.Push(p.Trim())
    end for
    if parts.Count() = 0 then return ""
    if parts.Count() > 1 and not CreateObject("roRegex", "^[0-9]", "").IsMatch(parts[1]) then return parts[1]
    return parts[0]
end function

function Mu_FromLine(v as object) as dynamic
    cols = []
    if type(v.flexColumns) = "roArray"
        for each c in v.flexColumns
            cols.Push(Nu_At(c, "musicResponsiveListItemFlexColumnRenderer.text"))
        end for
    end if
    if cols.Count() = 0 then return invalid
    title = Nu_Text(cols[0])
    second = ""
    if cols.Count() > 1 then second = Nu_Text(cols[1])
    id = Str_Of(Nu_At(v, "playlistItemData.videoId"))
    if id = "" then id = Str_Of(Nu_At(v, "overlay.musicItemThumbnailOverlayRenderer.content.musicPlayButtonRenderer.playNavigationEndpoint.watchEndpoint.videoId"))
    if id <> ""
        it = Mu_Item("song", id, title)
        ' Songs of the catalogue are "ATV"; clips and uploads are something else.
        what = Str_Of(Nu_At(v, "overlay.musicItemThumbnailOverlayRenderer.content.musicPlayButtonRenderer.playNavigationEndpoint.watchEndpoint.watchEndpointMusicSupportedConfigs.watchEndpointMusicConfig.musicVideoType"))
        it.v = what <> "" and Right(what, 4) <> "_ATV"
        runs = []
        for i = 1 to cols.Count() - 1
            runs.Append(Mu_Runs(cols[i]))
        end for
        Mu_Credits(it, runs)
        ' "Song • 4:02" under an artist names nobody.
        if it.a = "" and second.Split(" • ").Count() > 1 and not Nu_IsClock(second.Split(" • ").Peek().Trim()) then it.a = Mu_By(second)
        if it.l = ""
            fixed = Nu_Text(Nu_At(v, "fixedColumns.0.musicResponsiveListItemFixedColumnRenderer.text"))
            if Nu_IsClock(fixed) then it.l = fixed
        end if
        if v.thumbnail <> invalid then it.p = Mu_Pic(v.thumbnail)
        return it
    end if
    browse = Str_Of(Nu_At(v, "navigationEndpoint.browseEndpoint.browseId"))
    kind = Mu_KindOf(browse)
    if kind = "" then return invalid
    it = Mu_Item(kind, browse, title)
    it.a = second
    it.p = Mu_Pic(v.thumbnail)
    return it
end function

function Mu_FromCard(v as object) as dynamic
    title = Nu_Text(v.title)
    sub2 = Nu_Text(v.subtitle)
    id = Str_Of(Nu_At(v, "navigationEndpoint.watchEndpoint.videoId"))
    if id <> ""
        it = Mu_Item("song", id, title)
        Mu_Credits(it, Mu_Runs(v.subtitle))
        if it.a = "" then it.a = Mu_By(sub2)
    else
        browse = Str_Of(Nu_At(v, "navigationEndpoint.browseEndpoint.browseId"))
        kind = Mu_KindOf(browse)
        if kind = "" then return invalid
        it = Mu_Item(kind, browse, title)
        it.a = sub2
    end if
    it.p = Mu_Pic(v.thumbnailRenderer)
    return it
end function

' The large first answer of a search.
function Mu_FromTop(v as object) as dynamic
    r = Nu_At(v, "title.runs.0")
    if not Nu_Obj(r) then return invalid
    id = Str_Of(Nu_At(r, "navigationEndpoint.watchEndpoint.videoId"))
    if id <> ""
        it = Mu_Item("song", id, Str_Of(r.text))
        Mu_Credits(it, Mu_Runs(v.subtitle))
        if it.a = "" then it.a = Mu_By(Nu_Text(v.subtitle))
    else
        browse = Str_Of(Nu_At(r, "navigationEndpoint.browseEndpoint.browseId"))
        kind = Mu_KindOf(browse)
        if kind = "" then return invalid
        it = Mu_Item(kind, browse, Str_Of(r.text))
        it.a = Nu_Text(v.subtitle)
    end if
    it.p = Mu_Pic(v.thumbnail)
    return it
end function

' Everything that can be played or opened, in page order, each once.
function Mu_Items(node as dynamic, limit = 200 as integer) as object
    out = { items: [], seen: {}, limit: limit }
    Mu_Walk(node, out)
    return out.items
end function

sub Mu_Add(it as dynamic, out as object)
    if it = invalid or it.t = "" or out.items.Count() >= out.limit then return
    if out.seen.DoesExist(it.kind + it.id) then return
    out.seen[it.kind + it.id] = true
    it.a = Left(it.a, 200)
    it.al = Left(it.al, 200)
    out.items.Push(it)
end sub

sub Mu_Walk(node as dynamic, out as object)
    if out.items.Count() >= out.limit then return
    if type(node) = "roArray"
        for each entry in node
            Mu_Walk(entry, out)
        end for
        return
    end if
    if type(node) <> "roAssociativeArray" then return
    for each k in node
        v = node[k]
        if type(v) = "roArray"
            if k <> "menu" then Mu_Walk(v, out)
        else if type(v) = "roAssociativeArray"
            if k = "musicResponsiveListItemRenderer"
                Mu_Add(Mu_FromLine(v), out)
            else if k = "musicTwoRowItemRenderer"
                Mu_Add(Mu_FromCard(v), out)
            else if k = "musicCardShelfRenderer"
                top = Mu_FromTop(v)
                Mu_Add(top, out)
                from = out.items.Count()
                Mu_Walk(v.contents, out)
                ' Songs under an artist don't say who they're by.
                if top <> invalid and top.kind = "artist"
                    for i = from to out.items.Count() - 1
                        it = out.items[i]
                        if it.kind = "song" and it.a = ""
                            it.a = top.t
                            it.ai = top.id
                        end if
                    end for
                end if
            else if k <> "menu"
                Mu_Walk(v, out)
            end if
        end if
    end for
end sub

' A page's titled rows: { t, items, all }. all is the page with the whole list.
function Mu_Shelves(reply as dynamic) as object
    out = []
    if not Nu_Obj(reply) then return out
    Mu_ShelfWalk(reply.contents, out)
    Mu_ShelfWalk(reply.continuationContents, out)
    return out
end function

sub Mu_ShelfWalk(node as dynamic, out as object)
    if out.Count() >= 30 then return
    if type(node) = "roArray"
        for each entry in node
            Mu_ShelfWalk(entry, out)
        end for
        return
    end if
    if type(node) <> "roAssociativeArray" then return
    for each k in node
        v = node[k]
        if k = "musicCarouselShelfRenderer" or k = "musicShelfRenderer" or k = "gridRenderer"
            title = Nu_Text(Nu_At(v, "header.musicCarouselShelfBasicHeaderRenderer.title"))
            if title = "" then title = Nu_Text(Nu_At(v, "header.gridHeaderRenderer.title"))
            if title = "" then title = Nu_Text(Nu_At(v, "title"))
            if k = "gridRenderer" then items = Mu_Items(Nu_At(v, "items"), 30) else items = Mu_Items(Nu_At(v, "contents"), 30)
            all = Str_Of(Nu_At(v, "bottomEndpoint.browseEndpoint.browseId"))
            if Mu_KindOf(all) <> "playlist" then all = ""
            if title <> "" and items.Count() > 0 then out.Push({ t: title, items: items, all: all })
        else if k <> "header" and (type(v) = "roArray" or type(v) = "roAssociativeArray")
            Mu_ShelfWalk(v, out)
        end if
    end for
end sub

' An album's or playlist's heading and songs. Album songs take what they lack from it.
function Mu_List(reply as dynamic) as object
    head = Nu_Find(reply, "musicResponsiveHeaderRenderer")
    if not Nu_Obj(head) then head = Nu_Find(reply, "musicDetailHeaderRenderer")
    if not Nu_Obj(head) then head = {}
    by = Mu_Item("song", "", "")
    Mu_Credits(by, Mu_Runs(head.straplineTextOne))
    if by.a = "" then by.a = Nu_Text(head.straplineTextOne)
    lines = []
    for each part in [Nu_Text(head.subtitle), Nu_Text(head.secondSubtitle)]
        if part <> "" then lines.Push(part.Replace(" • ", "  ·  "))
    end for
    out = { t: Nu_Text(head.title), a: by.a, ai: by.ai, n: lines.Join("  ·  "), p: Mu_Pic(head.thumbnail), about: Left(Nu_Text(Nu_At(head, "description.musicDescriptionShelfRenderer.description")), 600) }
    shelf = Nu_Find(reply, "musicPlaylistShelfRenderer")
    if not Nu_Obj(shelf) then shelf = Nu_Find(reply, "musicShelfRenderer")
    items = []
    for each it in Mu_Items(Nu_At(shelf, "contents"))
        if it.kind = "song"
            if it.a = ""
                it.a = out.a
                it.ai = out.ai
            end if
            if it.p = "" then it.p = out.p
            items.Push(it)
        end if
    end for
    return { head: out, items: items, more: Mu_More(shelf) }
end function

' More of a list or a search.
function Mu_Rest(reply as dynamic) as object
    part = Nu_At(reply, "continuationContents")
    if part = invalid then part = Nu_At(reply, "onResponseReceivedActions")
    if part = invalid then part = Nu_At(reply, "contents")
    return { items: Mu_Items(part), more: Mu_More(part) }
end function

function Mu_More(node as dynamic) as string
    token = Str_Of(Nu_At(Nu_Find(node, "nextContinuationData"), "continuation"))
    if token <> "" then return token
    return Str_Of(Nu_At(Nu_Find(Nu_Find(node, "continuationItemRenderer"), "continuationCommand"), "token"))
end function

function Mu_Artist(reply as dynamic) as object
    head = Nu_Find(Nu_At(reply, "header"), "musicImmersiveHeaderRenderer")
    if not Nu_Obj(head) then head = Nu_Find(Nu_At(reply, "header"), "musicVisualHeaderRenderer")
    if not Nu_Obj(head) then head = {}
    return { head: { t: Nu_Text(head.title), a: "", ai: "", n: Nu_Text(head.monthlyListenerCount), p: Mu_Pic(head.thumbnail), about: Left(Nu_Text(head.description), 600) }, shelves: Mu_Shelves(reply) }
end function

' The songs YouTube would play after one.
function Mu_Radio(reply as dynamic) as object
    out = []
    seen = {}
    for each v in Nu_All(reply, "playlistPanelVideoRenderer", [])
        if Nu_Obj(v)
            it = Mu_Item("song", Str_Of(v.videoId), Nu_Text(v.title))
            Mu_Credits(it, Mu_Runs(v.longBylineText))
            if it.a = "" then it.a = Nu_Text(v.shortBylineText)
            it.l = Nu_Text(v.lengthText)
            it.p = Mu_Pic(v.thumbnail)
            if it.id <> "" and it.t <> "" and not seen.DoesExist(it.id)
                seen[it.id] = true
                out.Push(it)
            end if
        end if
    end for
    return out
end function

function Mu_Suggestions(reply as dynamic) as object
    out = []
    for each v in Nu_All(reply, "searchEndpoint", [])
        q = Str_Of(Nu_At(v, "query")).Trim()
        if q <> "" and out.Count() < 8 then out.Push(q)
    end for
    return out
end function

' The list with only a song's sound, from the list with everything. The good
' sound comes as group 234 and the poor one as 233.
function Mu_Sound(text as string, quality = "high" as string) as string
    best = ""
    top = -1
    for each line in text.Replace(Chr(13), "").Split(Chr(10))
        if Left(line, 13) = "#EXT-X-MEDIA:" and Instr(1, line, "TYPE=AUDIO") > 0
            score = 0
            group = Nu_Attr(line, "GROUP-ID")
            if group = "234" then score = 100
            if quality = "low" and group = "233" then score = 200
            score = score - Nu_SoundRank(line)
            url = Nu_Attr(line, "URI")
            if url <> "" and (best = "" or score > top)
                best = url
                top = score
            end if
        end if
    end for
    return best
end function

' ---- The queue ----

' The song that's on first, then the others mixed. With -1 all are mixed.
function Mu_Shuffled(queue as object, index as integer) as object
    rest = []
    for i = 0 to queue.Count() - 1
        if i <> index then rest.Push(queue[i])
    end for
    for i = rest.Count() - 1 to 1 step -1
        k = Rnd(i + 1) - 1
        keep = rest[i]
        rest[i] = rest[k]
        rest[k] = keep
    end for
    if index >= 0 and index < queue.Count() then rest.Unshift(queue[index])
    return rest
end function

' Where the next song is, or -1 when the queue is over.
function Mu_NextIndex(index as integer, count as integer, repeat as string, byHand as boolean) as integer
    if count = 0 then return -1
    if repeat = "one" and not byHand then return index
    if index + 1 < count then return index + 1
    if repeat = "all" or repeat = "one" then return 0
    return -1
end function

function Mu_NextRepeat(repeat as string) as string
    if repeat = "off" then return "all"
    if repeat = "all" then return "one"
    return "off"
end function

function Mu_SongsOf(items as object) as object
    out = []
    for each it in items
        if it.kind = "song" then out.Push(it)
    end for
    return out
end function

' Only the songs that aren't there yet.
function Mu_NewSongs(queue as object, more as object) as object
    known = {}
    for each it in queue
        known[it.id] = true
    end for
    out = []
    for each it in more
        if not known.DoesExist(it.id)
            known[it.id] = true
            out.Push(it)
        end if
    end for
    return out
end function
