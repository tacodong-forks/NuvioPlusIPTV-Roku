' Highlights and replays on a game's page, in the main scene.

function Sclip_List() as object
    if m.gameData = invalid or type(m.gameData.clips) <> "roArray" then return []
    return m.gameData.clips
end function

function Sclip_Kind(kind as string) as string
    if kind = "condensed" then return L("Partido resumido")
    if kind = "recap" then return L("Resumen")
    if kind = "highlights" then return L("Mejores momentos")
    return L("Jugada")
end function

' The titles tell the score, so they are left out when scores are hidden.
function Sclip_Title(clip as object, i as integer) as string
    if Bool_Of(Iptv_Store("Sports").hide, false) then return Sclip_Kind(clip.kind) + " " + (i + 1).ToStr()
    return clip.t
end function

function Sclip_Buttons(items as object, list as object) as object
    if m.game.state <> "post" and m.game.state <> "live" then return items
    Sclip_AskPast(list)
    clips = Sclip_List()
    if clips.Count() = 0 then return items
    first = clips[0]
    rest = clips.Count()
    if first.kind <> "play"
        items.Push({ id: "v:0", label: L("Ver el resumen"), note: Sclip_Dots([Sclip_Kind(first.kind), Sclip_Length(first.s)]) })
        rest = rest - 1
    end if
    if rest > 0 then items.Push({ id: "videos", label: L("Videos del partido"), note: L("{n} videos").Replace("{n}", clips.Count().ToStr()) })
    return items
end function

function Sclip_Dots(parts as object) as string
    out = ""
    for each p in parts
        if p <> "" and out <> "" then out = out + "  ·  "
        out = out + p
    end for
    return out
end function

function Sclip_Choose(choice as string) as boolean
    if Left(choice, 2) = "v:"
        Sclip_Play(Mid(choice, 3).ToInt())
        return true
    end if
    if choice <> "videos" then return false
    items = []
    clips = Sclip_List()
    for i = 0 to clips.Count() - 1
        items.Push({ id: "v:" + i.ToStr(), label: Sclip_Title(clips[i], i), badge: Sclip_Length(clips[i].s) })
    end for
    items.Push({ id: "close", label: L("Cerrar") })
    Sheet_Open({ title: L("Videos del partido"), subtitle: Sports_Title(m.game), items: items, width: 1240 }, "sportsClips", {})
    return true
end function

sub Sclip_FromList(choice as string)
    focusCurrent()
    if Left(choice, 2) = "v:" then Sclip_Play(Mid(choice, 3).ToInt())
end sub

' Plays like a replay does: kept out of Continue Watching, Trakt and Simkl.
sub Sclip_Play(i as integer)
    clips = Sclip_List()
    if m.game = invalid or i < 0 or i >= clips.Count() then return
    clip = clips[i]
    title = Sclip_Title(clip, i)
    attempts = Sclip_Attempts(clip)
    if m.livePage <> invalid then m.livePage.command = { action: "stop" }
    id = "sportsclip:" + clip.urls[0]
    m.ctx = {
        kind: "movie"
        metaId: id
        videoId: id
        videoIds: []
        title: title
        poster: ""
        background: ""
        logo: ""
        description: ""
        rating: ""
        metaLine: Sports_Title(m.game) + "  ·  ESPN"
        episodeLabel: ""
        fromStart: true
        imdb: ""
        meta: invalid
        metaReady: true
        seasons: []
        subs: []
        pool: []
        bingePrefer: ""
        originalLang: ""
        nextAuto: false
        cloud: true
        direct: true
        streams: [{ url: attempts[0].url, attempts: attempts, name: "ESPN", desc: title, addon: "ESPN", filename: "", headers: [] }]
    }
    playStream(0, 0)
end sub

function Sclip_Length(seconds as integer) as string
    if seconds <= 0 then return ""
    return Int(seconds / 60).ToStr() + ":" + Right("0" + (seconds mod 60).ToStr(), 2)
end function

function Sclip_Attempts(clip as object) as object
    out = []
    for each url in clip.urls
        fmt = "mp4"
        if Instr(1, LCase(url), ".m3u8") > 0 then fmt = "hls"
        out.Push({ url: url, fmt: fmt })
    end for
    return out
end function

' ---- replays ---------------------------------------------------------------

' A game that ended a while ago isn't looked for with the others: its channels
' are searched when its page opens, in the guide of the days before.
sub Sclip_AskPast(list as object)
    if m.game.state <> "post" or list.Count() > 0 or not m.sportsData.matched then return
    if m.sclipPast <> invalid and m.sclipPast.id = m.game.id then return
    m.sclipPast = { id: m.game.id, list: [], done: false }
    m.sclipTask = Sfix_Run({ mode: "past", game: m.game }, "onSclipPast")
end sub

sub onSclipPast(event as object)
    m.lastAct = "onSclipPast"
    if m.sclipTask = invalid or not event.getRoSGNode().isSameNode(m.sclipTask) then return
    m.sclipTask = invalid
    if m.sclipPast = invalid or m.game = invalid or m.sclipPast.id <> m.game.id then return
    m.sclipPast.list = event.getData().list
    m.sclipPast.done = true
    Sports_GameView()
end sub

function Sclip_Past() as object
    if m.sclipPast = invalid or m.game = invalid or m.sclipPast.id <> m.game.id then return []
    return m.sclipPast.list
end function

function Sclip_Searching() as boolean
    return m.sclipPast <> invalid and m.game <> invalid and m.sclipPast.id = m.game.id and not m.sclipPast.done
end function
