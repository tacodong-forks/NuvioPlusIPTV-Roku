sub init()
    m.top.functionName = "execute"
end sub

' params: { game, day (the list's), hide }. The feeds are big, so only the
' parsed result leaves this task. result.data is invalid if there was nothing.
sub execute()
    p = m.top.params
    game = p.game
    clock = CreateObject("roTimespan")
    data = invalid
    id = Mid(game.id, Len(game.lg) + 2)
    try
        if Smore_Own(game.lg)
            data = Smore_Game(game, id, p.day, p.hide)
        else if game.away <> invalid and game.home <> invalid
            root = Http_FetchJson(Sg_Url(Smore_Path(game.lg), id), 20000)
            if type(root) = "roAssociativeArray"
                data = Sg_Parse(root, game, p.hide)
                if data <> invalid then data.clips = Sclip_Parse(root, id)
            end if
        else
            for each url in Sp_Urls(Sp_League(game.lg), p.day)
                if data = invalid then root = Http_FetchJson(url, 20000) else root = invalid
                if type(root) = "roAssociativeArray"
                    for each raw in Sg_Arr(root.events)
                        if Str_Any(raw.id) = id then data = Sg_Event(raw, game, p.hide)
                    end for
                end if
            end for
        end if
    catch e
        Dbg_Log("sports game failed " + game.id + " " + Str_Of(e.message))
    end try
    root = invalid
    Dbg_Log("sports game " + game.id + " " + clock.TotalMilliseconds().ToStr() + "ms" + Dbg_Mem())
    m.top.result = { id: game.id, data: data }
end sub
