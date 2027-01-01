function Live_FeedRows(c as object) as object
    items = []
    alts = Live_Alts(c)
    if alts.Count() < 2 then return items
    for i = 0 to alts.Count() - 1
        label = Str_Shown(Str_Of(alts[i].n), true)
        if label = "" then label = L("Opción {i} de {n}").Replace("{i}", (i + 1).ToStr()).Replace("{n}", alts.Count().ToStr())
        items.Push({ id: i.ToStr(), label: label, checked: i = ToInt(m.altIdx, 0) })
    end for
    return items
end function

function Live_StreamDetails() as object
    v = m.video
    d = { video: UCase(Str_Of(v.videoFormat)), audio: UCase(Str_Of(v.audioFormat)), resolution: "" }
    seg = v.streamingSegment
    if type(seg) = "roAssociativeArray" and ToInt(seg.width, 0) > 0 and ToInt(seg.height, 0) > 0
        d.resolution = ToInt(seg.width, 0).ToStr() + " × " + ToInt(seg.height, 0).ToStr()
    end if
    return d
end function
