' uses: components/Config.brs components/Util.brs components/I18n.brs components/Store.brs components/ProfilePayload.brs components/ProfileWelcome.brs components/ProfileMenuOrder.brs
sub Main()
    a = WireRow(1, "Server primary")
    b = WireRow(2, "Server secondary")
    b.uses_primary_addons = true
    b.uses_primary_plugins = true
    b.avatar_id = "remote-avatar"
    b.profile_background_id = "remote-background"
    c = WireRow(3, "Other device")
    c.avatar_url = "avatar"
    c.profile_background_url = "background"
    edits = { "1": { name: "Renamed" }, "2": { name: "", avatar_color_hex: "", avatar_id: "" } }
    out = Prof_Payload([a, b, c], edits, [])
    pass = TestValue("full list retained", out.Count(), 3)
    addons = St_ParseAddonEntries(["legacy.example/manifest.json", { url: "disabled.example", enabled: false }])
    pass = TestValue("legacy addon stays on", addons[0].enabled, true) and pass
    pass = TestValue("disabled addon stays installed", addons[1].url, "https://disabled.example") and pass
    pass = TestValue("disabled addon stays off", addons[1].enabled, false) and pass
    pass = TestValue("explicit rename", out[0].name, "Renamed") and pass
    pass = TestValue("empty edits do not wipe complete fields", FormatJson(out[1]), FormatJson(b)) and pass
    pass = TestValue("other device retained", FormatJson(out[2]), FormatJson(c)) and pass
    pass = TestValue("explicit delete only", Prof_Payload([a,b,c], {}, [1,2]).Count(), 2) and pass
    pass = TestValue("refuse missing primary", Prof_Payload([b,c], {}, []) = invalid, true) and pass
    pass = TestValue("refuse non-array", Prof_Payload({}, {}, []) = invalid, true) and pass
    pass = TestValue("refuse duplicate slot", Prof_Payload([a,a], {}, []) = invalid, true) and pass
    pass = TestValue("refuse creation collision", Prof_Payload([a,b], { "2": { create:true, name:"New" } }, []) = invalid, true) and pass
    pass = TestValue("refuse recreating removed row", Prof_Payload([a], { "2": { name:"New" } }, []) = invalid, true) and pass
    b.Delete("avatar_id")
    pass = TestValue("refuse incomplete row", Prof_Payload([a,b,c], edits, []) = invalid, true) and pass
    out = Prof_Payload([a,c], { "3": { avatar_id:"chosen", profile_background_id:"selected" }, "4": { create:true, name:"New" } }, [])
    pass = TestValue("intentional avatar replaces URL", out[1].avatar_id = "chosen" and out[1].avatar_url = invalid, true) and pass
    pass = TestValue("intentional background replaces URL", out[1].profile_background_id = "selected" and out[1].profile_background_url = invalid, true) and pass
    pass = TestValue("new entry appended", out[2].name, "New") and pass
    pass = TestValue("copy verifies target", Prof_CopyApplied([{ source_profile_id:1, target_profile_id:2, tv_status:"copied" }], 1, 3), false) and pass
    pass = TestValue("copy accepts unchanged", Prof_CopyApplied([{ source_profile_id:1, target_profile_id:2, tv_status:"unchanged" }], 1, 2), true) and pass
    pass = TestValue("new install only", Prof_WelcomeEligible(false,false,false,false), true) and pass
    pass = TestValue("welcome skip all existing signals", Prof_WelcomeEligible(true,false,false,false) or Prof_WelcomeEligible(false,true,false,false) or Prof_WelcomeEligible(false,false,true,false) or Prof_WelcomeEligible(false,false,false,true), false) and pass
    order = Prof_MenuSorted(["sports", "sports", "bad", "live"])
    pass = TestValue("unique recognized menu entries", order.Count() = 10 and order[0] = "sports" and order[1] = "live", true) and pass
    pass = TestValue("move menu item", Prof_MenuMove(order,"sports",1) and order[0] = "live" and order[1] = "sports", true) and pass
    pass = TestValue("no move past start", Prof_MenuMove(order,"live",-1), false) and pass
    create = Prof_Pending({ "2": { create:true, name:"New" } }, [])
    rename = Prof_Pending({ "1": { name:"Local rename" } }, [])
    plan = Prof_Plan([a], rename)
    pass = TestValue("transport failure retains edits", Prof_AfterPost(plan, 0).dirty, true) and pass
    pass = TestValue("5xx retains edits", Prof_AfterPost(plan, 503).edits["1"].name, "Local rename") and pass
    pass = TestValue("failed pull is retryable", Prof_Plan(invalid, rename).issue, "retry") and pass
    pass = TestValue("pull does not replace pending rename", Prof_Overlay([{ id:"n1", remote:1, name:"Server" }], [], rename)[0].name, "Local rename") and pass
    pass = TestValue("pull does not erase pending create", Prof_Overlay([{ id:"n1", remote:1 }], [{ id:"n2", remote:2, name:"New" }], create)[1].name, "New") and pass
    plan = Prof_Plan([a, WireRow(2, "New")], create)
    pass = TestValue("lost response resolves without a second write", not plan.collision and plan.out = invalid and not Prof_AfterPost(plan, 0).dirty, true) and pass
    plan = Prof_Plan([a, WireRow(2, "Other device")], create)
    pass = TestValue("slot collision drops create and reports once", plan.collision and not Prof_AfterPost(plan, 0).dirty and not Prof_Plan([a], Prof_AfterPost(plan, 0)).collision, true) and pass
    plan = Prof_Plan([a,b], rename)
    pass = TestValue("incomplete rows keep edits and do not write", plan.issue = "incomplete" and plan.out = invalid and Prof_AfterPost(plan, 0).dirty, true) and pass
    St_Set("profilesDirty", true)
    plan = Prof_Plan(invalid, Prof_Pending({}, []))
    Prof_SavePending(Prof_AfterPost(plan, 0))
    pass = TestValue("legacy dirty bit clears without a write", plan.out = invalid and not St_Get("profilesDirty", true), true) and pass
    Prof_SavePending(Prof_Pending({ "1": { name:"Unsaved" } }, [2]))
    Prof_DiscardPending()
    pass = TestValue("sign-out clears previous account changes", not St_Get("profilesDirty", true) and St_Get("profileEdits", {}).Count() = 0 and St_Get("profilesGone", []).Count() = 0, true) and pass
    snapshot = Prof_Pending({ "1": { name:"Sent", avatar_id:"sent-avatar" }, "4": { name:"Then deleted" } }, [2])
    latest = Prof_Pending({ "1": { name:"Phone rename", avatar_id:"sent-avatar", profile_background_id:"new-bg" }, "5": { create:true, name:"Phone created" } }, [2,4])
    pending = Prof_Reconcile(snapshot, Prof_Pending({}, []), latest)
    pass = TestValue("in-flight phone fields survive by slot", pending.dirty and pending.edits["1"].Count() = 2 and pending.edits["1"].name = "Phone rename" and pending.edits["1"].profile_background_id = "new-bg" and not pending.edits.DoesExist("4") and pending.edits["5"].create, true) and pass
    pass = TestValue("only new deletion remains", pending.gone.Count() = 1 and pending.gone[0] = 4, true) and pass
    pending = Prof_Reconcile(snapshot, snapshot, latest)
    pass = TestValue("failed upload does not restore removed edits or erase new ones", pending.edits["1"].avatar_id = "sent-avatar" and pending.edits["1"].name = "Phone rename" and not pending.edits.DoesExist("4") and pending.gone.Count() = 2, true) and pass
    if pass then print "PASS profile setup" else print "FAIL profile setup"
end sub

function WireRow(idx as integer, name as string) as object
    return { profile_index: idx, name: name, avatar_color_hex: "#112233", uses_primary_addons: false, uses_primary_plugins: false, avatar_id: invalid, avatar_url: invalid, profile_background_id: invalid, profile_background_url: invalid }
end function

function TestValue(label as string, actual as dynamic, expected as dynamic) as boolean
    if actual = expected then return true
    print "FAIL "; label
    return false
end function
