' In the live player: when the channel of a live game fails for good, goes on
' with the next one found for that game.

sub Sprobe_Keep(cmd as object)
    m.sportsBackups = []
    m.sportsKey = Str_Of(cmd.key)
    if type(cmd.backups) = "roArray" then m.sportsBackups = cmd.backups
end sub

' True if another channel is starting. A channel chosen by hand ends this.
function Sprobe_Next() as boolean
    if type(m.sportsBackups) <> "roArray" or m.playingKey <> Str_Of(m.sportsKey) or not Bool_Of(m.prefs.backup, true) then return false
    while m.sportsBackups.Count() > 0
        key = m.sportsBackups.Shift()
        if m.keyIndex <> invalid and m.keyIndex.DoesExist(key)
            old = Live_PlayingChan()
            Live_PlayKey(key)
            if m.playingKey = key
                m.sportsKey = key
                c = Live_PlayingChan()
                if old <> invalid and c <> invalid then m.top.event = { action: "toast", text: L("{a} no funciona. Cambiando a {b}.").Replace("{a}", Live_Name(old)).Replace("{b}", Live_Name(c)) }
                return true
            end if
        end if
    end while
    return false
end function
