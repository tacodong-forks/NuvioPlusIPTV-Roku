' Sports that ESPN's scoreboards leave out, from public sources without a key:
'   tsdb     boxing and wrestling, the event file our other apps use
'   cricket  test matches, ODIs and T20Is, from ESPN's cricket panel
'   milb     minor league baseball, from MLB
' Each answer is turned into the shape of an ESPN scoreboard, so the rest of the
' app doesn't have to know. The leagues are in data/sports-more.json.

function Smore_Feed(league as string) as string
    lg = Sp_League(league)
    if lg = invalid then return ""
    return Str_Of(lg.feed)
end function

' Leagues without a summary at ESPN.
function Smore_Own(league as string) as boolean
    feed = Smore_Feed(league)
    return feed = "tsdb" or feed = "milb"
end function

' ESPN finds a cricket match by its number under any competition.
function Smore_Path(league as string) as string
    if league = "cricket/panel" then return "cricket/8048"
    return league
end function

function Smore_Urls(lg as object, dayStart as integer) as object
    feed = Str_Of(lg.feed)
    if feed = "" then return Sp_Urls(lg, dayStart)
    if feed = "tsdb" then return ["https://raw.githubusercontent.com/homelessbrian/nuvio-data/main/wrestling.json"]
    first = Sp_EasternDay(dayStart)
    last = Sp_EasternDay(dayStart + 86399)
    if feed = "milb"
        return ["https://statsapi.mlb.com/api/v1/schedule?sportId=" + Mid(lg.id, 6) + "&startDate=" + Smore_Dash(first) + "&endDate=" + Smore_Dash(last) + "&hydrate=team,venue,linescore,broadcasts(all)"]
    end if
    out = []
    for each day in [first, last]
        if out.Count() = 0 or day <> first then out.Push("https://site.web.api.espn.com/apis/site/v2/sports/cricket/scorepanel?dates=" + day)
    end for
    return out
end function

function Smore_Dash(day as string) as string
    return Left(day, 4) + "-" + Mid(day, 5, 2) + "-" + Mid(day, 7, 2)
end function

function Smore_List(v as dynamic) as object
    out = []
    if type(v) <> "roArray" then return out
    for each x in v
        if type(x) = "roAssociativeArray" then out.Push(x)
    end for
    return out
end function

function Smore_Obj(v as dynamic) as object
    if type(v) = "roAssociativeArray" then return v
    return {}
end function

' body: what the address of Smore_Urls answered. invalid if it isn't that.
function Smore_Body(lg as object, body as dynamic, dayStart as integer, now as integer) as dynamic
    feed = Str_Of(lg.feed)
    if feed = "" or type(body) <> "roAssociativeArray" then return body
    if feed = "tsdb" then return Smore_Named(lg, body, now)
    if feed = "milb" then return Smore_Milb(body)
    return Smore_Cricket(body, dayStart, now)
end function

' ---- boxing and wrestling ----------------------------------------------------

function Smore_Named(lg as object, body as object, now as integer) as dynamic
    if type(body.events) <> "roArray" then return invalid
    want = Mid(lg.id, 7)
    out = []
    for each e in Smore_List(body.events)
        key = Str_Of(e.league)
        if key <> "wwe" and key <> "aew" and key <> "boxing" then key = "wrestling"
        name = Str_Any(e.name).Trim()
        at = Sp_IsoTime(Str_Of(e.start))
        if key = want and name <> "" and at > 0
            if want <> "boxing" then name = Sp_Rx("\s*[-:]\s*(?:jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*\s+\d{1,2}(?:st|nd|rd|th)?,?\s+\d{4}\s*$", "i").Replace(name, "").Trim()
            places = []
            for each part in [Str_Of(e.venue), Str_Of(e.city)]
                if part.Trim() <> "" then places.Push(part.Trim())
            end for
            place = places.Join("  ·  ")
            timed = Bool_Of(e.hasTime, true)
            endAt = at + lg.minutes * 60
            note = place
            if not timed
                ' Only the day is known: noon here, which keeps it on that day.
                at = Smore_Noon(at)
                endAt = at + 64800
                note = L("Hora por confirmar")
            end if
            ' Nobody keeps the score of these: the clock says how it stands.
            state = "pre"
            if now >= endAt
                state = "post"
            else if now >= at and timed
                state = "in"
            end if
            id = Str_Any(e.id)
            if id = "" then id = Sp_Norm(name).Trim().Replace(" ", "-") + "-" + at.ToStr()
            comp = { venue: { fullName: place } }
            if note <> "" then comp.notes = [{ headline: note }]
            out.Push({ id: id, date: Smore_Iso(at), name: name, status: { type: { state: state, name: "", shortDetail: "", description: "" } }, competitions: [comp] })
        end if
    end for
    return { events: out }
end function

function Smore_Iso(t as integer) as string
    d = CreateObject("roDateTime")
    d.FromSeconds(t)
    return d.ToISOString()
end function

' Noon on this Roku of the day a UTC midnight stands for.
function Smore_Noon(t as integer) as integer
    d = CreateObject("roDateTime")
    noon = t + 43200
    d.FromSeconds(noon)
    d.ToLocalTime()
    return noon + noon - d.AsSeconds()
end function

' ---- cricket -----------------------------------------------------------------

function Smore_Cricket(body as object, dayStart as integer, now as integer) as dynamic
    if type(body.scores) <> "roArray" then return invalid
    out = []
    for each block in Smore_List(body.scores)
        for each e in Smore_List(block.events)
            comp = invalid
            comps = Smore_List(e.competitions)
            if comps.Count() > 0 then comp = comps[0]
            if comp <> invalid and Sp_Rx("^(Test|ODI|T20I)$").IsMatch(Str_Of(Smore_Obj(comp.class).generalClassCard))
                ' Short names here are three letters: "SA" says less than "South Africa".
                for each c in Smore_List(comp.competitors)
                    t = Smore_Obj(c.team)
                    if Len(Str_Of(t.shortDisplayName)) <= 4 and Str_Of(t.displayName) <> "" then t["shortDisplayName"] = Str_Of(t.displayName)
                end for
                ' A test lasts days. Its channels are looked for at today's play.
                at = Sp_IsoTime(Str_Of(e.date))
                if Sp_StateOf(e.status) = "live" and at > 0 and at < dayStart and now >= dayStart and now < dayStart + 86400
                    at = at + Int((now - at) / 86400) * 86400
                    if at < dayStart then at = at + 86400
                    e.date = Smore_Iso(at)
                end if
                out.Push(e)
            end if
        end for
    end for
    return { events: out }
end function

' ---- minor league baseball ---------------------------------------------------

function Smore_Milb(body as object) as dynamic
    if type(body.dates) <> "roArray" then return invalid
    out = []
    for each day in Smore_List(body.dates)
        for each g in Smore_List(day.games)
            detail = Str_Of(Smore_Obj(g.status).detailedState)
            kind = Str_Of(Smore_Obj(g.status).abstractGameState)
            line = Smore_Obj(g.linescore)
            st = { state: "pre", name: "", description: detail, shortDetail: "" }
            if Sp_Rx("postponed|cancell?ed|suspended", "i").IsMatch(detail)
                st.name = "STATUS_POSTPONED"
            else if kind = "Final"
                st.state = "post"
                st.shortDetail = "Final"
            else if kind = "Live"
                st.state = "in"
                st.shortDetail = (Str_Of(line.inningState) + " " + Str_Of(line.currentInningOrdinal)).Trim()
            end if
            sides = []
            for each where in ["home", "away"]
                s = Smore_Obj(Smore_Obj(g.teams)[where])
                t = Smore_Obj(s.team)
                if Str_Any(t.name) <> ""
                    short = Str_Of(t.teamName)
                    if short = "" then short = t.name
                    side = { homeAway: where, winner: Bool_Of(s.isWinner, false), score: Str_Any(s.score), linescores: [], team: { id: Str_Any(t.id), displayName: t.name, shortDisplayName: short, abbreviation: Str_Of(t.abbreviation), location: Str_Of(t.locationName), logo: "" } }
                    if st.state <> "pre"
                        for each inning in Smore_List(line.innings)
                            runs = Str_Any(Smore_Obj(inning[where]).runs)
                            if runs = "" then runs = "-"
                            side.linescores.Push({ displayValue: runs })
                        end for
                    end if
                    sides.Push(side)
                end if
            end for
            names = []
            for each b in Smore_List(g.broadcasts)
                if LCase(Str_Of(b.type)) = "tv" or Str_Of(b.type) = "" then names.Push(Str_Of(b.name))
            end for
            if sides.Count() = 2 and Str_Any(g.gamePk) <> ""
                out.Push({ id: Str_Any(g.gamePk), date: Str_Of(g.gameDate), name: sides[1].team.displayName + " at " + sides[0].team.displayName, status: { type: st }, competitions: [{ status: { type: st }, competitors: sides, broadcasts: [{ names: names }], venue: { fullName: Str_Of(Smore_Obj(g.venue).name) } }] })
            end if
        end for
    end for
    return { events: out }
end function

' ---- rugby -------------------------------------------------------------------

' ESPN's rugby clock often stands still. When it is a quarter of an hour behind,
' the half is told by the time since the kick-off.
function Smore_Rugby(events as object, now as integer) as object
    for each ev in events
        if ev.sport = "RUGBY" and ev.state = "live" and ev.home <> invalid
            f = Sp_Rx("^(\d{1,3})'").Match(ev.status)
            gone = Int((now - ev.a) / 60)
            if f.Count() > 1 and gone - f[1].ToInt() >= 15
                if gone < 42
                    ev.status = L("1.er tiempo")
                else if gone < 54
                    ev.status = L("Descanso")
                else
                    ev.status = L("2.º tiempo")
                end if
            end if
        end if
    end for
    return events
end function
