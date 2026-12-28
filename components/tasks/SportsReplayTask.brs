' One bounded history request per candidate. The provider clock is needed only
' if a viewer chooses to play, which Catch_Start already looks up.
function Sreplay_Archive(game as object, p as object, list as object, fix as object, now as integer) as object
    out = []
    for each c in list
        info = Catch_Unpack(c.cu, c.u)
        if info <> invalid and Catch_Xtream(info.url) <> invalid and c.a = 0 then continue for
        out.Push(c)
    end for
    for each c in out
        if Catch_Can(Catch_Unpack(c.cu, c.u), c.a, now) then return out
    end for
    p.blocked = {}
    prefix = game.id + "|"
    for each key in Sfix_Read(fix).no
        if Left(key, Len(prefix)) = prefix then p.blocked[Mid(key, Len(prefix) + 1)] = true
    end for
    limit = 6
    if App_Lite() then limit = 3
    file = "tmp:/sports_replay_" + CreateObject("roDateTime").AsSeconds().ToStr() + "_" + Rnd(1000000).ToStr() + ".json"
    fs = CreateObject("roFileSystem")
    before = out.Count()
    for each c in Sreplay_Candidates(game, p, list, now, limit)
        x = c.xt
        url = x.base + "/player_api.php?username=" + Catch_Escape(x.user) + "&password=" + Catch_Escape(x.pass) + "&action=get_simple_data_table&stream_id=" + x.id
        code = Iptv_FetchFile(Source_Url(url), file, 5000, invalid, 1, true)
        st = fs.Stat(file)
        pr = invalid
        if code = 200 and st <> invalid and ToInt(st.size, 0) > 0 and ToInt(st.size, 0) <= 1048576
            pr = Sreplay_Show(game, c, Iptv_ShortParse(ReadAsciiFile(file), p.shift, game.a - 6000), now)
        end if
        fs.Delete(file)
        if pr <> invalid
            out.Push({ k: c.k, n: c.n, cu: c.cu, u: c.u, e: c.e, a: pr.a, b: pr.b, t: pr.t })
            if out.Count() - before >= 3 then exit for
        end if
    end for
    return out
end function
