' The menu rows for moving channels and groups.

sub Order_Items(items as object, ev as object)
    if not Bool_Of(ev.move, false) then return
    items.Push({ id: "orderMove", label: L("Mover canal") })
    if not Bool_Of(ev.moved, false) then return
    if Bool_Of(ev.inFavs, false)
        items.Push({ id: "orderReset", label: L("Ordenar favoritos como en la lista") })
    else
        items.Push({ id: "orderReset", label: L("Volver al orden de la lista") })
    end if
end sub

sub Order_GroupItems(items as object, ev as object)
    items.Push({ id: "orderMoveGroup", label: L("Mover grupo") })
    if Bool_Of(ev.moved, false) then items.Push({ id: "orderResetGroups", label: L("Volver al orden de la lista") })
end sub

function Order_Sheet(choice as string, data as dynamic) as boolean
    what = ""
    if choice = "orderMove" then what = "move"
    if choice = "orderReset" then what = "reset"
    if choice = "orderMoveGroup" then what = "moveGroup"
    if choice = "orderResetGroups" then what = "resetGroups"
    if what = "" then return false
    m.livePage.command = { action: "order", what: what, group: Str_Of(data.group), src: Str_Of(data.src) }
    Live_FocusBack()
    return true
end function
