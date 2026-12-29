' League Networks: each league's own channel, with what's on now and next.
sub init()
    m.list = m.top.findNode("list")
    m.side = m.top.findNode("side")
    m.none = m.top.findNode("none")
    m.at = 0
    m.first = 0
    m.nets = []
end sub

sub Snv_Build()
    Iptv_SetFont(m.none, 26, false)
    m.none.color = Mui_Color("dim")
    m.rows = []
    for i = 0 to 7
        bx = Mui_Box(m.list, "pkg:/images/card.9.png")
        bx.g.translation = [6, 6 + i * 118]
        Mui_SizeBox(bx, 834, 106)
        bx.disc = bx.g.createChild("Poster")
        bx.disc.uri = "pkg:/images/circle.png"
        bx.disc.translation = [21, 18]
        bx.disc.width = 70
        bx.disc.height = 70
        bx.mark = Sa_Label(bx.g, 21, 18, 70, 70, 20, true, "center")
        bx.name = Sa_Label(bx.g, 112, 14, 580, 40, 28, true)
        bx.dot = bx.g.createChild("Poster")
        bx.dot.uri = "pkg:/images/circle.png"
        bx.dot.translation = [112, 69]
        bx.dot.width = 11
        bx.dot.height = 11
        bx.dot.blendColor = Mui_Color("live")
        bx.line = Sa_Label(bx.g, 112, 56, 590, 36, 21)
        bx.line.color = Mui_Color("dim")
        bx.more = Sa_Label(bx.g, 700, 0, 114, 106, 20, false, "right")
        bx.more.color = Mui_Color("dim")
        m.rows.Push(bx)
    end for
    m.sName = Sa_Label(m.side, 0, 0, 800, 36, 24)
    m.sName.color = Mui_Color("dim")
    m.sTitle = Sa_Label(m.side, 0, 44, 800, 90, 36, true)
    m.sTitle.wrap = true
    m.sTitle.vertAlign = "top"
    m.sTime = Sa_Label(m.side, 0, 142, 800, 36, 23)
    m.sText = Sa_Label(m.side, 0, 190, 800, 150, 23)
    m.sText.wrap = true
    m.sText.vertAlign = "top"
    m.sText.color = "0xB9B9B9FF"
    m.sNext = Sa_Label(m.side, 0, 352, 800, 36, 23)
    m.sNext.color = "0xB9B9B9FF"
    m.sHint = Sa_Label(m.side, 0, 410, 800, 36, 21)
    m.sHint.color = Mui_Color("dim")
end sub

sub onData()
    if m.rows = invalid then Snv_Build()
    m.nets = []
    if type(m.top.data) = "roAssociativeArray" and type(m.top.data.nets) = "roArray" then m.nets = m.top.data.nets
    m.at = Sl_Index(m.at, m.nets.Count())
    Snv_Paint()
end sub

sub onActive()
    if m.rows <> invalid then Snv_Paint()
end sub

sub Snv_Paint()
    m.none.visible = m.nets.Count() = 0
    m.none.text = L("Buscando en tus canales...")
    m.side.visible = m.nets.Count() > 0
    m.first = Sl_First(m.first, m.at, m.nets.Count(), 7)
    for i = 0 to m.rows.Count() - 1
        bx = m.rows[i]
        k = m.first + i
        bx.g.visible = k < m.nets.Count()
        if bx.g.visible
            net = m.nets[k]
            on = m.top.active and k = m.at
            fill = "0x1C1C26FF"
            if on then fill = Mui_Color("raised")
            Mui_PaintBox(bx, fill, on)
            bx.disc.blendColor = "0x" + net.color + "FF"
            bx.mark.text = net.mark
            bx.name.text = net.name
            bx.more.text = ""
            if net.count > 0 then bx.more.text = L("+{n} más").Replace("{n}", net.count.ToStr())
            bx.dot.visible = net.cur <> invalid
            x = 112
            if net.cur <> invalid then x = 132
            bx.line.translation = [x, 56]
            bx.line.text = Snv_Line(net)
        end if
    end for
    if m.nets.Count() = 0 then return
    net = m.nets[m.at]
    m.sName.text = net.name
    if net.lead <> invalid then m.sName.text = net.name + "  ·  " + Str_Shown(net.lead.n)
    m.sTitle.text = ""
    m.sTime.text = ""
    m.sText.text = ""
    m.sNext.text = ""
    if net.cur <> invalid
        m.sTitle.text = Str_Shown(net.cur.t)
        m.sTime.text = Sa_Time(net.cur.a) + " - " + Sa_Time(net.cur.b)
        m.sText.text = Str_Shown(Str_Of(net.cur.d))
    else
        m.sTitle.text = Snv_Line(net)
    end if
    if net.after <> invalid then m.sNext.text = L("Después: {t}").Replace("{t}", Str_Shown(net.after.t)) + "  ·  " + Sa_Time(net.after.a)
    m.sHint.text = ""
    if net.lead <> invalid then m.sHint.text = L("OK: ver en pantalla completa  ·  *: otras copias")
end sub

function Snv_Line(net as object) as string
    if net.lead = invalid then return L("No está en tus listas")
    if net.cur <> invalid
        s = L("Ahora: {t}").Replace("{t}", Str_Shown(net.cur.t))
        if net.after <> invalid then s = s + "  ·  " + L("Después: {t}").Replace("{t}", Str_Shown(net.after.t))
        return s
    end if
    if net.after <> invalid then return L("Después: {t}").Replace("{t}", Str_Shown(net.after.t)) + "  ·  " + Sa_Time(net.after.a)
    return L("Este canal no tiene guía.")
end function

sub onKey()
    key = m.top.key
    if key = "up"
        if m.at = 0 then m.top.edge = "up" else m.at = m.at - 1
    else if key = "down"
        m.at = Sl_Index(m.at + 1, m.nets.Count())
    else if key = "left"
        m.top.edge = "left"
    else if (key = "OK" or key = "play") and m.at < m.nets.Count()
        m.top.event = { action: "network", at: m.at }
    else if key = "options" and m.at < m.nets.Count()
        m.top.event = { action: "copies", at: m.at }
    end if
    if m.rows <> invalid then Snv_Paint()
end sub
