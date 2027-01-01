' Finds channels by name, and channels by what they show now or in the next 24 hours.
' Same order and limits as our other apps (Smart TV js/livetv/search/liveTvSearch.js).
' Runs in LiveSearchTask. The guide stays on disk: each of its files is searched with
' one pattern, and only the lines that match become BrightScript values.

function LiveSearch_Max() as integer
    return 200
end function

' The plain letter for each accented one, by character code
function LiveSearch_Letters() as object
    if m.lsLetters = invalid
        m.lsLetters = {}
        m.lsForms = {}
        sets = ["aáàâãäåāăąÁÀÂÃÄÅĀĂĄ", "cçćčÇĆČ", "dđďĐĎ", "eéèêëēėęěÉÈÊËĒĖĘĚ", "gğĞ", "iíìîïīıÍÌÎÏĪİ", "lłŁ", "nñńňÑŃŇ", "oóòôõöøōőÓÒÔÕÖØŌŐ", "rřŘ", "sśšşșŚŠŞȘ", "tťțţŤȚŢ", "uúùûüūůűÚÙÛÜŪŮŰ", "yýÿÝ", "zźżžŹŻŽ"]
        for each group in sets
            base = Left(group, 1)
            for i = 2 to Len(group)
                m.lsLetters[Asc(Mid(group, i, 1)).ToStr()] = base
            end for
            m.lsForms[base] = "(?:" + base + "|[^\x00-\x7f]{1,2})"
        end for
        m.lsOdd = CreateObject("roRegex", "[^\x00-\x7f]", "")
        m.lsPunct = CreateObject("roRegex", "[\x00-\x2f\x3a-\x60\x7b-\x7f]+", "")
    end if
    return m.lsLetters
end function

' Lower case, without accents, and any punctuation as one space
function LiveSearch_Norm(value as string) as string
    letters = LiveSearch_Letters()
    text = LCase(value)
    if m.lsOdd.IsMatch(text)
        out = []
        for i = 1 to Len(text)
            ch = Mid(text, i, 1)
            cp = Asc(ch)
            if cp > 127
                plain = letters[cp.ToStr()]
                if plain <> invalid
                    ch = plain
                else if cp >= 768 and cp <= 879
                    ch = "" ' an accent on its own
                else if cp = 160 or (cp >= 8192 and cp <= 8303)
                    ch = " "
                else if (cp >= 913 and cp <= 939) or (cp >= 1040 and cp <= 1071)
                    ch = Chr(cp + 32)
                else if cp >= 1024 and cp <= 1039
                    ch = Chr(cp + 80)
                end if
            end if
            out.Push(ch)
        end for
        text = out.Join("")
    end if
    return m.lsPunct.ReplaceAll(text, " ").Trim()
end function

' What to look for in the raw text, for a query that went through LiveSearch_Norm.
' Any accented letter passes for one that can have an accent: listing them all is slow
' over a whole guide, so LiveSearch_Has checks the few titles found.
function LiveSearch_Pattern(q as string) as string
    LiveSearch_Letters()
    out = []
    for i = 1 to Len(q)
        ch = Mid(q, i, 1)
        cp = Asc(ch)
        if ch = " "
            out.Push("[^A-Za-z0-9\t\n]+")
        else if m.lsForms.DoesExist(ch)
            out.Push(m.lsForms[ch])
        else if (cp >= 945 and cp <= 971) or (cp >= 1072 and cp <= 1103)
            out.Push("(?:" + ch + "|" + Chr(cp - 32) + ")")
        else if cp >= 1104 and cp <= 1119
            out.Push("(?:" + ch + "|" + Chr(cp - 80) + ")")
        else
            out.Push(ch)
        end if
    end for
    return out.Join("")
end function

function LiveSearch_Has(text as string, q as string) as boolean
    return not m.lsOdd.IsMatch(text) or Instr(1, LiveSearch_Norm(text), q) > 0
end function

function LiveSearch_AfterLast(text as string, sep as string) as string
    parts = text.Split(sep)
    return parts[parts.Count() - 1]
end function

' "US: CNN HD" is "cnn": the name without its region and quality.
' quality: how good this copy of the channel is, best first; backups last.
function LiveSearch_Read(name as string) as object
    if m.lsQuality = invalid then m.lsQuality = { "4k": 0, uhd: 0, "2160p": 0, fhd: 1, "1080p": 1, hd: 2, "720p": 2, hevc: 2, h265: 2, sd: 4, backup: 5 }
    tail = LiveSearch_AfterLast(LiveSearch_AfterLast(name, ":"), "|")
    quality = 3
    out = []
    for each w in LiveSearch_Norm(tail).Split(" ")
        q = m.lsQuality[w]
        if q = invalid
            out.Push(w)
        else if q = 5 or (quality <> 5 and (quality = 3 or q < quality))
            quality = q
        end if
    end for
    if quality = 3 and Len(tail) < Len(name)
        for each w in LiveSearch_Norm(name).Split(" ")
            q = m.lsQuality[w]
            if q <> invalid and (quality = 3 or q < quality) then quality = q
        end for
    end if
    return { clean: out.Join(" ").Trim(), quality: quality }
end function

' 0 the name is the query, 1 it starts with it, 2 a word in it does, 3 it contains it.
' Both without region and quality.
function LiveSearch_Tier(clean as string, typed as string) as integer
    if clean = typed then return 0
    if Left(clean, Len(typed)) = typed then return 1
    if Instr(1, clean, " " + typed) > 0 then return 2
    return 3
end function

function LiveSearch_Allowed(p as object, key as string, group as string) as boolean
    if p.hidden.DoesExist(key) then return false
    if p.scoped <> true then return not (p.hiddenGroups.DoesExist(group) or p.locks.DoesExist(group))
    cut = Instr(1, key, ":")
    src = ""
    if cut > 0 then src = Left(key, cut - 1)
    if LiveAccess_GroupFlag(p.hiddenGroups, src, group) then return false
    if not Bool_Of(p.pin, false) then return true
    return not (LiveAccess_GroupFlag(p.locks, src, group) or (Bool_Of(p.auto, false) and LiveAccess_Adult(group)))
end function

' Channels whose name matches, best first.
' p: { query, rows, guideDir, shift, now, limit, hidden, hiddenGroups, locks, names }
function LiveSearch_Names(p as object) as object
    q = LiveSearch_Norm(p.query)
    if Len(q) < 2 or p.rows = "" then return []
    found = CreateObject("roRegex", "^([^\t\n]*)\t([^\t\n]*?" + LiveSearch_Pattern(q) + "[^\t\n]*)\t([^\t\n]*)", "im").MatchAll(p.rows)
    renamed = {}
    for each key in p.names
        if Instr(1, LiveSearch_Norm(Str_Of(p.names[key])), q) > 0 then renamed[key] = true
    end for
    if renamed.Count() > 0
        for each line in LiveSearch_Lines(p.rows, renamed.Keys())
            found.Push([line.Join(""), line[0], line[1], line[2]])
        end for
    end if
    typed = LiveSearch_Read(q).clean
    if typed = "" then typed = q
    list = []
    seen = {}
    for each hit in found
        key = hit[1]
        if list.Count() < 3000 and not seen.DoesExist(key) and LiveSearch_Allowed(p, key, hit[3]) and (renamed.DoesExist(key) or LiveSearch_Has(hit[2], q))
            name = hit[2]
            if p.names.DoesExist(key) then name = Str_Of(p.names[key])
            seen[key] = true
            r = LiveSearch_Read(name)
            list.Push({ k: key, n: name, g: hit[3], sort: LiveSearch_Tier(r.clean, typed).ToStr() + r.clean + Chr(1) + r.quality.ToStr() + Right("000000" + list.Count().ToStr(), 7) })
            Task_Yield(list.Count(), 100)
        end if
    end for
    list.SortBy("sort")
    out = []
    for each c in list
        if out.Count() >= p.limit then exit for
        c.Delete("sort")
        out.Push(c)
    end for
    LiveSearch_Fill(p.rows, out)
    return out
end function

' The saved lines of these channels, as fields
function LiveSearch_Lines(rows as string, keys as object) as object
    out = []
    at = 0
    while at < keys.Count()
        part = []
        while at < keys.Count() and part.Count() < 50
            part.Push(LiveSearch_Escape(keys[at]))
            at = at + 1
        end while
        for each hit in CreateObject("roRegex", "^(?:" + part.Join("|") + ")\t[^\n]*$", "m").MatchAll(rows)
            f = hit[0].Split(Chr(9))
            if f.Count() >= 6 then out.Push(f)
        end for
    end while
    return out
end function

function LiveSearch_Escape(text as string) as string
    out = ""
    for i = 1 to Len(text)
        ch = Mid(text, i, 1)
        if Instr(1, "\^$.|?*+()[]{}/-#", ch) > 0 then out = out + "\"
        out = out + ch
    end for
    return out
end function

function LiveSearch_Eid(f as object) as string
    if f[5] <> "" then return LCase(f[5])
    return LCase(f[1])
end function

' Logo and guide id of the first channels, the ones that get to be seen
sub LiveSearch_Fill(rows as string, list as object)
    byKey = {}
    keys = []
    for each c in list
        c.l = ""
        c.e = ""
        if keys.Count() < 50
            keys.Push(c.k)
            byKey[c.k] = c
        end if
    end for
    if keys.Count() = 0 then return
    for each f in LiveSearch_Lines(rows, keys)
        c = byKey[f[0]]
        if c <> invalid
            c.l = f[3]
            c.e = LiveSearch_Eid(f)
        end if
    end for
end sub

' The first program that matches on each guide id: { id: { a, b, t, live, isNew } }
function LiveSearch_Guide(p as object) as object
    out = {}
    q = LiveSearch_Norm(p.query)
    if Len(q) < 2 then return out
    times = []
    for n = Int((p.now - 43200 - p.shift) / 100000) to Int((p.now + 86400 - p.shift) / 100000)
        times.Push(n.ToStr())
    end for
    rx = CreateObject("roRegex", "^([^\t\n]+)\t((?:" + times.Join("|") + ")\d{5})\t(\d+)\t([^\t\n]*?" + LiveSearch_Pattern(q) + "[^\t\n]*)", "im")
    shard = 0
    for each file in ListDir(p.guideDir)
        shard = shard + 1
        text = ""
        ' Thousands of channels are more than anyone looks through
        if out.Count() < 3000 and Left(file, 1) = "s" and Right(file, 4) = ".tsv" then text = ReadAsciiFile(p.guideDir + file)
        if text <> ""
            for each hit in rx.MatchAll(text)
                a = hit[2].ToInt() + p.shift
                b = hit[3].ToInt() + p.shift
                old = out[hit[1]]
                if b > p.now and a < p.now + 86400 and (old = invalid or a < old.a) and LiveSearch_Has(hit[4], q)
                    k = Marks_Of(hit[4])
                    if not (k.live or k.isNew) or Instr(1, LiveSearch_Norm(k.title), q) > 0 then out[hit[1]] = { a: a, b: b, t: k.title, live: k.live, isNew: k.isNew }
                end if
            end for
        end if
        Task_Yield(shard, 8)
    end for
    return out
end function

' Channels showing one of those programs, in playlist order
function LiveSearch_Programs(p as object, shows as object, names as object) as object
    out = []
    if shows.Count() = 0 or p.rows = "" then return out
    seen = {}
    for each c in names
        seen[c.k] = true
    end for
    n = 0
    for each line in p.rows.Split(Chr(10))
        if out.Count() >= p.limit then exit for
        n = n + 1
        Task_Yield(n, 200)
        f = line.Split(Chr(9))
        if f.Count() >= 6
            show = shows[LiveSearch_Eid(f)]
            if show <> invalid and not seen.DoesExist(f[0]) and LiveSearch_Allowed(p, f[0], f[2])
                name = f[1]
                if p.names.DoesExist(f[0]) then name = Str_Of(p.names[f[0]])
                out.Push({ k: f[0], n: name, g: f[2], l: f[3], e: "", show: show, byShow: true })
            end if
        end if
    end for
    return out
end function
