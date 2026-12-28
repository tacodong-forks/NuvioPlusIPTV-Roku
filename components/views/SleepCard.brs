sub init()
    m.title = m.top.findNode("title")
    m.top.findNode("head").text = L("Temporizador de apagado")
    m.top.findNode("line").text = L("OK: seguir viendo")
end sub

sub onLeft()
    m.title.text = L("Se detendrá en {n} s").Replace("{n}", m.top.left.ToStr())
end sub

' Back hides the warning, the timer goes on. Other keys wait for an answer.
function onKeyEvent(key as string, press as boolean) as boolean
    m.global.setField("uiAct", "SleepCard.onKeyEvent")
    if not press then return true
    if key = "OK" then m.top.chosen = "keep"
    if key = "back" then m.top.chosen = "hide"
    return true
end function
