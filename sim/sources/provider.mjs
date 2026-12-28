import http from 'node:http'
const p=n=>String(n).padStart(2,'0'); const b64=s=>Buffer.from(s).toString('base64')
const names=['Morning News','Cooking Hour','Soccer Highlights','Travel Diary','Late Movie']
const nhl=[]
http.createServer((q,r)=>{ const u=new URL(q.url,'http://x'); console.log(q.method,q.url)
 const now=Math.floor(Date.now()/1000), act=u.searchParams.get('action'), J=o=>{r.setHeader('content-type','application/json');r.end(JSON.stringify(o))}
 const origin='http://127.0.0.1:18099'; const js=o=>J({js:o});
 if(u.pathname.endsWith('/portal.php') || u.pathname.endsWith('/load.php')) {
  const mac=decodeURIComponent((q.headers.cookie||q.headers['x-fixture-cookie']||'').match(/mac=([^;]+)/)?.[1]||''); console.log('PORTAL',act,mac,q.headers['user-agent']);
  if(!mac || !q.headers['user-agent']?.includes('MAG250')) {r.statusCode=403;return r.end()}
  if(act==='handshake')return js({token:'fixture'});
  if(act==='get_profile')return js({status:u.pathname.includes('/refused/')?'2':'0'});
  if(act==='do_auth')return js(false);
  if(act==='get_genres')return js([{id:'1',title:'Portal group'}]);
  const sports=u.pathname.includes('/sports/');
  const data=sports?[{id:'10',name:'Sports Net 1 HD',xmltv_id:'sp10',tv_genre_id:'1',cmd:'ffmpeg http://localhost/ch/10'}]:[
   {id:'8',name:'Portal One',xmltv_id:'ch1',tv_genre_id:'1',cmd:'ffmpeg http://localhost/ch/8'},
   {id:'9',name:'Portal Two',xmltv_id:'por2',tv_genre_id:'1',cmd:'ffmpeg http://localhost/ch/9'}];
  if(act==='get_all_channels'||act==='get_ordered_list')return js({data,total_items:data.length});
  if(act==='create_link')return js({cmd:'ffmpeg '+origin+'/stalker/'+u.searchParams.get('cmd').split('/').pop()+'.m3u8'});
  return js([]);
 }
 if(u.pathname==='/addon/manifest.json')return J({id:'fixture.tv',name:'Fixture TV',catalogs:[{id:'fixture',type:'tv',name:'Addon channels'}]});
 if(u.pathname==='/addon/catalog/tv/fixture.json')return J({metas:[{id:'one',type:'tv',name:'Addon One'}]});
 if(u.pathname==='/addon/stream/tv/one.json')return J({streams:[{url:origin+'/addon-one.m3u8',behaviorHints:{proxyHeaders:{request:{'User-Agent':'Fixture Addon'}}}}]});
 if(u.pathname.startsWith('/bad/') || u.pathname.startsWith('/down/')){r.statusCode=503;return r.end()}
 if(u.pathname.startsWith('/timeshift/'))return r.end('#EXTM3U');
 if(u.pathname=='/player_api.php'){
  if(act=='get_live_categories')return J([{category_id:'1',category_name:'Test'}])
  if(act=='get_live_streams')return J([{stream_id:201,name:'US: Sports Net 1 HD',epg_channel_id:'sp0',category_id:'1',tv_archive:1,tv_archive_duration:'3'},{stream_id:202,name:'US: Sports Net 1 FHD',epg_channel_id:'sp0x',category_id:'1'},{stream_id:203,name:'Sports Net 2',epg_channel_id:'sp1',category_id:'1'},{stream_id:204,name:'NHL 03: '+(nhl[2]?.name||'').replace(' at ',' @ '),epg_channel_id:'',category_id:'1'}].concat([1,2,3].map(i=>({stream_id:100+i,name:'Channel '+i,stream_icon:'',epg_channel_id:'ch'+i,category_id:'1',tv_archive:i==1?1:0,tv_archive_duration:i==1?'3':0}))))
  if(act=='get_simple_data_table'){const s=now-now%3600;return J({epg_listings:Array.from({length:80},(_,k)=>{const a=s-(78-k)*3600;return{title:b64(names[k%5]+' '+k),description:'',start_timestamp:String(a),stop_timestamp:String(a+3600)}})})}
  if(act=='get_short_epg'){const s=now-now%3600;return J({epg_listings:[0,1,2].map(k=>({title:b64('Short '+k),description:'',start_timestamp:String(s+k*3600),stop_timestamp:String(s+(k+1)*3600)}))})}
  if(!act){const d=new Date((now-18000)*1000);return J({user_info:{status:'Active'},server_info:{timestamp_now:now,time_now:d.toISOString().slice(0,19).replace('T',' ')}})}
  return J([])}
 if(u.pathname=='/list.m3u'){r.end('#EXTM3U url-tvg="http://127.0.0.1:18099/xmltv.php"\n#EXTINF:-1 tvg-id="ch1" group-title="Test" catchup="append" catchup-days="3" catchup-source="?utc={utc}&dur={duration}",Channel 1\nhttp://127.0.0.1:18099/stream/a/index.m3u8\n#EXTINF:-1 tvg-id="ch2" group-title="Test",Channel 2\nhttp://127.0.0.1:18099/stream/b/index.m3u8\n');return}
 if(u.pathname=='/xmltv.php'){const f=t=>new Date(t*1000).toISOString().replace(/[-:T]/g,'').slice(0,14)+' +0000';const L=600,s=now-now%L
  r.end('<tv>'+[1,2,3].map(i=>`<channel id="ch${i}"><display-name>Channel ${i}</display-name></channel>`).join('')+[1,2,3].flatMap(i=>Array.from({length:60},(_,k)=>`<programme start="${f(s+(k-30)*L)}" stop="${f(s+(k-29)*L)}" channel="ch${i}"><title>Show ${k-30}</title><desc>Test</desc></programme>`)).join('')+nhl.slice(0,2).map((e,i)=>{const t=Date.parse(e.date.replace('Z',':00Z'))/1000;return `<programme start="${f(t)}" stop="${f(t+9000)}" channel="sp${i}"><title>NHL Hockey: ${e.name}</title><desc>Test</desc></programme>`}).join('')+'</tv>');return}
 if(u.pathname.endsWith('.m3u8')){console.log('VIDEO',u.pathname,q.headers.cookie||'',q.headers['user-agent']||'');r.setHeader('content-type','application/vnd.apple.mpegurl');r.end('#EXTM3U\n#EXT-X-TARGETDURATION:10\n#EXTINF:10,\nseg.ts\n#EXT-X-ENDLIST\n');return}
 r.statusCode=404;r.end()
}).listen(18099,'127.0.0.1')
