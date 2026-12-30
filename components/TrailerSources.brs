' Keep the existing order: localized YouTube, IMDb, direct, then other YouTube.
function Trailer_Sources(local as object, imdb as string, urls as object, youtube as object) as object
    out = []
    seen = CreateObject("roAssociativeArray")
    seen.SetModeCaseSensitive()
    Trailer_AddYouTube(out, seen, local)
    if imdb <> "" then out.Push({ source: "imdb", value: imdb })
    for each url in urls
        if LCase(Left(url, 4)) = "http" then out.Push({ source: "direct", value: url })
    end for
    Trailer_AddYouTube(out, seen, youtube)
    return out
end function

sub Trailer_AddYouTube(out as object, seen as object, ids as object)
    for each raw in ids
        id = Trailer_YtId(raw)
        ' YouTube IDs are case-sensitive; compare the original strings.
        if id <> "" and not seen.DoesExist(id)
            seen[id] = true
            out.Push({ source: "youtube", value: id })
        end if
    end for
end sub

function Trailer_RelayRange(request as string) as string
    for each line in request.Split(Chr(10))
        if LCase(Left(line, 6)) = "range:"
            value = Mid(line, 7).Trim()
            ' Only forward one byte range, not a multipart request.
            if CreateObject("roRegex", "^bytes=([0-9]+-[0-9]*|-[0-9]+)$", "i").IsMatch(value) then return value
            exit for
        end if
    end for
    return ""
end function

function Trailer_YtId(raw as string) as string
    text = raw.Trim()
    if CreateObject("roRegex", "^[A-Za-z0-9_-]{11}$", "").IsMatch(text) then return text
    re = CreateObject("roRegex", "(?:youtu\.be/|youtube(?:-nocookie)?\.com/(?:.*v=|v/|embed/|shorts/|live/))([A-Za-z0-9_-]{11})", "i")
    found = re.Match(text)
    if found.Count() > 1 then return found[1]
    return ""
end function
