' uses: components/Util.brs components/I18n.brs components/Config.brs components/ForkConfig.brs components/Store.brs
sub Main()
    ok = true
    St_SaveAddons([{ url: "https://One.example/Token", enabled: true }, { url: "https://two.example", enabled: true }])
    St_ToggleAddon(0)
    saved = ParseJson(FormatJson(St_Get(St_AddonsKey() + "_enabled", {})))
    if saved.Count() <> 1 or saved[LCase("https://One.example/Token")] <> false then ok = false: print "switch not kept "; FormatJson(saved)
    if St_Addons(true).Count() <> 1 or St_Addons().Count() <> 2 then ok = false: print "off add-on still used or lost"
    St_ToggleAddon(0)
    if St_Addons(true).Count() <> 2 then ok = false: print "did not come back"
    if ok then print "ALL PASSED" else print "FAILED"
end sub
