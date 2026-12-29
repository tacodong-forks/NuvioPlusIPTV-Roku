' League tables from ESPN's standings, as Android TV shows them (SportsStandings.kt).
' A table: { id, heads, groups: [{ name, rows: [{ n, id, name, abbr, logo, v, key }] }] }.
' key is the value for the small table: the streak, or the points.

function Stb_Url(id as string) as string
    lg = Sp_League(id)
    if lg = invalid or Str_Of(lg.feed) <> "" or Smore_Own(id) or Left(id, 4) = "mma/" or Left(id, 5) = "golf/" or Left(id, 7) = "tennis/" then return ""
    url = "https://site.api.espn.com/apis/v2/sports/" + Smore_Path(id) + "/standings"
    if id = "football/nfl" or id = "basketball/nba" or id = "hockey/nhl" or id = "baseball/mlb" then url = url + "?level=3"
    return url
end function

function Stb_Parse(id as string, root as object) as dynamic
    leaves = []
    Stb_Walk(root, leaves)
    if leaves.Count() = 0 then return invalid
    lg = Sp_League(id)
    first = Sg_Arr(leaves[0].standings.entries)[0]
    if type(first.athlete) = "roAssociativeArray" then leaves = [leaves[0]]
    if type(first.athlete) = "roAssociativeArray"
        cols = [["PTS", ["points", "championshipPts"]]]
    else if Sg_Stat(first, ["otLosses"]) <> ""
        cols = [["GP", ["gamesPlayed"]], ["W", ["wins"]], ["L", ["losses"]], ["OTL", ["otLosses"]], ["PTS", ["points"]], ["STRK", ["streak"]]]
    else if lg.sport = "FOOTBALL" or (Sg_Stat(first, ["points"]) <> "" and Sg_Stat(first, ["winPercent"]) = "")
        cols = [["P", ["gamesPlayed"]], ["W", ["wins", "gamesWon"]], ["D", ["ties", "gamesDrawn"]], ["L", ["losses", "gamesLost"]], ["GD", ["pointDifferential", "differential", "pointsDifference"]], ["PTS", ["points"]]]
    else
        cols = [["W", ["wins"]], ["L", ["losses"]], ["T", ["ties"]], ["PCT", ["winPercent", "leagueWinPercent"]], ["GB", ["gamesBehind"]], ["STRK", ["streak"]]]
        if Instr(1, id, "college") > 0 then cols.Unshift(["CONF", ["vsconf"]])
    end if
    used = []
    for each col in cols
        any = false
        for each g in leaves
            for each en in Sg_Arr(g.standings.entries)
                v = Sg_Stat(en, col[1])
                if v <> "" and not (col[0] = "T" and v = "0") then any = true
            end for
        end for
        if any then used.Push(col)
    end for
    if used.Count() = 0 then return invalid
    out = { id: id, heads: [], groups: [] }
    for each col in used
        out.heads.Push(col[0])
    end for
    for each g in leaves
        rows = []
        for each en in Sg_Arr(g.standings.entries)
            who = en.team
            if type(who) <> "roAssociativeArray" then who = en.athlete
            if type(who) = "roAssociativeArray"
                rank = ToInt(Sg_Stat(en, ["rank"]), 0)
                if rank = 0 then rank = ToInt(Sg_Stat(en, ["playoffSeed"]), 0)
                row = { sort: rank, id: Str_Any(who.id), name: Sg_Text(who, ["displayName", "name"]), abbr: Str_Of(who.abbreviation), logo: Str_Of(Sf_First(who.logos).href), short: Str_Of(who.shortDisplayName), v: [], key: "" }
                if row.logo = "" and type(who.flag) = "roAssociativeArray" then row.logo = Str_Of(who.flag.href)
                if row.short = "" then row.short = row.name
                for i = 0 to used.Count() - 1
                    v = Sg_Stat(en, used[i][1])
                    if v = "" then v = "-"
                    row.v.Push(v)
                    if used[i][0] = "PTS" or (used[i][0] = "STRK" and row.key = "") then row.key = v
                end for
                rows.Push(row)
            end if
        end for
        ranked = true
        for each row in rows
            if row.sort = 0 then ranked = false
        end for
        if ranked then rows.SortBy("sort")
        for i = 0 to rows.Count() - 1
            rows[i].n = (i + 1).ToStr()
        end for
        name = Sg_Text(g, ["name", "abbreviation"])
        if leaves.Count() = 1 then name = lg.name
        if rows.Count() > 0 then out.groups.Push({ name: name, rows: rows })
    end for
    return out
end function

sub Stb_Walk(node as object, leaves as object)
    if Sg_Arr(Sg_Obj(node.standings).entries).Count() > 0 then leaves.Push(node)
    for each kid in Sg_Arr(node.children)
        if type(kid) = "roAssociativeArray" then Stb_Walk(kid, leaves)
    end for
end sub

' The five places around a game's teams, or invalid.
function Stb_Mini(table as dynamic, ev as object, follow as object) as dynamic
    if type(table) <> "roAssociativeArray" or type(table.groups) <> "roArray" or ev.home = invalid or ev.away = invalid then return invalid
    ids = {}
    ids[Str_Of(ev.home.id)] = true
    ids[Str_Of(ev.away.id)] = true
    for each side in [Str_Of(ev.home.id), Str_Of(ev.away.id)]
        for each g in table.groups
            for i = 0 to g.rows.Count() - 1
                if side <> "" and g.rows[i].id = side
                    first = i - 2
                    if first > g.rows.Count() - 5 then first = g.rows.Count() - 5
                    if first < 0 then first = 0
                    out = { name: g.name, rows: [] }
                    for j = first to first + 4
                        if j < g.rows.Count()
                            r = g.rows[j]
                            out.rows.Push({ n: r.n, name: r.short, key: r.key, on: ids.DoesExist(r.id) or follow.DoesExist(r.id) })
                        end if
                    end for
                    return out
                end if
            end for
        end for
    end for
    return invalid
end function
