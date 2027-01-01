sub Live_PlayerMenuRows(items as object, ev as object)
    items.Push({ id: "streamInfo", label: L("Información de la transmisión") })
    items.Push({ id: "reloadStream", label: L("Recargar transmisión") })
    if type(ev.feeds) = "roArray" and ev.feeds.Count() > 1 then items.Push({ id: "backups", label: L("Respaldos") })
end sub

function Live_PlayerMenu(handler as string, choice as string, data as dynamic) as boolean
    if handler = "liveStreamInfo"
        Live_FocusBack()
        return true
    end if
    if handler <> "liveOpts" or type(data) <> "roAssociativeArray" or not Bool_Of(data.watch, false) then return false
    if choice = "reloadStream"
        Live_FocusBack()
        m.livePage.command = { action: "reloadStream", key: Str_Of(data.key) }
    else if choice = "backups" and type(data.feeds) = "roArray" and data.feeds.Count() > 1
        Sheet_Open({ title: L("Respaldos"), items: data.feeds, focus: ToInt(data.feedIndex, 0), side: true }, "liveAlt", data)
    else if choice = "streamInfo"
        d = data.stream
        lines = []
        if type(d) = "roAssociativeArray"
            if d.resolution <> "" then lines.Push(L("Resolución: ") + d.resolution)
            if d.video <> "" then lines.Push(L("Video: ") + d.video)
            if d.audio <> "" then lines.Push(L("Audio") + ": " + d.audio)
        end if
        for each k in ["audio", "subs"]
            tracks = []
            for each t in data[k]
                label = Str_Of(t.label)
                if label <> "" then tracks.Push(label)
                if tracks.Count() = 3 then exit for
            end for
            title = L("Audio")
            if k = "subs" then title = L("Subtítulos")
            if tracks.Count() > 0 then lines.Push(title + ": " + tracks.Join(", "))
        end for
        lines.Unshift(Str_Of(data.name))
        Sheet_Open({ title: L("Información de la transmisión"), subtitle: lines.Join(Chr(10)), items: [{ id: "close", label: L("Cerrar") }], side: true }, "liveStreamInfo", data)
    else
        return false
    end if
    return true
end function
