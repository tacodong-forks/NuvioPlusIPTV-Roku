' Plays Music's songs and keeps the queue, with nothing on screen, so that it goes
' on while you look around the app. Only the sound of YouTube's videos is fetched.
' Anything else that plays pauses it: a Roku has one player.
sub init()
    m.audio = m.top.findNode("audio")
    m.slow = m.top.findNode("slow")
    m.musicSleep = m.top.findNode("musicSleep")
    m.musicSleep.observeField("fire", "onMusicSleep")
    m.seekTimer = m.top.findNode("seekTimer")
    m.audio.notificationInterval = 1
    m.audio.observeField("state", "onAudio")
    m.audio.observeField("position", "onPosition")
    m.audio.observeField("duration", "onLength")
    m.slow.observeField("fire", "onSlow")
    m.seekTimer.observeField("fire", "onSeekTimer")
    if m.global.hasField("musicTaken") then m.global.observeField("musicTaken", "onTaken")
    if m.global.hasField("musicReturned") then m.global.observeField("musicReturned", "onReturned")
    m.limit = 500
    if App_Lite() then m.limit = 200
    m.musicPid = Str_Of(St_ActiveProfile().id)
    m.waiting = ""
    m.wanted = false
    m.pausedSeek = -1
    m.queue = []
    m.index = 0
    m.repeat = "off"
    m.shuffle = false
    m.status = "idle"
    m.message = ""
    m.rest = ""
    m.startAt = 0
    m.loaded = false
    m.failures = 0
    m.freshAt = 0
    m.goOn = false
    kept = MuSt_Queue()
    if kept <> invalid
        m.queue = kept.songs
        m.index = kept.index
        m.repeat = kept.repeat
        m.startAt = kept.at
        m.status = "paused"
        m.top.at = m.startAt
        m.top.length = MuP_Seconds(MuP_Song())
    end if
    MuP_Tell()
end sub

function MuSt_Queue() as dynamic
    kept = St_ReadFile(MuSt_Key("Queue"))
    if not Nu_Obj(kept) or type(kept.songs) <> "roArray" then return invalid
    songs = []
    for each it in kept.songs
        if Nu_Obj(it) and Str_Of(it.id) <> "" then songs.Push(it)
    end for
    if songs.Count() = 0 then return invalid
    index = ToInt(kept.index, 0)
    if index < 0 or index >= songs.Count() then index = 0
    repeat = Str_Of(kept.repeat)
    if repeat <> "all" and repeat <> "one" then repeat = "off"
    return { songs: songs, index: index, at: ToInt(kept.at, 0), repeat: repeat }
end function

' A hundred songs at most, with the one that's on among them.
sub MuP_Keep()
    if m.account <> invalid then return
    for each it in m.queue
        if it.own = true then return
    end for
    if m.queue.Count() = 0
        MuSt_SaveList("Queue", [])
        return
    end if
    from = m.index - 10
    if from < 0 then from = 0
    songs = []
    for i = from to m.queue.Count() - 1
        if songs.Count() < 100 then songs.Push(m.queue[i])
    end for
    St_WriteFile(MuSt_Key("Queue"), { songs: songs, index: m.index - from, at: m.top.at, repeat: m.repeat })
end sub

function MuP_Song() as dynamic
    if m.index < 0 or m.index >= m.queue.Count() then return invalid
    return m.queue[m.index]
end function

' A length such as "3:47", in seconds.
function MuP_Seconds(it as dynamic) as integer
    if it = invalid then return 0
    total = 0
    for each part in Str_Of(it.l).Split(":")
        total = total * 60 + part.ToInt()
    end for
    return total
end function

sub MuP_Tell()
    playing = m.status = "playing" or m.status = "loading"
    if m.global.hasField("musicOn") and m.global.musicOn <> playing then m.global.musicOn = playing
    m.top.state = { status: m.status, message: m.message, song: MuP_Song(), index: m.index, count: m.queue.Count(), repeat: m.repeat, shuffle: m.shuffle }
end sub

sub MuP_Status(status as string, message = "" as string)
    m.status = status
    m.message = message
    MuP_Tell()
end sub

function MuP_Do(c as object) as dynamic
    if c.act = "toggle" or c.act = "pause" or c.act = "resume" or c.act = "next" or c.act = "previous" or c.act = "jump" or c.act = "stop" then m.resumeTaken = invalid
    if c.act = "sleep"
        m.musicSleep.control = "stop"
        mins = ToInt(c.minutes, 0)
        if mins > 0
            m.musicSleep.duration = mins * 60
            m.musicSleep.control = "start"
        end if
    else if c.act = "queue"
        out = []
        for i = m.index + 1 to m.queue.Count() - 1
            if out.Count() < 60 then out.Push(m.queue[i])
        end for
        return out
    else if c.act = "play"
        songs = c.songs
        if songs.Count() = 0 then return false
        index = ToInt(c.index, 0)
        m.shuffle = c.shuffle = true
        if m.shuffle
            songs = Mu_Shuffled(songs, index)
            index = 0
        end if
        if c.account <> invalid and (c.account.pid <> m.musicPid or c.account.key = "" or c.account.key <> NuA_KeyOf(m.musicPid)) then return false
        m.account = c.account
        m.queue = songs
        m.heardIndex = -1
        m.failures = 0
        m.rest = Str_Of(c.more)
        m.goOn = false
        MuP_StopMore()
        if m.account = invalid and Nu_Obj(c.from) then MuSt_Heard(c.from)
        MuP_Go(index)
        if m.rest <> ""
            MuP_More()
        else if c.forceRadio = true or (c.radio = true and Bool_Of(MuSt_Prefs().autoplay, true))
            MuP_More()
        end if
        return true
    else if c.act = "toggle"
        if m.status = "playing" or m.status = "loading" then MuP_Pause() else MuP_Resume()
    else if c.act = "pause"
        if m.status = "playing" or m.status = "loading" then MuP_Pause()
    else if c.act = "resume"
        if m.status <> "playing" and m.status <> "loading" then MuP_Resume()
    else if c.act = "next"
        m.failures = 0
        MuP_Next(true)
    else if c.act = "previous"
        m.failures = 0
        if m.top.at > 4 or m.index = 0 then MuP_Seek(0) else MuP_Go(m.index - 1)
    else if c.act = "jump"
        m.failures = 0
        if c.index >= 0 and c.index < m.queue.Count() then MuP_Go(c.index)
    else if c.act = "seekBy"
        if m.top.length > 0 and MuP_Song() <> invalid
            at = m.top.at + c.by
            if at > m.top.length - 2 then at = m.top.length - 2
            if at < 0 then at = 0
            m.seeking = at
            m.top.at = at
            m.seekTimer.control = "stop"
            m.seekTimer.control = "start"
        end if
    else if c.act = "shuffle"
        MuP_Shuffle()
    else if c.act = "repeat"
        m.repeat = Mu_NextRepeat(m.repeat)
        m.ready = invalid
        MuP_Keep()
        MuP_Tell()
    else if c.act = "add"
        ' Next, or at the end.
        if m.queue.Count() = 0
            return MuP_Do({ act: "play", songs: [c.item], index: 0, account: c.account })
        end if
        if c.account <> invalid
            if c.account.key = "" or c.account.key <> NuA_KeyOf(m.musicPid) then return false
            if m.account = invalid then m.account = c.account
        end if
        if c.after = true
            list = []
            for i = 0 to m.queue.Count() - 1
                list.Push(m.queue[i])
                if i = m.index then list.Push(c.item)
            end for
            m.queue = list
        else
            m.queue.Push(c.item)
        end if
        m.ready = invalid
        MuP_Keep()
        MuP_Tell()
    else if c.act = "account"
        if m.account <> invalid and m.account.key <> c.key
            MuP_Do({ act: "stop" })
            m.queue = []
            m.account = invalid
            m.rest = ""
            m.index = 0
            MuP_Tell()
        end if
    else if c.act = "stop"
        if m.loaded then MuP_Keep()
        MuP_Release()
        MuP_StopMore()
        if m.relay <> invalid then m.relay.quit = true
        m.relay = invalid
        MuP_Status("idle")
    end if
    return true
end function

' Songs that were already played stay where they are.
sub MuP_Shuffle()
    m.shuffle = not m.shuffle
    if m.shuffle
        list = []
        for i = 0 to m.index - 1
            list.Push(m.queue[i])
        end for
        after = []
        for i = m.index to m.queue.Count() - 1
            after.Push(m.queue[i])
        end for
        list.Append(Mu_Shuffled(after, 0))
        m.queue = list
    end if
    m.ready = invalid
    MuP_Keep()
    MuP_Tell()
end sub

' ---- One song ----

sub MuP_Release()
    m.slow.control = "stop"
    m.seekTimer.control = "stop"
    m.seeking = invalid
    if m.task <> invalid
        m.task.unobserveField("result")
        m.task.control = "STOP"
        m.task = invalid
    end if
    m.waiting = ""
    m.target = invalid
    m.pausedSeek = -1
    if m.loaded
        m.loaded = false
        m.audio.control = "stop"
    end if
end sub

sub MuP_Go(index as integer)
    m.heardIndex = -1
    MuP_Release()
    m.goOn = false
    m.index = index
    m.startAt = 0
    m.freshAt = 0
    MuP_Begin()
end sub

sub MuP_Begin()
    it = MuP_Song()
    if it = invalid then return
    m.top.at = m.startAt
    m.top.length = MuP_Seconds(it)
    m.wanted = true
    MuP_Status("loading")
    MuP_Keep()
    if m.ready <> invalid and m.ready.id = it.id
        url = m.ready.url
        m.ready = invalid
        MuP_Load(it, url)
        return
    end if
    m.waiting = it.id
    MuP_Ask(it.id)
end sub

' The address of a song's sound, for now or, near the end of a song, for the next one.
sub MuP_Ask(id as string)
    if m.relay = invalid or m.relay.port < 0 or m.relay.state = "stop" or m.relay.state = "done"
        m.relay = CreateObject("roSGNode", "NuTubeRelay")
        m.relay.control = "RUN"
    end if
    m.asked = id
    m.task = CreateObject("roSGNode", "MusicTask")
    m.task.params = { kind: "sound", id: id, relay: m.relay, quality: MuSt_Prefs().quality }
    m.task.observeField("result", "onSound")
    m.task.control = "RUN"
end sub

sub onSound(event as object)
    m.global.setField("uiAct", "MusicPlayer.onSound")
    if m.task = invalid or not event.getRoSGNode().isSameNode(m.task) then return
    m.task = invalid
    r = event.getData()
    it = MuP_Song()
    if it <> invalid and m.waiting = m.asked
        m.waiting = ""
        if r.error <> "" then MuP_Failed(r.error) else MuP_Load(it, r.url)
    else if r.error = ""
        m.ready = { id: m.asked, url: r.url }
    end if
end sub

sub MuP_Load(it as object, url as string)
    c = CreateObject("roSGNode", "ContentNode")
    c.url = url
    c.streamFormat = "hls"
    c.title = it.t
    m.loaded = true
    m.pendingSeek = m.startAt
    m.audio.content = c
    m.audio.control = "play"
    m.slow.control = "stop"
    m.slow.control = "start"
    ' Paused while its address was on the way.
    if not m.wanted then m.audio.control = "pause"
end sub

' Some songs can't be played outside YouTube. They're skipped, but not one after
' another down the whole queue.
sub MuP_Failed(message as string)
    MuP_Release()
    ' Paused meanwhile: nothing else starts by itself.
    if not m.wanted
        MuP_Status("error", message)
        return
    end if
    m.failures = m.failures + 1
    if m.failures < 3 and m.index + 1 < m.queue.Count()
        m.index = m.index + 1
        m.startAt = 0
        MuP_Begin()
        return
    end if
    MuP_Status("error", message)
end sub

sub onAudio()
    m.global.setField("uiAct", "MusicPlayer.onAudio")
    if not m.loaded then return
    state = m.audio.state
    if state = "playing"
        m.slow.control = "stop"
        m.failures = 0
        if m.pendingSeek > 0
            MuP_Jump(m.pendingSeek)
            m.pendingSeek = 0
        end if
        if not m.wanted
            m.audio.control = "pause"
        else if m.status <> "playing"
            if m.heardIndex <> m.index and m.account = invalid
                song = m.queue[m.index]
                if song.own <> true then MuSt_Heard(song)
                m.heardIndex = m.index
            end if
            MuP_Status("playing")
        end if
    else if state = "buffering"
        if m.wanted and m.status <> "loading" then MuP_Status("loading")
    else if state = "paused"
        if m.status <> "paused" then MuP_Status("paused")
    else if state = "finished"
        MuP_Next(false)
    else if state = "error"
        MuP_Broken()
    end if
end sub

sub onSlow()
    m.global.setField("uiAct", "MusicPlayer.onSlow")
    if m.loaded and m.status = "loading" then MuP_Broken()
end sub

' YouTube's addresses run out after some hours: a new one is asked for, but not
' over and over.
sub MuP_Broken()
    if not m.wanted
        ' Its address may have run out while paused: a new one comes with Play.
        MuP_Release()
        m.ready = invalid
        MuP_Status("paused")
        return
    end if
    Dbg_Log("music " + m.audio.state + " " + Str_Any(m.audio.errorCode) + " " + Str_Of(m.audio.errorMsg))
    now = CreateObject("roDateTime").AsSeconds()
    at = m.top.at
    MuP_Release()
    m.ready = invalid
    if now - m.freshAt > 60
        m.freshAt = now
        m.startAt = at
        MuP_Begin()
        return
    end if
    MuP_Failed(L("Esta canción no se puede escuchar aquí."))
end sub

sub onLength()
    m.global.setField("uiAct", "MusicPlayer.onLength")
    n = ToInt(m.audio.duration, 0)
    if m.loaded and n > 0 then m.top.length = n
end sub

sub onPosition()
    m.global.setField("uiAct", "MusicPlayer.onPosition")
    if not m.loaded or m.seeking <> invalid or m.pendingSeek > 0 or m.pausedSeek >= 0 then return
    at = ToInt(m.audio.position, 0)
    if m.target <> invalid
        ' Just jumped: for a moment it still tells the old place.
        if Abs(at - m.target) > 6 and m.jumped.TotalSeconds() < 12 then return
        m.target = invalid
    end if
    m.top.at = at
    if m.status <> "playing" or m.top.length <= 0 then return
    if m.top.length - m.top.at > 30 then return
    ' The next song is made ready, so that it starts at once.
    if m.rest <> "" and m.account <> invalid and m.index >= m.queue.Count() - 12 then MuP_More()
    nextAt = Mu_NextIndex(m.index, m.queue.Count(), m.repeat, false)
    if nextAt < 0
        if Bool_Of(MuSt_Prefs().autoplay, true) then MuP_More()
    else if nextAt <> m.index and m.task = invalid
        id = m.queue[nextAt].id
        if m.ready <> invalid and m.ready.id = id then return
        ' Once for each song, also when it fails.
        if m.triedFor = m.index.ToStr() + id then return
        m.triedFor = m.index.ToStr() + id
        MuP_Ask(id)
    end if
end sub

sub MuP_Pause()
    m.wanted = false
    if m.loaded then m.audio.control = "pause"
    MuP_Status("paused")
    MuP_Keep()
end sub

sub MuP_Resume()
    if MuP_Song() = invalid then return
    m.wanted = true
    if m.loaded
        MuP_Status("loading")
        at = m.pausedSeek
        m.pausedSeek = -1
        m.audio.control = "resume"
        if at >= 0 then MuP_Jump(at)
    else if m.goOn
        MuP_Status("loading")
        MuP_More()
    else if m.waiting <> "" and m.task <> invalid
        MuP_Status("loading")
    else
        m.failures = 0
        m.freshAt = 0
        m.startAt = m.top.at
        MuP_Begin()
    end if
end sub

sub MuP_Jump(at as integer)
    m.target = at
    m.jumped = CreateObject("roTimespan")
    m.audio.seek = at
end sub

sub MuP_Seek(at as integer)
    m.seeking = invalid
    m.top.at = at
    if m.loaded and m.status = "paused"
        ' Jumps once it plays again: a jump would start the sound.
        m.pausedSeek = at
    else if m.loaded
        MuP_Jump(at)
    else
        m.startAt = at
    end if
end sub

sub onSeekTimer()
    m.global.setField("uiAct", "MusicPlayer.onSeekTimer")
    if m.seeking <> invalid then MuP_Seek(m.seeking)
end sub

sub MuP_Next(byHand as boolean)
    at = Mu_NextIndex(m.index, m.queue.Count(), m.repeat, byHand)
    if at >= 0
        MuP_Go(at)
        return
    end if
    if (m.rest <> "" or Bool_Of(MuSt_Prefs().autoplay, true)) and m.queue.Count() > 0
        ' Goes on with the first of the similar songs once they're here.
        m.goOn = true
        MuP_Release()
        m.wanted = true
        MuP_Status("loading")
        MuP_More()
        return
    end if
    MuP_Over()
end sub

' The queue ended: ready to start its last song again.
sub MuP_Over()
    MuP_Release()
    m.wanted = false
    m.startAt = 0
    m.top.at = 0
    MuP_Status("paused")
    MuP_Keep()
end sub

' ---- More songs ----

sub MuP_StopMore()
    if m.moreTask = invalid then return
    m.moreTask.unobserveField("result")
    m.moreTask.control = "STOP"
    m.moreTask = invalid
end sub

' The rest of a long playlist, or songs like the last one.
sub MuP_More()
    if m.moreTask <> invalid or m.queue.Count() = 0 then return
    m.moreTask = CreateObject("roSGNode", "MusicTask")
    if m.rest <> "" and m.account <> invalid and Str_Of(m.account.expected) <> ""
        if m.account.key <> NuA_KeyOf(m.musicPid)
            m.moreTask = invalid
            m.rest = ""
            if m.goOn then MuP_Over()
            return
        end if
        p = {}
        p.Append(m.account)
        p.kind = "ownmore"
        p.token = m.rest
        m.moreTask.params = p
    else if m.rest <> ""
        m.moreTask.params = { kind: "more", from: "browse", token: m.rest }
    else
        m.moreTask.params = { kind: "radio", id: m.queue.Peek().id }
    end if
    m.moreTask.observeField("result", "onMore")
    m.moreTask.control = "RUN"
end sub

sub onMore(event as object)
    m.global.setField("uiAct", "MusicPlayer.onMore")
    if m.moreTask = invalid or not event.getRoSGNode().isSameNode(m.moreTask) then return
    m.moreTask = invalid
    r = event.getData()
    if m.account <> invalid and (m.musicPid <> Str_Of(St_ActiveProfile().id) or m.account.key <> NuA_KeyOf(m.musicPid))
        MuP_Do({ act: "account", key: NuA_KeyOf(m.musicPid) })
        return
    end if
    previous = m.rest
    fresh = Mu_NewSongs(m.queue, Mu_SongsOf(r.items))
    if r.kind = "more" or r.kind = "ownmore"
        m.rest = Str_Of(r.more)
        if m.rest = previous then m.rest = ""
        if m.shuffle then fresh = Mu_Shuffled(fresh, -1)
    end if
    ' Long evenings: what was played goes first.
    drop = m.queue.Count() + fresh.Count() - m.limit
    if r.kind = "radio" and drop > 0 and drop <= m.index
        kept = []
        for i = drop to m.queue.Count() - 1
            kept.Push(m.queue[i])
        end for
        m.queue = kept
        m.index = m.index - drop
    end if
    for each it in fresh
        if m.queue.Count() < m.limit then m.queue.Push(it)
    end for
    if m.queue.Count() >= m.limit or (fresh.Count() = 0 and r.kind <> "ownmore") then m.rest = ""
    MuP_Tell()
    ' A page with nothing new, and more after it: the next one decides.
    wait = m.goOn and m.rest <> "" and m.index + 1 >= m.queue.Count()
    if m.goOn and not wait
        m.goOn = false
        if m.index + 1 >= m.queue.Count()
            MuP_Over()
        else if m.wanted
            MuP_Go(m.index + 1)
        else
            ' Paused meanwhile: the next song waits.
            m.index = m.index + 1
            m.startAt = 0
            m.top.at = 0
            m.top.length = MuP_Seconds(MuP_Song())
            MuP_Status("paused")
        end if
    end if
    MuP_Keep()
    if m.rest <> "" and (m.account = invalid or fresh.Count() = 0 or m.index >= m.queue.Count() - 12) then MuP_More()
end sub

' A film, a channel or a trailer started. Music keeps its place.
sub onTaken()
    m.global.setField("uiAct", "MusicPlayer.onTaken")
    m.resumeTaken = invalid
    if m.status = "playing" or m.status = "loading" then m.resumeTaken = m.global.musicTaken
    if m.status = "idle" then return
    if m.status <> "playing" and m.status <> "loading" and not m.loaded then return
    m.startAt = m.top.at
    m.goOn = false
    MuP_Release()
    m.wanted = false
    if m.status <> "error" then MuP_Status("paused")
    MuP_Keep()
end sub

' Resume only the song that was interrupted by this trailer, not a manual pause.
sub onReturned()
    if m.resumeTaken = invalid or m.status <> "paused" then return
    if m.global.musicReturned <> m.resumeTaken or m.global.musicTaken <> m.resumeTaken then return
    m.resumeTaken = invalid
    MuP_Resume()
end sub

sub onMusicSleep()
    MuP_Do({ act: "pause" })
end sub
