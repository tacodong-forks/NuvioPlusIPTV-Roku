' Fix channel: the channels someone picked for a game, a team, a competition or
' a network, and the ones they said aren't showing a game. The rules and scores
' are the Smart TV fork's. Saved per profile as "SportsFix":
'   ev   { game id: pick }     this game; a pick is { k, e, n, a: the game's start }
'   team { "family|team id": pick }
'   lg   { league id: pick }
'   net  { network: pick }
'   no   [ "game id|channel key" ]

function Sfix_Read(saved as dynamic) as object
    out = { ev: {}, team: {}, lg: {}, net: {}, no: [] }
    if type(saved) <> "roAssociativeArray" then return out
    for each name in ["ev", "team", "lg", "net"]
        if type(saved[name]) = "roAssociativeArray" then out[name] = saved[name]
    end for
    if type(saved.no) = "roArray" then out.no = saved.no
    return out
end function

' Leagues that number their teams together.
function Sfix_Family(league as string) as string
    for each name in ["soccer", "rugby", "lacrosse"]
        if Left(league, Len(name) + 1) = name + "/" then return name
    end for
    return league
end function

function Sfix_TeamKey(game as object, side as dynamic) as string
    if type(side) <> "roAssociativeArray" then return ""
    id = Str_Any(side.id)
    if id = "" then id = Sp_Norm(Str_Of(side.full)).Trim()
    if id = "" then return ""
    return Sfix_Family(game.lg) + "|" + id
end function

' The game's picks, best first: [{ score, pick }].
function Sfix_Picks(game as object, fix as object) as object
    out = []
    if fix.ev[game.id] <> invalid then out.Push({ score: 200, pick: fix.ev[game.id] })
    for each side in [game.home, game.away]
        key = Sfix_TeamKey(game, side)
        if key <> "" and fix.team[key] <> invalid then out.Push({ score: 150, pick: fix.team[key] })
    end for
    if fix.lg[game.lg] <> invalid then out.Push({ score: 140, pick: fix.lg[game.lg] })
    for each name in game.tv
        key = Sp_NetKey(name)
        if key <> "" and fix.net[key] <> invalid then out.Push({ score: 75, pick: fix.net[key] })
    end for
    return out
end function

' A channel as the lists of a game have it.
function Sfix_Item(f as object, names as object) as object
    c = { k: f[0], n: f[1], score: 0, cu: "", u: f[4], e: f[5], g: f[2], l: f[3], alts: "", a: 0, b: 0, t: "" }
    if c.e = "" then c.e = f[1]
    c.e = LCase(c.e)
    if f.Count() > 6 then c.alts = f[6]
    if f.Count() > 7 then c.cu = f[7]
    if names.DoesExist(c.k) then c.n = Str_Of(names[c.k])
    return c
end function

function Sfix_Shown(f as object, p as object) as boolean
    return f.Count() >= 6 and not p.hidden.DoesExist(f[0]) and not p.hiddenGroups.DoesExist(f[2]) and not p.locks.DoesExist(f[2])
end function

' Finds picked channels in the saved list. A provider can renumber its
' channels: then it is the one with the same guide id or name in that playlist.
function Sfix_Find(picks as object, p as object) as object
    out = {}
    if picks.Count() = 0 or p.rows = "" then return out
    ' By key, by name and by guide id, each in its own column.
    keys = {}
    names = {}
    ids = {}
    for each pick in picks
        if Str_Of(pick.k) <> "" then keys[Sfix_Escape(pick.k)] = true
        if Str_Of(pick.n) <> "" then names[Sfix_Escape(pick.n)] = true
        if Str_Of(pick.e) <> "" then ids[Sfix_Escape(pick.e)] = true
    end for
    parts = []
    if keys.Count() > 0 then parts.Push("(?:" + keys.Keys().Join("|") + ")\t[^\n]*")
    if names.Count() > 0 then parts.Push("[^\t\n]*\t(?:" + names.Keys().Join("|") + ")\t[^\n]*")
    if ids.Count() > 0 then parts.Push("(?:[^\t\n]*\t){5}(?:" + ids.Keys().Join("|") + ")(?:\t[^\n]*)?")
    rx = CreateObject("roRegex", "^(?:" + parts.Join("|") + ")$", "im")
    best = {}
    n = 0
    for each hit in rx.MatchAll(p.rows)
        n = n + 1
        Task_Yield(n, 200)
        f = hit[0].Split(Chr(9))
        if Sfix_Shown(f, p)
            id = LCase(f[5])
            if id = "" then id = LCase(f[1])
            for each pick in picks
                k = Str_Of(pick.k)
                score = 0
                if f[0] = k
                    score = 4
                else if Left(f[0], Instr(1, f[0], ":")) = Left(k, Instr(1, k, ":"))
                    if LCase(f[1]) = LCase(Str_Of(pick.n)) then score = 2
                    if id = LCase(Str_Of(pick.e)) then score = score + 1
                end if
                if score > 0 and score > ToInt(best[k], 0)
                    best[k] = score
                    out[k] = Sfix_Item(f, p.names)
                end if
            end for
        end if
    end for
    return out
end function

function Sfix_Escape(text as string) as string
    out = ""
    for i = 1 to Len(text)
        ch = Mid(text, i, 1)
        if Instr(1, "\^$.|?*+()[]{}/-#", ch) > 0 then out = out + "\"
        out = out + ch
    end for
    return out
end function

' Puts a picked channel in its place in a game's list. What the guide said
' about it stays.
function Sfix_Place(list as object, item as object, score as integer) as object
    keep = item
    out = []
    for each c in list
        if c.k = item.k then keep = c else out.Push(c)
    end for
    if ToInt(keep.score, 0) >= score then return list
    keep.score = score
    final = []
    placed = false
    for each c in out
        if not placed and ToInt(c.score, 0) < score
            final.Push(keep)
            placed = true
        end if
        final.Push(c)
    end for
    if not placed then final.Push(keep)
    return final
end function

function Sfix_Without(list as object, game as object, fix as object) as object
    no = {}
    for each entry in fix.no
        no[entry] = true
    end for
    out = []
    for each c in list
        if not no.DoesExist(game.id + "|" + c.k) then out.Push(c)
    end for
    return out
end function

' Runs in SportsTask after the search. p is what Sp_MatchAll was given.
function Sfix_Apply(found as object, p as object, saved as dynamic) as object
    fix = Sfix_Read(saved)
    picks = []
    for each game in p.events
        if game.state <> "off"
            for each x in Sfix_Picks(game, fix)
                picks.Push(x.pick)
            end for
        end if
    end for
    if picks.Count() = 0 and fix.no.Count() = 0 then return found
    chans = Sfix_Find(picks, p)
    for each game in p.events
        list = found[game.id]
        if list = invalid then list = []
        list = Sfix_Without(list, game, fix)
        if game.state <> "off"
            for each x in Sfix_Picks(game, fix)
                c = chans[Str_Of(x.pick.k)]
                ' A copy: the same channel can be picked for several games.
                if c <> invalid then list = Sfix_Place(list, ParseJson(FormatJson(c)), x.score)
            end for
        end if
        list = Sfix_Without(list, game, fix)
        if list.Count() > 0 then found[game.id] = list else found.Delete(game.id)
    end for
    return found
end function

' scope: "ev", "team" (with the team's key), "lg" or "net" (with the network's).
' This game always gets the pick too. Games of more than three days ago go.
function Sfix_Pick(saved as dynamic, game as object, c as object, scope as string, key as string, now as integer) as object
    fix = Sfix_Read(saved)
    keep = {}
    for each id in fix.ev
        if ToInt(fix.ev[id].a, 0) > now - 259200 then keep[id] = fix.ev[id]
    end for
    pick = { k: c.k, e: c.e, n: c.n, a: game.a }
    keep[game.id] = pick
    fix.ev = keep
    if scope = "team" or scope = "net" then fix[scope][key] = pick
    if scope = "lg" then fix.lg[game.lg] = pick
    no = []
    for each entry in fix.no
        if entry <> game.id + "|" + c.k then no.Push(entry)
    end for
    fix.no = no
    return fix
end function

' "Not this channel" also stops it from being the pick for this game's teams,
' competition and networks.
function Sfix_Block(saved as dynamic, game as object, k as string) as object
    fix = Sfix_Read(saved)
    fix = Sfix_Drop(fix, game, k)
    no = []
    for each entry in fix.no
        if entry <> game.id + "|" + k then no.Push(entry)
    end for
    no.Push(game.id + "|" + k)
    while no.Count() > 200
        no.Shift()
    end while
    fix.no = no
    return fix
end function

' Forgets the picks that reach this game: all of them, or those of one channel.
function Sfix_Drop(fix as object, game as object, k = "" as string) as object
    if fix.ev[game.id] <> invalid and (k = "" or Str_Of(fix.ev[game.id].k) = k) then fix.ev.Delete(game.id)
    for each side in [game.home, game.away]
        key = Sfix_TeamKey(game, side)
        if key <> "" and fix.team[key] <> invalid and (k = "" or Str_Of(fix.team[key].k) = k) then fix.team.Delete(key)
    end for
    if fix.lg[game.lg] <> invalid and (k = "" or Str_Of(fix.lg[game.lg].k) = k) then fix.lg.Delete(game.lg)
    for each name in game.tv
        key = Sp_NetKey(name)
        if key <> "" and fix.net[key] <> invalid and (k = "" or Str_Of(fix.net[key].k) = k) then fix.net.Delete(key)
    end for
    return fix
end function

' Back to what the app finds by itself for this game.
function Sfix_Reset(saved as dynamic, game as object) as object
    fix = Sfix_Drop(Sfix_Read(saved), game)
    no = []
    for each entry in fix.no
        if Left(entry, Len(game.id) + 1) <> game.id + "|" then no.Push(entry)
    end for
    fix.no = no
    return fix
end function

function Sfix_Any(saved as dynamic, game as object) as boolean
    fix = Sfix_Read(saved)
    if Sfix_Picks(game, fix).Count() > 0 then return true
    for each entry in fix.no
        if Left(entry, Len(game.id) + 1) = game.id + "|" then return true
    end for
    return false
end function

' Runs in SportsFixTask: channels with those words in their name, 80 at most.
function Sfix_Search(query as string, p as object) as object
    out = []
    words = Sp_Norm(query).Trim()
    if Len(words) < 2 then return out
    rx = CreateObject("roRegex", words.Replace(" ", "[^A-Za-z0-9]+"), "i")
    n = 0
    for each line in p.rows.Split(Chr(10))
        n = n + 1
        Task_Yield(n, 200)
        f = line.Split(Chr(9))
        if Sfix_Shown(f, p)
            name = f[1]
            if p.names.DoesExist(f[0]) then name = name + " / " + Str_Of(p.names[f[0]])
            if Sp_Rx("[^\x00-\x7f]").IsMatch(name) then name = Sp_Norm(name)
            if rx.IsMatch(name)
                c = Sfix_Item(f, p.names)
                c.g = f[2]
                out.Push(c)
                if out.Count() >= 80 then exit for
            end if
        end if
    end for
    return out
end function
