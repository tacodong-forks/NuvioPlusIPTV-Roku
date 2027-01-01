function Vod_MaxItems() as integer
    if App_Lite() then return 6000
    return 25000
end function

function Vod_MaxBody() as integer
    if App_Lite() then return 10485760
    return 16777216
end function

function Vod_MaxCats() as integer
    if App_Lite() then return 60
    return 150
end function

sub Vod_Begin(sig as string)
    current = Vod_Dir()
    root = "tmp:/iptv_vod_" + Vod_Pid()
    dir = root + "_a_"
    if current = dir then dir = root + "_b_"
    Vod_Clear(dir)
    m.vod = { dir: dir, sig: sig + "|4", groups: [], gidOf: {}, bufs: {}, sizes: {}, counts: {}, shows: {}, idx: [], idxSize: 0, total: 0, tmdb: 0, xtream: [] }
end sub

sub Vod_Clear(prefix as string)
    fs = CreateObject("roFileSystem")
    cut = Instr(1, prefix, "/")
    root = Left(prefix, cut)
    name = Mid(prefix, cut + 1)
    for each f in fs.GetDirectoryListing(root)
        if Left(f, Len(name)) = name then fs.Delete(root + f)
    end for
end sub

' Copies the titles to the other folder. The pointer is written last, so a copy that
' was cut short isn't used.
sub Vod_CopyTo(root as string)
    from = Vod_Dir()
    if from = "" or Left(from, Len(root)) = root then return
    fs = CreateObject("roFileSystem")
    fs.Delete(Vod_Pointer(root))
    dir = root + "iptv_vod_" + Vod_Pid() + "_a_"
    Vod_Clear(root + "iptv_vod_" + Vod_Pid() + "_")
    cut = Instr(1, from, "/")
    name = Mid(from, cut + 1)
    for each f in fs.GetDirectoryListing(Left(from, cut))
        if Left(f, Len(name)) = name
            if not fs.CopyFile(Left(from, cut) + f, dir + Mid(f, Len(name) + 1)) then return
        end if
    end for
    WriteAsciiFile(Vod_Pointer(root), dir)
    m.vodInfo = invalid
end sub

' After the guide: saves the titles again if the Roku emptied the folder.
sub Vod_Resave()
    if not CreateObject("roFileSystem").Exists(Vod_Pointer("cachefs:/")) then Vod_CopyTo("cachefs:/")
end sub

function Vod_Building() as boolean
    return m.vod <> invalid
end function

' The playlist the next titles come from.
sub Vod_From(id as string)
    if m.vod <> invalid then m.vod.lst = id
end sub

' Each playlist has its own groups. "twin": another playlist has one with this name.
function Vod_GroupId(name as string, kind as string, src as string, x as dynamic) as integer
    lid = Str_Of(m.vod.lst)
    gk = lid + "|" + kind + "|" + name
    if m.vod.gidOf.DoesExist(gk) then return m.vod.gidOf[gk]
    gid = m.vod.groups.Count()
    g = { id: gid, name: name, kind: kind, src: src, lst: lid, n: 0, ub: invalid, lb: invalid }
    if m.vod.named = invalid then m.vod.named = {}
    if m.vod.named.DoesExist(kind + "|" + name) then g.twin = true
    m.vod.named[kind + "|" + name] = true
    if x <> invalid then g.x = x
    m.vod.groups.Push(g)
    m.vod.gidOf[gk] = gid
    gs = gid.ToStr()
    m.vod.bufs[gs] = []
    m.vod.sizes[gs] = 0
    m.vod.counts[gs] = 0
    m.vod.shows[gs] = {}
    return gid
end function

function Vod_Field(s as string) as string
    if Instr(1, s, Chr(9)) > 0 then s = s.Replace(Chr(9), " ")
    if Instr(1, s, Chr(13)) > 0 then s = s.Replace(Chr(13), "")
    return s
end function

function Vod_Base(url as string) as string
    q = Instr(1, url, "?")
    path = url
    if q > 0 then path = Left(url, q - 1)
    cut = 0
    p = Instr(1, path, "/")
    while p > 0
        cut = p
        p = Instr(p + 1, path, "/")
    end while
    if cut < 9 then return ""
    return Left(url, cut)
end function

function Vod_Pack(g as object, field as string, value as string) as string
    if value = "" then return ""
    base = g[field]
    if base = invalid
        base = Vod_Base(value)
        g[field] = base
    end if
    if base <> "" and Left(value, Len(base)) = base then return "~" + Mid(value, Len(base) + 1)
    return value
end function

sub Vod_Write(gid as integer, kind as string, letter as string, title as string, year as string, logo as string, tail as string, key as string, tmdb as string, adult = false as boolean)
    v = m.vod
    if v.total >= Vod_MaxItems() or key = "" then return
    gs = gid.ToStr()
    g = v.groups[gid]
    line = v.counts[gs]
    text = letter + Chr(9) + Vod_Field(title) + Chr(9) + year + Chr(9) + Vod_Field(Vod_Pack(g, "lb", logo)) + Chr(9) + tail
    if adult
        text = text + Chr(9) + "@adult"
        g.adult = true
    end if
    v.bufs[gs].Push(text)
    v.sizes[gs] = v.sizes[gs] + Len(text) + 1
    v.counts[gs] = line + 1
    v.total = v.total + 1
    k = "m"
    if kind = "series" then k = "s"
    sk = key + "~" + year
    if adult then sk = sk + "@adult"
    shows = v.shows[gs]
    isNew = not shows.DoesExist(sk)
    if isNew
        shows[sk] = true
        g.n = g.n + 1
    end if
    if isNew or kind <> "series"
        row = key + "~" + year + Chr(9) + k + Chr(9) + gs + Chr(9) + line.ToStr()
        if tmdb <> ""
            row = row + Chr(9) + "T" + tmdb
            v.tmdb = v.tmdb + 1
        end if
        if adult then row = row + Chr(9) + "@adult"
        v.idx.Push(row)
        v.idxSize = v.idxSize + Len(row) + 1
        if v.idxSize > 65536 then Vod_FlushIdx()
    end if
    if v.sizes[gs] > 32768 then Vod_FlushGroup(gs)
end sub

sub Vod_Append(path as string, lines as object)
    if lines.Count() = 0 then return
    ba = CreateObject("roByteArray")
    ba.FromAsciiString(lines.Join(Chr(10)) + Chr(10))
    if CreateObject("roFileSystem").Exists(path) then ba.AppendFile(path) else ba.WriteFile(path)
end sub

sub Vod_FlushGroup(gs as string)
    Vod_Append(m.vod.dir + "g" + gs + ".tsv", m.vod.bufs[gs])
    m.vod.bufs[gs] = []
    m.vod.sizes[gs] = 0
end sub

sub Vod_FlushIdx()
    Vod_Append(m.vod.dir + "idx.tsv", m.vod.idx)
    m.vod.idx = []
    m.vod.idxSize = 0
end sub

function Vod_EpMatch(name as string, isSeries as boolean) as dynamic
    if m.vodEpRes = invalid
        sep = "[\s._\-\[\(]"
        m.vodEpRes = [
            CreateObject("roRegex", "^(.*?)" + sep + "*[Ss](\d{1,2})[\s._\-]*[Ee](\d{1,3})(?!\d)", ""),
            CreateObject("roRegex", "^(.*?)" + sep + "+[Tt](\d{1,2})[\s._\-]*[EeCc](\d{1,3})(?!\d)", ""),
            CreateObject("roRegex", "^(.*?)" + sep + "+(\d{1,2})[xX](\d{2,3})(?!\d)", ""),
            CreateObject("roRegex", "^(.*?)" + sep + "*(?:temporada|temp\.?|season)\s*(\d{1,2})[\s,._\-:]*(?:cap\S{1,2}tulo|cap\.?|episodio|episode|ep\.?|e)\s*(\d{1,3})(?!\d)", "i")
        ]
        m.vodEpOnly = CreateObject("roRegex", "^(.*?)" + sep + "+(?:cap\S{1,2}tulo|cap\.?|episodio|episode|ep\.?|e)\s*(\d{1,3})(?!\d)", "i")
    end if
    for each re in m.vodEpRes
        found = re.Match(name)
        if found.Count() > 3 and found[1].Trim() <> "" then return { show: found[1].Trim(), s: ToInt(found[2], 1), e: ToInt(found[3], 0) }
    end for
    if isSeries
        found = m.vodEpOnly.Match(name)
        if found.Count() > 2 and found[1].Trim() <> "" then return { show: found[1].Trim(), s: 1, e: ToInt(found[2], 0) }
    end if
    return invalid
end function

sub Vod_AddM3u(entry as object, url as string)
    if m.vod.total >= Vod_MaxItems() then return
    name = Str_Of(entry.n)
    kind = "movie"
    seriesUrl = Instr(1, LCase(url), "/series/") > 0
    ep = Vod_EpMatch(name, seriesUrl)
    if ep <> invalid or seriesUrl then kind = "series"
    group = Str_Of(entry.g)
    if group = "" then group = L("Sin grupo")
    if Vod_HideLanguage() and Vod_Foreign(Str_Of(entry.language), name, group) then return
    adult = Vod_AdultValue(entry.adult)
    gid = Vod_GroupId(group, kind, "m3u", invalid)
    g = m.vod.groups[gid]
    if kind = "series"
        show = name
        s = 1
        e = 0
        if ep <> invalid
            show = ep.show
            s = ep.s
            e = ep.e
        end if
        clean = Vod_Clean(show)
        Vod_Write(gid, kind, "E", clean.title, clean.year, Str_Of(entry.l), Vod_Field(Vod_Pack(g, "ub", url)) + Chr(9) + s.ToStr() + Chr(9) + e.ToStr() + Chr(9) + Vod_Tag(name), Vod_Key(clean.title), "", adult)
    else
        clean = Vod_Clean(name)
        Vod_Write(gid, kind, "M", clean.title, clean.year, Str_Of(entry.l), Vod_Field(Vod_Pack(g, "ub", url)) + Chr(9) + Vod_Tag(name) + Chr(9), Vod_Key(clean.title), "", adult)
    end if
end sub

sub Vod_QueueXtream(lst as object)
    if m.vod <> invalid then m.vod.xtream.Push(lst)
end sub

sub Vod_Xtream(lst as object)
    base = Iptv_Server(Str_Of(lst.server))
    x = { base: base, user: Str_Of(lst.user), pass: Str_Of(lst.pass) }
    api = base + "/player_api.php?username=" + x.user.EncodeUriComponent() + "&password=" + x.pass.EncodeUriComponent()
    m.iptvAgent = Str_Of(lst.userAgent)
    for each mode in ["vod", "series"]
        r = Iptv_Fetch(api + "&action=get_" + mode + "_categories", 30000)
        cats = ParseJson(r.body)
        r = invalid
        if type(cats) <> "roArray" then m.vodIncomplete = true
        if type(cats) = "roArray"
            done = 0
            for each c in cats
                if m.vod.total >= Vod_MaxItems() or done >= Vod_MaxCats()
                    m.vodIncomplete = true
                    exit for
                end if
                if type(c) = "roAssociativeArray"
                    done = done + 1
                    cid = Str_Any(c.category_id)
                    cname = Str_Of(c.category_name)
                    if mode = "vod" then action = "get_vod_streams" else action = "get_series"
                    r = Iptv_Fetch(api + "&action=" + action + "&category_id=" + cid.EncodeUriComponent(), 60000)
                    list = invalid
                    if not App_Lite()
                        list = ParseJson(r.body)
                    else if Len(r.body) > Vod_MaxBody()
                        Dbg_Log("vod skip " + mode + " cat=" + cid + " " + Int(Len(r.body) / 1024).ToStr() + "KB")
                    else
                        sleep(30)
                        list = ParseJson(r.body)
                    end if
                    r = invalid
                    sleep(15)
                    if type(list) <> "roArray" then m.vodIncomplete = true
                    if type(list) = "roArray" and list.Count() > 0
                        kind = "movie"
                        if mode = "series" then kind = "series"
                        gid = Vod_GroupId(cname, kind, "xtream", x)
                        g = m.vod.groups[gid]
                        n = 0
                        for each s in list
                            if n >= 2000 or m.vod.total >= Vod_MaxItems() then exit for
                            if type(s) = "roAssociativeArray"
                                n = n + 1
                                Task_Yield(n, 100)
                                rawName = Str_Of(s.name)
                                lang = Str_Of(s.original_language)
                                if lang = "" then lang = Str_Of(s.language)
                                if Vod_HideLanguage() and Vod_Foreign(lang, rawName, cname) then continue for
                                adult = Vod_AdultValue(s.is_adult) or Vod_AdultValue(s.adult) or Vod_AdultValue(s.isAdult) or Vod_AdultValue(c.is_adult)
                                clean = Vod_Clean(rawName)
                                tmdb = Vod_Digits(Str_Any(s.tmdb))
                                if tmdb = "" then tmdb = Vod_Digits(Str_Any(s.tmdb_id))
                                year = Left(Str_Any(s.year), 4)
                                if ToInt(year, 0) < 1900 then year = Left(Str_Any(s.releaseDate), 4)
                                if ToInt(year, 0) < 1900 then year = clean.year
                                key = Vod_Key(clean.title)
                                if mode = "vod"
                                    ext = Str_Of(s.container_extension)
                                    if ext = "" then ext = "mp4"
                                    url = base + "/movie/" + x.user + "/" + x.pass + "/" + Str_Any(s.stream_id) + "." + ext
                                    Vod_Write(gid, kind, "M", clean.title, year, Str_Of(s.stream_icon), Vod_Field(Vod_Pack(g, "ub", url)) + Chr(9) + Vod_Tag(rawName) + Chr(9) + tmdb, key, tmdb, adult)
                                else
                                    Vod_Write(gid, kind, "S", clean.title, year, Str_Of(s.cover), Str_Any(s.series_id) + Chr(9) + Vod_Tag(rawName) + Chr(9) + tmdb, key, tmdb, adult)
                                end if
                            end if
                        end for
                    end if
                    list = invalid
                end if
            end for
        end if
        cats = invalid
    end for
    m.iptvAgent = ""
end sub

function Vod_Finish() as boolean
    v = m.vod
    if v = invalid then return false
    for each lst in v.xtream
        Vod_From(Str_Of(lst.id))
        Vod_Xtream(lst)
    end for
    for each gs in v.bufs
        Vod_FlushGroup(gs)
    end for
    Vod_FlushIdx()
    kept = []
    names = []
    for each g in v.groups
        if g.n > 0
            if g.ub = invalid then g.ub = ""
            if g.lb = invalid then g.lb = ""
            kept.Push(g)
            names.Push(Str_Of(g.lst) + "|" + g.kind + "|" + g.name)
        end if
    end for
    m.vodFound = kept.Count()
    shape = names.Join(Chr(10))
    old = Vod_Info()
    oldShape = ""
    if old <> invalid then oldShape = Str_Of(old.shape)
    WriteAsciiFile(v.dir + "groups.json", FormatJson({ sig: v.sig, at: CreateObject("roDateTime").AsSeconds(), total: v.total, tmdb: v.tmdb, shape: shape, groups: kept }))
    WriteAsciiFile(Vod_Pointer(), v.dir)
    m.vodInfo = invalid
    m.vodLines = invalid
    m.vod = invalid
    Vod_CopyTo("cachefs:/")
    Dbg_Log("vod built groups=" + kept.Count().ToStr() + " items=" + v.total.ToStr())
    return shape <> oldShape
end function

' Opening On Demand while the guide loads: the titles are read right away,
' between two steps of the guide.
sub Vod_IfAsked()
    if not Bool_Of(m.vodMayRun, false) or not Vod_Building() then return
    if not m.top.vodNow or Iptv_Stale() then return
    m.vodMayRun = false
    Vod_Finish()
    m.top.vod = { changed: true }
    m.vodMayRun = true
end sub

function Vod_Digits(v as string) as string
    t = v.Trim()
    if t = "" or t = "0" then return ""
    for i = 1 to Len(t)
        ch = Mid(t, i, 1)
        if ch < "0" or ch > "9" then return ""
    end for
    return t
end function

function Vod_Tag(raw as string) as string
    if m.vodTagTok = invalid
        m.vodTagTok = { "4K": "4K", "UHD": "4K", "2160P": "4K", "FHD": "1080p", "1080P": "1080p", "HD": "HD", "720P": "720p", "SD": "SD", "HDR": "HDR", "LAT": "LAT", "LATINO": "LAT", "CAST": "CAST", "ES": "ES", "EN": "EN", "SUB": "SUB", "SUBS": "SUB", "VOSE": "SUB", "DUAL": "DUAL", "MULTI": "MULTI" }
        m.vodTagSplit = CreateObject("roRegex", "[^A-Za-z0-9]+", "")
    end if
    out = []
    seen = {}
    for each tok in m.vodTagSplit.Split(raw)
        if tok <> "" and tok = UCase(tok) and m.vodTagTok.DoesExist(tok)
            v = m.vodTagTok[tok]
            if not seen.DoesExist(v)
                seen[v] = true
                out.Push(v)
                if out.Count() >= 3 then exit for
            end if
        end if
    end for
    return out.Join(" · ")
end function

function Vod_Fresh(sig as string) as boolean
    info = Vod_Info()
    if info = invalid then return false
    if Str_Of(info.sig) <> sig + "|4" then return false
    return Abs(CreateObject("roDateTime").AsSeconds() - ToInt(info.at, 0)) < Iptv_Prefs().listHours * 3600
end function

function Vod_HideLanguage() as boolean
    if m.vodHideLang = invalid
        prefs = St_Get("iptvPrefs_" + Vod_Pid(), {})
        m.vodHideLang = type(prefs) = "roAssociativeArray" and prefs.vod_hide_non_english = true
    end if
    return m.vodHideLang
end function

function Vod_Foreign(lang as string, title as string, group as string) as boolean
    if m.vodLang = invalid
        m.vodLang = CreateObject("roRegex", "^(?:es|spa|fr|fra|fre|de|deu|ger|it|ita|pt|por|ar|ara|hi|hin|ru|rus|tr|tur|ja|jpn|ko|kor|zh|zho|nl|nld|pl|pol|sv|swe|th|tha|vi|vie|uk|ukr|ro|ron|hu|hun)(?:[-_][a-z]{2})?$", "i")
        m.vodEnglish = CreateObject("roRegex", "^(en|eng|english)(?:[-_][a-z]{2})?$", "i")
        m.vodLangTag = CreateObject("roRegex", "^\s*[|\[(]?(spanish|espa[nñ]ol|latino|french|fran[cç]ais|german|deutsch|italian|italiano|portuguese|portugu[eê]s|arabic|hindi|russian|turkish|japanese|korean|chinese|dut[ch]+|polish|es|fr|de|it|pt|ar|hi|ru|tr|ja|ko|zh|nl|pl)(?:\s*[|\]):]|\s+-\s+|$)", "i")
    end if
    if m.vodEnglish.IsMatch(lang.Trim()) then return false
    if m.vodLang.IsMatch(lang.Trim()) or m.vodLangTag.IsMatch(lang.Trim()) then return true
    return m.vodLangTag.IsMatch(title) or m.vodLangTag.IsMatch(group)
end function
