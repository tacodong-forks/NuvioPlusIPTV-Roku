' Stream checks for the channels of a game: whether each one answers. Off until
' someone turns it on, because some providers allow a single connection.
' Channels of one account are never checked at the same time.

' What counts as one account: its address and login.
function Sprobe_Account(url as string) as string
    x = Catch_Xtream(url)
    if x <> invalid then return LCase(x.base) + "|" + x.user
    f = Sp_Rx("^https?://([^/?#]+)", "i").Match(url)
    if f.Count() < 2 then return url
    return LCase(f[1])
end function

' The addresses the player tries, in its order.
function Sprobe_Urls(url as string) as object
    url = url.Trim()
    f = Sp_Rx("^([^?]+)\.ts(\?.*)?$", "i").Match(url)
    if f.Count() < 2 then return [url]
    query = ""
    if f.Count() > 2 then query = f[2]
    return [f[1] + ".m3u8" + query, url]
end function

' What an answer says: "ok", "bad", "" (can't tell, such as a busy account) or
' "more" while there is too little of it. text: its first part, for playlists.
function Sprobe_Judge(code as integer, first as integer, text as string, size as integer, done as boolean) as string
    if first = 71 and size >= 188 then return "ok"
    if Instr(1, text, "#EXTM3U") > 0
        if Instr(1, text, "#EXTINF") > 0 or Instr(1, text, "#EXT-X-STREAM-INF") > 0 or Instr(1, text, "#EXT-X-PART") > 0 then return "ok"
        if done then return "bad"
    end if
    if not done then return "more"
    if code = 401 or code = 403 or code = 407 or code = 429 or code = 456 or code = 458 or code = 509 then return ""
    if code < 200 or code >= 300 then return "bad"
    ' It answered, with something else than a playlist or MPEG-TS.
    if size = 0 or Instr(1, LCase(text), "<html") > 0 then return "bad"
    return ""
end function

' True when the account has no connection left. Not all providers say.
function Sprobe_Full(reply as dynamic) as boolean
    if type(reply) <> "roAssociativeArray" or type(reply.user_info) <> "roAssociativeArray" then return false
    most = Str_Any(reply.user_info.max_connections).ToInt()
    return most > 0 and Str_Any(reply.user_info.active_cons).ToInt() >= most
end function

' The channels to check: those without an answer from the last ten minutes, and
' none of an account in use.
function Sprobe_Due(list as object, known as object, busy as string, now as integer) as object
    out = []
    for i = 0 to list.Count() - 1
        c = list[i]
        old = known[c.k]
        fresh = old <> invalid and now - old.at < 600
        if i < 8 and not fresh and c.u <> "" and (busy = "" or Sprobe_Account(c.u) <> busy) then out.Push({ k: c.k, u: c.u })
    end for
    return out
end function

' The channels to go to if this one fails: the rest, those that didn't answer last.
function Sprobe_Rest(list as object, key as string, known as object) as object
    good = []
    bad = []
    for each c in list
        if c.k <> key
            if known[c.k] <> invalid and known[c.k].s = "bad" then bad.Push(c.k) else good.Push(c.k)
        end if
    end for
    good.Append(bad)
    return good
end function
