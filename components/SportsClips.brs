' Highlights of a game: the videos ESPN lists in its own summary, with the
' addresses it gives for them. The kinds and their order are the Smart TV fork's.

' [{ t, kind, s (seconds), urls }], best first. kind: condensed, recap, highlights or play.
function Sclip_Parse(root as object, id as string) as object
    lists = { condensed: [], recap: [], highlights: [], play: [] }
    ' The summary can be of another game.
    head = Sg_Obj(root.header)
    if Str_Any(head.id) <> "" and Str_Any(head.id) <> id then return []
    seen = {}
    for each v in Sg_Arr(root.videos)
        title = Sg_Text(v, ["headline"])
        source = Sg_Obj(Sg_Obj(v.links).source)
        urls = []
        for each o in [Sg_Obj(source.HLS), Sg_Obj(source.HD), source]
            url = Sg_Text(o, ["href"])
            if Sp_Rx("^https://[^\s/]+/\S+$", "i").IsMatch(url)
                known = false
                for each u in urls
                    if u = url then known = true
                end for
                if not known then urls.Push(url)
            end if
        end for
        if title <> "" and urls.Count() > 0 and not seen.DoesExist(urls[0])
            seen[urls[0]] = true
            kind = "play"
            low = LCase(title)
            if Instr(1, low, "condensed") > 0
                kind = "condensed"
            else if Instr(1, low, "recap") > 0
                kind = "recap"
            else if Instr(1, LCase(Sg_Text(Sg_Obj(v.tracking), ["coverageType"])), "game highlight") > 0 or Instr(1, low, "game highlights") > 0
                kind = "highlights"
            end if
            if lists[kind].Count() < 30 then lists[kind].Push({ t: title, kind: kind, s: ToInt(v.duration, 0), urls: urls })
        end if
    end for
    out = []
    for each kind in ["condensed", "recap", "highlights", "play"]
        out.Append(lists[kind])
    end for
    return out
end function
