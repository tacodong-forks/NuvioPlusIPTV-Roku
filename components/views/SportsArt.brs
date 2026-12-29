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
