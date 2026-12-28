sub init()
    m.top.functionName = "execute"
end sub

' params: { items: [{ k, u }] }. Sends { k, s } for each channel and { done: true }.
' Every answer goes to a file that is dropped after its first bytes: a live
' stream has no end.
sub execute()
    fs = CreateObject("roFileSystem")
    port = CreateObject("roMessagePort")
    accounts = {}
    order = []
    for each it in m.top.params.items
        a = Sprobe_Account(it.u)
        if accounts[a] = invalid
            accounts[a] = { todo: [], job: invalid, rest: 0, full: false }
            x = Catch_Xtream(it.u)
            if x <> invalid then accounts[a].api = x.base + "/player_api.php?username=" + x.user + "&password=" + x.pass
            order.Push(a)
        end if
        accounts[a].todo.Push({ k: it.k, urls: Sprobe_Urls(it.u) })
    end for
    many = 3
    if App_Lite() then many = 1
    clock = CreateObject("roTimespan")
    serial = 0
    left = m.top.params.items.Count()
    while left > 0
        running = 0
        for each a in order
            if accounts[a].job <> invalid then running = running + 1
        end for
        for each a in order
            acc = accounts[a]
            if acc.job = invalid and acc.todo.Count() > 0 and running < many and clock.TotalMilliseconds() >= acc.rest
                ' Someone else may be watching with this account.
                if acc.api <> invalid
                    acc.full = Sprobe_Full(Http_FetchJson(acc.api, 5000))
                    acc.api = invalid
                end if
                if acc.full
                    left = left - acc.todo.Count()
                    for each it in acc.todo
                        m.top.result = { k: it.k, s: "" }
                    end for
                    acc.todo = []
                else
                    it = acc.todo.Shift()
                    serial = serial + 1
                    acc.job = Sprobe_Open(it, "tmp:/sprobe" + serial.ToStr(), port, clock)
                    running = running + 1
                end if
            end if
        end for
        msg = wait(150, port)
        for each a in order
            acc = accounts[a]
            job = acc.job
            if job <> invalid
                done = false
                code = 0
                if type(msg) = "roUrlEvent" and msg.GetSourceIdentity() = job.id
                    done = true
                    code = msg.GetResponseCode()
                end if
                if clock.TotalMilliseconds() - job.at > 8000 then done = true
                s = Sprobe_Look(job, fs, code, done)
                if s <> "more"
                    job.t.AsyncCancel()
                    DeleteFile(job.file)
                    acc.job = invalid
                    acc.rest = clock.TotalMilliseconds() + 300
                    if s <> "ok" and job.it.urls.Count() > 0 and code <> 0
                        acc.todo.Unshift(job.it)
                    else
                        left = left - 1
                        m.top.result = { k: job.it.k, s: s }
                    end if
                end if
            end if
        end for
    end while
    m.top.result = { done: true }
end sub

function Sprobe_Open(it as object, file as string, port as object, clock as object) as object
    t = Http_Transfer(it.urls.Shift(), port, "VLC/3.0.20 LibVLC/3.0.20")
    t.EnableEncodings(false)
    t.AsyncGetToFile(file)
    return { it: it, file: file, t: t, id: t.GetIdentity(), at: clock.TotalMilliseconds() }
end function

function Sprobe_Look(job as object, fs as object, code as integer, done as boolean) as string
    size = 0
    st = fs.Stat(job.file)
    if st <> invalid and st.size <> invalid then size = st.size
    if size = 0 and not done then return "more"
    first = -1
    text = ""
    if size > 0
        ba = CreateObject("roByteArray")
        want = 16384
        if size < want then want = size
        ba.ReadFile(job.file, 0, want)
        if ba.Count() > 0 then first = ba[0]
        if first = 35 or first = 60 or first = 239 then text = ba.ToAsciiString()
    end if
    s = Sprobe_Judge(code, first, text, size, done)
    ' Whatever it is, it keeps coming: no need for more.
    if s = "more" and size > 262144 then return "ok"
    return s
end function
