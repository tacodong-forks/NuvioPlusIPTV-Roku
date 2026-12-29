sub init()
    m.label = m.top.findNode("label")
end sub

sub paint()
    if m.label = invalid then return
    item = m.top.itemContent
    if item = invalid then return
    m.label.width = m.top.width - 40
    m.label.height = m.top.height
    if m.top.height = 66 and m.label.font.size <> 34 then m.label.font.size = 34
    m.label.color = "0xD6D6E0FF"
    if m.top.listHasFocus and (m.top.itemHasFocus or m.top.focusPercent > 0.5) then m.label.color = "0x0C0C0FFF"
    if item.title <> m.label.text then Cjk_Text(m.label, item.title)
end sub
