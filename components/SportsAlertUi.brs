' Reminders and score alerts for what is followed, in the main scene. Called
' every 15 seconds by Live_CheckReminders. Nothing happens until one is on.

sub Sa_Tick()
    if m.sportsPage = invalid then return
    f = Sf_Get()
    if (not f.start and not f.score) or Sf_Empty(f) then return
    s = Sf_State()
    ' Leave the first minute to the app's own loading.
    s.ticks = s.ticks + 1
    if s.ticks < 4 then return
    Sf_LoadSoon()
    now = CreateObject("roDateTime").AsSeconds()
    if f.start and m.reminderCard <> invalid
        for each ev in Sa_Due(s.soon, s.shown, now)
            s.shown[ev.id] = true
            logo = ""
            if ev.hits.Count() > 0 then logo = Str_Of(ev[ev.hits[0]].logo)
            m.reminderCard.show = { head: L("Está por comenzar"), title: Sports_Title(ev), line: ev.short + "  ·  " + Live_ClockAt(ev.a), logo: logo }
        end for
    end if
    if f.score then Sa_Poll(s, now)
end sub

' Only while a followed team should be playing. Sports has its own scores, and
' a replay opened there mustn't be spoiled.
sub Sa_Poll(s as object, now as integer)
    if m.page = "sports" or Bool_Of(Iptv_Store("Sports").hide, false)
        s.last = {}
        return
    end if
    if s.poll <> invalid
        if now - s.pollAt < 90 then return
        s.poll.unobserveField("result")
        s.poll.control = "STOP"
        s.poll = invalid
    end if
    games = []
    for each ev in Sa_Watch(s.soon, now)
        ' Not for the game they went to watch from its page.
        if not (Bool_Of(m.sportsBack, false) and m.game <> invalid and m.game.id = ev.id) then games.Push(ev)
    end for
    if games.Count() = 0 or now - s.pollAt < Sa_Every(games) then return
    s.pollAt = now
    s.poll = CreateObject("roSGNode", "SportsFollowTask")
    s.poll.observeField("result", "onFollowScores")
    s.poll.params = { kind: "scores", games: games }
    s.poll.control = "RUN"
end sub

sub onFollowScores(event as object)
    m.lastAct = "onFollowScores"
    s = Sf_State()
    if s.poll = invalid or not s.poll.isSameNode(event.getRoSGNode()) then return
    s.poll = invalid
    r = event.getData()
    if r = invalid or type(r.events) <> "roArray" then return
    tell = Sf_Get().score and m.page <> "sports" and not Bool_Of(Iptv_Store("Sports").hide, false)
    now = CreateObject("roDateTime").AsSeconds()
    for each ev in r.events
        for each known in s.soon
            if known.id = ev.id
                known.state = ev.state
                old = s.last[ev.id]
                s.last[ev.id] = ev
                ' Over: look for the team's next game in five minutes.
                if ev.state = "post" and s.at > now - 1500 then s.at = now - 1500
                if tell and old <> invalid then Sa_Show(ev, known.hits, Sa_Change(old, ev, known.hits))
                exit for
            end if
        end for
    end for
end sub

sub Sa_Show(ev as object, hits as object, what as string)
    if what = "" or m.reminderCard = invalid then return
    side = ev[hits[0]]
    head = ev.status
    if what = "final"
        head = L("Final")
    else if what <> "period"
        side = ev[what]
        head = L("Anotó {n}").Replace("{n}", side.name)
    end if
    line = ev.short
    if what <> "period" and what <> "final" and ev.status <> "" then line = line + "  ·  " + ev.status
    m.reminderCard.show = { head: head, title: Sa_Line(ev), line: line, logo: Str_Of(side.logo) }
end sub
