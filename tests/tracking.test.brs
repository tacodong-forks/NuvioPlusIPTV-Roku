' uses: components/Util.brs components/I18n.brs components/TrackTokens.brs components/Track.brs
sub Main()
    m.sent = []
    m.answers = []
    m.saved = { traktToken: "old", traktRefresh: "r1", traktExpires: 0, traktUser: "me", simklToken: "s1", simklRefresh: "sr1", simklExpires: 0, simklUser: "me" }
    ok = true

    ' No secret: the field stays out, and the app's own return address is used.
    body = Trakt_Body({ secret: "" }, { code: "x" })
    ok = Check("no secret", FormatJson(body), FormatJson({ client_id: "id", code: "x" })) and ok
    ok = Check("secret", Trakt_Body({ secret: "abc" }, {}).client_secret, "abc") and ok

    ' A refused call renews the key once and is sent again.
    m.answers = [{ code: 401 }, { code: 200, json: { access_token: "new", refresh_token: "r2", expires_in: 3600 } }, { code: 200, json: [] }]
    r = Trakt_Send("POST", "/scrobble/stop", Copy(m.saved), {})
    ok = Check("sent again", r.code.ToStr() + " " + m.sent.Join(","), "200 /scrobble/stop,/oauth/token,/scrobble/stop") and ok
    ok = Check("both keys kept", m.saved.traktToken + m.saved.traktRefresh, "newr2") and ok

    ' Another task renewed it already: no second renewal.
    m.sent = []
    m.answers = [{ code: 401 }, { code: 200, json: [] }]
    stale = Copy(m.saved)
    stale.traktToken = "old"
    Trakt_Get("/sync/playback", stale)
    ok = Check("adopted", stale.traktToken + " " + m.sent.Join(","), "new /sync/playback,/sync/playback") and ok

    ' A key about to end is renewed first. No answer keeps the sign-in; a refusal ends it.
    m.sent = []
    m.saved.simklExpires = Tok_Now() + 60
    m.answers = [{ code: 0 }, { code: 200, json: {} }]
    Simkl_Get("/sync/playback", Copy(m.saved))
    ok = Check("early", m.sent.Join(",") + " " + m.saved.simklToken, "/oauth2/token,/sync/playback s1") and ok
    m.answers = [{ code: 400, json: { error: "invalid_grant" } }, { code: 401 }]
    Simkl_Get("/sync/playback", Copy(m.saved))
    ok = Check("over", m.saved.simklToken, "") and ok

    ok = Check("trakt poll", Trakt_PollState(200) + Trakt_PollState(400) + Trakt_PollState(429) + Trakt_PollState(418) + Trakt_PollState(0), "approvedpendingslowfailedpending") and ok
    ok = Check("simkl poll", Simkl_PollState(400, { error: "authorization_pending" }) + Simkl_PollState(400, { error: "slow_down" }) + Simkl_PollState(400, { error: "expired_token" }) + Simkl_PollState(503, invalid), "pendingslowfailedpending") and ok

    ' Simkl's lists.
    rows = Simkl_Rows({ movies: { movies: [{ status: "plantowatch", movie: { title: "A", ids: { imdb: "tt1" } } }, { status: "completed", movie: { title: "B", ids: { tmdb: "5" } } }] }, shows: { shows: [{ status: "watching", show: { title: "C", ids: { imdb: "tt3" } } }] }, anime: invalid })
    told = []
    for each row in rows
        told.Push(row.key + "=" + row.items[0].id + row.items[0].kind)
    end for
    ok = Check("rows", told.Join(","), "watchlist=tt1movie,simkl:watching=tt3series,simkl:completed=tmdb:5movie") and ok
    ok = Check("empty", Simkl_Rows({}).Count().ToStr(), "1") and ok

    ' Marks one service missed go again only to that one, and a mark made meanwhile stays.
    a = { op: "add", id: "tt1" }
    b = { op: "add", id: "tt2" }
    left = Track_OpsLeft([a], [a, b], ["simkl"])
    ok = Check("left", left.Count().ToStr() + left[0].only[0] + left[1].id, "2simkltt2") and ok
    ok = Check("only", Track_OpFor(left[0], "trakt").ToStr() + Track_OpFor(left[0], "simkl").ToStr() + Track_OpFor(b, "trakt").ToStr(), "falsetruetrue") and ok
    ok = Check("another task sent it", Track_OpsLeft([a], [b], []).Count().ToStr(), "1") and ok

    ok = Check("window", Track_Cutoff(0, 1000).ToStr() + Track_Cutoff(1, 86401).ToStr(), "01") and ok
    ok = Check("threshold", Track_Threshold(50).ToStr() + Track_Threshold(invalid).ToStr() + Track_Threshold(93).ToStr(), "808093") and ok
    if ok then print "ALL PASSED"
end sub

function Copy(s as object) as object
    out = {}
    out.Append(s)
    return out
end function

function Http_Request(method as string, url as string, headers as object, body as dynamic, timeoutMs as integer) as object
    path = url.Split(".com")[url.Split(".com").Count() - 1].Split(".tv")
    m.sent.Push(path[path.Count() - 1].Split("?")[0])
    r = m.answers.Shift()
    if r.json = invalid then r.json = invalid
    return r
end function

function St_ActiveProfile() as object
    return { id: "p1" }
end function

function St_IntegrationsFor(pid as string) as object
    return Copy(m.saved)
end function

sub St_SaveIntegrationsFor(pid as string, s as object)
    m.saved = Copy(s)
end sub

function Key_TraktId(integ as object) as string
    return "id"
end function

function Key_TraktSecret(integ as object) as string
    return Str_Of(integ.secret)
end function

function Key_SimklId(integ as object) as string
    return "sid"
end function

function Config_TraktRedirect() as string
    return ""
end function

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if got = want then return true
    print "FAILED "; name; ": "; got; " instead of "; want
    return false
end function
