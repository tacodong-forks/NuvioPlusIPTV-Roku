' uses: components/Util.brs components/LiveAccess.brs components/Vod.brs components/VodBuild.brs components/Addon.brs
function St_ActiveProfile() as object
    return { id: "p" }
end function

function St_Get(name as string, fallback as dynamic) as dynamic
    if name = "iptvPrefs_p" and m.lockVod = true then return { pin: "1234" }
    if name = "iptvLists" then return [{ id: "A" }]
    return fallback
end function

function L(t as string) as string
    return t
end function

sub Check(name as string, ok as boolean)
    if ok
        m.passed = m.passed + 1
    else
        m.failed = m.failed + 1
        print "FAILED: "; name
    end if
end sub

sub Build(title as string)
    Vod_Begin("x")
    Vod_From("A")
    Vod_AddM3u({ n: title + " (1997)", g: "Cat 1", l: "" }, "http://t/movie/u/p/1.mp4")
    Vod_Finish()
end sub

sub Main()
    m.passed = 0
    m.failed = 0
    fs = CreateObject("roFileSystem")
    Build("Titanic")
    ref = Vod_RefOf("movie", "titanic", "1997")
    Check("used from tmp", Left(Vod_Dir(), 5) = "tmp:/")
    Check("found", Vod_Find(ref).Count() = 1)
    ' The Roku empties the cache folder during the guide.
    Vod_Clear("cachefs:/iptv_vod_p")
    m.vodInfo = invalid
    Check("found after the folder was emptied", Vod_Find(ref).Count() = 1)
    Vod_Resave()
    Check("saved again", fs.Exists("cachefs:/iptv_vod_p_a_groups.json"))
    ' The next start: only the saved copy is left.
    Vod_Clear("tmp:/iptv_vod_p")
    m.vodInfo = invalid
    Check("used from the saved copy", Left(Vod_Dir(), 9) = "cachefs:/" and Vod_Find(ref).Count() = 1)
    Vod_CopyTo("tmp:/")
    Check("back in tmp", Left(Vod_Dir(), 5) = "tmp:/" and Vod_Find(ref).Count() = 1)
    Build("Avatar")
    Check("a new list replaces it", Vod_Find(ref).Count() = 0 and Vod_Find(Vod_RefOf("movie", "avatar", "1997")).Count() = 1)
    Vod_Clear("tmp:/iptv_vod_p")
    m.vodInfo = invalid
    Check("and the saved copy", Vod_Find(ref).Count() = 0 and Vod_Find(Vod_RefOf("movie", "avatar", "1997")).Count() = 1)
    Check("provider tags predict language", Vod_Foreign("", "FR: Example", "Movies") and not Vod_Foreign("en-US", "FR: Example", "Movies"))
    m.lockVod = false
    Vod_Begin("adult")
    Vod_From("A")
    Vod_AddM3u({ n: "Safe Movie", g: "Movies" }, "http://example.invalid/movie/1.mp4")
    Vod_AddM3u({ n: "Tagged Movie", g: "Movies", adult: "1" }, "http://example.invalid/movie/2.mp4")
    Vod_Finish()
    ref = Vod_RefOf("movie", "tagged movie", "")
    Check("tagged title is available without PIN", Vod_Find(ref).Count() = 1)
    m.lockVod = true
    Check("tagged title is locked in a mixed category", Vod_Find(ref).Count() = 0 and Vod_Find(Vod_RefOf("movie", "safe movie", "")).Count() = 1)
    if m.failed = 0 then print "ALL PASSED" else print "FAILED "; m.failed
end sub
