' Release group lists mirror Android TrashReleaseGroups.kt.
function Rank_Groups() as object
    return ["3l|bizkit|bluranium|bmf|cinephiles|framestor|piramidhead|pmp|wildcat|zq|atelier|ncmt|playbd|sicfoi|surfinbird|tepes|12gaugeshotgun|decibel|epsilon|hifi|ift|kralimarko|ntb|ptp|sumvision|toa|triton|ctrlhd|mainframe|don|w4nk3r|hidt|hqmux|bhdstudio|hallowed|hone|pter|sphd|webdv|bbq|c0ke|chotab|crisc|d-z0n3|dariush|ebp|edph|geek|lolhd|tayto|tdd|tnp|viethd|zorosenpai|ea|hisd|qoq|sa89|sbr|lord|playhd|abbie|ajp69|apex|paxa|pexa|xepa|blutonium|byndr|cmrg|crfw|crud|flux|gnome|kings|kitsune|madsky|nosivid|ntg|rawr|sic|thefarm|db|flights|miu|monkee|mzabi|phoenix|playweb|smurf|tommy|xebec|4kbec|cebex|bloom|dooky|gnomission|hhweb|ninjacentral|npms|roccat|sigma|slignome|swaglander".Split("|"), "24xhd|41rgb|4k4u|aoc|aroma|axxo|azaze|barc0de|bauckley|bdc|beast|btm|c1nem4|c4k|cddhd|chaos|chd|cine|cleanup|collective|creative24|crewsade|ctfoh|d3g|ddr|dnl|drx|e|epic|eureka|fangding0|feranki1980|fgt|fmd|frds|fs|fzhd|galaxyrg|ghd|gpthd|hdhub4u|hds|hdt|hdtime|hdwing|intenso|iplanet|ivy|jennaortegauhd|jennaortega|jff|kc|kingdom|kira|l0sernight|lama|leffe|liber8|ligas|lucy|markii|megusta|mesc|mhd|msd|mteam|mt|mysilu|nhanc3|nhd|nikt0|nogroup|nogrp|nsd|oft|pahe.ph|pahe|pahe.in|patomiel|prodji|psa|ptnk|rarbg|rbb|rdn|rifftrax|ru4hd|santi|scene|shd|shieldbearer|stuttershit|sunscreen|syncup|tbs|tekno3d|tigole|tiko|visionplushdr-x|visionplushdr1000|visionplushdr|waf|wiki|x0r|yify|yts.mx|yts|yts.lt|yts.ag|zeus|alfahd|bat|blackbit|bnd|c.a.a|c76|cory|cypher|eniahd|extreme|ff|foxx|g4ris|gueira|lcd|mge|mlh|n3g4n|onlymovie|pd|pthome|riper|rk|sigla|tars|tm|tokar86a|turg|tvr|vnlls|wtv|xiquexique|yatogam1|yusukefla|zigzag|znm|bitor|depraved|guyzo|br-guyzo|sasukeduck|tarunk9c|vd0n|vector|visionxpert".Split("|")]
end function

function Rank_Patterns(patterns as object) as object
    out = []
    for each pattern in patterns
        out.Push(CreateObject("roRegex", "(^|[^a-z0-9])(" + pattern + ")($|[^a-z0-9])", "i"))
    end for
    return out
end function

function Rank_Tag(text as string, patterns as object) as integer
    for i = 0 to patterns.Count() - 1
        if patterns[i].IsMatch(text) then return i
    end for
    return patterns.Count()
end function

function Rank_Config() as object
    if m.directRank <> invalid then return m.directRank
    groups = Rank_Groups()
    trusted = {}
    low = {}
    for i = 0 to groups[0].Count() - 1
        trusted[groups[0][i]] = i
    end for
    for each group in groups[1]
        low[group] = true
    end for
    m.directRank = {
        trusted: trusted, low: low
        resolution: Rank_Patterns(["2160p?|4k|uhd", "1440p?", "1080p?", "720p?", "576p?", "480p?", "360p?"])
        quality: Rank_Patterns(["remux", "blu[ ._-]?ray|b[dr]rip|b[dr]mv", "web[ ._-]?dl|webdl|web(?![ ._-]?rip)", "web[ ._-]?rip", "hdrip", "hc[ ._-]?hd[ ._-]?rip", "dvd[ ._-]?rip|dvd", "hdtv"])
        video: Rank_Patterns(["hdr10plus|hdr10\+", "hdr10", "hdr", "hlg", "10[ ._-]?bit", "imax", "sdr", "ai"])
        audio: Rank_Patterns(["true[ ._-]?hd", "dts[ ._-]?hd[ ._-]?ma", "atmos", "dts[ ._:-]?x", "flac", "dts[ ._-]?hd", "dts[ ._-]?es", "ddp|dd\+|e[ ._-]?ac[ ._-]?3", "dts", "dd|ac[ ._-]?3", "opus", "aac"])
        channels: Rank_Patterns(["7[ ._]1|8ch", "6[ ._]1|7ch", "5[ ._]1|6ch", "2[ ._]0|2ch|stereo"])
        codec: Rank_Patterns(["hevc|[xh][ ._-]?265", "avc|[xh][ ._-]?264", "av1", "xvid", "divx"])
        dv: Rank_Patterns(["dv|dovi|dolby[ ._-]?vision"])[0]
        hdr: Rank_Patterns(["hdr|hdr10|hdr10plus|hdr10\+|hlg"])[0]
        never: Rank_Patterns(["cam|hdcam|ts|hdts|telesync|tc|hdtc|telecine|scr|dvdscr|3d|h[ ._-]?ou|h[ ._-]?sbs"])[0]
        suffix: CreateObject("roRegex", "-([a-z0-9][a-z0-9._-]{0,31})$", "i")
        prefix: CreateObject("roRegex", "^\[([a-z][a-z0-9 _-]{1,30})\]", "i")
        ext: CreateObject("roRegex", "\.(mkv|mp4|m2ts|ts|avi)$", "i")
        mkv: Rank_Patterns(["mkv"])[0]
    }
    return m.directRank
end function

function Rank_Size(s as object, text as string) as double
    bytes = Val(Str_Any(s.videoSize))
    if bytes > 0 then return bytes
    size = Stream_Size(text, invalid).Split(" ")
    if size.Count() <> 2 then return -1
    scale = { TB: 1099511627776.0#, GB: 1073741824.0#, MB: 1048576.0# }
    return Val(size[0]) * scale[size[1]]
end function

function Rank_Facts(s as object, cfg as object, playable as boolean) as object
    filename = Str_Of(s.filename)
    if filename = "" then filename = Str_FirstLine(Str_Of(s.desc))
    if filename = "" then filename = Str_FirstLine(Str_Of(s.name))
    if filename = "" then filename = Str_Of(s.url).Split("?")[0].Split("/").Peek()
    name = cfg.ext.Replace(Left(filename, 2048).Trim(), "")
    text = Left(Str_OneLine(s.name) + " " + Str_OneLine(s.desc), 2048) + " " + name
    group = cfg.suffix.Match(name)
    if group.Count() = 0 then group = cfg.prefix.Match(name)
    tag = ""
    if group.Count() > 1 then tag = LCase(group[1])
    sink = 0
    if not playable then sink += 2
    if cfg.low.DoesExist(tag) then sink += 1
    hdr = cfg.hdr.IsMatch(text)
    dv = cfg.dv.IsMatch(text)
    visual = 4 + Rank_Tag(text, cfg.video)
    if hdr then visual = 2 + Rank_Tag(text, cfg.video)
    if dv then visual = 1
    if hdr and dv then visual = 0
    return {
        ranks: [sink, Rank_Tag(text, cfg.resolution), Rank_Tag(text, cfg.quality), ToInt(cfg.trusted[tag], 999), visual, Rank_Tag(text, cfg.audio), Rank_Tag(text, cfg.channels), Rank_Tag(text, cfg.codec), -Rank_Size(s, text)]
        excluded: cfg.never.IsMatch(text)
        mkv: cfg.mkv.IsMatch(filename + " " + Str_Of(s.url).Split("?")[0])
    }
end function

function Rank_Key(facts as object, index as integer) as string
    parts = []
    for i = 0 to 7
        parts.Push(Right("0000" + facts.ranks[i].ToStr(), 4))
    end for
    ' Sort size descending without losing precision to a packed floating-point key.
    size = facts.ranks[8] * -1
    size = size + 1
    if size < 0 then size = 0
    if size >= 999999999999999.0# then size = 999999999999999.0#
    high = Int(size / 1000000.0#)
    low = Int(size - high * 1000000.0#)
    parts.Push(Right("000000000" + (999999999 - high).ToStr(), 9))
    parts.Push(Right("000000" + (999999 - low).ToStr(), 6))
    if facts.mkv then parts.Push("0") else parts.Push("1")
    parts.Push(Right("00000000" + index.ToStr(), 8))
    return parts.Join("")
end function

function Rank_Device(s as object, cfg as object) as boolean
    if Stream_Unplayable(s) or Audio_Unplayable(s) then return false
    if Rank_Tag(Stream_SearchText(s), cfg.codec) <> 2 then return true
    if m.rankAv1 = invalid
        r = CreateObject("roDeviceInfo").CanDecodeVideo({ Codec: "av1" })
        m.rankAv1 = type(r) = "roAssociativeArray" and r.result = true
    end if
    return m.rankAv1
end function

function Rank_Indices(streams as object, indices as object, checkDevice = true as boolean) as object
    if indices.Count() <= 1 then return indices
    cfg = Rank_Config()
    rows = []
    visible = []
    for each i in indices
        playable = true
        if checkDevice then playable = Rank_Device(streams[i], cfg)
        facts = Rank_Facts(streams[i], cfg, playable)
        row = { index: i, key: Rank_Key(facts, rows.Count()) }
        rows.Push(row)
        if not facts.excluded then visible.Push(row)
    end for
    if visible.Count() = 0 then visible = rows
    visible.SortBy("key")
    out = []
    for each row in visible
        out.Push(row.index)
    end for
    return out
end function

function Rank_Streams(streams as object) as object
    indices = []
    for i = 0 to streams.Count() - 1
        indices.Push(i)
    end for
    out = []
    for each i in Rank_Indices(streams, indices)
        out.Push(streams[i])
    end for
    return out
end function

function Auto_ProviderAllowed(s as object, scope as string, allowed as object, explicit as boolean) as boolean
    if scope = "plugins" then return false
    if explicit and scope = "all" then return true
    if explicit and scope = "addons" and Str_Of(s.sourceType) <> "addon" then return false
    return allowed.Count() = 0 or allowed.DoesExist(Str_Of(s.addon))
end function

function Auto_Allowed(stream as object, opts as object) as boolean
    allowed = {}
    if type(opts.addons) = "roArray"
        for each item in opts.addons
            if IsStr(item) and item <> "" then allowed[item] = true
        end for
    end if
    return Auto_ProviderAllowed(stream, Str_Of(opts.scope), allowed, opts.explicitScope = true)
end function
