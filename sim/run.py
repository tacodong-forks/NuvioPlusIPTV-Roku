import pathlib,tempfile,fcntl,pty,os,time,select,sys,subprocess,shutil,urllib.request,json
# SET=live|sources CASE=... run.py WORKTREE WORKDIR STEPS_JSON   (WORKDIR has provider.mjs and may have patch.py, run with the stage folder as argument)
# Steps: ["wait",s] ["key","Select|Back|Left|Right|Up|Down|Info|Play|Rev|Fwd",s] ["shot","name"]. Info is the * button.
# env: LITE=1, M3U=1, NHL=1. Waits its turn: only one simulator can run on this computer.
W,E=sys.argv[1:3]; steps=json.loads(sys.argv[3]); S=E+'/stage'
lock=open(os.environ.get('ROKU_SIM_LOCK', os.path.join(tempfile.gettempdir(), 'roku-source-simulator.lock')),'w'); fcntl.flock(lock,fcntl.LOCK_EX)
subprocess.run(['node','--input-type=module','-e',f"import {{stage}} from '{W}/tools/build.mjs';stage('{S}',{{lite:{'true' if os.environ.get('LITE') else 'false'}}})"],check=True)
m=S+'/source/main.brs'
import glob; m=[f for f in glob.glob(S+'/source/*.brs') if 'sub Main(' in open(f).read()][0]
s=open(m).read(); q='""'
lst='[{""id"":""t1"",""type"":""xtream"",""name"":""Test"",""server"":""http://127.0.0.1:18099"",""user"":""u"",""pass"":""p"",""on"":true}]'
if os.environ.get('M3U'): lst='[{""id"":""t1"",""type"":""m3u"",""name"":""Test"",""url"":""http://127.0.0.1:18099/list.m3u"",""on"":true}]'
p=S+'/components/Playback.brs'; t=open(p,newline='').read(); assert t.count('    content.url = attempt.url')==1; open(p,'w',newline='').write(t.replace('    content.url = attempt.url','    print "OPEN "; m.ctx.title; " "; attempt.fmt; " "; attempt.url\n    content.url = attempt.url'))
if os.environ.get('NHL'):
    p=S+'/components/Sports.brs'; t=open(p).read(); a='then return ["football/nfl", "football/college-football"'; assert a in t; open(p,'w').write(t.replace(a,'then return ["hockey/nhl"]\n    if region = "US" '+a))
s=s.replace('    lang = UiLanguage()','    sec = CreateObject("roRegistrySection", "nuviotv")\n    sec.Write("iptvLists", "'+lst+'")\n    sec.Flush()\n    lang = UiLanguage()',1); open(m,'w').write(s)
fixtures=pathlib.Path(__file__).resolve().parent/os.environ['SET']
subprocess.run([sys.executable,'-I',str(fixtures/'patch.py'),S],check=True)
z=E+'/t.zip'
if os.path.exists(z): os.remove(z)
subprocess.run(['zip','-qr',z,'.'],cwd=S,check=True)
prov=subprocess.Popen(['node',str(fixtures/'provider.mjs')],stdout=open(E+'/provider.log','w'))
os.chdir(E); pid,fd=pty.fork()
if pid==0: os.execvp('node',['node',W+'/node_modules/brs-node/bin/brs.cli.js','-c','0','-e','-s','shot.png',z])
out=b''
def pump(t):
    global out
    end=time.time()+t
    while time.time()<end:
        if select.select([fd],[],[],.05)[0]:
            try: out+=os.read(fd,65536)
            except OSError: return
try:
    for st in steps:
        if st[0]=='wait': pump(st[1])
        elif st[0]=='key':
            try: urllib.request.urlopen(urllib.request.Request(f'http://127.0.0.1:8060/keypress/{st[1]}',data=b'',method='POST'),timeout=3).read()
            except Exception as e: print('key',st[1],e)
            pump(st[2] if len(st)>2 else .7)
        elif st[0]=='shot':
            if os.path.exists('shot.png'): os.remove('shot.png')
            os.write(fd,b'\x13'); pump(1.5)
            if os.path.exists('shot.png'): shutil.move('shot.png',st[1]+'.png')
            else: print('no shot',st[1])
finally:
    try: os.kill(pid,9); os.waitpid(pid,0)
    except Exception as e: print(e)
    prov.kill()
print(b'\n'.join(l for l in out.split(b'\n') if b'ReadAscii' not in l and b'Screenshot' not in l and l.strip()).decode(errors='replace'))
