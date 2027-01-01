' SceneGraph Label does not expose an outline. Use four offset copies only
' when explicitly selected, preserving Roku's CJK fallback on every copy.
sub Opt_Outline(on as boolean)
    if m.subOutline = invalid then m.subOutline = []
    if on and m.subOutline.Count() = 0
        for i = 0 to 3
            lbl = CreateObject("roSGNode", "Label")
            lbl.setFields({ width: 1600, horizAlign: "center", vertAlign: "bottom", wrap: true, maxLines: 4, color: "0x000000FF" })
            m.subLayer.insertChild(lbl, 2 + i)
            m.subOutline.Push(lbl)
        end for
    end if
    for each lbl in m.subOutline
        lbl.visible = on
    end for
end sub

sub Opt_OutlineText(text as string, y as integer, h as integer)
    if m.subOutline = invalid or m.subOutline.Count() = 0 then return
    if not m.subOutline[0].visible then return
    offsets = [[-2, -2], [2, -2], [-2, 2], [2, 2]]
    for i = 0 to offsets.Count() - 1
        lbl = m.subOutline[i]
        lbl.height = h
        lbl.translation = [160 + offsets[i][0], y + offsets[i][1]]
        Cjk_Text(lbl, text)
    end for
end sub
