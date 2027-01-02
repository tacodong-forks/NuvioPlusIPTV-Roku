' Text as the add-on wrote it. Roku's own font has no raised letters, small
' capitals, signs or emoji, so those come from fonts/signs.ttf, in a label that
' can mix fonts: a run of them is marked <s>, or <y>, <r>, <g> or <b> for an
' emoji with a colour of its own.

function Rich_Ranges() as object
    return [592, 767, 7424, 7615, 7680, 7935, 8208, 8231, 8240, 8286, 8304, 8305, 8308, 8334, 8336, 8348, 8352, 8384, 8448, 8587, 8592, 9145, 9150, 9254, 9280, 9290, 9312, 9472, 9478, 9478, 9484, 9484, 9488, 9488, 9492, 9492, 9496, 9496, 9552, 9552, 9585, 9586, 9591, 9591, 9600, 9600, 9604, 9604, 9608, 9608, 9612, 9612, 9616, 9619, 9632, 10239, 10496, 11123, 11126, 11157, 11159, 11263, 42784, 42954, 42960, 42961, 42963, 42963, 42965, 42969, 42994, 43006, 119808, 119892, 119894, 119964, 119966, 119967, 119970, 119970, 119973, 119974, 119977, 119980, 119982, 119993, 119995, 119995, 119997, 120003, 120005, 120069, 120071, 120074, 120077, 120084, 120086, 120092, 120094, 120121, 120123, 120126, 120128, 120132, 120134, 120134, 120138, 120144, 120146, 120485, 120488, 120779, 120782, 120831, 126976, 127019, 127024, 127123, 127136, 127150, 127153, 127167, 127169, 127183, 127185, 127221, 127232, 127405, 127489, 127490, 127514, 127514, 127535, 127535, 127538, 127546, 127568, 127569, 127744, 127994, 128000, 128727, 128732, 128748, 128752, 128764, 128768, 128886, 128891, 128985, 128992, 129003, 129008, 129008, 129024, 129035, 129040, 129095, 129104, 129113, 129120, 129159, 129168, 129197, 129200, 129201, 129280, 129619, 129632, 129645, 129648, 129660, 129664, 129672, 129680, 129725, 129727, 129733, 129742, 129755, 129760, 129768, 129776, 129784]
end function

' Where a character is drawn from: "" for Roku's font, "c" for the Chinese one,
' "-" for a character that only joins others, "?" for one that no font has.
function Rich_Kind(cp as integer) as string
    if cp < 592 then return ""
    if (cp >= 8203 and cp <= 8207) or cp = 8288 or (cp >= 65024 and cp <= 65039) or cp = 65279 then return "-"
    if (cp >= 127995 and cp <= 127999) or cp >= 917504 then return "-"
    ' Curly quotes, dashes and dots that Roku's font does have.
    if cp = 8211 or cp = 8212 or cp = 8216 or cp = 8217 or cp = 8220 or cp = 8221 or cp = 8226 or cp = 8230 then return ""
    if cp >= 768 and cp < 1424 then return ""
    if m.richColors = invalid
        m.richColors = {}
        for each pair in [["y", [9889, 11088, 9733, 127775, 128161, 128293, 127942, 128081, 128176, 9200, 9888, 128230, 128193, 128194]], ["r", [10060, 128308, 10084, 128683, 127909, 127916, 9940]], ["g", [9989, 128994, 127793, 128154]], ["b", [128309, 127758, 127757, 127759, 127760, 128190, 128191, 128153, 128266, 128264]]]
            for each n in pair[1]
                m.richColors[n.ToStr()] = pair[0]
            end for
        end for
        m.richKinds = {}
        m.richRanges = Rich_Ranges()
    end if
    key = cp.ToStr()
    kind = m.richKinds[key]
    if kind <> invalid then return kind
    kind = "?"
    low = 0
    high = m.richRanges.Count() \ 2 - 1
    while low <= high
        half = (low + high) \ 2
        if cp < m.richRanges[half * 2]
            high = half - 1
        else if cp > m.richRanges[half * 2 + 1]
            low = half + 1
        else
            kind = "s"
            exit while
        end if
    end while
    if kind = "s" and m.richColors.DoesExist(key) then kind = m.richColors[key]
    if kind = "?" and Cjk_Keep(cp) then kind = "c"
    m.richKinds[key] = kind
    return kind
end function

' The text with its marks, or "" when Roku's own font is enough for it.
function Rich_Mark(text as string) as string
    if Str_Plain(text) then return ""
    out = ""
    now = ""
    marked = false
    flag = ""
    langs = invalid
    i = 1
    n = Len(text)
    while i <= n
        piece = Mid(text, i, 1)
        cp = Asc(piece)
        if cp >= 55296 and cp <= 56319 and i < n
            low = Asc(Mid(text, i + 1, 1))
            if low >= 56320 and low <= 57343
                cp = 65536 + (cp - 55296) * 1024 + (low - 56320)
                piece = Mid(text, i, 2)
                i = i + 1
            end if
        end if
        if cp >= 127462 and cp <= 127487
            ' A flag is two letters that only a full emoji font joins into one picture.
            marked = true
            flag = flag + Chr(65 + cp - 127462)
            if Len(flag) = 2
                if langs = invalid then langs = Flag_Langs()
                if langs.DoesExist(flag) then flag = langs[flag]
                if now <> "" then out = out + "</" + now + ">"
                now = ""
                out = out + flag
                flag = ""
            end if
        else
            if cp = 32 or cp = 10 or cp = 160 then kind = now else kind = Rich_Kind(cp)
            if cp = 60
                ' It would start a mark.
                piece = Chr(8249)
            end if
            if kind = "-" or kind = "?"
                marked = true
            else
                if kind <> now
                    if now <> "" then out = out + "</" + now + ">"
                    if kind <> "" then out = out + "<" + kind + ">"
                    now = kind
                    marked = true
                end if
                out = out + piece
            end if
        end if
        i = i + 1
    end while
    if now <> "" then out = out + "</" + now + ">"
    if not marked then return ""
    return out
end function

' Only what is seen, to count how much room it takes.
function Rich_Plain(marked as string) as string
    if m.richTag = invalid then m.richTag = CreateObject("roRegex", "</?[sygrbc]>", "")
    return m.richTag.ReplaceAll(marked, "")
end function

function Rich_Styles(font as string, size as integer, color as string) as object
    signs = "pkg:/fonts/signs.ttf"
    return {
        "default": { fontUri: font, fontSize: size, color: color }
        "s": { fontUri: signs, fontSize: size, color: color }
        "y": { fontUri: signs, fontSize: size, color: "0xFFC83DFF" }
        "r": { fontUri: signs, fontSize: size, color: "0xF0575AFF" }
        "g": { fontUri: signs, fontSize: size, color: "0x5CCB5FFF" }
        "b": { fontUri: signs, fontSize: size, color: "0x62B0F4FF" }
        "c": { fontUri: "pkg:/fonts/cjk.ttf", fontSize: size, color: color }
    }
end function
