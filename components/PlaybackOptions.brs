' NuTube uses this optional Roku Video field on HLS before starting playback.
function Opt_SpeedAllowed(hasSpeed as boolean, format as string, pipe as boolean, replay as boolean) as boolean
    return hasSpeed and format = "hls" and not pipe and not replay
end function

function Opt_RestartAt(value as string, settled as float, pending as float) as integer
    if value = "replay" then return 0
    if pending >= 0 then return Int(pending)
    if settled > 0 then return Int(settled)
    return 0
end function

function Opt_Rates() as object
    return ["0.25", "0.5", "0.75", "1", "1.25", "1.5", "1.75", "2"]
end function

function Opt_StyleKeys() as object
    return { subSize: "size", subColor: "color", subBg: "bg", subEdge: "edge", subBold: "bold", subOffset: "offset", subTextOpacity: "textOpacity", subBgOpacity: "bgOpacity" }
end function

function Opt_StyleDefaults() as object
    return { subSize: "normal", subColor: "white", subBg: "none", subEdge: "shadow", subBold: false, subOffset: 0, subTextOpacity: 100, subBgOpacity: -1 }
end function

function Opt_Opacity(value as dynamic, fallback as integer) as integer
    n = ToInt(value, fallback)
    if n < 0 then return fallback
    if n > 100 then return 100
    return n
end function

function Opt_BackOpacity(style as object) as integer
    fallback = 0
    if style.bg = "soft" then fallback = 53
    if style.bg = "solid" then fallback = 90
    return Opt_Opacity(style.bgOpacity, fallback)
end function

' The nearest of the few steps that the Roku's own subtitles have.
function Opt_RokuOpacity(percent as integer) as string
    if percent < 13 then return "Off"
    if percent < 50 then return "25%"
    if percent < 88 then return "75%"
    return "100%"
end function

function Opt_StyleLocal(prefs as object) as object
    defs = Opt_StyleDefaults()
    local = {}
    keys = Opt_StyleKeys()
    for each k in keys
        v = prefs[k]
        if v = invalid then v = defs[k]
        local[keys[k]] = v
    end for
    return local
end function

function Opt_HasStartupTimeout(pref as dynamic, failover as boolean) as boolean
    n = ToInt(pref, 0)
    return failover and n >= 5 and n <= 45 and n mod 5 = 0
end function

function Opt_StartupTimeout(pref as dynamic, failover as boolean) as integer
    if Opt_HasStartupTimeout(pref, failover) then return ToInt(pref, 0)
    if failover then return 14
    return 20
end function

function Opt_PercentValues(stepSize as integer) as object
    values = []
    for n = 0 to 100 step stepSize
        values.Push(n)
    end for
    return values
end function

function Opt_PercentNames(stepSize as integer) as object
    names = []
    for each n in Opt_PercentValues(stepSize)
        names.Push(n.ToStr() + "%")
    end for
    return names
end function
