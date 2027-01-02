' How tall a source's card is, in Android TV's measures. Roku only measures text it
' is showing, so the lines are counted from the letters, a little on the safe side.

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

' A name's line is 48 high, a description's 32, the badges 40, and 8 between them.
function Stream_Height(nameLines as integer, descLines as integer, badges as boolean) as integer
    h = 64 + nameLines * 48
    if descLines > 0 then h = h + 8 + descLines * 32
    if badges then h = h + 52
    if h < 160 then h = 160
    return h
end function
