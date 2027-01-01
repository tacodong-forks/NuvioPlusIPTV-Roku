' NuTube: what the player shows about a video, read from YouTube's replies: its
' details, comments, live chat and the small pictures used while looking for a spot.

function Nu_HasDigit(text as string) as boolean
    return CreateObject("roRegex", "[0-9]", "").IsMatch(text)
end function

function Nu_Seconds(clock as string) as integer
    at = 0
    for each n in clock.Split(":")
        at = at * 60 + n.ToInt()
    end for
    return at
end function

function Nu_Details(reply as dynamic) as object
    out = { t: "", c: "", ci: "", face: "", subs: "", views: "", age: "", likes: "", chat: "", comments: "", chapters: [], related: [] }
    page = Nu_At(reply, "contents.twoColumnWatchNextResults")
    if not Nu_Obj(page) then return out
    main = Nu_At(page, "results.results.contents")
    first = Nu_Find(main, "videoPrimaryInfoRenderer")
    if Nu_Obj(first)
        out.t = Nu_Text(first.title)
        count = Nu_Find(first.viewCount, "videoViewCountRenderer")
        if Nu_Obj(count)
            out.views = Nu_Text(count.shortViewCount)
            if out.views = "" or count.isLive = true then out.views = Nu_Text(count.viewCount)
        end if
        out.age = Nu_Text(first.relativeDateText)
        ' Without likes the button only has its name.
        likes = Str_Of(Nu_At(Nu_Find(first, "likeButtonViewModel"), "likeButtonViewModel.toggleButtonViewModel.toggleButtonViewModel.defaultButtonViewModel.buttonViewModel.title"))
        if likes = "" then likes = Str_Of(Nu_At(Nu_Find(first, "likeButtonViewModel"), "toggleButtonViewModel.toggleButtonViewModel.defaultButtonViewModel.buttonViewModel.title"))
        if Nu_HasDigit(likes) then out.likes = likes
    end if
    owner = Nu_Find(main, "videoOwnerRenderer")
    if Nu_Obj(owner)
        out.c = Nu_Text(owner.title)
        out.ci = Str_Of(Nu_At(owner, "navigationEndpoint.browseEndpoint.browseId"))
        out.face = Nu_Picture(Nu_At(owner, "thumbnail.thumbnails"), 88)
        out.subs = Nu_Text(owner.subscriberCountText)
    end if
    out.comments = Nu_CommentsToken(main)
    out.chat = Str_Of(Nu_At(page, "conversationBar.liveChatRenderer.continuations.0.reloadContinuationData.continuation"))
    out.chapters = Nu_ChapterList(reply.engagementPanels)
    out.related = Nu_Related(reply)
    return out
end function

' YouTube's own list of chapters: [{ at, t }].
function Nu_ChapterList(panels as dynamic) as object
    for each list in Nu_All(panels, "macroMarkersListRenderer", [])
        out = []
        for each c in Nu_All(list, "macroMarkersListItemRenderer", [])
            clock = Nu_Text(Nu_At(c, "timeDescription"))
            title = Nu_Text(Nu_At(c, "title"))
            if title <> "" and Nu_IsClock(clock) and out.Count() < 100
                at = Nu_Seconds(clock)
                if out.Count() = 0
                    out.Push({ at: at, t: Left(title, 120) })
                else if at > out.Peek().at
                    out.Push({ at: at, t: Left(title, 120) })
                end if
            end if
        end for
        if out.Count() > 1 then return out
    end for
    return []
end function

function Nu_ChapterAt(chapters as object, at as dynamic) as string
    name = ""
    for each c in chapters
        if c.at <= at then name = c.t
    end for
    return name
end function

' ---- Comments ----

' Comments or replies in the page's order: { items, more, top, newest }. An item has
' who, t, n (age), likes, count (of replies) and open (what asks for them).
function Nu_Thread(reply as dynamic) as object
    out = { items: [], more: "", top: "", newest: "" }
    known = {}
    for each c in Nu_All(Nu_At(reply, "frameworkUpdates"), "commentEntityPayload", [])
        if Nu_Obj(c) and Str_Of(c.key) <> "" then known[c.key] = c
    end for
    for each list in Nu_All(Nu_At(reply, "onResponseReceivedEndpoints"), "continuationItems", [])
        if type(list) = "roArray"
            for each entry in list
                if Nu_Obj(entry)
                    if entry.commentsHeaderRenderer <> invalid
                        orders = Nu_At(Nu_Find(entry, "sortFilterSubMenuRenderer"), "subMenuItems")
                        out.top = Str_Of(Nu_At(orders, "0.serviceEndpoint.continuationCommand.token"))
                        out.newest = Str_Of(Nu_At(orders, "1.serviceEndpoint.continuationCommand.token"))
                    else if entry.continuationItemRenderer <> invalid
                        out.more = Nu_Token(entry)
                    else
                        thread = entry.commentThreadRenderer
                        if thread = invalid then thread = entry
                        it = Nu_Comment(known[Str_Of(Nu_Find(thread.commentViewModel, "commentKey"))])
                        if it <> invalid
                            if it.count <> "" then it.open = Nu_Token(thread.replies)
                            out.items.Push(it)
                        end if
                    end if
                end if
            end for
        end if
    end for
    return out
end function

function Nu_Comment(c as dynamic) as dynamic
    text = Str_Of(Nu_At(c, "properties.content.content")).Trim()
    if text = "" then return invalid
    it = { who: Str_Of(Nu_At(c, "author.displayName")), t: Left(text, 900), n: Str_Of(Nu_At(c, "properties.publishedTime")), likes: "", count: "", open: "" }
    it.likeAction = Str_Of(Nu_At(c, "toolbar.likeAction"))
    it.unlikeAction = Str_Of(Nu_At(c, "toolbar.unlikeAction"))
    state = Str_Of(Nu_At(c, "toolbar.likeState"))
    it.liked = state = "TOOLBAR_LIKE_STATE_LIKED"
    if state <> "TOOLBAR_LIKE_STATE_LIKED" and state <> "TOOLBAR_LIKE_STATE_INDIFFERENT"
        it.likeAction = ""
        it.unlikeAction = ""
    end if
    likes = Str_Of(Nu_At(c, "toolbar.likeCountNotliked")).Trim()
    if it.liked and Str_Of(Nu_At(c, "toolbar.likeCountLiked")) <> "" then likes = Str_Of(Nu_At(c, "toolbar.likeCountLiked")).Trim()
    if likes <> "0" then it.likes = likes
    count = Str_Of(Nu_At(c, "toolbar.replyCount")).Trim()
    if count <> "0" then it.count = count
    return it
end function

' ---- Live chat ----

' The new messages, oldest first, and when to ask again: { lines, more, wait }.
function Nu_ChatPart(reply as dynamic) as object
    out = { lines: [], more: "", wait: 5000 }
    part = Nu_At(reply, "continuationContents.liveChatContinuation")
    if not Nu_Obj(part) then return out
    goes = Nu_At(part, "continuations.0")
    if Nu_Obj(goes)
        for each k in goes
            if Nu_Obj(goes[k]) and Str_Of(goes[k].continuation) <> ""
                out.more = goes[k].continuation
                out.wait = ToInt(goes[k].timeoutMs, 5000)
            end if
        end for
    end if
    if out.wait < 2000 then out.wait = 2000
    if out.wait > 8000 then out.wait = 8000
    if type(part.actions) = "roArray"
        for each a in part.actions
            item = Nu_At(a, "addChatItemAction.item")
            if Nu_Obj(item)
                msg = item.liveChatTextMessageRenderer
                if msg = invalid then msg = item.liveChatPaidMessageRenderer
                text = Nu_Text(Nu_At(msg, "message")).Trim()
                if text <> "" then out.lines.Push({ who: Left(Nu_Text(Nu_At(msg, "authorName")), 40), t: Left(text, 200) })
            end if
        end for
    end if
    while out.lines.Count() > 40
        out.lines.Shift()
    end while
    return out
end function

' ---- Pictures along the video ----

' YouTube has them on sheets of 5 x 5 or so. The last kind listed is the largest.
' { url, w, h, across, down, count, every } or invalid.
function Nu_Board(spec as string, length as integer) as dynamic
    parts = spec.Split("|")
    n = parts.Count() - 1
    if n < 1 then return invalid
    f = parts[n].Split("#")
    if f.Count() < 8 then return invalid
    b = { w: f[0].ToInt(), h: f[1].ToInt(), count: f[2].ToInt(), across: f[3].ToInt(), down: f[4].ToInt(), every: f[5].ToInt() / 1000 }
    if b.w <= 0 or b.h <= 0 or b.count <= 0 or b.across <= 0 or b.down <= 0 then return invalid
    if b.every <= 0
        if length <= 0 then return invalid
        b.every = length / b.count
    end if
    b.url = parts[0].Replace("$L", (n - 1).ToStr()).Replace("$N", f[6]) + "&sigh=" + f[7]
    return b
end function

' The sheet's address and where on it the picture is: { url, col, row, rows }. The last
' sheet is only as high as it needs.
function Nu_BoardAt(b as object, at as dynamic) as object
    i = Int(at / b.every)
    if i > b.count - 1 then i = b.count - 1
    if i < 0 then i = 0
    perSheet = b.across * b.down
    sheet = Int(i / perSheet)
    i = i - sheet * perSheet
    down = Int(i / b.across)
    rows = Int((b.count - sheet * perSheet + b.across - 1) / b.across)
    if rows > b.down then rows = b.down
    return { url: b.url.Replace("$M", sheet.ToStr()), col: i - down * b.across, row: down, rows: rows }
end function

' Roku's live pause buffer is optional. Do not turn UTC timestamps into seeks.
function Nu_LiveRewind(first as dynamic, last as dynamic, now as dynamic, step_ as integer) as integer
    if first = invalid or last = invalid or now = invalid then return -1
    if first < 0 or last <= first or now < first or now > last or last >= 999999 then return -1
    at = Int(now) + step_
    if at < first then at = Int(first + 0.999)
    return at
end function
