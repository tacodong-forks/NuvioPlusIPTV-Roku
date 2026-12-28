import os,sys
from pathlib import Path
S=Path(sys.argv[1]); E=Path(__file__).parent

def ed(f,a,b):
 p=S/f; s=p.read_text(); assert a in s,(f,a); p.write_text(s.replace(a,b,1))
c='components/'
mode=os.getenv('NU_MODE','normal')
prefs=os.getenv('NU_PREFS','on: true, history: true, sponsor: true, kinds: ["sponsor"], captions: "en", light: false')
ed(c+'NuTubeStore.brs','on: false, history: true, sponsor: false, kinds: ["sponsor", "selfpromo", "interaction"], captions: "", light: false',prefs)
ed(c+'NuTubeStore.brs','    if type(list) = "roArray" then return list\n    return []','    if type(list) = "roArray" then return list\n    if name = "Searches" then return ["nasa"]\n    return []')
for a,b in [('https://www.youtube.com/youtubei/v1/','http://127.0.0.1:18099/youtubei/v1/'),('https://www.youtube.com/feeds/','http://127.0.0.1:18099/feeds/'),('https://sponsor.ajay.app/api/','http://127.0.0.1:18099/api/'),('t.Escape(kinds),','t.Escape(kinds) + "&fixture=" + p.id,'),('    m.top.result = out','    print "NUTASK "; p.kind; " bytes="; Len(FormatJson(out)); " err="; out.error\n    m.top.result = out')]: ed(c+'tasks/NuTubeTask.brs',a,b)
ed(c+'views/NuTubePlayer.xml','<Video id="video"','<FakeVideo id="video"')
for a,b in [('    m.video.EnableCookies()\n    m.video.SetCertificatesFile("common:/certs/ca-bundle.crt")',''),('    can = CreateObject("roDeviceInfo").CanDecodeVideo({ Codec: "vp9" })\n    return type(can) = "roAssociativeArray" and can.result = false','    return false'),('    st = m.video.state\n','    st = m.video.state\n    print "NUSTATE "; st; " at="; m.video.position\n'),('    m.captionText.text = text','    print "NUCAP "; at; " "; text\n        m.captionText.text = text'),('    m.list.visible = true','    print "NULIST queue="; m.queue.Count()\n    m.list.visible = true')]: ed(c+'views/NuTubePlayer.brs',a,b)
for a,b in [('    NuSt_SaveList("History", Nu_AddFirst','    print "NUHISTORY "; item.id; " at="; at\n    NuSt_SaveList("History", Nu_AddFirst')]: ed(c+'NuTubeStore.brs',a,b)
for a,b in [('    if key = "back"','    print "NUSCREEN "; page.kind; " "; m.zone; " "; key\n    if key = "back"')]: ed(c+'views/NuTubeScreen.brs',a,b)
# Do not fetch remote images; this run tests the card chrome and keyboard, not the CDN.
p=S/(c+'views/NuTubeCard.brs'); t=p.read_text(); t=t.replace('Str_Of(d.p)','"pkg:/images/s/ic_nutube_40.png"'); p.write_text(t)
p=S/(c+'FakeVideo.xml'); p.write_text((E/'FakeVideo.xml').read_text().replace('REPLACE_MODE',mode))
# Settings entry is real; choose its section directly to avoid eight unrelated keypresses.
if os.getenv('NU_SETTINGS'):
 ed(c+'views/SettingsScreen.brs','    m.navSig = ""\n    drawNav()', '    if m.nuJump <> true\n        for i = 0 to list.Count() - 1\n            if list[i].id = "nutube" then m.sectionIndex = i\n        end for\n        m.nuJump = true\n    end if\n    m.navSig = ""\n    drawNav()')
 ed(c+'NuTubeUi.brs','    name = Mid(row, 8)','    name = Mid(row, 8)\n    print "NUSETTING ";name;" history=";NuSt_List("History").Count();" searches=";NuSt_List("Searches").Count()')
 ed(c+'NuTubeStore.brs','    if name = "Searches" then return ["nasa"]','    if name = "Searches" then return ["nasa"]\n    if name = "History" then return [{id:"PhI1EBqEcmc",t:"Saved test video",at:50,d:600}]')
# Alarm on any use of the normal app progress/scrobble path.
ed(c+'Store.brs','sub St_SaveProgress(entry as object)','sub St_SaveProgress(entry as object)\n    print "UNEXPECTED normal progress"')
ed(c+'Account.brs','sub Scrobble_Send(action as string, p as object)','sub Scrobble_Send(action as string, p as object)\n    print "UNEXPECTED normal scrobble"')
if os.getenv('NU_DIRECT'):
 ed(c+'MainScene.brs','    if not Bool_Of(st.rememberProfile, false) or idx < 0','    Profile_Enter(profiles[0].id)\n    m.area = "page"\n    showPage("nutube")\n    focusPage()\n    return\n    if not Bool_Of(st.rememberProfile, false) or idx < 0')
if os.getenv('NU_START_SETTINGS'):
 ed(c+'MainScene.brs','    if not Bool_Of(st.rememberProfile, false) or idx < 0','    Profile_Enter(profiles[0].id)\n    m.area = "page"\n    showPage("nutube")\n    openSettings()\n    return\n    if not Bool_Of(st.rememberProfile, false) or idx < 0')
# Inject prior history only for testing resume and keep it separate from the clear test.
if os.getenv('NU_RESUME'):
 ed(c+'NuTubeStore.brs','    if i < 0 then return 0','    if i < 0 and id = "PhI1EBqEcmc" then return 45\n    if i < 0 then return 0')
