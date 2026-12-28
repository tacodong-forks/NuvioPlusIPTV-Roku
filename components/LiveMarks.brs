' LIVE and NEW marks in guide titles: "LIVE: ...", "NEW: ...", "(NEW)" and the small
' raised letters some providers add. The rules and test cases are shared with our other
' apps: nuvio-fork-features, features/tivimate-guide/spec.md, "Title marks".

' The plain letter for each superscript or small-capital one
function Marks_Small() as object
    if m.marksSmall = invalid
        small = "ᴬᴮᴰᴱᴳᴴᴵᴶᴷᴸᴹᴺᴼᴾᴿᵀᵁⱽᵂᵃᵇᶜᵈᵉᶠᵍʰⁱʲᵏˡᵐⁿᵒᵖʳˢᵗᵘᵛʷˣʸᶻᶦᶫᶰᶸᴀʙᴄᴅᴇꜰɢʜɪᴊᴋʟᴍɴᴏᴘʀꜱᴛᴜᴠᴡʏᴢ⁰¹²³⁴⁵⁶⁷⁸⁹⁺"
        plain = "abdeghijklmnoprtuvwabcdefghijklmnoprstuvwxyzilnuabcdefghijklmnoprstuvwyz0123456789+"
        m.marksSmall = {}
        for i = 1 to Len(small)
            m.marksSmall[Asc(Mid(small, i, 1)).ToStr()] = Mid(plain, i, 1)
        end for
        m.marksOdd = CreateObject("roRegex", "[^\x00-\x7f]", "")
        m.marksAny = CreateObject("roRegex", "^\s*(?:live|new)\s*[:|\-]|[(\[]\s*new\s*[)\]]", "i")
        m.marksLive = CreateObject("roRegex", "^\s*live\s*[:|\-]\s*", "i")
        m.marksNew = CreateObject("roRegex", "^\s*new\s*[:|\-]\s*|\s*[(\[]\s*new\s*[)\]]\s*", "i")
        m.marksRun = CreateObject("roRegex", "\s+", "")
    end if
    return m.marksSmall
end function

function Marks_IsSpace(cp as integer) as boolean
    return cp = 32 or (cp >= 9 and cp <= 13) or cp = 160 or (cp >= 8192 and cp <= 8202) or cp = 8232 or cp = 8233 or cp = 8239 or cp = 8287 or cp = 12288 or cp = 65279
end function

' Runs of small letters: raised words separated only by spaces are one run
' Returns { text (odd spaces made plain, live/new runs taken out), live, isNew }
function Marks_Runs(title as string) as object
    small = Marks_Small()
    res = { text: "", live: false, isNew: false }
    parts = []
    raised = ""
    words = [""]
    gap = ""
    for i = 1 to Len(title) + 1
        ch = Mid(title, i, 1)
        cp = 0
        if ch <> "" then cp = Asc(ch)
        letter = invalid
        if cp > 127 then letter = small[cp.ToStr()]
        if letter <> invalid
            if gap <> "" then words.Push("")
            raised = raised + gap + ch
            gap = ""
            words[words.Count() - 1] = words[words.Count() - 1] + letter
        else if ch <> "" and raised <> "" and Marks_IsSpace(cp)
            gap = gap + " "
        else
            if raised <> ""
                ours = true
                for each w in words
                    if w <> "live" and w <> "new" then ours = false
                end for
                if ours
                    for each w in words
                        if w = "live" then res.live = true else res.isNew = true
                    end for
                    raised = " "
                end if
                parts.Push(raised + gap)
                raised = ""
                gap = ""
                words = [""]
            end if
            if ch <> ""
                if Marks_IsSpace(cp) then ch = " "
                parts.Push(ch)
            end if
        end if
    end for
    res.text = parts.Join("")
    return res
end function

function Marks_Tidy(text as string) as string
    return m.marksRun.ReplaceAll(text, " ").Trim()
end function

' { title, live, isNew } for a program's title
function Marks_Of(title as string) as object
    Marks_Small()
    out = { title: title, live: false, isNew: false }
    text = title
    if m.marksOdd.IsMatch(text)
        r = Marks_Runs(text)
        out.live = r.live
        out.isNew = r.isNew
        text = r.text
        if r.live or r.isNew then text = Marks_Tidy(text)
        text = Marks_Dash(text)
    end if
    if not out.live and not out.isNew and not m.marksAny.IsMatch(text) then return out
    if m.marksLive.IsMatch(text)
        out.live = true
        text = m.marksLive.Replace(text, "")
    end if
    if m.marksNew.IsMatch(Marks_Dash(text))
        out.isNew = true
        text = m.marksNew.ReplaceAll(Marks_Dash(text), " ")
    end if
    if out.isNew then text = Marks_Tidy(text)
    if text <> "" then out.title = text
    return out
end function

' "LIVE – Boxing" is written with an en dash: only one right after the mark counts
function Marks_Dash(text as string) as string
    p = Instr(1, text, "–")
    if p < 4 then return text
    head = LCase(Left(text, p - 1)).Trim()
    if head = "live" or head = "new" then return Left(text, p - 1) + "-" + Mid(text, p + 1)
    return text
end function

' Takes the marks off a list of programs read for the guide. Runs in the Task.
sub Marks_Programs(list as dynamic)
    if type(list) <> "roArray" then return
    for each pr in list
        k = Marks_Of(Str_Of(pr.t))
        if k.live or k.isNew
            pr.t = k.title
            pr.live = k.live
            pr.isNew = k.isNew
        end if
    end for
end sub

sub Marks_Guide(guide as dynamic)
    if type(guide) <> "roAssociativeArray" then return
    for each id in guide
        Marks_Programs(guide[id])
    end for
end sub
