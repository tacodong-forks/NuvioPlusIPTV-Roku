' Sports: turns ESPN's public summary of one game into the little the page shows.
' The rules are the Smart TV fork's. Every part is optional: what ESPN doesn't
' give, or gives in a shape we don't know, is left out. Betting odds never are read.
'
' Result: { state, status, a, b, heads, sections, hidden }. "a" is the side named
' first (home in soccer, away in American sports): { score, record, line }.
' Section: { title, kind, rows }, by kind:
'   plays    { t, who, text, score, mark }
'   stats    { label, a, b, x, y }        x and y: the values as numbers, or -1
'   leaders  { label, an, al, bn, bl }    name and numbers of each side's best
'   pairs    { a, b }
'   table    { n, team, v, mine } or { group }, and the section's heads
'   form     { team, r }
'   list     { label, text, extra }

function Sg_Url(league as string, id as string) as string
    return "https://site.api.espn.com/apis/site/v2/sports/" + league + "/summary?event=" + id
end function

function Sg_Obj(v as dynamic) as object
    if type(v) = "roAssociativeArray" then return v
    return {}
end function

' Only the objects of a list.
function Sg_Arr(v as dynamic) as object
    out = []
    if type(v) <> "roArray" and type(v) <> "roList" then return out
    for each x in v
        if type(x) = "roAssociativeArray" then out.Push(x)
    end for
    return out
end function

function Sg_First(v as dynamic) as object
    list = Sg_Arr(v)
    if list.Count() > 0 then return list[0]
    return {}
end function

' The first value that isn't empty.
function Sg_Text(o as object, keys as object) as string
    for each k in keys
        v = o[k]
        if type(v) <> "roAssociativeArray" and type(v) <> "roArray" and not IsBool(v)
            text = Str_Any(v).Trim()
            if text <> "" then return text
        end if
    end for
    return ""
end function

' "54.2%", "24:12", "4-11" -> a number for the bars, -1 if there is none.
function Sg_Num(text as string) as float
    found = Sp_Rx("^(\d+):(\d\d)$").Match(text)
    if found.Count() = 3 then return Val(found[1]) * 60 + Val(found[2])
    found = Sp_Rx("^\d+(\.\d+)?").Match(text.Replace(",", ""))
    if found.Count() = 0 then return -1
    return Val(found[0])
end function

function Sg_Join(parts as object, glue as string) as string
    out = ""
    for each p in parts
        if p <> ""
            if out <> "" then out = out + glue
            out = out + p
        end if
    end for
    return out
end function

sub Sg_Push(out as object, title as string, kind as string, rows as object, heads = invalid as dynamic, region = "" as string)
    if rows.Count() = 0 then return
    s = { title: title, kind: kind, rows: rows }
    if heads <> invalid then s.heads = heads
    if region <> "" then s.tab = region
    out.sections.Push(s)
end sub

function Sg_Parse(root as object, game as object, hide as boolean) as dynamic
    comp = Sg_First(Sg_Obj(root.header).competitions)
    c = { sport: game.sport, state: game.state, event: Mid(game.id, Len(game.lg) + 2) }
    out = { state: game.state, status: game.status, heads: [], sections: [], hidden: false }
    if type(comp.status) = "roAssociativeArray"
        c.state = Sp_StateOf(comp.status)
        out.state = c.state
        st = Sg_Obj(comp.status.type)
        out.status = ""
        if c.state = "live" or c.state = "post" then out.status = Str_Of(st.shortDetail)
        if c.state = "off" then out.status = Str_Of(st.description)
    end if
    for each co in Sg_Arr(comp.competitors)
        t = Sg_Obj(co.team)
        side = { id: Sg_Text(t, ["id"]), name: Sg_Text(t, ["shortDisplayName", "name", "displayName"]), full: Sg_Text(t, ["displayName", "name"]), abbr: Sg_Text(t, ["abbreviation"]), home: Str_Of(co.homeAway) = "home", raw: co }
        if side.home then c.home = side else c.away = side
    end for
    if c.home = invalid or c.away = invalid then return invalid
    c.homeFirst = Sp_HomeFirst(game.sport)
    if c.homeFirst
        c.a = c.home
        c.b = c.away
    else
        c.a = c.away
        c.b = c.home
    end if
    out.a = Sg_Side(c.a, c.state)
    out.b = Sg_Side(c.b, c.state)
    started = c.state = "live" or c.state = "post"
    if hide and started
        ' Nothing that tells how it's going: records, form and tables already count it.
        out.hidden = true
        out.status = ""
        out.a = { score: "", record: "", line: [], win: false }
        out.b = { score: "", record: "", line: [], win: false }
        Sg_Lineups(out, root, c)
        Sg_Info(out, root, game)
        return out
    end if
    if started
        Sg_Line(out, root, c)
        Sg_Plays(out, root, comp, c)
        Sg_Stars(out, comp, c)
        Sg_Leaders(out, root, c)
        Sg_Stats(out, root, c)
        Sg_Lineups(out, root, c)
        Sg_Form(out, root, c)
    else
        Sg_Form(out, root, c)
        if not hide then Sg_Meetings(out, root, c)
        Sg_Leaders(out, root, c)
        Sg_Lineups(out, root, c)
        Sg_Stats(out, root, c)
    end if
    Sg_Tables(out, root, c)
    Sg_Info(out, root, game)
    return out
end function

function Sg_Side(side as object, state as string) as object
    co = side.raw
    out = { score: "", record: "", line: [], win: Bool_Of(co.winner, false) }
    if state = "live" or state = "post"
        if type(co.score) = "roAssociativeArray" then out.score = Sg_Text(co.score, ["displayValue"]) else out.score = Sg_Text(co, ["score"])
    end if
    for each r in Sg_Arr(co.record)
        if Str_Of(r.type) = "total" then out.record = Sg_Text(r, ["displayValue", "summary"])
    end for
    ' Rugby gives the last results there ("WTLTW"); the form section has them.
    if not Sp_Rx("\d").IsMatch(out.record) then out.record = ""
    out.record = Sp_Rx(", 0 PTS$").Replace(out.record, "")
    rank = ToInt(co.rank, 0)
    if rank > 0 and rank < 26 then out.record = Sg_Join(["#" + rank.ToStr(), out.record], "  ·  ")
    return out
end function

' ---- the score by period ---------------------------------------------------

sub Sg_Line(out as object, root as object, c as object)
    sides = [out.a, out.b]
    raws = [c.a.raw, c.b.raw]
    n = 0
    for i = 0 to 1
        sum = 0
        plain = true
        for each part in Sg_Arr(raws[i].linescores)
            v = Sg_Text(part, ["displayValue", "value"])
            if v = "" then v = "0"
            if not Sp_Rx("^\d+$").IsMatch(v) then plain = false
            sum = sum + Val(v)
            sides[i].line.Push(v)
        end for
        count = sides[i].line.Count()
        if count > n then n = count
        ' ESPN's rugby leaves every half at 0: a table that doesn't add up is no use.
        if plain and count > 0 and Sp_Rx("^\d+$").IsMatch(sides[i].score) and sum <> Val(sides[i].score) then n = -100
    end for
    if n < 1
        out.a.line = []
        out.b.line = []
        return
    end if
    regular = ToInt(Sg_Obj(Sg_Obj(root.format).regulation).periods, 0)
    for i = 1 to n
        head = i.ToStr()
        if c.sport <> "BASEBALL" and regular > 0 and i > regular
            extra = i - regular
            if c.sport = "HOCKEY" and i = n and extra > 1 and Sp_Rx("SO").IsMatch(out.status)
                head = "SO"
            else if extra = 1
                head = "OT"
            else
                head = extra.ToStr() + "OT"
            end if
            if c.sport = "FOOTBALL" then head = "ET" + extra.ToStr()
        end if
        out.heads.Push(head)
    end for
    for i = 0 to 1
        while sides[i].line.Count() < n
            sides[i].line.Push("-")
        end while
        ' A long baseball game: the last innings, the total has the rest.
        while sides[i].line.Count() > 14
            sides[i].line.Shift()
        end while
    end for
    while out.heads.Count() > 14
        out.heads.Shift()
    end while
    if Sg_Text(raws[0], ["shootoutScore"]) <> "" and Sg_Text(raws[1], ["shootoutScore"]) <> ""
        out.heads.Push("P")
        for i = 0 to 1
            sides[i].line.Push(Sg_Text(raws[i], ["shootoutScore"]))
        end for
    end if
    if c.sport = "BASEBALL"
        extra = ["R", "H", "E"]
    else
        extra = ["T"]
    end if
    out.heads.Append(extra)
    for i = 0 to 1
        sides[i].line.Push(sides[i].score)
        if c.sport = "BASEBALL"
            sides[i].line.Push(Sg_Text(raws[i], ["hits"]))
            sides[i].line.Push(Sg_Text(raws[i], ["errors"]))
        end if
    end for
end sub

' ---- plays -----------------------------------------------------------------

function Sg_Period(per as object, regular as integer) as string
    n = ToInt(per.number, 0)
    half = LCase(Str_Of(per.type))
    if half = "top" then return "Top " + n.ToStr()
    if half = "bottom" then return "Bot " + n.ToStr()
    text = Sg_Text(per, ["displayValue"])
    if text <> "" then return Sp_Rx("\s*(Period|Quarter|Half|Inning)$", "i").Replace(text, "").Replace("Overtime", "OT")
    if n < 1 then return ""
    if regular > 0 and n > regular then return "OT"
    if n = 1 then return "1st"
    if n = 2 then return "2nd"
    if n = 3 then return "3rd"
    return n.ToStr() + "th"
end function

function Sg_Who(team as object, c as object) as string
    id = Sg_Text(team, ["id"])
    if id <> "" and id = c.a.id then return c.a.abbr
    if id <> "" and id = c.b.id then return c.b.abbr
    return Sg_Text(team, ["abbreviation"])
end function

function Sg_Play(p as object, c as object, regular as integer) as object
    clock = Sg_Text(Sg_Obj(p.clock), ["displayValue"])
    per = Sg_Period(Sg_Obj(p.period), regular)
    if c.sport = "BASEBALL" then clock = ""
    row = { t: Sg_Join([per, clock], " "), who: Sg_Who(Sg_Obj(p.team), c), text: Sg_Text(p, ["text", "shortText"]), score: "", mark: "" }
    if row.text = "" then row.text = Sg_Text(Sg_Obj(p.type), ["text"])
    away = Sg_Text(p, ["awayScore"])
    home = Sg_Text(p, ["homeScore"])
    if away <> "" and home <> ""
        if c.homeFirst then row.score = home + "-" + away else row.score = away + "-" + home
    end if
    return row
end function

' The newest first while it's on. A game with a very long list keeps the end of it.
function Sg_Tail(rows as object, many as integer, live as boolean) as object
    while rows.Count() > many
        rows.Shift()
    end while
    if live then rows.Reverse()
    return rows
end function

sub Sg_Plays(out as object, root as object, comp as object, c as object)
    live = c.state = "live"
    regular = ToInt(Sg_Obj(Sg_Obj(root.format).regulation).periods, 0)
    if c.homeFirst
        list = Sg_Arr(root.keyEvents)
        if list.Count() = 0 then list = Sg_Arr(comp.details)
        rows = Sg_Moments(list, c)
        if rows.Count() > 0
            Sg_Push(out, L("Momentos clave"), "plays", Sg_Tail(rows, 60, live))
            return
        end if
    end if
    if live or c.sport = "BASKETBALL"
        plays = Sg_Arr(root.plays)
        if plays.Count() = 0
            drives = Sg_Obj(root.drives)
            plays = Sg_Arr(Sg_Obj(drives.current).plays)
        end if
        recent = []
        last = ""
        for i = plays.Count() - 1 to 0 step -1
            if recent.Count() = 8 then exit for
            p = plays[i]
            ' Baseball lists every pitch: only how each turn at bat ended.
            pitch = c.sport = "BASEBALL" and Str_Of(p.summaryType) <> "S"
            text = Sg_Text(p, ["text"])
            if text <> "" and text <> last and not pitch
                last = text
                recent.Unshift(Sg_Play(p, c, regular))
            end if
        end for
        Sg_Push(out, L("Últimas jugadas"), "plays", Sg_Tail(recent, 8, live))
    end if
    if c.sport = "BASKETBALL" then return
    rows = []
    list = Sg_Arr(root.scoringPlays)
    marked = list.Count() > 0
    if not marked then list = Sg_Arr(root.plays)
    if list.Count() = 0 then list = Sg_Arr(comp.details)
    last = ""
    for each p in list
        if marked or Bool_Of(p.scoringPlay, false)
            row = Sg_Play(p, c, regular)
            ' Baseball repeats a run as the pitch and as the result: the score tells.
            if row.score = "" or row.score <> last then rows.Push(row)
            last = row.score
        end if
    end for
    Sg_Push(out, L("Jugadas de anotación"), "plays", Sg_Tail(rows, 40, live))
end sub

' Goals, cards and substitutions (soccer and rugby).
function Sg_Moments(list as object, c as object) as object
    rows = []
    off = invalid
    for each k in list
        kind = Sg_Obj(k.type)
        words = LCase(Sg_Text(kind, ["type"]) + " " + Sg_Text(kind, ["text"])).Replace("-", " ")
        people = []
        for each p in Sg_Arr(k.participants)
            people.Push(Sg_Text(Sg_Obj(p.athlete), ["displayName", "shortName"]))
        end for
        while people.Count() < 2
            people.Push("")
        end while
        text = Sg_Text(k, ["text"])
        row = { t: Sg_Text(Sg_Obj(k.clock), ["displayValue"]), who: Sg_Who(Sg_Obj(k.team), c), text: "", score: "", mark: "" }
        away = Sg_Text(k, ["awayScore"])
        home = Sg_Text(k, ["homeScore"])
        scored = Bool_Of(k.scoringPlay, false) or Sp_Rx("\b(goal|try|conversion|scored)\b").IsMatch(words)
        if Instr(1, words, "red card") > 0 or Instr(1, words, "second yellow") > 0
            row.mark = "red"
            row.text = Sg_Join([L("Tarjeta roja"), people[0]], "  ·  ")
        else if Instr(1, words, "yellow card") > 0
            row.mark = "yellow"
            row.text = Sg_Join([L("Tarjeta amarilla"), people[0]], "  ·  ")
        else if words.Trim() = "player substituted"
            off = { who: row.who, t: row.t, name: people[0] }
        else if Instr(1, words, "substitut") > 0
            row.mark = "sub"
            other = people[1]
            ' Rugby sends the one who leaves on his own line.
            if other = "" and off <> invalid and off.who = row.who and off.t = row.t then other = off.name
            off = invalid
            row.text = Sg_Join([L("Cambio"), people[0]], "  ·  ")
            if other <> "" then row.text = L("Entra {a}, sale {b}").Replace("{a}", people[0]).Replace("{b}", other)
        else if scored and not Sp_Rx("miss|saved|disallow|cancel|no goal|attempt").IsMatch(words)
            row.mark = "goal"
            what = L("Gol")
            assist = people[1]
            if c.sport = "RUGBY"
                what = Sg_Text(kind, ["text"])
                what = UCase(Left(what, 1)) + Mid(what, 2)
                assist = ""
            else if Instr(1, words, "own goal") > 0
                what = L("Gol en contra")
                assist = ""
            else if Instr(1, words, "penalty") > 0
                what = L("Gol de penal")
                assist = ""
            end if
            if assist <> "" then assist = L("Asistencia: {n}").Replace("{n}", assist)
            row.text = Sg_Join([what, people[0], assist], "  ·  ")
            if away <> "" and home <> ""
                row.score = home + "-" + away
            else
                found = Sp_Rx(" (\d+), [^,]*? (\d+)\.").Match(text)
                if found.Count() = 3 then row.score = found[1] + "-" + found[2]
            end if
        end if
        if row.text <> "" then rows.Push(row)
    end for
    return rows
end function

' ---- players ---------------------------------------------------------------

sub Sg_Stars(out as object, comp as object, c as object)
    rows = []
    for each f in Sg_Arr(Sg_Obj(comp.status).featuredAthletes)
        name = Sg_Text(Sg_Obj(f.athlete), ["displayName", "fullName", "shortName"])
        if name <> "" then rows.Push({ label: Sg_Text(f, ["displayName", "name"]), text: name, extra: Sg_Who(Sg_Obj(f.team), c) })
    end for
    Sg_Push(out, L("Figuras del partido"), "list", rows)
end sub

sub Sg_Leaders(out as object, root as object, c as object)
    best = [{}, {}]
    order = []
    names = {}
    for each t in Sg_Arr(root.leaders)
        i = Sg_Which(t, c)
        if i >= 0
            for each cat in Sg_Arr(t.leaders)
                top = Sg_First(cat.leaders)
                name = Sg_Text(Sg_Obj(top.athlete), ["displayName", "shortName"])
                key = Sg_Text(cat, ["name", "displayName"])
                if name <> "" and key <> "" and not best[i].DoesExist(key)
                    shown = Sg_Text(top, ["displayValue"])
                    main = Sg_Obj(top.mainStat)
                    if Instr(1, shown, "Matches") > 0 and Sg_Text(main, ["value"]) <> "" then shown = Sg_Text(main, ["value"])
                    ' "36" alone says little: "36 PTS".
                    if Sp_Rx("^[\d.,]+$").IsMatch(shown) and c.sport = "BASKETBALL" then shown = shown + " " + Sg_Text(main, ["label"])
                    best[i][key] = { name: name, text: shown.Trim() }
                    if not names.DoesExist(key)
                        order.Push(key)
                        names[key] = Sg_Text(cat, ["displayName", "shortDisplayName", "name"])
                    end if
                end if
            end for
        end if
    end for
    if order.Count() = 0 and c.sport = "BASEBALL" then Sg_Baseball(best, order, names, root, c)
    rows = []
    for each key in order
        if rows.Count() < 6
            row = { label: names[key], an: "", al: "", bn: "", bl: "" }
            if best[0].DoesExist(key)
                row.an = best[0][key].name
                row.al = best[0][key].text
            end if
            if best[1].DoesExist(key)
                row.bn = best[1][key].name
                row.bl = best[1][key].text
            end if
            rows.Push(row)
        end if
    end for
    Sg_Push(out, L("Jugadores destacados"), "leaders", rows)
end sub

' ESPN gives no leaders in baseball: the best bat and arm of each box score.
sub Sg_Baseball(best as object, order as object, names as object, root as object, c as object)
    for each t in Sg_Arr(Sg_Obj(root.boxscore).players)
        i = Sg_Which(t, c)
        if i >= 0
            for each g in Sg_Arr(t.statistics)
                key = Sg_Text(g, ["type", "name"])
                at = {}
                if type(g.labels) = "roArray"
                    for n = 0 to g.labels.Count() - 1
                        at[Str_Of(g.labels[n])] = n
                    end for
                end if
                top = -1
                for each a in Sg_Arr(g.athletes)
                    s = a.stats
                    if type(s) = "roArray" and s.Count() = at.Count() and at.Count() > 0
                        points = -1
                        shown = ""
                        if key = "batting" and at["H-AB"] <> invalid and at["HR"] <> invalid and at["RBI"] <> invalid and at["H"] <> invalid
                            hr = ToInt(s[at["HR"]], 0)
                            rbi = ToInt(s[at["RBI"]], 0)
                            points = ToInt(s[at["H"]], 0) * 2 + hr * 4 + rbi
                            shown = Str_Any(s[at["H-AB"]])
                            if hr > 0 then shown = shown + ", " + hr.ToStr() + " HR"
                            if rbi > 0 then shown = shown + ", " + rbi.ToStr() + " RBI"
                        else if key = "pitching" and at["IP"] <> invalid and at["ER"] <> invalid and at["K"] <> invalid
                            points = Sg_Num(Str_Any(s[at["IP"]]))
                            shown = Str_Any(s[at["IP"]]) + " IP, " + Str_Any(s[at["K"]]) + " K, " + Str_Any(s[at["ER"]]) + " ER"
                        end if
                        if points > top
                            top = points
                            best[i][key] = { name: Sg_Text(Sg_Obj(a.athlete), ["displayName", "shortName"]), text: shown }
                        end if
                    end if
                end for
                if top >= 0 and not names.DoesExist(key)
                    names[key] = UCase(Left(key, 1)) + Mid(key, 2)
                    order.Push(key)
                end if
            end for
        end if
    end for
end sub

' 0 for the side shown first, 1 for the other, -1 for neither.
function Sg_Which(t as object, c as object) as integer
    id = Sg_Text(Sg_Obj(t.team), ["id"])
    if id <> "" and id = c.a.id then return 0
    if id <> "" and id = c.b.id then return 1
    return -1
end function

sub Sg_Lineups(out as object, root as object, c as object)
    if c.sport <> "FOOTBALL" and c.sport <> "RUGBY" then return
    sides = [[], []]
    shape = ["", ""]
    for each r in Sg_Arr(root.rosters)
        i = Sg_Which(r, c)
        if i >= 0
            shape[i] = Sg_Text(r, ["formation"])
            for each p in Sg_Arr(r.roster)
                name = Sg_Text(Sg_Obj(p.athlete), ["displayName", "shortName"])
                if Bool_Of(p.starter, false) and name <> "" then sides[i].Push(Sg_Join([Sg_Text(p, ["jersey"]), name], "  "))
            end for
        end if
    end for
    n = sides[0].Count()
    if n < 5 or sides[1].Count() < 5 then return
    if sides[1].Count() > n then n = sides[1].Count()
    rows = []
    if shape[0] <> "" and shape[1] <> "" then rows.Push({ a: shape[0], b: shape[1], strong: true })
    for i = 0 to n - 1
        rows.Push({ a: Str_Of(sides[0][i]), b: Str_Of(sides[1][i]) })
    end for
    Sg_Push(out, L("Alineaciones"), "pairs", rows)
end sub

' ---- team stats ------------------------------------------------------------

function Sg_Wanted(sport as string) as object
    if sport = "AMERICAN_FOOTBALL" then return ["totalYards", "netPassingYards", "rushingYards", "firstDowns", "thirdDownEff", "turnovers", "totalPenaltiesYards", "possessionTime"]
    if sport = "FOOTBALL" then return ["possessionPct", "totalShots", "shotsOnTarget", "wonCorners", "foulsCommitted", "offsides", "saves", "yellowCards", "redCards"]
    if sport = "BASKETBALL" then return ["fieldGoalPct", "threePointFieldGoalPct", "freeThrowPct", "totalRebounds", "assists", "steals", "blocks", "turnovers", "pointsInPaint"]
    if sport = "HOCKEY" then return ["shotsTotal", "powerPlayGoals", "powerPlayOpportunities", "faceoffPercent", "hits", "blockedShots", "takeaways", "giveaways", "penaltyMinutes"]
    if sport = "BASEBALL" then return ["homeRuns", "RBIs", "strikeouts", "walks", "stolenBases", "runnersLeftOnBase", "doublePlays"]
    return []
end function

sub Sg_Stats(out as object, root as object, c as object)
    sides = [invalid, invalid]
    for each t in Sg_Arr(Sg_Obj(root.boxscore).teams)
        i = Sg_Which(t, c)
        if i >= 0
            sides[i] = { order: [], has: {} }
            for each s in Sg_Arr(t.statistics)
                if type(s.stats) = "roArray"
                    ' Baseball groups them: batting first, then pitching and fielding.
                    for each x in Sg_Arr(s.stats)
                        Sg_AddStat(sides[i], x)
                    end for
                else
                    Sg_AddStat(sides[i], s)
                end if
            end for
        end if
    end for
    if sides[0] = invalid or sides[1] = invalid then return
    keys = []
    used = {}
    for each k in Sg_Wanted(c.sport)
        if sides[0].has.DoesExist(k) and sides[1].has.DoesExist(k)
            keys.Push(k)
            used[k] = true
        end if
    end for
    ' Before the game ESPN gives the season's averages under other names.
    if keys.Count() < 4
        for each k in sides[0].order
            if keys.Count() < 8 and not used.DoesExist(k) and sides[1].has.DoesExist(k) and k <> "streak"
                keys.Push(k)
                used[k] = true
            end if
        end for
    end if
    rows = []
    for each k in keys
        a = sides[0].has[k]
        b = sides[1].has[k]
        row = { label: a.label, a: a.value, b: b.value, x: Sg_Num(a.value), y: Sg_Num(b.value) }
        if k = "possessionPct" or k = "fieldGoalPct" or k = "threePointFieldGoalPct" or k = "freeThrowPct" or k = "faceoffPercent" or k = "powerPlayPct" or k = "penaltyKillPct"
            row.a = row.a.Replace("%", "") + "%"
            row.b = row.b.Replace("%", "") + "%"
        end if
        if c.sport = "FOOTBALL" and row.label = UCase(row.label) then row.label = Left(row.label, 1) + LCase(Mid(row.label, 2))
        rows.Push(row)
    end for
    title = L("Estadísticas")
    if c.state <> "live" and c.state <> "post" then title = L("Esta temporada")
    Sg_Push(out, title, "stats", rows)
end sub

sub Sg_AddStat(side as object, s as object)
    name = Sg_Text(s, ["name"])
    value = Sg_Text(s, ["displayValue"])
    if name = "" or value = "" or side.has.DoesExist(name) then return
    side.order.Push(name)
    side.has[name] = { label: Sg_Text(s, ["label", "displayName", "name"]), value: value }
end sub

' ---- form, meetings, tables, place -----------------------------------------

sub Sg_Form(out as object, root as object, c as object)
    found = [[], []]
    for each t in Sg_Arr(root.lastFiveGames)
        i = Sg_Which(t, c)
        if i >= 0
            for each e in Sg_Arr(t.events)
                r = UCase(Left(Sg_Text(e, ["gameResult"]), 1))
                if r <> "" and found[i].Count() < 5 then found[i].Unshift(r)
            end for
        end if
    end for
    rows = []
    if found[0].Count() > 0 then rows.Push({ team: c.a.full, r: found[0] })
    if found[1].Count() > 0 then rows.Push({ team: c.b.full, r: found[1] })
    Sg_Push(out, L("Últimos partidos"), "form", rows)
end sub

sub Sg_Meetings(out as object, root as object, c as object)
    rows = []
    series = Sg_First(root.seasonseries)
    for each s in Sg_Arr(root.seasonseries)
        if Str_Of(s.type) = "season" or Str_Of(s.type) = "head-to-head" then series = s
    end for
    for each e in Sg_Arr(series.events)
        if rows.Count() < 4 and Sg_Text(e, ["id"]) <> c.event and Str_Of(e.status) = "post"
            home = { name: "", score: "" }
            away = { name: "", score: "" }
            for each co in Sg_Arr(e.competitors)
                side = { name: Sg_Text(Sg_Obj(co.team), ["displayName", "abbreviation"]), score: Sg_Text(co, ["score"]) }
                if Str_Of(co.homeAway) = "home" then home = side else away = side
            end for
            Sg_Meeting(rows, Sg_Text(e, ["date"]), home, away, c)
        end if
    end for
    if rows.Count() = 0
        t = Sg_First(root.headToHeadGames)
        me = Sg_Text(Sg_Obj(t.team), ["id"])
        for each e in Sg_Arr(t.events)
            if rows.Count() < 4 and Sg_Text(e, ["id"]) <> c.event
                mine = Sg_Text(Sg_Obj(t.team), ["displayName"])
                other = Sg_Text(Sg_Obj(e.opponent), ["displayName"])
                home = { name: other, score: Sg_Text(e, ["homeTeamScore"]) }
                away = { name: mine, score: Sg_Text(e, ["awayTeamScore"]) }
                if Sg_Text(e, ["homeTeamId"]) = me
                    home.name = mine
                    away.name = other
                end if
                Sg_Meeting(rows, Sg_Text(e, ["gameDate"]), home, away, c)
            end if
        end for
    end if
    if rows.Count() > 0
        note = Sg_Text(series, ["summary"])
        if note <> "" then rows.Unshift({ label: "", text: note, extra: "" })
    end if
    Sg_Push(out, L("Enfrentamientos"), "list", rows, invalid, "form")
end sub

sub Sg_Meeting(rows as object, day as string, home as object, away as object, c as object)
    if home.name = "" or away.name = "" or home.score = "" or away.score = "" then return
    first = away
    second = home
    if c.homeFirst
        first = home
        second = away
    end if
    rows.Push({ label: Fmt_Date(Left(day, 10)), text: first.name + " - " + second.name, extra: first.score + "-" + second.score })
end sub

function Sg_Stat(entry as object, names as object) as string
    for each n in names
        for each s in Sg_Arr(entry.stats)
            if Str_Of(s.name) = n or Str_Of(s.type) = n then return Sg_Text(s, ["displayValue"])
        end for
    end for
    return ""
end function

sub Sg_Tables(out as object, root as object, c as object)
    st = Sg_Obj(root.standings)
    groups = Sg_Arr(st.groups)
    if groups.Count() = 0 then groups = Sg_Arr(st.children)
    mine = []
    for each g in groups
        g.list = Sg_Arr(Sg_Obj(g.standings).entries)
        hit = false
        for each en in g.list
            id = Sg_Text(en, ["id"])
            if id = "" then id = Sg_Text(Sg_Obj(en.team), ["id"])
            en.mine = id <> "" and (id = c.a.id or id = c.b.id)
            if en.mine then hit = true
        end for
        if hit and mine.Count() < 2 then mine.Push(g)
    end for
    limit = 8
    if mine.Count() > 1 then limit = 6
    for each g in mine
        Sg_Table(out, g, limit)
    end for
end sub

sub Sg_Table(out as object, g as object, limit as integer)
    sample = g.list[0]
    ' Heading and where to find it
    if Sg_Stat(sample, ["points"]) <> "" and Sg_Stat(sample, ["gamesPlayed"]) <> ""
        cols = [["P", ["gamesPlayed"]], ["W", ["wins", "gamesWon"]], ["D", ["ties", "gamesDrawn"]], ["L", ["losses", "gamesLost"]], ["GD", ["pointDifferential", "differential", "pointsDifference"]], ["Pts", ["points"]]]
    else if Sg_Stat(sample, ["points"]) <> ""
        cols = [["W", ["wins"]], ["L", ["losses"]], ["OTL", ["otLosses"]], ["Pts", ["points"]]]
    else if Sg_Stat(sample, ["wins"]) <> ""
        cols = [["W", ["wins"]], ["L", ["losses"]], ["T", ["ties"]], ["PCT", ["winPercent", "leagueWinPercent"]], ["GB", ["gamesBehind"]]]
    else
        cols = [["W-L", ["overall", "total"]], ["Conf", ["vsconf"]]]
    end if
    heads = []
    used = []
    for each col in cols
        any = false
        for each en in g.list
            v = Sg_Stat(en, col[1])
            if v <> "" and not (col[0] = "T" and v = "0") then any = true
        end for
        if any
            heads.Push(col[0])
            used.Push(col[1])
        end if
    end for
    if heads.Count() = 0 then return
    ' A small group whole; of a big one, the top three and those around the teams.
    keep = {}
    for i = 0 to g.list.Count() - 1
        if g.list.Count() <= limit or i < 3 then keep[i.ToStr()] = true
        if g.list[i].mine
            for j = i - 1 to i + 1
                keep[j.ToStr()] = true
            end for
        end if
    end for
    rows = []
    for i = 0 to g.list.Count() - 1
        if keep.DoesExist(i.ToStr())
            en = g.list[i]
            row = { n: Sg_Stat(en, ["rank", "position"]), team: "", v: [], mine: en.mine }
            if row.n = "" or row.n = "0" then row.n = (i + 1).ToStr()
            if type(en.team) = "roAssociativeArray" then row.team = Sg_Text(en.team, ["displayName", "name"]) else row.team = Str_Of(en.team)
            for each names in used
                row.v.Push(Sg_Stat(en, names))
            end for
            rows.Push(row)
        end if
    end for
    title = Sg_Text(g, ["header", "name"])
    if title = "" then title = L("Posiciones")
    Sg_Push(out, title, "table", rows, heads)
end sub

sub Sg_Info(out as object, root as object, game as object)
    rows = []
    gi = Sg_Obj(root.gameInfo)
    venue = Sg_Obj(gi.venue)
    name = Sg_Text(venue, ["fullName", "displayName"])
    place = Sg_Obj(venue.address)
    if name <> "" then rows.Push({ label: L("Estadio"), text: name, extra: "" })
    where = Sg_Join([Sg_Text(place, ["city"]), Sg_Text(place, ["state"]), Sg_Text(place, ["country"])], ", ")
    if where <> "" then rows.Push({ label: L("Lugar"), text: where, extra: "" })
    people = ToInt(gi.attendance, 0)
    if people > 0
        text = people.ToStr()
        if people > 999 then text = Left(text, Len(text) - 3) + " " + Right(text, 3)
        rows.Push({ label: L("Asistencia"), text: text, extra: "" })
    end if
    for each o in Sg_Arr(gi.officials)
        if LCase(Sg_Text(Sg_Obj(o.position), ["name"])) = "referee"
            rows.Push({ label: L("Árbitro"), text: Sg_Text(o, ["displayName", "fullName"]), extra: "" })
            exit for
        end if
    end for
    if game.tv.Count() > 0
        text = ""
        for i = 0 to game.tv.Count() - 1
            if i < 4 then text = Sg_Join([text, game.tv[i]], ", ")
        end for
        rows.Push({ label: "TV", text: text, extra: "" })
    end if
    Sg_Push(out, L("Información"), "list", rows, invalid, "info")
end sub

' ---- events without two teams ----------------------------------------------

' A race, a golf or tennis tournament or a fight card, from the scoreboard.
function Sg_Event(raw as object, game as object, hide as boolean) as object
    out = { state: game.state, status: game.status, heads: [], sections: [], hidden: hide and (game.state = "live" or game.state = "post") }
    comps = Sg_Arr(raw.competitions)
    for each g in Sg_Arr(raw.groupings)
        comps.Append(Sg_Arr(g.competitions))
    end for
    if game.sport = "FIGHTING" or game.sport = "TENNIS"
        Sg_Bouts(out, comps, game, hide)
    else if not out.hidden and game.state <> "off"
        Sg_Order(out, comps)
    end if
    rows = []
    for each c in comps
        name = Sg_Text(Sg_Obj(c.venue), ["fullName"])
        if name <> "" and rows.Count() = 0 then rows.Push({ label: L("Lugar"), text: name, extra: "" })
    end for
    Sg_Push(out, L("Información"), "list", rows, invalid, "info")
    return out
end function

function Sg_Name(co as object) as string
    name = Sg_Text(Sg_Obj(co.athlete), ["displayName", "shortName", "fullName"])
    if name <> "" then return name
    return Sg_Text(Sg_Obj(co.team), ["displayName", "name"])
end function

sub Sg_Bouts(out as object, comps as object, game as object, hide as boolean)
    lists = { live: [], post: [], pre: [], off: [] }
    for each c in comps
        two = Sg_Arr(c.competitors)
        if two.Count() = 2 and Sg_Name(two[0]) <> "" and Sg_Name(two[1]) <> ""
            state = Sp_StateOf(c.status)
            row = { label: Sg_Text(Sg_Obj(c.round), ["displayName"]), text: Sg_Name(two[0]) + " - " + Sg_Name(two[1]), extra: "" }
            if row.label = "" then row.label = Sg_Text(Sg_Obj(c.type), ["abbreviation", "text"])
            if state = "live" then row.label = L("EN VIVO")
            if not hide and (state = "post" or state = "live")
                w = 0
                if Bool_Of(two[1].winner, false) then w = 1
                if Bool_Of(two[w].winner, false) then row.text = Sg_Name(two[w]) + " def. " + Sg_Name(two[1 - w])
                x = Sg_Arr(two[w].linescores)
                y = Sg_Arr(two[1 - w].linescores)
                for i = 0 to x.Count() - 1
                    if game.sport = "TENNIS" and i < y.Count() then row.extra = Sg_Join([row.extra, Int(Val(Sg_Text(x[i], ["value"]))).ToStr() + "-" + Int(Val(Sg_Text(y[i], ["value"]))).ToStr()], " ")
                end for
            else if state = "pre"
                at = Sp_IsoTime(Str_Of(c.date))
                if at > 0
                    d = CreateObject("roDateTime")
                    d.FromSeconds(at)
                    d.ToLocalTime()
                    row.extra = Fmt_Clock(d)
                end if
            end if
            lists[state].Push(row)
        end if
    end for
    ' The main event is the last one; of a tournament, the latest results.
    lists.post.Reverse()
    if game.sport = "FIGHTING" then lists.pre.Reverse()
    rows = []
    for each list in [lists.live, lists.pre, lists.post]
        for i = 0 to list.Count() - 1
            if i < 14 and rows.Count() < 30 then rows.Push(list[i])
        end for
    end for
    title = L("Cartelera")
    if game.sport = "TENNIS" then title = L("Partidos")
    Sg_Push(out, title, "list", rows)
end sub

' The finishing or running order: of the race itself once it has started,
' otherwise of the last session.
sub Sg_Order(out as object, comps as object)
    chosen = invalid
    for each c in comps
        state = Sp_StateOf(c.status)
        if (state = "live" or state = "post") and Sg_Arr(c.competitors).Count() >= 3 then chosen = c
    end for
    if chosen = invalid then return
    rows = []
    for each co in Sg_Arr(chosen.competitors)
        name = Sg_Name(co)
        n = ToInt(co.order, 0)
        score = ""
        if type(co.score) = "roAssociativeArray" then score = Sg_Text(co.score, ["displayValue"]) else score = Sg_Text(co, ["score"])
        if score = "0" or score = "-" then score = ""
        if name <> "" and n > 0 and n <= 30 then rows.Push({ n: n, label: n.ToStr(), text: name, extra: score })
    end for
    rows.SortBy("n")
    title = L("Posiciones")
    label = Sg_Text(Sg_Obj(chosen.type), ["text", "abbreviation"])
    if comps.Count() > 1 and label <> "" then title = title + "  ·  " + label
    Sg_Push(out, title, "list", rows)
end sub
