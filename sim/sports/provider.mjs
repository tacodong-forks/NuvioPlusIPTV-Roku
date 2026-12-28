import http from 'node:http';
const base = 'http://127.0.0.1:18099';
const day = new Date(); day.setHours(0,0,0,0);
const midnight = +day / 1000, now = Math.floor(Date.now()/1000);
const date = t => new Date(t*1000).toISOString();
const iso = t => date(t).slice(0,19)+'Z';
const ymd = t => date(t-18000).slice(0,10).replaceAll('-','');
const xt = t => date(t).replace(/[-:T]/g,'').slice(0,14)+' +0000';
const away = {id:'1',name:'Bears',displayName:'Metro Bears',shortDisplayName:'Bears',abbreviation:'MBR'};
const home = {id:'2',name:'Wolves',displayName:'Valley Wolves',shortDisplayName:'Wolves',abbreviation:'VLW'};
const next = {id:'3',name:'Owls',displayName:'River Owls',shortDisplayName:'Owls',abbreviation:'ROW'};
const game = (id,a,state, visitor=away) => {
 const name = `${visitor.displayName} at ${home.displayName}`;
 return {id, date:iso(a), name, competitions:[{broadcasts:id==='12'?[{names:['Archive Sports']}]:[],date:iso(a),status:{type:{state,shortDetail:state==='post'?'Final':'2nd Period'}}, competitors:[{homeAway:'away',team:visitor,score:'1'},{homeAway:'home',team:home,score:'2'}]}]};
};
const live = game('11',Math.max(midnight+60,now-1500),'in');
const old = game('12',midnight-28800,'post',next);
const upcoming = game('13',midnight+129600,'pre',next);
const listing = (id,g) => {const a=Date.parse(g.date)/1000;return `<programme start="${xt(a)}" stop="${xt(a+9000)}" channel="${id}"><title>NHL Hockey: ${g.name}</title></programme>`};
const archive = id => id===201 ? [{start_timestamp:String(Date.parse(old.date)/1000),stop_timestamp:String(Date.parse(old.date)/1000+9000),title: Buffer.from('NHL Hockey: '+old.name).toString('base64')}] : [];
http.createServer((q,r)=>{
 const u=new URL(q.url,base), send=(o)=>{r.setHeader('content-type','application/json');r.end(JSON.stringify(o))};
 console.log(q.method,q.url);
 if(u.pathname.endsWith('/scoreboard'))return send({events:[live,old,upcoming].filter(g=>ymd(Date.parse(g.date)/1000)===u.searchParams.get('dates'))});
 if(u.pathname.endsWith('/summary')){const g=[live,old,upcoming].find(g=>g.id===u.searchParams.get('event'));return send({header:g,videos:g===upcoming?[]:[{headline:'Game recap',duration:120,links:{source:{href:'https://example.invalid/recap.mp4'}}},{headline:'Game highlights',duration:88,links:{source:{href:'https://example.invalid/highlights.mp4'}}}]});}
 if(u.pathname.endsWith('/teams'))return send({sports:[{leagues:[{teams:[away,home,next].map(team=>({team}))}]}]});
 if(/\/teams\/\d+$/.test(u.pathname))return send({team:{nextEvent:[upcoming]}});
 if(u.pathname.endsWith('/search/v2'))return send({results:[{contents:[{sport:'hockey',defaultLeagueSlug:'nhl',displayName:'Fixture Skater',subtitle:next.displayName}]}]});
 if(u.pathname==='/player_api.php'){
  const act=u.searchParams.get('action');
  if(act==='get_live_categories')return send([{category_id:'1',category_name:'Test'}]);
  if(act==='get_live_streams')return send([{stream_id:101,name:'Channel 1',category_id:'1',epg_channel_id:'ch1'},{stream_id:201,name:'Archive Sports',category_id:'1',epg_channel_id:'oldx',tv_archive:1,tv_archive_duration:'3'}]);
  if(act==='get_simple_data_table')return send({epg_listings:archive(+u.searchParams.get('stream_id'))});
  if(act==='get_short_epg')return send({epg_listings:[]});
  if(!act)return send({user_info:{status:'Active'},server_info:{timestamp_now:now,time_now:date(now-18000).slice(0,19).replace('T',' ')}});
  return send([]);
 }
 if(u.pathname==='/xmltv.php')return r.end('<tv>'+listing('oldx',old)+'</tv>');
 if(u.pathname==='/sports.xml')return r.end('<tv>'+listing('first',live)+listing('second',live)+'</tv>');
 if(u.pathname==='/sports.m3u')return r.end(`#EXTM3U url-tvg="${base}/sports.xml"\n#EXTINF:-1 tvg-id="first" group-title="Hockey",Arena One HD\n${base}/one.m3u8\n#EXTINF:-1 tvg-id="first" group-title="Hockey",Arena One FHD\n${base}/one-dup.m3u8\n#EXTINF:-1 tvg-id="second" group-title="Hockey",Sports Only Arena Two\n${base}/two.m3u8\n`);
 if(u.pathname==='/two.m3u8'){r.setHeader('content-type','application/vnd.apple.mpegurl');return r.end('#EXTM3U\n#EXT-X-TARGETDURATION:10\n#EXTINF:10,\nseg.ts\n#EXT-X-ENDLIST\n');}
 r.statusCode=404;r.end();
}).listen(18099,'127.0.0.1');
