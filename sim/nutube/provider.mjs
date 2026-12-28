import http from 'node:http'
const base='http://127.0.0.1:18099'
const vid=(id,t)=>({videoRenderer:{videoId:id,title:{runs:[{text:t}]},lengthText:{simpleText:'10:00'},ownerText:{runs:[{text:'Fixture channel',navigationEndpoint:{browseEndpoint:{browseId:'UCfixture0000000000000000'}}}]}}})
const list=JSON.stringify({responseContext:{visitorData:'fixture'},contents:{sectionListRenderer:{contents:[{itemSectionRenderer:{contents:[vid('PhI1EBqEcmc','Fixture video one'),vid('aaaaaaaaaaa','Fixture video two'),vid('bbbbbbbbbbb','Fixture video three')]}}]}}})
const cached=new Proxy({},{get:()=>list})
http.createServer(async(q,r)=>{
 const u=new URL(q.url,base); let raw=''; for await(const x of q)raw+=x
 const b=raw?JSON.parse(raw):{}; console.log(q.method,u.pathname,b.browseId||b.videoId||b.query||'')
 const send=(x)=>r.end(typeof x==='string'?x:JSON.stringify(x))
 if(u.pathname.endsWith('/search'))return send(cached[b.params==='EgIQAw=='?'plsearch':'search'])
 if(u.pathname.endsWith('/browse'))return send(cached[b.browseId?.startsWith('VL')?'pl':b.params?.startsWith('EgdzdHJl')?'chlive':b.params?.startsWith('EglwbGF5')?'chpl':'chvideos'])
 if(u.pathname.endsWith('/next'))return send(cached.next)
 if(u.pathname.endsWith('/player'))return send({streamingData:{hlsManifestUrl:`${base}/master.m3u8?id=${b.videoId}`},videoDetails:{title:'Simulator video',author:'Fixture channel',lengthSeconds:'600'},captions:{playerCaptionsTracklistRenderer:{captionTracks:[{baseUrl:`${base}/captions?x=1`,languageCode:'en',name:{simpleText:'English (fixture)'}}]}},padding:'x'.repeat(600000)})
 if(u.pathname==='/master.m3u8')return send(`#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=2000,CODECS="vp09.00.51.08,mp4a.40.2"\n${base}/vp9.m3u8\n#EXT-X-STREAM-INF:BANDWIDTH=1500,CODECS="avc1.640028,mp4a.40.2"\n${base}/h264.m3u8\n`)
 if(u.pathname==='/captions')return send({events:[{tStartMs:0,dDurationMs:5000,segs:[{utf8:'Early caption'}]},{tStartMs:35000,dDurationMs:25000,segs:[{utf8:'After the sponsor break'}]},{tStartMs:68000,dDurationMs:8000,segs:[{utf8:'After the seek'}]}]})
 if(u.pathname.startsWith('/api/skipSegments/'))return send([{videoID:u.searchParams.get('fixture'),segments:[{segment:[5,35],category:'sponsor',actionType:'skip'}]}])
 if(u.pathname==='/player_api.php')return send(u.searchParams.has('action')?[]:{user_info:{status:'Active'},server_info:{timestamp_now:Math.floor(Date.now()/1000)}})
 r.statusCode=404;r.end()
}).listen(18099,'127.0.0.1')
