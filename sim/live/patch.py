import sys,os
from pathlib import Path
S=Path(sys.argv[1]); scenario=os.environ.get('CASE','rail')
def sub(p,a,b):
    p=S/'components'/p;s=p.read_bytes();a=a.encode();b=b.encode()
    if b'\r\n' in s: a=a.replace(b'\n',b'\r\n');b=b.replace(b'\n',b'\r\n')
    assert a in s,(p,a);p.write_bytes(s.replace(a,b,1))
sub('MainScene.brs','sub onUiWatch()\n','sub onUiWatch()\n    if m.homeLoaded = true then Fin_Tick()\n')
sc={
'rail': '''m.nav.discover = true
m.nav.nutube = true
focusNav()''',
'search': '''Iptv_SaveStore("Hidden", {"t1:701":true})
Iptv_SaveStore("Locks", {Restricted:true})
m.area = "page"
showPage("search")
runSearch("Channel")''',
'order': '''m.area = "page"
showPage("live")
m.livePage.command = {action:"dbgGroup", key:"Test"}
m.livePage.setFocus(true)''',
'settings': '''St_SetPref("tmdbOriginal", true)
m.area = "page"
showPage("calendar")''',
}
more={
'rail': '''if m.finStep = 2 then m.nav.modern = true''',
'search': '''if m.finStep = 2 then runSearch("Show 1")''',
'order': '''if m.finStep = 2 then m.livePage.command = {action:"dbgkey", key:"options"}
if m.finStep = 3 then m.sheet.chosen = "orderMove"
if m.finStep = 4 then m.livePage.command = {action:"dbgkey", key:"down"}
if m.finStep = 5 then m.livePage.command = {action:"dbgkey", key:"OK"}
if m.finStep = 6 then m.livePage.command = {action:"dbgkey", key:"options"}
if m.finStep = 7 then m.sheet.chosen = "refresh"
if m.finStep = 8 then m.livePage.command = {action:"dbgkey", key:"options"}
if m.finStep = 9 then m.sheet.chosen = "orderReset"
if m.finStep = 10 then m.livePage.command = {action:"dbgkey", key:"left"}
if m.finStep = 11 then m.livePage.command = {action:"dbgkey", key:"options"}''',
'settings': '''if m.finStep = 2 then openSettings()
if m.finStep = 3 then m.settings.fin = 1
if m.finStep = 4 then Ol_Picker(0)''',
}
if scenario == 'pickonly':
    sc[scenario] = '''St_SetPref("tmdbOriginal", true)
openSettings()
Ol_Row("origLangs")'''
    more[scenario] = '''if m.finStep = 2 then m.sheet.chosen = "ja"
if m.finStep = 3 then m.sheet.chosen = "ko"
if m.finStep = 5 then m.sheet.closed = true
if m.finStep = 6 then Ol_Row("origLangs")
if m.finStep = 7
    print "FIN saved "; Str_Of(St_Pref("tmdbOriginalOnly"))
    for each it in m.sheet.config.items
        if it.id = "ja" or it.id = "ko" then print "FIN checked "; it.id; " "; it.checked
    end for
end if'''
if scenario == 'calendarplus':
    sc[scenario] = '''m.area = "page"
showPage("calendar")'''
    more[scenario] = '''if m.finStep = 4 then openSettings()
if m.finStep = 5 then Ol_Picker(0)
if m.finStep = 6 and m.sheet.visible then m.sheet.chosen = "ja"
if m.finStep = 7 and m.sheet.visible then m.sheet.chosen = "ko"
if m.finStep = 8 and m.sheet.visible then m.sheet.chosen = "close"
if m.finStep = 9 then Ol_Picker(0)
if m.finStep = 10 then print "FIN original "; Str_Of(St_Pref("tmdbOriginalOnly"))'''
    sub('tasks/CalendarTask.brs','sub execute()','''sub execute()
    today = Int(CreateObject("roDateTime").AsSeconds() / 86400)
    m.top.result = { entries: [{id:"fixture:cal",kind:"movie",name:"Fixture Film",poster:"",day:today,s:0,e:0,g:"h"},{id:"fixture:show",kind:"movie",name:"Fixture Show",poster:"",day:today+1,s:0,e:0,g:"t"}],left:0,failed:0,titles:2,today:today }
    return''')
if scenario == 'orderplus':
    sc[scenario] = '''m.area = "page"
showPage("live")
m.livePage.setFocus(true)'''
    more[scenario] = '''if m.finStep = 2 then m.livePage.command = {action:"dbgFav", key:""}
if m.finStep = 3 then m.livePage.command = {action:"dbgkey", key:"options"}
if m.finStep = 5 then m.sheet.chosen = "orderMove"
if m.finStep = 6 then m.livePage.command = {action:"dbgkey", key:"down"}
if m.finStep = 7 then m.livePage.command = {action:"dbgkey", key:"back"}
if m.finStep = 8 then m.livePage.command = {action:"dbgkey", key:"options"}
if m.finStep = 9 then m.sheet.chosen = "orderMove"
if m.finStep = 10 then m.livePage.command = {action:"dbgkey", key:"down"}
if m.finStep = 11 then m.livePage.command = {action:"dbgkey", key:"OK"}'''
if scenario == 'order':
    sc[scenario] = '''m.area = "page"
showPage("live")
m.livePage.setFocus(true)'''
    more[scenario] = '''if m.finStep = 2 then m.livePage.command = {action:"dbgGroup", key:"Test"}
if m.finStep = 3 then m.livePage.command = {action:"dbgkey", key:"options"}
if m.finStep = 4 then m.sheet.chosen = "orderMove"
if m.finStep = 5 then m.livePage.command = {action:"dbgkey", key:"down"}
if m.finStep = 6 then m.livePage.command = {action:"dbgkey", key:"OK"}
if m.finStep = 7 then m.livePage.command = {action:"refresh"}
if m.finStep = 8 then m.livePage.command = {action:"dbgkey", key:"options"}
if m.finStep = 9 then m.sheet.chosen = "orderReset"
if m.finStep = 10 then m.livePage.command = {action:"dbgkey", key:"left"}
if m.finStep = 11 then m.livePage.command = {action:"dbgkey", key:"options"}'''
if scenario.startswith('play'):
    sc[scenario] = '''m.area = "page"
showPage("live")
now0 = CreateObject("roDateTime").AsSeconds()
a = now0 - 7200
b = a + 3600
if "EDGE" = "yes" then a = now0 - 900: b = now0 + 900
Catch_Play({cu: Catch_Pack("xtream", 3, "", 0, ""), url:"http://127.0.0.1:18099/live/u/p/101.m3u8", id:"ch1", key:"t1:101", name:"Channel 1", logo:"", shift:0}, {a:a,b:b,t:"First archive"}, 0)
if CatchNext_On()
    m.catchNextList = [{a:b,b:b+1800,t:"Second archive"}]
    m.player.nextInfo = CatchNext_Info()
end if'''.replace('EDGE', 'yes' if scenario=='playedge' else 'no')
    more[scenario] = '''if m.finStep = 2 and m.player.visible then m.player.fin = "card"
if m.finStep = 3 and m.player.visible then m.player.fin = "FIN"
if m.finStep = 4 and "FIN" = "back" and m.player.visible then m.player.fin = "finish"
if m.finStep = 4 and m.player.visible then m.player.fin = "sleep"
if m.finStep = 5 and m.sheet.visible then m.sheet.chosen = "15"
if m.finStep = 6 and m.sleepCard <> invalid then m.sleepCard.chosen = "keep"
if m.finStep = 7 and m.player.visible then m.player.fin = "sleep"
if m.finStep = 8 and m.sheet.visible then m.sheet.chosen = "end"
if m.finStep = 9 and m.player.visible then m.player.fin = "finish"'''.replace('FIN', 'back' if scenario=='playstop' else 'finish')
    if scenario=='playstop':
        more[scenario] = '''if m.finStep = 2 then m.player.fin = "card"
if m.finStep = 3 then m.player.fin = "back"
if m.finStep = 5 then print "FIN cancelled "; m.ctx.catchAt.stopped
if m.finStep = 6 then m.player.fin = "finish"
if m.finStep = 7 then print "FIN player visible "; m.player.visible'''
    if scenario=='playzero':
        more[scenario] = '''if m.finStep = 2 then m.player.fin = "sleep"
if m.finStep = 3 and m.sheet.visible then m.sheet.chosen = "15"
if m.finStep = 6 then print "FIN player visible "; m.player.visible'''
    sub('Sleep.brs','choice.ToInt() * 60','9')
    sub('views/PlayerScreen.xml','<interface>','<interface>\n<field id="fin" type="string" alwaysNotify="true" onChange="Fin_Player"/>')
    for file in ['views/PlayerScreen.xml','views/LiveScreen.xml']:
        sub(file,'<Video id="video"','<FakeVideo id="video"')
    f=S/'components/views/PlayerScreen.brs';f.write_bytes(f.read_bytes()+b'''
sub Fin_Player()
    cmd = m.top.fin
    if cmd = "card"
        hideLoadScreen()
        hideControls()
        Ex_Next(3591.0, 3600.0)
    else if cmd = "finish"
        m.video.position = 3600
        m.video.state = "finished"
    else if cmd = "sleep"
        activate("sleep")
    else
        onKeyEvent(cmd, true)
    end if
end sub
''')
    (S/'components/FakeVideo.xml').write_text('''<component name="FakeVideo" extends="Group"><interface>
    <field id="width" type="float"/><field id="height" type="float"/><field id="enableUI" type="boolean"/><field id="enableTrickPlay" type="boolean"/><field id="notificationInterval" type="float"/>
    <field id="content" type="node"/><field id="control" type="string" alwaysNotify="true" onChange="drive"/><field id="seek" type="float"/><field id="state" type="string"/><field id="position" type="float"/><field id="duration" type="float" value="3600"/>
    <field id="availableAudioTracks" type="array"/><field id="availableSubtitleTracks" type="array"/><field id="audioTrack" type="string"/><field id="currentAudioTrack" type="string"/><field id="subtitleTrack" type="string"/><field id="globalCaptionMode" type="string"/><field id="bufferingStatus" type="assocarray"/>
    <field id="videoFormat" type="string"/><field id="audioFormat" type="string"/><field id="errorCode" type="integer"/><field id="errorMsg" type="string"/>
    </interface><script type="text/brightscript"><![CDATA[
    sub drive()
        print "FAKE ";m.top.control
        if m.top.control = "play" or m.top.control = "resume"
            m.top.position = 0
            m.top.state = "playing"
        else if m.top.control = "pause"
            m.top.state = "paused"
        else
            m.top.state = "stopped"
        end if
    end sub
    ]]></script></component>''')
D='''
sub Fin_Tick()
    if m.finTicks = invalid then m.finTicks = 0
    m.finTicks = m.finTicks + 1
    if m.finTicks mod 8 <> 1 then return
    m.finStep = Int(m.finTicks / 8) + 1
    print "FIN STEP "; m.finStep

    if m.finStep = 1
        FIRST
    end if
    MORE
end sub
'''.replace('FIRST',sc[scenario]).replace('MORE',more[scenario]); f=S/'components/MainScene.brs'; f.write_bytes(f.read_bytes()+D.encode())
if scenario == 'orderplus':
    sub('views/ActionSheet.brs','        paint()\n    else if key = "rewind"','        paint()\n        print "FIN menu "; m.items[m.index].id\n    else if key = "rewind"')
if scenario in ['order','orderplus']:
    sub('views/LiveScreen.brs','    if Order_Command(action, cmd) then return','''    if action = "dbgFav"
        Live_FavToggle("t1:201")
        Live_FavToggle("t1:202")
        Live_BuildGroups()
        Groups_Pick(Groups_Find("fav"))
        return
    end if
    if action = "dbgGroup"
        Groups_Open()
        for i = 0 to m.groups.Count() - 1
            if m.groups[i].id = "g" then m.gpSel = i: exit for
        end for
        Groups_Key("OK")
        return
    end if
    if action = "dbgkey"
        onKeyEvent(key, true)
        onKeyEvent(key, false)
        print "VIEW "; Order_Keys(m.view).Join(" "); " FOCUS "; m.sel
        return
    end if
    if Order_Command(action, cmd) then return''')
if scenario=='settings':
    sub('views/SettingsScreen.xml','<interface>','<interface>\n        <field id="fin" type="integer" onChange="Fin_Settings" />')
    f=S/'components/views/SettingsScreen.brs';f.write_bytes(f.read_bytes()+b'''\nsub Fin_Settings()
    for i = 0 to m.sectionList.Count()-1
        if m.sectionList[i].id = "integration" then m.sectionIndex = i
    end for
    m.zone = "rows"
    for i = 0 to m.sectionList[m.sectionIndex].rows.Count()-1
        if m.sectionList[m.sectionIndex].rows[i].id = "origLang" then m.rowIndex = i
    end for
    render()
end sub
''')
