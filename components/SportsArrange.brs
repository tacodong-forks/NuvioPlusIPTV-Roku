sub Sports_Arrange(focus as integer)
    follow = Sf_Get()
    rows = []
    for each t in follow.teams
        rows.Push({ id: "team:" + Sf_TeamKey(t.lg, t.id), title: t.name })
    end for
    for each id in follow.leagues
        league = Sp_League(id)
        if league <> invalid then rows.Push({ id: "league:" + id, title: league.name })
    end for
    rows = Sl_RowOrder(rows, Iptv_Store("Sports").myRowOrder)
    items = []
    for i = 0 to rows.Count() - 1
        items.Push({ id: "m:" + i.ToStr(), label: rows[i].title, chevron: true })
    end for
    if rows.Count() > 0 then items.Push({ id: "reset", label: L("Orden predeterminado") })
    items.Push({ id: "close", label: L("Listo") })
    subtitle = ""
    if rows.Count() = 0 then subtitle = L("Sigue equipos y ligas para crear Mis deportes")
    Sheet_Open({ title: L("Ordenar Mis deportes"), subtitle: subtitle, items: items, focus: focus, side: true }, "sportsArrange", { rows: rows })
end sub

sub Sports_ArrangeMove(rows as object, at as integer)
    if at < 0 or at >= rows.Count() then return
    items = []
    if at > 0 then items.Push({ id: "up", label: L("Mover arriba") })
    if at < rows.Count() - 1 then items.Push({ id: "down", label: L("Mover abajo") })
    items.Push({ id: "close", label: L("Volver") })
    Sheet_Open({ title: rows[at].title, items: items, side: true }, "sportsArrangeMove", { rows: rows, at: at })
end sub
