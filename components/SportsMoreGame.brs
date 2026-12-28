' Runs in SportsGameTask: the page of a game ESPN has no summary of.
function Smore_Game(game as object, id as string, day as integer, hide as boolean) as dynamic
    lg = Sp_League(game.lg)
    now = CreateObject("roDateTime").AsSeconds()
    for each url in Smore_Urls(lg, day)
        body = Smore_Body(lg, Http_FetchJson(url, 20000), day, now)
        if type(body) = "roAssociativeArray"
            for each raw in Smore_List(body.events)
                if raw.id = id
                    if game.home = invalid then return Sg_Event(raw, game, hide)
                    return Sg_Parse({ header: { competitions: raw.competitions }, gameInfo: { venue: raw.competitions[0].venue } }, game, hide)
                end if
            end for
        end if
    end for
    return invalid
end function
