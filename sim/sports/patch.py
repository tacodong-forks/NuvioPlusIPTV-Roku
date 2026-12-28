from pathlib import Path
import sys
s=Path(sys.argv[1]); base='http://127.0.0.1:18099'
for name in ('Sports.brs','SportsGame.brs','SportsFollow.brs','tasks/SportsFollowTask.brs'):
 p=s/'components'/name
 t=p.read_text().replace('https://site.api.espn.com',base).replace('https://site.web.api.espn.com',base)
 p.write_text(t)
for p in (s/'source').glob('*.brs'):
 t=p.read_text()
 if 'sub Main(' not in t: continue
 a='    sec.Flush()'
 rows='[{"id":"t1","type":"xtream","name":"Guide","server":"'+base+'","user":"u","pass":"p","on":true},{"id":"sp","type":"m3u","name":"Sports only","url":"'+base+'/sports.m3u","on":true,"sportsonly":true}]'
 p.write_text(t.replace(a,'    sec.Write("iptvLists", "'+rows.replace('"','""')+'")\n'+a,1))
p=s/'components/MainScene.brs'; t=p.read_text(); a='    m.profiles.visible = false\n    applyTheme()'; assert a in t
p.write_text(t.replace(a,a+'\n    Sim_Watch()',1))
p=s/'components/SportsUi.brs'; p.write_text(p.read_text()+Path(__file__).with_name('driver.brs').read_text())
p=s/'components/views/LiveScreen.brs'; t=p.read_text(); a='    content.url = Source_LiveUrl(url)'; assert a in t
p.write_text(t.replace(a,a+'\n    print "LIVE URL "; content.url',1))

p=s/'components/MainScene.brs'; t=p.read_text(); a='    dlg.text = text'; assert t.count(a)>=1
p.write_text(t.replace(a,a+'\n    if kind = "sportsFix" then dlg.text = "channel"\n    if kind = "sportsFollowName" then dlg.text = "Fixture"',1))

import os
kind=os.environ.get('CASE','')
if kind=='fall':
 p=s/'components/SportsUi.brs'; t=p.read_text(); a='    else if m.simTick = 10'; assert a in t
 t=t[:t.index(a)]+Path(__file__).with_name(kind+'.brs').read_text()
 p.write_text(t)
if kind=='fall':
 p=s/'components/views/LiveScreen.brs'; t=p.read_text(); a='function onKeyEvent(key as string, press as boolean) as boolean'; assert a in t
 p.write_text(t.replace(a,a+'\n    if key = "play" and press and m.mode = "watch"\n        m.attempt = 1\n        m.reconnectAt = Live_Now()\n        m.reconnects = 2\n        Live_Trouble(true)\n        return true\n    end if'))
