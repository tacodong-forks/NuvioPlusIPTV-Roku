' Public Explore and authenticated TV Music renderers. No storage or network.
function Mu_Moods(reply as dynamic) as object
    rows = []
    for each grid in Nu_All(Nu_At(reply, "contents"), "gridRenderer", [])
        title = Nu_Text(Nu_At(grid, "header.gridHeaderRenderer.title"))
        items = Nu_At(grid, "items")
        if title = "" or type(items) <> "roArray" then continue for
        moods = []
        for each row in items
            button = Nu_At(row, "musicNavigationButtonRenderer")
            endpoint = Nu_At(button, "clickCommand.browseEndpoint")
            if endpoint = invalid then endpoint = Nu_At(button, "navigationEndpoint.browseEndpoint")
            id = Str_Of(Nu_At(endpoint, "browseId"))
            name = Nu_Text(Nu_At(button, "buttonText"))
            if id = "" or name = "" then continue for
            it = Mu_Item("mood", id, name)
            it.params = Str_Of(Nu_At(endpoint, "params"))
            it.tint = Mu_MoodColor(Nu_At(button, "solid.leftStripeColor"))
            moods.Push(it)
        end for
        if moods.Count() > 0 then rows.Push({ t: title, items: moods })
    end for
    ' Featured shortcuts repeat entries in later sections, even in other locales.
    out = []
    later = {}
    for i = rows.Count() - 1 to 0 step -1
        row = rows[i]
        duplicate = LCase(row.t) = "for you"
        for each it in row.items
            if later.DoesExist(it.id + "|" + it.params) then duplicate = true
        end for
        if not duplicate then out.Unshift(row)
        for each it in row.items
            later[it.id + "|" + it.params] = true
        end for
    end for
    return out
end function

function Mu_MoodColor(raw as dynamic) as string
    if raw = invalid then return "0x8440BFFF"
    ' Accumulate just the low 24 bits, without rounding a full ARGB in a Float.
    decimal = Str_Any(raw).Trim()
    rgb = 0
    for i = 1 to Len(decimal)
        digit = Asc(Mid(decimal, i, 1)) - 48
        if i = 1 and Left(decimal, 1) = "-" then continue for
        if digit < 0 or digit > 9 then return "0x8440BFFF"
        rgb = (rgb * 10 + digit) Mod 16777216
    end for
    if Left(decimal, 1) = "-" and rgb > 0 then rgb = 16777216 - rgb
    if decimal = "" or decimal = "0" then return "0x8440BFFF"
    digits = "0123456789ABCDEF"
    text = ""
    for i = 0 to 5
        high = Int(rgb / 16)
        text = Mid(digits, rgb - high * 16 + 1, 1) + text
        rgb = high
    end for
    return "0x" + text + "FF"
end function

function Mu_TvTile(v as dynamic, expected as string) as dynamic
    if not Nu_Obj(v) then return invalid
    info = Nu_At(v, "metadata.tileMetadataRenderer")
    if not Nu_Obj(info) then return invalid
    title = Nu_Text(info.title)
    if title = "" then return invalid
    cmd = Nu_At(v, "onSelectCommand")
    id = Str_Of(Nu_At(cmd, "browseEndpoint.browseId"))
    if id = "" then id = Str_Of(v.contentId)
    if id = "" then id = Str_Of(Nu_At(cmd, "watchEndpoint.playlistId"))
    kind = Mu_KindOf(id)
    style = Str_Of(v.contentType)
    video = Str_Of(Nu_At(cmd, "watchEndpoint.videoId"))
    if (kind = "" or style = "TILE_CONTENT_TYPE_VIDEO") and (video <> "" or style = "TILE_CONTENT_TYPE_VIDEO" or style = "TILE_CONTENT_TYPE_SONG")
        if video <> "" then id = video
        kind = "song"
    else if kind = "" and style = "TILE_CONTENT_TYPE_PLAYLIST"
        if id = "" then id = Str_Of(Nu_At(cmd, "watchEndpoint.playlistId"))
        if id <> "" then id = "VL" + id
        kind = "playlist"
    end if
    if id = "" or kind <> expected then return invalid
    it = Mu_Item(kind, id, title)
    it.own = true
    head = Nu_At(v, "header.tileHeaderRenderer")
    it.p = Nu_Picture(Nu_Find(Nu_At(head, "thumbnail"), "thumbnails"), 320)
    if it.p = "" and kind = "song" then it.p = Nu_Thumb(id)
    it.a = Left(Nu_Text(info.subtitle), 160)
    if it.a = ""
        words = NuA_Words(info, false)
        if words.Count() > 0 then it.a = Left(Mu_By(words[0]), 160)
    end if
    mark = Nu_Find(Nu_At(head, "thumbnailOverlays"), "thumbnailOverlayTimeStatusRenderer")
    length = Nu_Text(Nu_At(mark, "text"))
    if Nu_IsClock(length) then it.l = length
    return it
end function

function Mu_TvMusicPage(reply as dynamic, expected as string) as object
    out = { items: [], more: "", tiles: 0 }
    if not Nu_Obj(reply) then return out
    scope = reply.contents
    if scope = invalid then scope = reply.continuationContents
    if scope = invalid then scope = reply.onResponseReceivedActions
    if scope = invalid then scope = reply.onResponseReceivedEndpoints
    if scope = invalid then scope = reply.onResponseReceivedCommands
    if scope = invalid then return out
    tiles = Nu_All(scope, "tileRenderer", [])
    out.tiles = tiles.Count()
    seen = {}
    for each v in tiles
        it = Mu_TvTile(v, expected)
        if it = invalid then continue for
        if seen.DoesExist(it.id) then continue for
        seen[it.id] = true
        out.items.Push(it)
    end for
    if expected = "song"
        ' Some private-list surfaces use ordinary playlist video rows instead.
        for each v in Nu_All(scope, "playlistVideoRenderer", [])
            id = Str_Of(Nu_At(v, "videoId"))
            title = Nu_Text(Nu_At(v, "title"))
            if id = "" or title = "" or seen.DoesExist(id) then continue for
            it = Mu_Item("song", id, title)
            it.own = true
            it.a = Nu_Text(Nu_At(v, "shortBylineText"))
            it.l = Nu_Text(Nu_At(v, "lengthText"))
            it.p = Nu_Picture(Nu_At(v, "thumbnail.thumbnails"), 320)
            if it.p = "" then it.p = Nu_Thumb(id)
            seen[id] = true
            out.items.Push(it)
        end for
    end if
    out.more = NuA_Next(scope)
    if out.more = "" then out.more = Mu_More(scope)
    return out
end function
