' Shared Sports scene artwork. Nodes are painted in place when a slot is reused.
function Sa_Label(parent as object, x as integer, y as integer, w as integer, h as integer, size as integer, bold = false as boolean, align = "left" as string) as object
    lb = parent.createChild("Label")
    Iptv_SetFont(lb, size, bold)
    lb.translation = [x, y]
    lb.width = w
    lb.height = h
    lb.vertAlign = "center"
    lb.horizAlign = align
    return lb
end function

function Sa_Crest(parent as object, x as integer, y as integer, size as integer) as object
    g = parent.createChild("Group")
    g.translation = [x, y]
    plate = g.createChild("Poster")
    plate.uri = "pkg:/images/circle.png"
    plate.width = size
    plate.height = size
    plate.blendColor = Mui_Color("raised")
    initials = Sa_Label(g, 0, 0, size, size, Int(size * 0.26), true, "center")
    logo = g.createChild("Poster")
    logo.width = size
    logo.height = size
    logo.loadWidth = size
    logo.loadHeight = size
    logo.loadDisplayMode = "scaleToFit"
    logo.observeField("loadStatus", "Sa_CrestLoaded")
    return { g: g, logo: logo, initials: initials, plate: plate }
end function

sub Sa_PaintCrest(c as object, team as dynamic)
    c.g.visible = team <> invalid
    if team = invalid then return
    name = Str_Of(team.abbr)
    if name = "" then name = Left(Str_Of(team.name), 3)
    c.initials.text = UCase(name)
    uri = Sa_LogoUri(Str_Of(team.logo), c.logo.loadWidth)
    if c.logo.uri <> uri then c.logo.uri = uri
    c.logo.visible = uri <> ""
    ' Keep the fallback behind the texture, but not behind transparent loaded logos.
    ready = uri <> "" and c.logo.loadStatus = "ready"
    c.plate.visible = not ready
    c.initials.visible = not ready
end sub

sub Sa_CrestLoaded(event as object)
    p = event.getRoSGNode()
    g = p.getParent()
    ready = p.uri <> "" and p.loadStatus = "ready"
    g.getChild(0).visible = not ready
    g.getChild(1).visible = not ready
end sub

function Sa_Time(t as integer) as string
    d = CreateObject("roDateTime")
    d.FromSeconds(t)
    d.ToLocalTime()
    return Fmt_Clock(d)
end function

function Sa_Chip(parent as object, w as integer, h as integer, size as integer) as object
    p = Mui_Box(parent, "pkg:/images/pill40.9.png")
    Mui_SizeBox(p, w, h)
    p.lb = Sa_Label(p.g, 4, 0, w - 8, h, size, true, "center")
    return p
end function

sub Sa_TeamTint(p as object, team as dynamic)
    p.visible = false
    if team = invalid then return
    hex = Str_Of(team.color)
    if Len(hex) <> 6 or not Sp_Rx("^[0-9a-fA-F]{6}$").IsMatch(hex) then return
    p.blendColor = "0x" + hex + "FF"
    p.visible = true
end sub

function Sa_LogoUri(uri as string, size as integer) as string
    at = Instr(1, uri, "a.espncdn.com/i/")
    if at = 0 then return uri
    if Sp_Rx("/teamlogos/(nfl|nba|wnba|mlb|nhl|ncaa)/500/").IsMatch(uri) then uri = uri.Replace("/500/", "/500-dark/")
    return "https://a.espncdn.com/combiner/i?img=/i/" + Mid(uri, at + 16) + "&w=" + size.ToStr() + "&h=" + size.ToStr()
end function

' ---- team colors ----

' A team's color as Android's cards use it: strong, never pale or black.
function Sa_Vivid(hex as string) as object
    if Len(hex) <> 6 or not Sp_Rx("^[0-9a-fA-F]{6}$").IsMatch(hex) then hex = "3a3f4a"
    c = [Val(Left(hex, 2), 16), Val(Mid(hex, 3, 2), 16), Val(Right(hex, 2), 16)]
    hi = c[0]
    lo = c[0]
    for each v in c
        if v > hi then hi = v
        if v < lo then lo = v
    end for
    out = { h: 0.0, s: 0.0, v: hi / 255.0 }
    if hi > 0 then out.s = (hi - lo) / (1.0 * hi)
    if hi > lo
        d = 1.0 * (hi - lo)
        if hi = c[0]
            out.h = 60 * (c[1] - c[2]) / d
        else if hi = c[1]
            out.h = 120 + 60 * (c[2] - c[0]) / d
        else
            out.h = 240 + 60 * (c[0] - c[1]) / d
        end if
        if out.h < 0 then out.h = out.h + 360
    end if
    if out.s < 0.15 or out.v < 0.09
        out.s = 0.06
        out.v = Sa_Between(out.v, 0.24, 0.46)
    else
        out.s = Sa_Between(out.s, 0.74, 0.94)
        out.v = Sa_Between(out.v, 0.46, 0.84)
    end if
    return out
end function

function Sa_Between(v as float, lo as float, hi as float) as float
    if v < lo then return lo
    if v > hi then return hi
    return v
end function

function Sa_Paint(c as object) as string
    n = Int(c.h / 60) mod 6
    f = c.h / 60 - Int(c.h / 60)
    p = c.v * (1 - c.s)
    q = c.v * (1 - c.s * f)
    t = c.v * (1 - c.s * (1 - f))
    sets = [[c.v, t, p], [q, c.v, p], [p, c.v, t], [p, q, c.v], [t, p, c.v], [c.v, p, q]]
    out = "0x"
    for each part in sets[n]
        out = out + Right("0" + StrI(Int(part * 255 + 0.5), 16).Trim(), 2)
    end for
    return UCase(out).Replace("0X", "0x") + "FF"
end function

' The two colors of a card. Close ones are set apart, so both sides show.
function Sa_Pair(a as string, b as string) as object
    x = Sa_Vivid(a)
    y = Sa_Vivid(b)
    gap = Abs(x.h - y.h)
    if gap > 180 then gap = 360 - gap
    if gap < 26 and Abs(x.v - y.v) < 0.18
        if x.v >= y.v then y.v = y.v * 0.62 else x.v = x.v * 0.62
    end if
    return [Sa_Paint(x), Sa_Paint(y)]
end function

' Fades the second color over a box: size is card, band, hero or wide.
function Sa_Duo(bx as object, size as string, w as integer, h as integer) as object
    d = { bx: bx }
    for each layer in ["b", "s"]
        p = bx.g.createChild("Poster")
        p.uri = "pkg:/images/duo_" + size + "_" + layer + ".png"
        p.width = w
        p.height = h
        d[layer] = p
    end for
    return d
end function

function Sa_Look(id as string) as object
    if m.saLook = invalid then m.saLook = ParseJson(ReadAsciiFile("pkg:/components/data/sports-look.json"))
    v = m.saLook[id]
    if v = invalid then return {}
    return v
end function

' Returns the first color, for the box itself.
function Sa_PaintDuo(d as object, a as dynamic, b as dynamic, league as string) as string
    ca = ""
    cb = ""
    if a <> invalid then ca = Str_Of(a.color)
    if b <> invalid then cb = Str_Of(b.color)
    if a = invalid and b = invalid
        ca = Str_Of(Sa_Look(league).c)
        cb = ca
    end if
    pair = Sa_Pair(ca, cb)
    d.b.blendColor = pair[1]
    return pair[0]
end function

' A league's logo, or nothing if it only works recolored.
function Sa_Mark(id as string, size as integer) as string
    look = Sa_Look(id)
    uri = Str_Of(look.m)
    if uri = "" or look.w <> invalid then return ""
    s = (size * 2).ToStr()
    if Instr(1, uri, "combiner/i?img=") > 0
        cut = Instr(1, uri, "&w=")
        if cut > 0 then uri = Left(uri, cut - 1)
        return uri + "&w=" + s + "&h=" + s + "&transparent=true"
    end if
    at = Instr(1, uri, "a.espncdn.com/")
    if at = 0 or Instr(1, uri, "/guid/") > 0 then return uri
    return "https://a.espncdn.com/combiner/i?img=/" + Mid(uri, at + 14) + "&w=" + s + "&h=" + s + "&transparent=true"
end function

function Sa_Disc(parent as object, size as integer) as object
    d = { g: parent.createChild("Group"), size: size }
    d.ring = d.g.createChild("Poster")
    d.ring.uri = "pkg:/images/circle.png"
    d.ring.translation = [-5, -5]
    d.ring.width = size + 10
    d.ring.height = size + 10
    d.ring.visible = false
    d.bg = d.g.createChild("Poster")
    d.bg.uri = "pkg:/images/circle.png"
    d.bg.width = size
    d.bg.height = size
    d.text = Sa_Label(d.g, 2, 0, size - 4, size, Int(size * 0.24), true, "center")
    inner = Int(size * 0.62)
    d.logo = d.g.createChild("Poster")
    d.logo.translation = [Int((size - inner) / 2), Int((size - inner) / 2)]
    d.logo.width = inner
    d.logo.height = inner
    d.logo.loadWidth = inner
    d.logo.loadHeight = inner
    d.logo.loadDisplayMode = "scaleToFit"
    return d
end function

sub Sa_PaintDisc(d as object, id as string, short as string)
    c = Str_Of(Sa_Look(id).c)
    if Len(c) <> 6 then c = "2a3040"
    d.bg.blendColor = "0x" + c + "FF"
    uri = Sa_Mark(id, d.size)
    if d.logo.uri <> uri then d.logo.uri = uri
    d.text.visible = uri = ""
    d.text.text = short
end sub
