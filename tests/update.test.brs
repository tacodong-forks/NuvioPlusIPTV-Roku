' uses: components/Util.brs components/tasks/UpdateTask.brs
sub Main()
    ok = true
    ok = Check("upstream's repository without a fork setting", Upd_Repo(), "Esmequiinn/NuvioTVSmart-Roku") and ok
    ok = Check("Spanish notes", Upd_Changelog("es"), "CHANGELOG.es.md") and ok
    ok = Check("other notes", Upd_Changelog("fr"), "CHANGELOG.md") and ok
    ok = Check("name without a fork setting", App_Name("Nuvio TV"), "Nuvio TV") and ok
    ok = Check("newer version", Upd_Newer(Upd_Parts("v0.2.0"), Upd_Parts("0.1.9")), true) and ok
    ok = Check("same version", Upd_Newer(Upd_Parts("v0.1.0"), Upd_Parts("0.1.0")), false) and ok
    if ok then print "ALL PASSED"
end sub

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if got = want then return true
    print "FAILED "; name; ": got "; got; ", want "; want
    return false
end function
