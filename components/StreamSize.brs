' How tall a source's card is. Roku only measures text it is showing, so the lines
' are counted from the letters, a little on the safe side.

function Stream_Lines(text as string, perLine as integer, most as integer) as integer
    if text = "" then return 0
    n = 0
    for each part in text.Split(Chr(10))
        size = Len(part)
        n = n + 1
        if size > perLine then n = n + Int((size - 1) / perLine)
    end for
    if n > most then n = most
    return n
end function

' Empty lines and spaces at the ends only make a card taller.
function Stream_Tidy(text as string) as string
    out = []
    for each part in text.Replace(Chr(13), "").Split(Chr(10))
        clean = part.Trim()
        if clean <> "" then out.Push(clean)
    end for
    return out.Join(Chr(10))
end function

function Stream_Height(nameLines as integer, descLines as integer, badges as boolean) as integer
    h = 48 + nameLines * 38
    if descLines > 0 then h = h + 8 + descLines * 31
    if badges then h = h + 46
    if h < 148 then h = 148
    return h
end function
