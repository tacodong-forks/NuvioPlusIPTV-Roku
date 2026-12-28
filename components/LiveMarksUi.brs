' The small LIVE and NEW tags in the guide and in Live TV's search.
' LiveMarks.brs reads them from the titles.

function Marks_Tag(parent as object, text as string, color as string) as object
    g = parent.createChild("Group")
    bg = g.createChild("Poster")
    bg.uri = "pkg:/images/badge.9.png"
    bg.height = 26
    bg.blendColor = color
    lb = g.createChild("Label")
    lb.font = "font:MediumBoldSystemFont"
    lb.font.size = 17
    lb.color = "0xFFFFFFFF"
    lb.text = text
    w = lb.boundingRect().width
    if w < 10 then w = Len(text) * 11
    w = Int(w) + 18
    lb.width = w
    lb.height = 26
    lb.horizAlign = "center"
    lb.vertAlign = "center"
    bg.width = w
    return { g: g, w: w }
end function

function Marks_Tags(parent as object) as object
    return { live: Marks_Tag(parent, L("EN VIVO"), "0xE53935FF"), isNew: Marks_Tag(parent, L("NUEVO"), "0x2E6FD8FF") }
end function

' Places the tags wanted from x on, and returns the room they take
function Marks_Place(tags as object, live as boolean, isNew as boolean, x as integer, y as integer) as integer
    at = x
    tags.live.g.visible = live
    if live
        tags.live.g.translation = [at, y]
        at = at + tags.live.w + 8
    end if
    tags.isNew.g.visible = isNew
    if isNew
        tags.isNew.g.translation = [at, y]
        at = at + tags.isNew.w + 8
    end if
    return at - x
end function

' A program in the guide: tags before the title, when there is room for some of it too
sub Marks_Cell(node as object, cell as object, w as integer)
    live = Bool_Of(cell.live, false) and w > 220
    isNew = Bool_Of(cell.isNew, false) and w > 220
    if node.tags = invalid
        if not live and not isNew then return
        node.tags = Marks_Tags(node.g)
    end if
    y = node.title.translation[1]
    room = Marks_Place(node.tags, live, isNew, 16, y + Int((node.title.height - 26) / 2))
    if room = 0 then return
    node.title.translation = [16 + room, y]
    node.title.width = node.title.width - room
end sub

' The panel above the guide. x is where its own "on now" badge would go.
sub Marks_Info(cell as dynamic, onNow as boolean, x as integer)
    live = false
    isNew = false
    if type(cell) = "roAssociativeArray"
        live = Bool_Of(cell.live, false) and not onNow
        isNew = Bool_Of(cell.isNew, false)
    end if
    if m.infoTags = invalid
        if not live and not isNew then return
        m.infoTags = Marks_Tags(m.guideGroup)
    end if
    if onNow then x = x + 124
    Marks_Place(m.infoTags, live, isNew, x, 119)
end sub
