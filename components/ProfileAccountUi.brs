sub Prof_AccountRun()
    if m.profOverviewTask <> invalid then return
    m.profOverviewTask = CreateObject("roSGNode", "AccountTask")
    m.profOverviewTask.mode = "profileOverview"
    m.profOverviewTask.observeField("result", "onProfAccountResult")
    m.profOverviewTask.control = "RUN"
    Toast_Show(L("Cargando..."))
end sub

sub onProfAccountResult(event as object)
    m.profOverviewTask = invalid
    if not m.settingsOpen or m.sheet.visible or not St_NuvioLinked() then return
    r = event.getData()
    if r.ok <> true
        Toast_Show(L("No se pudo cargar el resumen de sincronización."))
        return
    end if
    labels = [L("Complementos"), L("Plugins"), L("Biblioteca"), L("Seguir viendo"), L("Vistos")]
    Sheet_Open({ title: L("Cuenta de Nuvio"), subtitle: labels.Join(" / "), items: r.items, side: true }, "profOverview", {})
end sub
