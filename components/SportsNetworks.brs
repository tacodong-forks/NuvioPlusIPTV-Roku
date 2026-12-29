' League Networks: a league's own channel, found by name (SportsLeagueNetworks.kt).

function Snet_All() as object
    return [
        { id: "nfl", name: "NFL Network", mark: "NFL", color: "1C4F9C", words: ["nfl network"], skip: ["redzone", "red zone"] }
        { id: "redzone", name: "NFL RedZone", mark: "RZ", color: "A8322D", words: ["redzone", "red zone"], skip: [] }
        { id: "nbatv", name: "NBA TV", mark: "NBA", color: "8A3B1F", words: ["nba tv"], skip: ["canada"] }
        { id: "nbatvca", name: "NBA TV Canada", mark: "NBA", color: "5A3A8F", words: ["nba tv canada"], skip: [] }
        { id: "mlb", name: "MLB Network", mark: "MLB", color: "1D6B5A", words: ["mlb network"], skip: ["strike zone"] }
        { id: "strikezone", name: "MLB Strike Zone", mark: "SZ", color: "4B5870", words: ["strike zone"], skip: [] }
        { id: "nhl", name: "NHL Network", mark: "NHL", color: "2F5D8A", words: ["nhl network"], skip: [] }
        { id: "golf", name: "Golf Channel", mark: "GC", color: "2E7D4F", words: ["golf channel"], skip: [] }
        { id: "tennis", name: "Tennis Channel", mark: "TC", color: "7A8A22", words: ["tennis channel"], skip: [] }
        { id: "laliga", name: "LaLiga TV", mark: "LL", color: "B5372E", words: ["laliga tv", "la liga tv"], skip: [] }
        { id: "ligue1", name: "Ligue 1+", mark: "L1", color: "2A3F8F", words: ["ligue 1 plus"], skip: [] }
    ]
end function

' p: { rows, hidden, hiddenGroups, locks, names, region, language, picks }
function Snet_Find(p as object) as object
    nets = Snet_All()
    for each net in nets
        net.list = []
        net.lead = invalid
    end for
    quick = CreateObject("roRegex", "nfl|red ?zone|nba tv|mlb|strike ?zone|nhl|golf ch|tennis ch|liga tv|ligue 1", "i")
    others = ["replay", "replays", "24 7", "classic", "vault", "encore", "highlights"]
    picked = {}
    for each id in p.picks
        picked[Str_Of(p.picks[id])] = true
    end for
    n = 0
    for each line in p.rows.Split(Chr(10))
        n = n + 1
        Task_Yield(n, 400)
        hit = quick.IsMatch(line)
        if not hit and picked.Count() > 0
            t = Instr(1, line, Chr(9))
            if t > 1 then hit = picked.DoesExist(Left(line, t - 1))
        end if
        if hit
            f = line.Split(Chr(9))
            if f.Count() >= 6 and not p.hidden.DoesExist(f[0]) and not p.hiddenGroups.DoesExist(f[2]) and not p.locks.DoesExist(f[2])
                nn = Sp_Norm(f[1].Replace("+", " plus "))
                c = invalid
                for each net in nets
                    mine = Str_Of(p.picks[net.id]) = f[0]
                    if mine or (Sp_Any(nn, net.words) and not Sp_Any(nn, net.skip) and not Sp_Any(nn, others) and not Sp_Banner(f[1]))
                        if c = invalid
                            c = { k: f[0], n: f[1], g: f[2], l: f[3], u: f[4], e: f[5], alts: "", cu: "" }
                            if c.e = "" then c.e = f[1]
                            if f.Count() > 6 then c.alts = f[6]
                            if f.Count() > 7 then c.cu = f[7]
                            if p.names.DoesExist(c.k) then c.n = Str_Of(p.names[c.k])
                            c.sort = (5 - Sp_Rank(f[1], f[2], p.region, p.language)).ToStr() + (9 - Sp_Quality(f[1])).ToStr() + Right("000000" + n.ToStr(), 6)
                        end if
                        if mine then net.lead = c else net.list.Push(c)
                    end if
                end for
            end if
        end if
    end for
    found = []
    missing = []
    for each net in nets
        net.list.SortBy("sort")
        net.picked = net.lead <> invalid
        if net.lead = invalid and net.list.Count() > 0 then net.lead = net.list.Shift()
        net.count = net.list.Count()
        while net.list.Count() > 30
            net.list.Pop()
        end while
        if net.lead = invalid then missing.Push(net) else found.Push(net)
    end for
    found.Append(missing)
    return found
end function

sub Snet_Guide(nets as object, shift as integer, now as integer)
    ids = []
    for each net in nets
        net.cur = invalid
        net.after = invalid
        if net.lead <> invalid then ids.Push(net.lead.e)
    end for
    guide = Iptv_Guide(ids, shift)
    for each net in nets
        list = invalid
        if net.lead <> invalid then list = guide[LCase(net.lead.e)]
        if type(list) = "roArray"
            for each pr in list
                if pr.a <= now and pr.b > now then net.cur = pr
                if pr.a > now and net.after = invalid then net.after = pr
            end for
        end if
    end for
end sub
