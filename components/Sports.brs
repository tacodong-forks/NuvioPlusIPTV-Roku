' Sports: reads ESPN's public scoreboards and works out which channels show a
' game. The rules, words and scores are the Smart TV fork's. Best first:
'  1. a show in the guide around the start that names both teams,
'  2. a channel named after the game,
'  3. a network ESPN lists, with sport on at the time.

function Sp_Data() as object
    if m.spData = invalid
        m.spData = ParseJson(ReadAsciiFile("pkg:/components/data/sports.json"))
        m.spLeagues = {}
        for each lg in m.spData.leagues
            m.spLeagues[lg.id] = lg
        end for
        for each lg in ParseJson(ReadAsciiFile("pkg:/components/data/sports-more.json"))
            m.spData.leagues.Push(lg)
            m.spLeagues[lg.id] = lg
        end for
    end if
    return m.spData
end function

function Sp_League(id as string) as dynamic
    Sp_Data()
    return m.spLeagues[id]
end function

function Sp_Region() as string
    country = UCase(Str_Of(CreateObject("roDeviceInfo").GetCountryCode()))
    if country = "" or country = "US" or country = "PR" then return "US"
    if country = "GB" or country = "UK" then return "UK"
    if country = "IE" or country = "CA" then return country
    if country = "AU" or country = "NZ" then return "AU"
    return "OTHER"
end function

' The leagues shown until someone picks their own.
function Sp_DefaultLeagues(region as string) as object
    if region = "UK" or region = "IE" then return ["soccer/eng.1", "soccer/eng.2", "soccer/sco.1", "soccer/uefa.champions", "soccer/uefa.europa", "rugby/267979", "racing/f1", "mma/ufc"]
    if region = "CA" then return ["hockey/nhl", "football/nfl", "football/cfl", "basketball/nba", "baseball/mlb", "soccer/usa.1", "racing/f1", "mma/ufc"]
    if region = "AU" then return ["australian-football/afl", "rugby-league/3", "soccer/aus.1", "basketball/nbl", "soccer/eng.1", "basketball/nba", "racing/f1", "mma/ufc"]
    if region = "US" then return ["football/nfl", "football/college-football", "basketball/nba", "basketball/mens-college-basketball", "baseball/mlb", "hockey/nhl", "soccer/usa.1", "soccer/eng.1", "racing/f1", "mma/ufc"]
    return ["soccer/uefa.champions", "soccer/eng.1", "soccer/esp.1", "soccer/ita.1", "soccer/ger.1", "soccer/fra.1", "basketball/nba", "racing/f1", "mma/ufc"]
end function

function Sp_Picked(saved as dynamic) as object
    if type(saved) <> "roAssociativeArray" then return Sp_DefaultLeagues(Sp_Region())
    region = Str_Of(saved.region)
    if region <> "" then return Sp_DefaultLeagues(region)
    if type(saved.leagues) <> "roArray" then return Sp_DefaultLeagues(Sp_Region())
    out = []
    for each id in saved.leagues
        if Sp_League(Str_Of(id)) <> invalid then out.Push(Str_Of(id))
    end for
    return out
end function

function Sp_HomeFirst(sport as string) as boolean
    return sport = "FOOTBALL" or sport = "RUGBY" or sport = "CRICKET" or sport = "AUSSIE_RULES" or sport = "HANDBALL"
end function

function Sp_Rx(pattern as string, flags = "" as string) as object
    if m.spRx = invalid then m.spRx = {}
    key = flags + "/" + pattern
    if m.spRx[key] = invalid then m.spRx[key] = CreateObject("roRegex", pattern, flags)
    return m.spRx[key]
end function

' ---- names ----------------------------------------------------------------

function Sp_Fold(text as string) as string
    if m.spAccents = invalid
        m.spAccents = []
        sets = ["aáàâãäåāăą", "cçćč", "dđď", "eéèêëēėęě", "gğ", "iíìîïīı", "lł", "nñńň", "oóòôõöøō", "rř", "sśšşș", "tťțţ", "uúùûüūůű", "yýÿ", "zźżž"]
        for each group in sets
            for i = 2 to Len(group)
                m.spAccents.Push([Mid(group, i, 1), Left(group, 1)])
            end for
        end for
        m.spAccents.Append([["Á", "a"], ["Ç", "c"], ["É", "e"], ["Í", "i"], ["Ó", "o"], ["Ö", "o"], ["Ş", "s"], ["Š", "s"], ["Ú", "u"], ["Ü", "u"], ["ß", "ss"], ["æ", "ae"]])
    end if
    for each pair in m.spAccents
        text = text.Replace(pair[0], pair[1])
    end for
    return text
end function

' Lowercase words with single spaces, padded so whole words can be looked for.
function Sp_Norm(value as string) as string
    text = LCase(value)
    if Sp_Rx("[^\x00-\x7f]").IsMatch(text) then text = Sp_Fold(text)
    if Instr(1, text, ".") > 0 then text = Sp_Rx("(?<=\b[a-z])\.(?=[a-z]\.)").ReplaceAll(text, "")
    if Instr(1, text, "&") > 0 then text = text.Replace("&", " and ")
    return " " + Sp_Rx("[^a-z0-9]+").ReplaceAll(text, " ").Trim() + " "
end function

function Sp_Has(text as string, word as string) as boolean
    if word = "" then return false
    return Instr(1, text, " " + word + " ") > 0
end function

function Sp_Any(text as string, words as object) as boolean
    for each w in words
        if Instr(1, text, " " + w + " ") > 0 then return true
    end for
    return false
end function

sub Sp_Add(list as object, value as string)
    if Len(value) < 3 then return
    for each x in list
        if x = value then return
    end for
    list.Push(value)
end sub

function Sp_Words(text as string) as object
    out = []
    for each w in text.Trim().Split(" ")
        if w <> "" then out.Push(w)
    end for
    return out
end function

function Sp_Club(name as string) as string
    return Sp_Rx("^(fc|afc|cf|sc|ac|ss|ssc|as|rc|cd|ca|sv|vfb|vfl|tsg|1 fc) | (fc|afc|cf|sc)$").ReplaceAll(name, "").Trim()
end function

' How a guide might name a team: strong names, and weak ones such as a city.
function Sp_TeamNames(team as object, lg as object) as object
    strong = []
    weak = []
    full = Sp_Norm(Str_Of(team.full)).Trim()
    nick = Sp_Norm(Str_Of(team.name)).Trim()
    city = Sp_Norm(Str_Of(team.city)).Trim()
    Sp_Add(strong, full)
    Sp_Add(strong, Sp_Club(full))
    if Bool_Of(lg.school, false)
        Sp_Add(strong, city)
        if nick <> city then Sp_Add(weak, nick)
    else if lg.sport = "FOOTBALL"
        Sp_Add(strong, nick)
        Sp_Add(strong, Sp_Club(nick))
        if city <> nick then Sp_Add(weak, city)
    else
        if nick <> city then Sp_Add(strong, nick)
        Sp_Add(weak, city)
    end if
    aliases = Sp_Data().aliases
    for each key in [full, nick]
        if key <> "" and aliases.DoesExist(key)
            for each other in aliases[key]
                Sp_Add(strong, other)
            end for
        end if
    end for
    onlyWeak = []
    for each w in weak
        known = false
        for each x in strong
            if x = w then known = true
        end for
        if not known then onlyWeak.Push(w)
    end for
    return { strong: strong, weak: onlyWeak }
end function

function Sp_FightSide(text as string) as object
    out = []
    for each w in Sp_Words(text)
        noise = false
        for each x in Sp_Data().fightNoise
            if x = w then noise = true
        end for
        if Len(w) >= 4 and not noise then out.Push(w)
    end for
    return out
end function

' What to look for in the guide and in channel names.
function Sp_Terms(ev as object) as object
    lg = Sp_League(ev.lg)
    t = { a: [], aw: [], b: [], bw: [], x: "", y: "", league: [], words: [], fa: [], fb: [] }
    for each w in lg.words
        n = Sp_Norm(w).Trim()
        if Len(n) >= 2 then t.league.Push(n)
    end for
    if ev.away <> invalid and ev.home <> invalid
        n = Sp_TeamNames(ev.away, lg)
        t.a = n.strong
        t.aw = n.weak
        n = Sp_TeamNames(ev.home, lg)
        t.b = n.strong
        t.bw = n.weak
        t.x = Sp_Norm(Str_Of(ev.away.abbr)).Trim()
        t.y = Sp_Norm(Str_Of(ev.home.abbr)).Trim()
        return t
    end if
    title = Sp_Norm(ev.title)
    skip = {}
    for each w in Sp_Data().genericEvent
        skip[w] = true
    end for
    for each w in t.league
        skip[w] = true
    end for
    if lg.shows <> invalid
        for each key in lg.shows
            if Sp_Has(title, key) then t.words.Append(lg.shows[key])
        end for
    end if
    for each part in Sp_Rx(" (?:vs|v|at) ").Split(title)
        p = Str_Of(part).Trim()
        options = [p]
        for each w in Sp_Words(p)
            if Len(w) >= 5 then options.Push(w)
        end for
        for each w in options
            if Len(w) >= 4 and not skip.DoesExist(w) and t.words.Count() < 8
                skip[w] = true
                t.words.Push(w)
            end if
        end for
    end for
    if lg.sport = "FIGHTING"
        sides = Sp_Rx(" (?:vs|v|versus) ").Split(title)
        if sides.Count() = 2
            t.fa = Sp_FightSide(sides[0])
            t.fb = Sp_FightSide(sides[1])
        end if
    end if
    return t
end function

' How surely a show (nt: its title, nd: its description) is this game.
function Sp_Score(t as object, nt as string, nd as string) as integer
    best = 0
    if t.fa.Count() > 0 and t.fb.Count() > 0
        at = Sp_Any(nt, t.fa)
        bt = Sp_Any(nt, t.fb)
        if at and bt
            best = 100
        else if (at or Sp_Any(nd, t.fa)) and (bt or Sp_Any(nd, t.fb))
            best = 85
        end if
    end if
    if t.a.Count() > 0 and t.b.Count() > 0
        at = Sp_Any(nt, t.a)
        bt = Sp_Any(nt, t.b)
        if at and bt then return 100
        if (at and Sp_Any(nt, t.bw)) or (bt and Sp_Any(nt, t.aw)) then return 90
        if (at or Sp_Any(nd, t.a)) and (bt or Sp_Any(nd, t.b)) then return 82
        if (at or bt) and Sp_Any(nt, t.league) then return 58
        return 0
    end if
    n = 0
    for each w in t.words
        if Sp_Has(nt, w) or Sp_Has(nd, w) then n = n + 1
    end for
    score = 0
    if n > 0 and Sp_Any(nt, t.league)
        score = 92
    else if n >= 2
        score = 75
    else if n > 0 and Sp_Any(nd, t.league)
        score = 70
    end if
    if score > best then return score
    return best
end function

function Sp_InName(t as object, nn as string) as boolean
    if t.fa.Count() > 0 and t.fb.Count() > 0 and Sp_Any(nn, t.fa) and Sp_Any(nn, t.fb) then return true
    if t.a.Count() > 0 and t.b.Count() > 0
        if Sp_Any(nn, t.a) and Sp_Any(nn, t.b) then return true
        if Len(t.x) < 2 or Len(t.y) < 2 then return false
        for each j in [" ", " at ", " vs ", " v "]
            if Sp_Has(nn, t.x + j + t.y) or Sp_Has(nn, t.y + j + t.x) then return true
        end for
        return false
    end if
    return Sp_Any(nn, t.words) and Sp_Any(nn, t.league)
end function

' The show names a game that isn't this one ("Bills at Raiders").
function Sp_OtherGame(t as object, text as string) as boolean
    if t.a.Count() = 0 or t.b.Count() = 0 then return false
    if Sp_Any(text, t.a) or Sp_Any(text, t.aw) or Sp_Any(text, t.b) or Sp_Any(text, t.bw) then return false
    if (Len(t.x) >= 2 and Sp_Has(text, t.x)) or (Len(t.y) >= 2 and Sp_Has(text, t.y)) then return false
    return Sp_Matchup(text)
end function

' "Bills at Raiders", "Juventus vs. Lazio".
function Sp_Matchup(text as string) as boolean
    return Sp_Rx("\s(?:at|vs|v|versus)\s").IsMatch(text)
end function

' A heading in the channel list ("##### USA SPORTS #####"), not a channel.
function Sp_Banner(name as string) as boolean
    return Sp_Rx("([#=*~_|\-])\1{2,}").IsMatch(name)
end function

' An event channel with nothing on, which says so in its name.
function Sp_Idle(name as string) as boolean
    return Sp_Rx("\bno (event|game|match)s?\b.{0,12}\b(stream|schedul|today|now|live)", "i").IsMatch(name)
end function

' A channel of one of the two teams, by its full name or its city and nickname.
function Sp_TeamChannel(ev as object, nn as string) as boolean
    if Sp_Matchup(nn) then return false
    for each side in [ev.away, ev.home]
        if side <> invalid
            full = Sp_Norm(Str_Of(side.full)).Trim()
            nick = Sp_Norm(Str_Of(side.name)).Trim()
            city = Sp_Norm(Str_Of(side.city)).Trim()
            if Instr(1, full, " ") > 0 and Sp_Has(nn, full) then return true
            if nick <> city and Len(nick) > 2 and Len(city) > 2 and Sp_Has(nn, nick) and Sp_Has(nn, city) then return true
        end if
    end for
    return false
end function

function Sp_NotLive(text as string) as boolean
    return Sp_Any(text, Sp_Data().notLive)
end function

' A block of six hours, a 24/7 channel or a listing that is only the channel's name.
function Sp_Filler(channel as string, title as string, a as integer, b as integer) as boolean
    if b - a >= 21600 or Sp_Rx("24\s*/\s*7").IsMatch(channel) then return true
    t = Sp_Norm(title).Trim()
    if t = "" or t = Sp_Norm(channel).Trim() then return true
    return Sp_Rx("^((live )?(event|game)( \d+)? (unscheduled|not scheduled|coming soon|tba|tbd)|program(me|ming)?|no information|to be announced|tba|tbd|off air|no data|no epg|not available|paid programming)$").IsMatch(t)
end function

' ---- networks -------------------------------------------------------------

function Sp_NetKey(name as string) as string
    return Sp_Norm(name.Replace("+", " plus ")).Trim()
end function

' { any: any of these names, all: every one of these words, no: words that rule it out }
function Sp_Network(name as string) as object
    d = Sp_Data()
    key = Sp_NetKey(name)
    out = { key: key, any: [], all: [], no: [], national: false }
    for each n in d.national
        if n = key then out.national = true
    end for
    if d.networkNot.DoesExist(key) then out.no = d.networkNot[key]
    if d.networks.DoesExist(key)
        out.any = d.networks[key]
        return out
    end if
    for each w in Sp_Words(key)
        generic = false
        for each g in d.genericNetwork
            if g = w then generic = true
        end for
        if Len(w) >= 3 and not generic then out.all.Push(w)
    end for
    brands = 0
    for each w in out.all
        if Sp_Has(" nbc abc cbs fox cw pbs ", w) then brands = brands + 1
    end for
    if out.all.Count() = 0 or (brands = out.all.Count() and Sp_Has(" " + key + " ", "sports"))
        out.all = []
        if Len(key) >= 3 then out.any = [key]
    end if
    return out
end function

function Sp_IsNetwork(net as object, nn as string) as boolean
    if net.any.Count() > 0
        if not Sp_Any(nn, net.any) then return false
    else
        if net.all.Count() = 0 then return false
        for each w in net.all
            if not Sp_Has(nn, w) then return false
        end for
    end if
    return not Sp_Any(nn, net.no)
end function

' 1 for a channel from your region, -1 for one in another language, else 0.
function Sp_Rank(name as string, group as string, region as string, language as string) as integer
    d = Sp_Data()
    prefix = " "
    cut = Sp_Rx("[:|]").Split(name)
    if cut.Count() > 1 then prefix = Sp_Norm(Left(Str_Of(cut[0]), 16))
    g = Sp_Norm(group)
    for each key in d.languages
        if key <> language
            for each w in d.languages[key]
                if Sp_Has(prefix, w) or (Len(w) > 3 and Sp_Has(g, w)) then return -1
            end for
        end if
    end for
    if d.regions.DoesExist(region)
        if Sp_Any(g, d.regions[region]) or Sp_Any(prefix, d.regions[region]) then return 1
    end if
    return 0
end function

function Sp_Quality(name as string) as integer
    n = Sp_Norm(name)
    if Sp_Any(n, ["4k", "uhd", "2160p"]) then return 4
    if Sp_Any(n, ["fhd", "1080p", "1080p60", "1080"]) then return 3
    if Sp_Any(n, ["hd", "720p", "720"]) then return 2
    if Sp_Any(n, ["sd", "480p"]) then return 0
    return 1
end function

' ---- scores ---------------------------------------------------------------

function Sp_IsoTime(value as string) as integer
    if Len(value) < 16 then return 0
    d = CreateObject("roDateTime")
    d.FromISO8601String(Left(value, 10) + "T" + Mid(value, 12, 5) + ":00Z")
    return d.AsSeconds()
end function

' Midnight today on this Roku, moved by a number of days.
function Sp_DayStart(offset as integer, now as integer) as integer
    d = CreateObject("roDateTime")
    d.FromSeconds(now)
    d.ToLocalTime()
    secs = d.GetHours() * 3600 + d.GetMinutes() * 60 + d.GetSeconds()
    ' Noon of the day wanted, then back to its midnight, so clock changes don't matter.
    noon = now - secs + 43200 + offset * 86400
    d.FromSeconds(noon)
    d.ToLocalTime()
    return noon - d.GetHours() * 3600 - d.GetMinutes() * 60 - d.GetSeconds()
end function

' ESPN sorts games by the day in New York.
function Sp_EasternDay(t as integer) as string
    d = CreateObject("roDateTime")
    d.FromSeconds(t - 18000)
    mo = d.GetMonth()
    day = d.GetDayOfMonth()
    sunday = day - d.GetDayOfWeek()
    summer = (mo > 3 and mo < 11) or (mo = 3 and sunday >= 8) or (mo = 11 and sunday < 1)
    if summer then d.FromSeconds(t - 14400)
    out = d.GetYear().ToStr()
    for each n in [d.GetMonth(), d.GetDayOfMonth()]
        out = out + Right("0" + n.ToStr(), 2)
    end for
    return out
end function

' A day here can cover two days in New York. ESPN refuses a range of days
' (HTTP 400), so each one is its own request.
function Sp_Urls(lg as object, dayStart as integer) as object
    out = []
    last = ""
    for each t in [dayStart, dayStart + 86399]
        day = Sp_EasternDay(t)
        if day <> last then out.Push("https://site.api.espn.com/apis/site/v2/sports/" + lg.id + "/scoreboard?dates=" + day + "&limit=1000" + Str_Of(lg.query))
        last = day
    end for
    return out
end function

function Sp_Side(c as object, state as string) as dynamic
    out = { name: "", full: "", abbr: "", city: "", logo: "", score: "", win: Bool_Of(c.winner, false) }
    if type(c.team) = "roAssociativeArray"
        t = c.team
        out.id = Str_Any(t.id)
        out.name = Str_Of(t.shortDisplayName)
        if out.name = "" then out.name = Str_Of(t.name)
        out.full = Str_Of(t.displayName)
        if out.name = "" then out.name = out.full
        out.abbr = Str_Of(t.abbreviation)
        out.city = Str_Of(t.location)
        out.color = Str_Of(t.color)
        out.logo = Str_Of(t.logo)
    else if type(c.athlete) = "roAssociativeArray"
        t = c.athlete
        out.full = Str_Of(t.displayName)
        out.name = Str_Of(t.shortName)
        if out.name = "" then out.name = out.full
        if type(t.flag) = "roAssociativeArray" then out.logo = Str_Of(t.flag.href)
    end if
    if out.name = "" then return invalid
    if state <> "pre"
        if type(c.score) = "roAssociativeArray" then out.score = Str_Of(c.score.displayValue) else out.score = Str_Any(c.score)
    end if
    return out
end function

' National channels first, then the home team's, then the away team's.
function Sp_Tv(comp as object) as object
    buckets = [[], [], [], []]
    if type(comp.broadcasts) = "roArray"
        for each b in comp.broadcasts
            if type(b.names) = "roArray"
                for each n in b.names
                    buckets[Sp_Market(Str_Any(b.market))].Push(Str_Of(n))
                end for
            end if
        end for
    end if
    if type(comp.geoBroadcasts) = "roArray"
        for each b in comp.geoBroadcasts
            if type(b.media) = "roAssociativeArray" and type(b.market) = "roAssociativeArray" then buckets[Sp_Market(Str_Of(b.market.type))].Push(Str_Of(b.media.shortName))
        end for
    end if
    out = []
    seen = {}
    for each bucket in buckets
        apps = []
        for each n in bucket
            if n <> "" and not seen.DoesExist(n)
                seen[n] = true
                if Right(n, 1) = "+" or Sp_Rx("\.com| app$|league pass", "i").IsMatch(n) then apps.Push(n) else out.Push(n)
            end if
        end for
        out.Append(apps)
    end for
    return out
end function

function Sp_Market(name as string) as integer
    n = LCase(name)
    if n = "national" then return 0
    if n = "home" then return 1
    if n = "away" then return 2
    return 3
end function

function Sp_StateOf(st as dynamic) as string
    if type(st) <> "roAssociativeArray" or type(st.type) <> "roAssociativeArray" then return "pre"
    if Sp_Rx("POSTPONED|CANCEL|SUSPENDED|FORFEIT|ABANDON").IsMatch(Str_Of(st.type.name)) then return "off"
    if Str_Of(st.type.state) = "in" then return "live"
    if Str_Of(st.type.state) = "post" then return "post"
    return "pre"
end function

function Sp_Event(lg as object, ev as object, now as integer) as dynamic
    comps = ev.competitions
    comp = {}
    if type(comps) = "roArray" and comps.Count() > 0 then comp = comps[0]
    startAt = Sp_IsoTime(Str_Of(ev.date))
    if Str_Any(ev.id) = "" or startAt = 0 then return invalid
    single = Str_Of(lg.kind) = "EVENT"
    st = comp.status
    if single or st = invalid then st = ev.status
    if st = invalid then st = comp.status
    out = { id: lg.id + ":" + Str_Any(ev.id), lg: lg.id, short: lg.short, sport: lg.sport, a: startAt, b: startAt + lg.minutes * 60, state: Sp_StateOf(st), status: "", title: Str_Of(ev.name), note: "", tv: Sp_Tv(comp), away: invalid, home: invalid }
    if out.title = "" then out.title = lg.name
    if single and lg.sport = "RACING" and type(comps) = "roArray" then Sp_RaceWeekend(out, comps, now)
    if type(st) = "roAssociativeArray" and type(st.type) = "roAssociativeArray"
        if out.state = "live" or out.state = "post" then out.status = Str_Of(st.type.shortDetail)
        if out.state = "off" then out.status = Str_Of(st.type.description)
    end if
    if type(comp.notes) = "roArray" and comp.notes.Count() > 0 and out.note = "" then out.note = Str_Of(comp.notes[0].headline)
    if not single and type(comp.competitors) = "roArray"
        for each c in comp.competitors
            side = Sp_Side(c, out.state)
            if side <> invalid
                if Str_Of(c.homeAway) = "home" then out.home = side else out.away = side
            end if
        end for
        if out.home = invalid or out.away = invalid
            out.home = invalid
            out.away = invalid
        end if
    end if
    return out
end function

' A race weekend takes the time of the session that is on, or the next one.
sub Sp_RaceWeekend(out as object, comps as object, now as integer)
    chosen = invalid
    last = invalid
    for each c in comps
        a = Sp_IsoTime(Str_Of(c.date))
        if a > 0
            s = { a: a, state: Sp_StateOf(c.status), label: "" }
            if type(c.type) = "roAssociativeArray" then s.label = Str_Of(c.type.abbreviation)
            last = s
            if s.state = "live" then chosen = s
            if chosen = invalid and s.state = "pre" and a > now - 10800 then chosen = s
        end if
    end for
    if chosen = invalid then chosen = last
    if chosen = invalid then return
    out.a = chosen.a
    out.b = chosen.a + 7200
    out.state = chosen.state
    out.note = chosen.label
end sub

' Live first, then what is next, then finished games, latest first.
function Sp_Sort(events as object, order as object) as object
    place = {}
    for i = 0 to order.Count() - 1
        place[order[i]] = i
    end for
    for each ev in events
        group = 1
        t = ev.a
        if ev.state = "live" then group = 0
        if ev.state = "post"
            group = 2
            t = 4000000000& - ev.a
        end if
        if ev.state = "off" then group = 3
        n = 999
        if place.DoesExist(ev.lg) then n = place[ev.lg]
        ev.sort = group.ToStr() + Right("0000000000" + t.ToStr(), 10) + Right("000" + n.ToStr(), 3) + ev.id
    end for
    events.SortBy("sort")
    return events
end function

' The picture of a sport, as on Android TV. The cup stands for the others.
function Sp_Icon(sport as string) as string
    names = { FOOTBALL: "soccer", AMERICAN_FOOTBALL: "football", BASKETBALL: "basketball", HOCKEY: "hockey", BASEBALL: "baseball", RUGBY: "rugby", AUSSIE_RULES: "rugby", FIGHTING: "mma", WRESTLING: "mma", RACING: "motorsports", GOLF: "golf", TENNIS: "tennis", CRICKET: "cricket", VOLLEYBALL: "volleyball" }
    if names.DoesExist(sport) then return "pkg:/images/sp_" + names[sport] + ".png"
    return "pkg:/images/ic_sports.png"
end function
