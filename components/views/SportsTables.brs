' League tables: the leagues as discs, and under them every group's teams.
sub init()
    m.discs = m.top.findNode("discs")
    m.title = m.top.findNode("title")
    m.list = m.top.findNode("list")
    m.none = m.top.findNode("none")
    m.leagues = []
    m.id = ""
    m.at = 0
    m.first = 0
    m.zone = "leagues"
    m.items = []
    m.row = 0
    m.top0 = 0
    m.shown = ""
end sub

sub Stv_Build()
    Iptv_SetFont(m.title, 30, false)
    Iptv_SetFont(m.none, 26, false)
    m.none.color = Mui_Color("dim")
    m.disc = []
    for i = 0 to 13
        d = Sa_Disc(m.discs, 84)
        d.g.translation = [6 + i * 116, 14]
        m.disc.Push(d)
    end for
    m.rows = []
    for i = 0 to 10
        bx = Mui_Box(m.list, "pkg:/images/card.9.png")
        Mui_SizeBox(bx, 1700, 66)
        bx.n = Sa_Label(bx.g, 22, 0, 50, 66, 22)
        bx.crest = Sa_Crest(bx.g, 80, 11, 44)
        bx.name = Sa_Label(bx.g, 140, 0, 900, 66, 23)
        bx.group = Sa_Label(bx.g, 4, 12, 900, 40, 22)
        bx.group.color = Mui_Color("dim")
        bx.v = []
        for j = 0 to 6
            bx.v.Push(Sa_Label(bx.g, 0, 0, 100, 66, 22, false, "center"))
        end for
        m.rows.Push(bx)
    end for
end sub

sub onLeagues()
    if m.disc = invalid then Stv_Build()
    m.leagues = m.top.leagues.list
    m.id = m.top.leagues.id
    m.at = 0
    for i = 0 to m.leagues.Count() - 1
        if m.leagues[i].id = m.id then m.at = i
    end for
    m.zone = "leagues"
    Stv_Fill()
    Stv_Paint()
end sub

sub onData()
    if m.disc = invalid then return
    Stv_Fill()
    Stv_Paint()
end sub

sub onActive()
    if m.disc <> invalid then Stv_Paint()
end sub

function Stv_Table() as dynamic
    if type(m.top.data) <> "roAssociativeArray" then return invalid
    return m.top.data[m.id]
end function

sub Stv_Fill()
    if m.shown <> m.id
        m.row = 0
        m.top0 = 0
    end if
    m.shown = m.id
    m.items = []
    t = Stv_Table()
    if t = invalid then return
    for each g in t.groups
        m.items.Push({ head: g.name })
        for each r in g.rows
            m.items.Push({ row: r })
        end for
    end for
    if m.row >= m.items.Count() then m.row = 0
    if m.row = 0 and m.items.Count() > 1 then m.row = 1
end sub

sub Stv_Paint()
    m.first = Sl_First(m.first, m.at, m.leagues.Count(), m.disc.Count())
    for i = 0 to m.disc.Count() - 1
        d = m.disc[i]
        k = m.first + i
        d.g.visible = k < m.leagues.Count()
        if d.g.visible
            Sa_PaintDisc(d, m.leagues[k].id, m.leagues[k].short)
            on = m.top.active and m.zone = "leagues" and m.at = k
            d.ring.visible = on or m.leagues[k].id = m.id
            d.ring.blendColor = Mui_Color("accent")
            if not on then d.ring.blendColor = Mui_Color("dim")
        end if
    end for
    name = ""
    for each lg in m.leagues
        if lg.id = m.id then name = lg.name
    end for
    m.title.text = name
    t = Stv_Table()
    m.none.visible = m.items.Count() = 0
    if t = invalid
        m.none.text = L("Cargando...")
        if m.id = "" then m.none.text = L("Todavía no hay tabla de {l}.").Replace("{l}", L("tus ligas"))
    else
        m.none.text = L("Todavía no hay tabla de {l}.").Replace("{l}", name)
    end if
    ' The heading of the first group stays in sight with its first team.
    want = m.row
    if want > 0 and m.items.Count() > want and m.items[want - 1].head <> invalid then want = want - 1
    if want < m.top0 then m.top0 = want
    if m.row > m.top0 + 8 then m.top0 = m.row - 8
    for i = 0 to m.rows.Count() - 1
        bx = m.rows[i]
        k = m.top0 + i
        bx.g.visible = k < m.items.Count()
        if bx.g.visible
            bx.g.translation = [0, i * 74]
            it = m.items[k]
            isHead = it.head <> invalid
            bx.bg.visible = not isHead
            bx.group.visible = isHead
            bx.n.visible = not isHead
            bx.name.visible = not isHead
            count = t.heads.Count()
            for j = 0 to bx.v.Count() - 1
                lb = bx.v[j]
                lb.visible = j < count
                if j < count
                    lb.translation = [1680 - (count - j) * 104, 0]
                    if isHead
                        lb.text = t.heads[j]
                        lb.color = Mui_Color("dim")
                    else
                        lb.text = it.row.v[j]
                        lb.color = Mui_Color("white")
                    end if
                end if
            end for
            if isHead
                bx.group.text = it.head
                Sa_PaintCrest(bx.crest, invalid)
                Mui_PaintBox(bx, Mui_Color("card"), false)
            else
                bx.n.text = it.row.n
                bx.name.text = it.row.name
                Sa_PaintCrest(bx.crest, it.row)
                on = m.top.active and m.zone = "rows" and m.row = k
                fill = "0x1C1C26FF"
                if on then fill = Mui_Color("raised")
                Mui_PaintBox(bx, fill, on)
            end if
        end if
    end for
end sub

sub onKey()
    key = m.top.key
    if m.zone = "leagues"
        if key = "left"
            if m.at = 0 then m.top.edge = "left" else m.at = m.at - 1
        else if key = "right"
            m.at = Sl_Index(m.at + 1, m.leagues.Count())
        else if key = "up"
            m.top.edge = "up"
        else if key = "down" and m.items.Count() > 1
            m.zone = "rows"
        else if key = "OK" and m.at < m.leagues.Count()
            m.id = m.leagues[m.at].id
            Stv_Fill()
            m.top.event = { action: "table", id: m.id }
        end if
    else if key = "up" or key = "down" or key = "rewind" or key = "fastforward"
        by = 1
        if key = "up" or key = "rewind" then by = -1
        times = 1
        if key = "rewind" or key = "fastforward" then times = 8
        for n = 1 to times
            nextAt = m.row + by
            if nextAt >= 0 and nextAt < m.items.Count() and m.items[nextAt].head <> invalid then nextAt = nextAt + by
            if nextAt < 1
                if n = 1 then m.zone = "leagues"
                exit for
            end if
            if nextAt >= m.items.Count() then exit for
            m.row = nextAt
        end for
    else if key = "left"
        m.top.edge = "left"
    else if key = "OK"
        r = m.items[m.row].row
        if r <> invalid then m.top.event = { action: "team", lg: m.id, id: r.id, name: r.short, abbr: r.abbr, logo: r.logo }
    end if
    Stv_Paint()
end sub
