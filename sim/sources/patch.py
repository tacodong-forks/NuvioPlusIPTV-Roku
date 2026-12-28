import pathlib, sys, json, os, re
s=pathlib.Path(sys.argv[1]); root=pathlib.Path(__file__).resolve().parent
mode=os.getenv('CASE','mix'); base='http://127.0.0.1:18099'
xt=dict(id='x1',type='xtream',name='Backup fixture',server=base+'/down',backups=[base],user='u', **{'pass':'p'})
st=dict(id='s1',type='stalker',name='Portal fixture',server=base+'/portal',mac='02:00:00:00:00:01')
sport=dict(st,id='s2',name='Sports fixture',server=base+'/sports',sportsonly=True)
addon=dict(id='a1',type='addon',name='Addon fixture',url=base+'/addon',addontype='tv',addoncat='fixture')
m3=dict(id='m1',type='m3u',name='M3U fixture',url=base+'/list.m3u')
bad=dict(id='bad',type='m3u',name='Failed fixture',url=base+'/bad/list.m3u')
entries=[st,xt,addon,m3,sport,bad] if mode in ['mix','keys','lite','verify','playverify'] else [xt]
main=next(p for p in (s/'source').glob('*.brs') if 'sub Main(' in p.read_text()); t=main.read_text(); txt=json.dumps([dict(on=True,**x) for x in entries]).replace('"','""'); t,n=re.subn(r'sec.Write\("iptvLists", .*\)',f'sec.Write("iptvLists", "{txt}")',t,count=1); assert n; main.write_text(t)
for p in [s/'components/views/LiveScreen.xml',s/'components/views/PlayerScreen.xml']:
 t=p.read_text(); p.write_text(t.replace('<Video ', '<FakeVideo '))
fake=(root/'FakeVideo.xml').read_text()
fake=fake.replace('  print "FAKE play ";m.plays;" ";Left(m.top.content.url,60);" ";Len(ReadAsciiFile(m.top.content.url))','  print "FAKE play ";m.plays;" ";m.top.content.url;" ";FormatJson(m.top.content.HttpHeaders)')
fake=fake.replace(' if m.plays=4 then',' if m.plays=1 and Instr(1,m.top.content.url,"/stalker/")>0 then')
(s/'components/FakeVideo.xml').write_text(fake)
# brs-node's XMLHttpRequest transport suppresses the literal Cookie request header.
# Mirror its exact generated value to a fixture-only header for the portal API.
p=s/'components/StalkerData.brs'; t=p.read_text(); p.write_text(t.replace('        t.AddHeader(k, heads[k])','        t.AddHeader(k, heads[k])\n        if LCase(k) = "cookie" then t.AddHeader("X-Fixture-Cookie", heads[k])'))
# Bind a fixture-only port distinct from other workers' phone pages.
p=s/'components/tasks/ServerTask.brs'; t=p.read_text(); p.write_text(t.replace('SetPort(8888)', 'SetPort(18743)'))
# Local fixtures deliberately return loopback links (a placeholder in production).
p=s/'components/Stalker.brs'; t=p.read_text(); p.write_text(t.replace(' or Left(h, 4) = "127."',''))
if mode in ['verify','playverify']:
 p=s/'components/MainScene.brs'; t=p.read_text(); k='    m.top.dialog = dlg\n    dlg.text = text'; assert k in t
 t=t.replace(k,k+'''
    if Left(kind, 8) = "stalker:" and m.fxCase <> invalid
        fields = { server: "http://127.0.0.1:18099/portal", mac: "02:00:00:00:00:06", user: "", pass: "bad", name: "Keyboard fixture" }
        if m.fxCase = 1 then fields.name = "Edited fixture"
        if m.fxCase = 2 then fields.server = "http://127.0.0.1:18099/refused": fields.user = "fixture"
        if m.fxCase = 3 then fields.server = "http://127.0.0.1:18997"
        dlg.text = fields[Mid(kind, 9)]
        print "FX keyboard ";m.fxCase;" ";kind
        if m.fxAccept = invalid
            m.fxAccept = m.top.createChild("Timer")
            m.fxAccept.duration = 0.45
            m.fxAccept.observeField("fire", "FxAccept")
        end if
        m.fxAccept.control = "start"
    end if''',1)
 k='    Ambient_Poke()\n    if m.ambient.active'; assert k in t
 t=t.replace(k,'''    if press and key = "options" and m.fxCase = invalid
        openSettings()
        m.fxCase = 0
        Live_Row("liveAdd:stalker")
        return true
    end if
    Ambient_Poke()
    if m.ambient.active''',1)
 t+='''
sub FxStart()
    openSettings()
    m.fxCase = 0
    Live_Row("liveAdd:stalker")
end sub

sub FxAccept()
    d = m.top.dialog
    if d <> invalid then d.buttonSelected = 0
end sub

sub FxNext()
    if m.fxCase = 0
        for each lst in Live_Lists()
            if lst.name = "Keyboard fixture"
                m.fxId = lst.id
                print "FX added ";lst.id
            end if
        end for
        if m.fxId = invalid then return
        m.fxCase = 1
        Live_Row("liveList:" + m.fxId)
        if m.sheet.visible then m.sheet.chosen = "stalkerEdit"
    else if m.fxCase = 1
        for each lst in Live_Lists()
            if lst.id = m.fxId then print "FX edited ";lst.name
        end for
        Live_Row("liveList:" + m.fxId)
        if m.sheet.visible then m.sheet.chosen = "remove"
        names = []
        for each lst in Live_Lists()
            names.Push(lst.name)
        end for
        print "FX remaining ";FormatJson(names)
        m.fxCase = 2
        Live_Row("liveAdd:stalker")
    else if m.fxCase = 2
        Sheet_Close()
        m.fxCase = 3
        Live_Row("liveAdd:stalker")
    else if m.fxCase = 3
        Sheet_Close()
        closeSettings()
        m.fxCase = 4
        m.area = "page"
        showPage("live")
        m.livePage.command = { action: "play", key: "s1:8" }
    end if
end sub

sub FxSchedule(seconds as float)
    if m.fxNextTimer = invalid
        m.fxNextTimer = m.top.createChild("Timer")
        m.fxNextTimer.observeField("fire", "FxNext")
    end if
    m.fxNextTimer.duration = seconds
    m.fxNextTimer.control = "start"
end sub
'''; t=t.replace('    Log_Start()\nend sub', '    Log_Start()\n    m.fxStart = m.top.createChild("Timer")\n    m.fxStart.duration = 3\n    m.fxStart.observeField("fire", "FxStart")\n    m.fxStart.control = "start"\nend sub',1); p.write_text(t)
 p=s/'components/StalkerUi.brs'; t=p.read_text(); t=t.replace('        Stalker_Save()\n        return','        Stalker_Save()\n        if m.fxCase <> invalid then FxSchedule(1.2)\n        return',1); t=t.replace('    if not m.settingsOpen or m.sheet.visible', '    if m.fxCase <> invalid\n        print "FX error ";m.fxCase;" ";r.text\n        FxSchedule(3.5)\n    end if\n    if not m.settingsOpen or m.sheet.visible',1); p.write_text(t)
 p=s/'components/views/LiveScreen.brs'; t=p.read_text(); t=t.replace('    Live_Unpack(r)','    Live_Unpack(r)\n    print "FX pack ";FormatJson(m.allKeys);" errors=";FormatJson(r.errors)',1)
 k='    if st = "error" or (st = "finished" and m.playingKey <> "")'; t=t.replace(k,'''    if st = "playing" and m.playingKey = "s1:8" and m.fxZap = invalid
        m.fxZap = m.top.createChild("Timer")
        m.fxZap.duration = 1.0
        m.fxZap.observeField("fire", "FxZap")
        m.fxZap.control = "start"
    else if st = "playing" and m.playingKey = "s1:9" and m.fxFav = invalid
        m.fxFav = true
        Live_FavToggle(m.playingKey)
        print "FX favorites ";FormatJson(St_Get("iptvFavs_" + St_ActiveProfile().id, []))
        m.top.event = { action: "fxSport" }
    end if
    '''+k.lstrip(),1)
 t+='''
sub FxZap()
    if m.mode = "watch" then ok = Watch_Key("down")
end sub
'''; p.write_text(t)
 p=s/'components/LiveUi.brs'; t=p.read_text(); import re
 t,n=re.subn(r'(\nsub onLiveEvent[^\n]*\n)',r'\1    if m.livePage.event <> invalid and m.livePage.event.action = "fxSport"\n        FxSportSchedule()\n        return\n    end if\n',t,count=1); assert n
 t+='''
sub FxSportSchedule()
    m.fxSport = m.top.createChild("Timer")
    m.fxSport.duration = 2.5
    m.fxSport.observeField("fire", "FxSport")
    m.fxSport.control = "start"
end sub

sub FxSport()
    c = { k: "s2:10", n: "Sports Net 1 HD", g: "Sports", u: Stalker_Pack("s2", false, "10", "ffmpeg http://localhost/ch/10"), e: "sp10" }
    handled = Sports_Sheet("sportsGame", "c:0", { game: {}, list: [c] })
    if handled then print "FX Sports handoff"
    m.fxReplay = m.top.createChild("Timer")
    m.fxReplay.duration = 3.5
    m.fxReplay.observeField("fire", "FxReplay")
    m.fxReplay.control = "start"
end sub

sub FxReplay()
    Source_Use("http://127.0.0.1:18099/live/u/p/201.m3u8")
    now = CreateObject("roDateTime").AsSeconds()
    url = "http://127.0.0.1:18099/down/live/u/p/201.m3u8"
    Catch_Play({ name: "Backup fixture", key: "x1:201", url: url, cu: Catch_Pack("xtream", 3, "", 0, "") }, { a: now - 3600, b: now - 1800, t: "Fixture replay" }, invalid)
end sub
'''; p.write_text(t)

if mode=='playverify':
 p=s/'components/MainScene.brs'; t=p.read_text().replace('sub FxStart()\n    openSettings()\n    m.fxCase = 0\n    Live_Row("liveAdd:stalker")','sub FxStart()\n    m.area = "page"\n    showPage("live")\n    m.livePage.command = { action: "play", key: "s1:8" }'); p.write_text(t)
 p=s/'components/Store.brs'; t=p.read_text().replace('    sec = St_Section()\n    if not St_Big(key)', '    sec = St_Section()\n    if key = "iptvLists" and sec.Exists(key) then return ParseJson(sec.Read(key))\n    if not St_Big(key)',1); p.write_text(t)
 p=s/'components/views/LiveScreen.brs'; t=p.read_text().replace('    Live_Unpack(r)\n    print "FX pack', '    Live_Unpack(r)\n    print "FX pack',1); t=t.replace('    if st = "error" or (st =', '    print "FX state ";m.playingKey;" ";st\n    if st = "error" or (st =',1); p.write_text(t)
 p=s/'components/views/StalkerLive.brs'; t=p.read_text().replace('    r = task.result', '    r = task.result\n    print "FX link ";FormatJson(r)',1); p.write_text(t)

p=s/'components/Iptv.brs'; t=p.read_text(); k='                DeleteFile(tmp)\n                Dbg_Log("iptv list "'; assert t.count(k)==1
t=t.replace(k,'                fxst = CreateObject("roFileSystem").Stat(tmp)\n                print "FX list ";lst.name;" code=";code;" n=";n;" file=";tmp;" stat=";FormatJson(fxst);" text=";Left(ReadAsciiFile(tmp),40)\n'+k)
p.write_text(t)

p=s/'components/Iptv.brs'; t=p.read_text()
def one(a,b):
    global t
    assert t.count(a)==1,a; t=t.replace(a,b)
one('    if type(lists) <> "roArray" then lists = Iptv_Lists()\n    Source_Publish(lists)\n','    if type(lists) <> "roArray" then lists = Iptv_Lists()\n    m.fxId = Rnd(9999)\n    print "FX load ";m.fxId;" lists=";lists.Count();" force=";force;" gen=";m.iptvGen\n    Source_Publish(lists)\n')
one('                    Lp_Step("cache")\n','                    Lp_Step("cache")\n                    print "FX cached ";m.fxId;" count=";pack.count;" rows=";Len(pack.rows);" keys=";Len(pack.keys)\n')
one('    channels = Iptv_Merge(channels)\n    Lp_Step("merge")\n','    print "FX found ";m.fxId;" n=";channels.Count()\n    channels = Iptv_Merge(channels)\n    print "FX merged ";m.fxId;" n=";channels.Count()\n    Lp_Step("merge")\n')
one('    if Iptv_Stale()\n        m.vod = invalid\n','    if Iptv_Stale()\n        print "FX stale ";m.fxId\n        m.vod = invalid\n')
p.write_text(t)
p=s/'components/views/LiveScreen.brs'; t=p.read_text()
one('    print "FX pack ";','    print "FX got ok=";r.ok;" count=";r.count;" rows=";Len(Str_Of(r.rows));" keys=";Len(Str_Of(r.keys))\n    print "FX pack ";')
p.write_text(t)
