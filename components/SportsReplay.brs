' Finished games: Xtream keeps past listings in its channel history API, not
' in our XMLTV cache. Ask only for likely, playable archive channels.
function Sreplay_Candidates(game as object, p as object, list as object, now as integer, limit as integer) as object
    hinted = {}
    for each c in list
        hinted[c.k] = c.score
    end for
    teams = Sp_Terms(game)
    nets = []
    for each name in game.tv
        if Sp_NetKey(name) <> "" then nets.Push(Sp_Network(name))
    end for
    out = []
    n = 0
    for each line in p.rows.Split(Chr(10))
        n++
        Task_Yield(n, 200)
        f = line.Split(Chr(9))
        if f.Count() < 8 or f[7] = "" or not Sfix_Shown(f, p) then continue for
        if p.blocked.DoesExist(f[0]) then continue for
        info = Catch_Unpack(f[7], f[4])
        if not Catch_Can(info, game.a, now) then continue for
        xt = Catch_Xtream(info.url)
        if xt = invalid then continue for
        name = Sp_Norm(f[1].Replace("+", " plus ").Replace("@", " at "))
        score = ToInt(hinted[f[0]], 0)
        if not Sp_NotLive(name) and Sp_InName(teams, name) and score < 95 then score = 95
        if score = 0
            for each net in nets
                if Sp_IsNetwork(net, name) then score = 45
            end for
        end if
        if score = 0 then continue for
        c = Sfix_Item(f, p.names)
        c.score = score
        c.xt = xt
        c.days = info.days
        c.sort = Right("00" + (999 - score).ToStr(), 3) + f[0]
        out.Push(c)
        out.SortBy("sort")
        if out.Count() > limit then out.Pop()
    end for
    return out
end function

function Sreplay_Show(game as object, c as object, programmes as object, now as integer) as dynamic
    terms = Sp_Terms(game)
    best = invalid
    high = 0
    for each pr in programmes
        if pr.a < game.a - 6000 or pr.a > game.a + 3600 or pr.b < game.a + 900 or now - pr.a > c.days * 86400 then continue for
        title = Sp_Norm(pr.t)
        if Sp_Filler(c.n, pr.t, pr.a, pr.b) or Sp_NotLive(title) then continue for
        score = Sp_Score(terms, title, Sp_Norm(Str_Of(pr.d)))
        if score = 0 then continue for
        if pr.a < game.a - 4800 or pr.a > game.a + 1500 then score -= 10
        if score > high
            high = score
            best = pr
        end if
    end for
    return best
end function
