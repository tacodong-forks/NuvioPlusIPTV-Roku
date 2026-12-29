' The teams, leagues and names someone follows, saved per profile. The rules are
' the Smart TV fork's: ESPN uses the same team ids in every soccer competition,
' so a club followed in its league is also found in its cups.
'   teams: [{ lg, id, name, abbr, color, logo }]   leagues: [id]
'   names: [{ n, lg, t }], t being the team a player is in
'   start, score: reminders and score alerts, both off until turned on

function Sf_Get() as object
    return Sf_Clean(Iptv_Store("SportsFollow"))
end function

function Sf_Clean(v as object) as object
    out = { teams: [], leagues: [], names: [], start: Bool_Of(v.start, false), score: Bool_Of(v.score, false), only: Bool_Of(v.only, false) }
    if type(v.teams) = "roArray"
        for each t in v.teams
            if type(t) = "roAssociativeArray" and Str_Of(t.lg) <> "" and Str_Of(t.id) <> "" then out.teams.Push(t)
        end for
    end if
    if type(v.leagues) = "roArray"
        for each id in v.leagues
            if Sp_League(Str_Of(id)) <> invalid then out.leagues.Push(Str_Of(id))
        end for
    end if
    if type(v.names) = "roArray"
        for each n in v.names
            if type(n) = "roAssociativeArray" and Str_Of(n.n) <> "" then out.names.Push(n)
        end for
    end if
    return out
end function

sub Sf_Save(f as object)
    Iptv_SaveStore("SportsFollow", f)
end sub

function Sf_Empty(f as object) as boolean
    return f.teams.Count() = 0 and f.leagues.Count() = 0 and f.names.Count() = 0
end function

' Settings share 32 KB with the rest of the app.
function Sf_Full(list as object) as boolean
    return list.Count() >= 40
end function

function Sf_Family(lg as string) as string
    for each sport in ["soccer/", "rugby/", "lacrosse/"]
        if Left(lg, Len(sport)) = sport then return sport
    end for
    return lg
end function

function Sf_TeamKey(lg as string, id as string) as string
    return "t:" + Sf_Family(lg) + ":" + id
end function

function Sf_NameKey(n as object) as string
    return "n:" + LCase(Str_Of(n.n)) + ":" + Str_Of(n.lg)
end function

' Everything followed, to look up by key.
function Sf_Keys(f as object) as object
    out = {}
    for each t in f.teams
        out[Sf_TeamKey(t.lg, t.id)] = true
    end for
    for each id in f.leagues
        out["l:" + id] = true
    end for
    for each n in f.names
        out[Sf_NameKey(n)] = true
    end for
    return out
end function

' Follows or stops following. False if there was no room for it.
function Sf_ToggleTeam(f as object, team as object) as boolean
    key = Sf_TeamKey(team.lg, team.id)
    for i = 0 to f.teams.Count() - 1
        if Sf_TeamKey(f.teams[i].lg, f.teams[i].id) = key
            f.teams.Delete(i)
            return true
        end if
    end for
    if Sf_Full(f.teams) then return false
    f.teams.Push({ lg: team.lg, id: team.id, name: Str_Of(team.name), abbr: Str_Of(team.abbr), color: Str_Of(team.color), logo: Str_Of(team.logo) })
    return true
end function

function Sf_ToggleLeague(f as object, lg as string) as boolean
    for i = 0 to f.leagues.Count() - 1
        if f.leagues[i] = lg
            f.leagues.Delete(i)
            return true
        end if
    end for
    if Sf_Full(f.leagues) then return false
    f.leagues.Push(lg)
    return true
end function

function Sf_ToggleName(f as object, item as object) as boolean
    key = Sf_NameKey(item)
    for i = 0 to f.names.Count() - 1
        if Sf_NameKey(f.names[i]) = key
            f.names.Delete(i)
            return true
        end if
    end for
    if Sf_Full(f.names) then return false
    f.names.Push({ n: Str_Of(item.n), lg: Str_Of(item.lg), t: Str_Of(item.t) })
    return true
end function

' ---- finding the games ------------------------------------------------------

function Sf_IsEvent(lg as string) as boolean
    league = Sp_League(lg)
    return league <> invalid and Str_Of(league.kind) = "EVENT"
end function

' ESPN's own leagues: only these have team lists and next games here.
function Sf_AtEspn(lg as string) as boolean
    league = Sp_League(lg)
    return league <> invalid and Str_Of(league.feed) = ""
end function

' The picked leagues and, after them, the ones needed for what is followed.
' soon: the next games of followed teams, which can be in other competitions.
function Sf_With(leagues as object, follow as dynamic, soon as dynamic, day as integer) as object
    out = []
    out.Append(leagues)
    if follow = invalid then return out
    more = []
    for each t in follow.teams
        more.Push(t.lg)
    end for
    more.Append(follow.leagues)
    for each n in follow.names
        more.Push(Str_Of(n.lg))
    end for
    if type(soon) = "roArray"
        for each ev in soon
            if ev.a >= day and ev.a < day + 86400 then more.Push(ev.lg)
        end for
    end if
    seen = {}
    for each id in out
        seen[id] = true
    end for
    for each id in more
        if id <> "" and not seen.DoesExist(id) then out.Push(id)
        seen[id] = true
    end for
    return out
end function

' Where a followed name takes part: the fight or match, or only the name.
function Sf_Who(raw as object, name as string) as string
    lists = []
    if type(raw.competitions) = "roArray" then lists.Push(raw.competitions)
    if type(raw.groupings) = "roArray"
        for each g in raw.groupings
            if type(g.competitions) = "roArray" then lists.Push(g.competitions)
        end for
    end if
    want = LCase(name)
    last = ""
    for each comps in lists
        for each c in comps
            if type(c.competitors) = "roArray"
                hit = false
                sides = []
                for each x in c.competitors
                    if type(x.athlete) = "roAssociativeArray"
                        who = Str_Of(x.athlete.displayName)
                        if sides.Count() < 3 then sides.Push(who)
                        if Instr(1, LCase(who), want) > 0 then hit = true
                    end if
                end for
                if hit
                    last = name
                    if c.competitors.Count() = 2 and sides.Count() = 2 then last = sides[0] + " - " + sides[1]
                    if Sp_StateOf(c.status) <> "post" then return last
                end if
            end if
        end for
    end for
    return last
end function

' ev.mine: it's followed. ev.tell: worth a reminder (a whole league isn't,
' unless it's a series of events). ev.hits: the sides whose scores to tell.
sub Sf_Mark(ev as object, raw as dynamic, f as object)
    ev.mine = false
    ev.tell = false
    ev.hits = []
    sides = { away: ev.away, home: ev.home }
    family = Sf_Family(ev.lg)
    for each k in ["away", "home"]
        side = sides[k]
        if side <> invalid
            hit = false
            for each t in f.teams
                if t.id = Str_Of(side.id) and Sf_Family(t.lg) = family then hit = true
            end for
            for each n in f.names
                if Str_Of(n.t) <> "" and n.t = side.full and Sf_Family(Str_Of(n.lg)) = family then hit = true
            end for
            if hit then ev.hits.Push(k)
        end if
    end for
    if ev.hits.Count() > 0
        ev.mine = true
        ev.tell = true
    end if
    for each id in f.leagues
        if id = ev.lg
            ev.mine = true
            if Sf_IsEvent(id) then ev.tell = true
        end if
    end for
    for each n in f.names
        lg = Str_Of(n.lg)
        if Str_Of(n.t) = "" and (lg = "" or lg = ev.lg)
            who = ""
            if Instr(1, LCase(ev.title), LCase(n.n)) > 0
                who = ev.title
            else if type(raw) = "roAssociativeArray" and ev.home = invalid
                who = Sf_Who(raw, n.n)
            end if
            if who <> "" and who <> n.n and who <> ev.title then ev.note = who
            ' Every driver is in every race, but ESPN lists them only once it's near.
            if who <> "" or (lg <> "" and ev.sport = "RACING")
                ev.mine = true
                ev.tell = true
            end if
        end if
    end for
end sub

' For SportsTask: true if this game should be in the list.
function Sf_Keep(ev as object, raw as object, p as object) as boolean
    if p.follow = invalid then return true
    Sf_Mark(ev, raw, p.follow)
    if ev.mine then return true
    for each id in p.leagues
        if id = ev.lg then return true
    end for
    return false
end function

' Followed games first: live, then today's, then the next one of teams that
' don't play today, then finished ones. After them the rest, in their order.
function Sf_Order(events as object, soon as object, now as integer, dayEnd as integer) as object
    groups = [[], [], [], []]
    seen = {}
    busy = {}
    for each ev in events
        seen[ev.id] = true
        g = 3
        if Bool_Of(ev.mine, false)
            g = 2
            if ev.state = "live" then g = 0
            if ev.state = "pre" then g = 1
            if g < 2
                for each k in ev.hits
                    busy[Sf_SideKey(ev, k)] = true
                end for
            end if
        end if
        groups[g].Push(ev)
    end for
    later = []
    for each ev in soon
        taken = false
        ev.later = false
        for each k in ev.hits
            if busy.DoesExist(Sf_SideKey(ev, k)) then taken = true
        end for
        if not seen.DoesExist(ev.id) and not taken and ev.a >= dayEnd and ev.a < now + 5184000
            ev.later = true
            ev.sort = Right("0000000000" + ev.a.ToStr(), 10)
            later.Push(ev)
        end if
    end for
    later.SortBy("sort")
    out = groups[0]
    out.Append(groups[1])
    out.Append(later)
    out.Append(groups[2])
    out.Append(groups[3])
    return out
end function

function Sf_SideKey(ev as object, side as string) as string
    return Sf_TeamKey(ev.lg, Str_Of(ev[side].id))
end function

' ---- reading ESPN -----------------------------------------------------------

function Sf_Base(lg as string) as string
    return "https://site.api.espn.com/apis/site/v2/sports/" + lg
end function

function Sf_First(list as dynamic) as object
    if type(list) = "roArray" and list.Count() > 0 and type(list[0]) = "roAssociativeArray" then return list[0]
    return {}
end function

function Sf_ParseTeams(lg as string, root as object) as object
    out = []
    list = Sf_First(Sf_First(root.sports).leagues).teams
    if type(list) <> "roArray" then return out
    for each entry in list
        t = entry.team
        if type(t) = "roAssociativeArray" and Str_Any(t.id) <> "" and Str_Of(t.displayName) <> ""
            it = { lg: lg, id: Str_Any(t.id), full: Str_Of(t.displayName), name: Str_Of(t.shortDisplayName), abbr: Str_Of(t.abbreviation), color: LCase(Str_Of(t.color)), logo: Str_Of(Sf_First(t.logos).href) }
            if it.name = "" then it.name = it.full
            it.sort = Sp_Norm(it.full)
            out.Push(it)
        end if
    end for
    out.SortBy("sort")
    return out
end function

' The next game in a team's own feed, which names things a little differently.
function Sf_ParseNext(team as object, root as object, now as integer) as dynamic
    if type(root.team) <> "roAssociativeArray" then return invalid
    raw = Sf_First(root.team.nextEvent)
    if Str_Any(raw.id) = "" then return invalid
    lg = Sp_League(team.lg)
    if type(raw.league) = "roAssociativeArray"
        own = Sp_League(Left(team.lg, Instr(1, team.lg, "/")) + Str_Of(raw.league.slug))
        if own <> invalid then lg = own
    end if
    if lg = invalid then return invalid
    comp = Sf_First(raw.competitions)
    if type(comp.broadcasts) = "roArray" then comp.geoBroadcasts = comp.broadcasts
    if type(comp.competitors) = "roArray"
        for each c in comp.competitors
            if type(c.team) = "roAssociativeArray" and Str_Of(c.team.logo) = "" then c.team.logo = Str_Of(Sf_First(c.team.logos).href)
        end for
    end if
    ev = Sp_Event(lg, raw, now)
    if ev <> invalid and not (Bool_Of(raw.timeValid, true) and Bool_Of(comp.timeValid, true)) then ev.tbd = true
    return ev
end function

' People found by ESPN's search, with the league and team they are in.
function Sf_ParsePeople(root as object) as object
    out = []
    seen = {}
    if type(root.results) <> "roArray" then return out
    for each group in root.results
        if type(group.contents) = "roArray"
            for each c in group.contents
                sport = Str_Of(c.sport)
                lg = sport + "/" + Str_Of(c.defaultLeagueSlug)
                if sport = "mma" and Sp_League(lg) = invalid then lg = "mma/ufc"
                it = { n: Str_Of(c.displayName), lg: lg, t: Str_Of(c.subtitle) }
                ' In these a person takes part alone, whatever the subtitle says.
                if Sf_IsEvent(lg) then it.t = ""
                key = Sf_NameKey(it)
                if it.n <> "" and Sp_League(lg) <> invalid and not seen.DoesExist(key) and (it.t <> "" or Sf_IsEvent(lg))
                    seen[key] = true
                    out.Push(it)
                end if
            end for
        end if
    end for
    return out
end function

' Combines what's followed here with the saved copy: added there is added here, and
' removed there since last time is removed here. Nothing is written to the saved copy.
function Sf_Merge(here as object, there as object, last as dynamic) as object
    out = {}
    for each k in here
        out[k] = here[k]
    end for
    had = {}
    if type(last) = "roArray"
        for each key in last
            had[key] = true
        end for
    end if
    now = Sf_Keys(there)
    mine = Sf_Keys(here)
    teams = []
    for each t in here.teams
        key = Sf_TeamKey(t.lg, t.id)
        if now.DoesExist(key) or not had.DoesExist(key) then teams.Push(t)
    end for
    for each t in there.teams
        key = Sf_TeamKey(t.lg, t.id)
        if Sp_League(t.lg) <> invalid and not mine.DoesExist(key) and not had.DoesExist(key) and not Sf_Full(teams)
            teams.Push(t)
            mine[key] = true
        end if
    end for
    leagues = []
    for each id in here.leagues
        if now.DoesExist("l:" + id) or not had.DoesExist("l:" + id) then leagues.Push(id)
    end for
    for each id in there.leagues
        if Sp_League(id) <> invalid and not mine.DoesExist("l:" + id) and not had.DoesExist("l:" + id) and not Sf_Full(leagues)
            leagues.Push(id)
            mine["l:" + id] = true
        end if
    end for
    names = []
    for each n in here.names
        key = Sf_NameKey(n)
        if now.DoesExist(key) or not had.DoesExist(key) then names.Push(n)
    end for
    for each n in there.names
        key = Sf_NameKey(n)
        if not mine.DoesExist(key) and not had.DoesExist(key) and not Sf_Full(names)
            names.Push(n)
            mine[key] = true
        end if
    end for
    out.teams = teams
    out.leagues = leagues
    out.names = names
    return out
end function
