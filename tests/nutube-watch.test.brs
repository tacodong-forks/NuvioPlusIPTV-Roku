' uses: components/Util.brs components/I18n.brs components/NuTube.brs components/NuTubeAccount.brs components/NuTubeWatch.brs
sub Main()
    if Nu_LiveRewind(100, 180, 175, -10) <> 165 then print "FAIL: rewind within live buffer": stop
    if Nu_LiveRewind(100, 180, 105, -10) <> 100 then print "FAIL: clamp live rewind": stop
    if Nu_LiveRewind(0, 0, 0, -10) <> -1 then print "FAIL: no live buffer": stop
    if Nu_LiveRewind(1800000000, 1800000100, 1800000100, -10) <> -1 then print "FAIL: reject UTC positions": stop

    ok = true
    ' Everything YouTube may leave out
    d = Nu_Details(invalid)
    ok = Check("nothing", d.t + d.comments + d.chat + d.related.Count().ToStr(), "0") and ok
    ok = Check("no comments", Nu_Thread(invalid).items.Count(), 0) and ok
    ok = Check("no chat", Nu_ChatPart(invalid).more, "") and ok

    main = [
        Wrap("videoPrimaryInfoRenderer", { title: { simpleText: "A title" }, viewCount: Wrap("videoViewCountRenderer", { viewCount: { simpleText: "1,234 views" }, shortViewCount: { simpleText: "1.2K views" } }), relativeDateText: { simpleText: "2 days ago" } })
        Wrap("videoSecondaryInfoRenderer", { owner: Wrap("videoOwnerRenderer", { title: { simpleText: "A channel" }, subscriberCountText: { simpleText: "9K subscribers" } }) })
    ]
    page = Wrap("contents", Wrap("twoColumnWatchNextResults", { results: { results: { contents: main } } }))
    d = Nu_Details(page)
    ok = Check("details", [d.t, d.c, d.subs, d.views, d.age, d.likes].Join("|"), "A title|A channel|9K subscribers|1.2K views|2 days ago|") and ok

    ' Chapters
    list = Wrap("macroMarkersListRenderer", { contents: [Mark("Start", "0:00"), Mark("Middle", "1:05"), Mark("Middle", "1:05"), Mark("End", "1:00:01")] })
    c = Nu_ChapterList([list])
    ok = Check("chapters, no repeats", c.Count().ToStr() + "/" + c[2].at.ToStr(), "3/3601") and ok
    ok = Check("chapter at", Nu_ChapterAt(c, 64) + Nu_ChapterAt(c, 65) + Nu_ChapterAt([], 5), "StartMiddle") and ok
    ok = Check("one is none", Nu_ChapterList([Wrap("macroMarkersListRenderer", { contents: [Mark("Start", "0:00")] })]).Count(), 0) and ok

    ' A comment
    one = { properties: { content: { content: " Hello " }, publishedTime: "1 day ago" }, author: { displayName: "@a" }, toolbar: { likeCountNotliked: "0", replyCount: "3" } }
    c = Nu_Comment(ParseJson(FormatJson(one).Replace("publishedtime", "publishedTime").Replace("displayname", "displayName").Replace("likecountnotliked", "likeCountNotliked").Replace("replycount", "replyCount")))
    ok = Check("comment", [c.who, c.t, c.n, c.likes, c.count].Join("|"), "@a|Hello|1 day ago||3") and ok
    c = Nu_Comment(ParseJson("{" + Chr(34) + "properties" + Chr(34) + ":{" + Chr(34) + "content" + Chr(34) + ":{" + Chr(34) + "content" + Chr(34) + ":" + Chr(34) + "test" + Chr(34) + "}}," + Chr(34) + "toolbar" + Chr(34) + ":{" + Chr(34) + "likeState" + Chr(34) + ":" + Chr(34) + "TOOLBAR_LIKE_STATE_LIKED" + Chr(34) + "," + Chr(34) + "unlikeAction" + Chr(34) + ":" + Chr(34) + "fixture-action" + Chr(34) + "}}"))
    ok = Check("authenticated comment reaction", c.liked and c.unlikeAction = "fixture-action", true) and ok
    ok = Check("empty comment", Nu_Comment({}) = invalid, true) and ok

    ' The pictures along the video: 23 of them, 5 x 2 on a sheet, one every 10 seconds
    b = Nu_Board("https://x/L$L/$N?a=1|48#27#100#10#10#0#default#s0|160#90#23#5#2#10000#M$M#s1", 230)
    p = Nu_BoardAt(b, 71)
    ok = Check("picture", p.url + " " + FormatJson([p.col, p.row, p.rows]), "https://x/L1/M0?a=1&sigh=s1 [2,1,2]") and ok
    p = Nu_BoardAt(b, 9999)
    ok = Check("the last sheet is shorter", p.url + " " + FormatJson([p.col, p.row, p.rows]), "https://x/L1/M2?a=1&sigh=s1 [2,0,1]") and ok
    ok = Check("no pictures", Nu_Board("", 100) = invalid and Nu_Board("https://x|1#2", 100) = invalid, true) and ok

    ' The best quality there is
    play = { streamingData: { hlsManifestUrl: "https://m", adaptiveFormats: [{ qualityLabel: "720p60" }, { qualityLabel: "1080p" }, {}] } }
    play = ParseJson(FormatJson(play).Replace("streamingdata", "streamingData").Replace("hlsmanifesturl", "hlsManifestUrl").Replace("adaptiveformats", "adaptiveFormats").Replace("qualitylabel", "qualityLabel"))
    ok = Check("best quality", Nu_Playback(play).top, 1080) and ok

    ' "Not interested" is the entry that tells YouTube right away, not one that asks first
    asks = Wrap("listItemViewModel", { rendererContext: { commandContext: { onTap: { innertubeCommand: { openPopupAction: { popup: { feedbackEndpoint: { feedbackToken: "channel" } } } } } } } })
    says = Wrap("listItemViewModel", { rendererContext: { commandContext: { onTap: { innertubeCommand: { feedbackEndpoint: { feedbackToken: "video" } } } } } })
    ok = Check("not interested", NuA_Unwanted([asks, says]) + "/" + NuA_Unwanted([asks]) + "/" + NuA_Unwanted(invalid), "video//") and ok
    if ok then print "ALL PASSED"
end sub

function Wrap(name as string, value as object) as object
    out = {}
    out.SetModeCaseSensitive()
    out[name] = value
    return out
end function

function Mark(title as string, clock as string) as object
    return Wrap("macroMarkersListItemRenderer", { title: { simpleText: title }, timeDescription: { simpleText: clock } })
end function

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if got = want then return true
    print "FAILED "; name; ": got "; got; ", want "; want
    return false
end function
