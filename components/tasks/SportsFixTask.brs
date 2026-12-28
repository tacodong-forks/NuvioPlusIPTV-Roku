sub init()
    m.top.functionName = "execute"
end sub

' Work on the saved channel list for the page of one game. params:
'   { mode: "search", query }  channels by name
'   { mode: "past", game }     who showed a game that ended, for its replay
sub execute()
    q = m.top.params
    clock = CreateObject("roTimespan")
    lang = LCase(Left(Str_Of(CreateObject("roDeviceInfo").GetCurrentLocale()), 2))
    now = CreateObject("roDateTime").AsSeconds()
    p = { events: [], rows: Source_SportsRows(), guideDir: Iptv_EpgDir(), shift: ToInt(Iptv_Prefs().epgShift, 0) * 60, now: now, hidden: Iptv_Store("Hidden"), hiddenGroups: Iptv_Store("HiddenGroups"), locks: Iptv_Store("Locks"), names: Iptv_Store("Names"), region: Sp_Region(), language: lang }
    list = []
    if q.mode = "search"
        list = Sfix_Search(q.query, p)
    else if q.mode = "past"
        ' As if it were the end of the game, with the guide of the days before.
        p.events = [q.game]
        p.past = true
        p.now = q.game.b
        fix = Iptv_Store("SportsFix")
        found = Sfix_Apply(Sp_MatchAll(p), p, fix)
        if found[q.game.id] <> invalid then list = found[q.game.id]
        list = Sreplay_Archive(q.game, p, list, fix, now)
    end if
    Dbg_Log("sports " + q.mode + " " + list.Count().ToStr() + " " + clock.TotalMilliseconds().ToStr() + "ms" + Dbg_Mem())
    m.top.result = { mode: q.mode, list: list }
end sub
