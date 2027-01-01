function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    if key = "back"
        m.top.event = "back"
        return true
    else if key = "left"
        rows = m.top.findNode("personCredits")
        at = rows.rowItemFocused
        if not rows.isInFocusChain() or at[1] = 0
            m.top.event = "menu"
            return true
        end if
    else if key = "up" and m.top.findNode("personCredits").isInFocusChain()
        m.top.event = "aboveCredits"
        return true
    end if
    return false
end function
