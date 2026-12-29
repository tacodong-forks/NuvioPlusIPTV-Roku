' Runs in SportsTask: goes through the saved channels and guide for a day's games.
' The big files are searched with one pattern each, so only the few lines that
' could matter are ever turned into BrightScript values.

function Sp_Escape(text as string) as string
    out = ""
    for i = 1 to Len(text)
        ch = Mid(text, i, 1)
        if Instr(1, "\^$.|?*+()[]{}/-#", ch) > 0 then out = out + "\"
        out = out + ch
    end for
    return out
end function

' One pattern for every name looked for, allowing any punctuation between words.
' Names are grouped by their first letter, so most words of a guide are passed
' over after a single look: this runs over tens of megabytes on slow devices.
function Sp_Pattern(jobs as object) as string
    seen = {}
    letters = {}
    parts = []
    for each job in jobs
        for each list in [job.t.a, job.t.b, job.t.words, job.t.fa, job.t.fb]
            for each w in list
                if not seen.DoesExist(w)
                    seen[w] = true
                    first = Left(w, 1)
                    if letters[first] = invalid then letters[first] = []
                    letters[first].Push(Mid(w, 2).Replace(" ", "[^A-Za-z0-9]+"))
                end if
            end for
        end for
        for each name in job.accents
            if not seen.DoesExist(name)
                seen[name] = true
                parts.Push(name)
            end if
        end for
    end for
    groups = []
    for each first in letters
        groups.Push(first + "(?:" + letters[first].Join("|") + ")")
    end for
    if groups.Count() > 0 then parts.Push("\b(?:" + groups.Join("|") + ")\b")
    return parts.Join("|")
end function

' The start times worth reading, as a pattern: every listing that begins on
' another day is skipped at its first digits.
function Sp_TimePattern(jobs as object, shift as integer) as string
    lo = jobs[0].ev.a
    hi = lo
    for each job in jobs
        if job.ev.a < lo then lo = job.ev.a
        if job.ev.a > hi then hi = job.ev.a
    end for
    parts = []
    for n = Int((lo - 6000 - shift) / 100000) to Int((hi + 3600 - shift) / 100000)
        parts.Push(n.ToStr())
    end for
    return "(?:" + parts.Join("|") + ")\d{5}"
end function

' Names written with accents, which a guide may write either way.
function Sp_Accents(ev as object) as object
    out = []
    for each side in [ev.away, ev.home]
        if side <> invalid
            for each name in [side.name, side.full]
                if Sp_Rx("[^\x00-\x7f]").IsMatch(Str_Of(name)) and not Sp_Rx("[()\[\].*+?|\\^$]").IsMatch(name) then out.Push(name)
            end for
        end if
    end for
    return out
end function

sub Sp_Put(job as object, key as string, score as integer, pr as dynamic)
    old = job.found[key]
    if old = invalid
        job.found[key] = { score: score, pr: pr }
    else
        if score > old.score then old.score = score
        if old.pr = invalid then old.pr = pr
    end if
end sub

' p: { events, rows, guideDir, shift, now, hidden, hiddenGroups, locks, names, region, language }
' Returns { event id: [{ k, n, score, a, b, t, cu, u, e }] }
function Sp_MatchAll(p as object) as object
    out = {}
    jobs = []
    nets = {}
    for each ev in p.events
        if ev.state <> "off" and ev.b >= p.now - 21600 and ev.a <= p.now + 201600
            job = { ev: ev, t: Sp_Terms(ev), found: {}, nets: [], accents: Sp_Accents(ev), guide: {} }
            for each name in ev.tv
                key = Sp_NetKey(name)
                if key <> ""
                    if not nets.DoesExist(key) then nets[key] = Sp_Network(name)
                    if nets[key].ids = invalid then nets[key].ids = []
                    job.nets.Push(key)
                end if
            end for
            jobs.Push(job)
        end if
    end for
    if jobs.Count() = 0 or p.rows = "" then return out
    pattern = Sp_Pattern(jobs)

    ' 1. Shows in the guide that name a team or the event.
    if pattern <> ""
        rx = CreateObject("roRegex", "^([^\t\n]+)\t(" + Sp_TimePattern(jobs, p.shift) + ")\t(\d+)\t([^\n]*?(?:" + pattern + ")[^\n]*)$", "im")
        shard = 0
        for each file in ListDir(p.guideDir)
            shard = shard + 1
            text = ""
            if (Left(file, 1) = "s" or (Left(file, 1) = "p" and Bool_Of(p.past, false))) and Right(file, 4) = ".tsv" then text = ReadAsciiFile(p.guideDir + file)
            if text <> ""
                for each hit in rx.MatchAll(text)
                    a = hit[2].ToInt() + p.shift
                    b = hit[3].ToInt() + p.shift
                    nt = invalid
                    for each job in jobs
                        ev = job.ev
                        if a >= ev.a - 6000 and a <= ev.a + 3600 and b >= ev.a + 900 and b - a < 21600
                            if nt = invalid
                                f = hit[4].Split(Chr(9))
                                desc = ""
                                if f.Count() > 1 then desc = f[1]
                                nt = Sp_Norm(f[0])
                                nd = Sp_Norm(desc)
                                bad = Sp_NotLive(nt) or Sp_Has(nt, "disc golf")
                            end if
                            if not bad
                                score = Sp_Score(job.t, nt, nd)
                                if score > 0 and (a < ev.a - 4800 or a > ev.a + 1500) then score = score - 10
                                if score > 0
                                    old = job.guide[hit[1]]
                                    if old = invalid or old.score < score then job.guide[hit[1]] = { score: score, a: a, b: b, t: f[0] }
                                end if
                            end if
                        end if
                    end for
                end for
            end if
            Task_Yield(shard, 8)
        end for
    end if
    guideIds = {}
    for each job in jobs
        for each id in job.guide
            if not guideIds.DoesExist(id) then guideIds[id] = []
            guideIds[id].Push(job)
        end for
    end for

    ' 2. Channels: those ids, channels named after a game, and the networks.
    named = invalid
    abbrs = []
    for each job in jobs
        if Len(job.t.x) >= 2 and Len(job.t.y) >= 2 then abbrs.Push("\b" + job.t.x + "\b.{1,6}\b" + job.t.y + "\b|\b" + job.t.y + "\b.{1,6}\b" + job.t.x + "\b")
    end for
    if pattern <> "" and abbrs.Count() > 0 then pattern = pattern + "|"
    named = CreateObject("roRegex", pattern + abbrs.Join("|"), "i")
    netWords = {}
    for each key in nets
        net = nets[key]
        if net.any.Count() > 0
            for each w in net.any
                netWords[w.Replace(" ", "[^A-Za-z0-9]+")] = true
            end for
        else if net.all.Count() > 0
            netWords[net.all[0]] = true
        end if
    end for
    netRx = invalid
    if netWords.Count() > 0 then netRx = CreateObject("roRegex", "\b(?:" + netWords.Keys().Join("|") + ")\b", "i")
    chans = {}
    n = 0
    for each line in p.rows.Split(Chr(10))
        n = n + 1
        Task_Yield(n, 200)
        f = line.Split(Chr(9))
        if f.Count() >= 6 and not p.hidden.DoesExist(f[0]) and not p.hiddenGroups.DoesExist(f[2]) and not p.locks.DoesExist(f[2])
            id = f[5]
            if id = "" then id = f[1]
            id = LCase(id)
            byName = named.IsMatch(f[1])
            byNet = netRx <> invalid and netRx.IsMatch(f[1].Replace("+", " plus "))
            if (byName or byNet or guideIds.DoesExist(id)) and not Sp_Banner(f[1])
                c = { k: f[0], n: f[1], g: f[2], u: f[4], id: id, cu: "", l: f[3], alts: "" }
                if f.Count() > 6 then c.alts = f[6]
                if f.Count() > 7 then c.cu = f[7]
                if p.names.DoesExist(c.k) then c.n = Str_Of(p.names[c.k])
                nn = Sp_Norm(f[1].Replace("+", " plus ").Replace("@", " at "))
                used = false
                if guideIds.DoesExist(id)
                    for each job in guideIds[id]
                        g = job.guide[id]
                        ' Event channels often copy a network's listing: their name says which game.
                        if not Sp_Filler(f[1], g.t, g.a, g.b) and not Sp_OtherGame(job.t, nn)
                            Sp_Put(job, c.k, g.score, g)
                            used = true
                        end if
                    end for
                end if
                if byName and not Sp_NotLive(nn)
                    for each job in jobs
                        if (job.ev.state <> "post" or job.ev.a > p.now - 18000) and Sp_InName(job.t, nn)
                            Sp_Put(job, c.k, 95, invalid)
                            used = true
                        end if
                    end for
                end if
                ' A channel named after a game is for that game only, which its name already found.
                if byNet and not Sp_Matchup(nn)
                    for each key in nets
                        if nets[key].ids.Count() < 60 and Sp_IsNetwork(nets[key], nn)
                            nets[key].ids.Push(c)
                            used = true
                        end if
                    end for
                end if
                if used then chans[c.k] = c
            end if
        end if
    end for

    ' 3. What those networks show 20 minutes into the game.
    byShard = {}
    for each key in nets
        for each c in nets[key].ids
            sh = Iptv_Shard(c.id).ToStr()
            if byShard[sh] = invalid then byShard[sh] = {}
            byShard[sh][c.id] = true
        end for
    end for
    shows = {}
    for each sh in byShard
        ids = []
        for each id in byShard[sh]
            ids.Push(Sp_Escape(id))
        end for
        text = ReadAsciiFile(p.guideDir + "s" + sh + ".tsv")
        if Bool_Of(p.past, false) then text = text + ReadAsciiFile(p.guideDir + "p" + sh + ".tsv")
        if text <> ""
            rx = CreateObject("roRegex", "^(" + ids.Join("|") + ")\t(\d+)\t(\d+)\t([^\t\n]*)", "m")
            for each hit in rx.MatchAll(text)
                if shows[hit[1]] = invalid then shows[hit[1]] = []
                shows[hit[1]].Push({ a: hit[2].ToInt() + p.shift, b: hit[3].ToInt() + p.shift, t: hit[4] })
            end for
        end if
    end for
    for each job in jobs
        lg = Sp_League(job.ev.lg)
        if Str_Of(lg.kind) <> "EVENT" and job.ev.a > p.now - 18000
            sporty = []
            sporty.Append(job.t.league)
            sporty.Append(Sp_Data().sportWords)
            at = job.ev.a + 1200
            for each key in job.nets
                net = nets[key]
                for each c in net.ids
                    pr = invalid
                    if shows[c.id] <> invalid
                        for each s in shows[c.id]
                            if s.a <= at and s.b > at then pr = s
                        end for
                    end if
                    score = 0
                    if pr = invalid
                        if net.national then score = 45
                    else if not Sp_Filler(c.n, pr.t, pr.a, pr.b)
                        nt = Sp_Norm(pr.t)
                        if not Sp_NotLive(nt) and not Sp_OtherGame(job.t, nt) and Sp_Any(nt, sporty)
                            if net.national then score = 62 else score = 52
                        end if
                    end if
                    if score > 0 then Sp_Put(job, c.k, score, pr)
                end for
            end for
        end if
    end for

    for each job in jobs
        list = []
        for each k in job.found
            hit = job.found[k]
            c = chans[k]
            item = { k: k, n: c.n, score: hit.score, cu: c.cu, u: c.u, e: c.id, g: c.g, l: c.l, alts: c.alts, a: 0, b: 0, t: "" }
            if hit.pr <> invalid
                item.a = hit.pr.a
                item.b = hit.pr.b
                item.t = hit.pr.t
            end if
            band = 1
            if hit.score >= 80 then band = 3 else if hit.score >= 55 then band = 2
            item.sort = (9 - band).ToStr() + (5 - Sp_Rank(c.n, c.g, p.region, p.language)).ToStr() + Right("00" + (200 - hit.score).ToStr(), 3) + (9 - Sp_Quality(c.n)).ToStr() + c.n
            list.Push(item)
        end for
        if list.Count() > 0
            list.SortBy("sort")
            top = []
            for each item in list
                if top.Count() < 20 then top.Push(item)
            end for
            out[job.ev.id] = top
        end if
    end for
    return out
end function
