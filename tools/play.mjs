import {createServer} from 'node:http';
import {readFile,stat} from 'node:fs/promises';
import {networkInterfaces} from 'node:os';
const html=new URL('../index.html',import.meta.url);
const port=Number(process.env.PORT||4173);
// 只开放游戏单页，不提供目录浏览和工程源码下载。
const lan=/^(127\.|10\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.|169\.254\.)/;
const listener=createServer(async(req,res)=>{
  const path=req.url.split('?')[0];
  if(!lan.test(req.socket.remoteAddress))return res.writeHead(403).end();
  if(req.method!=='GET'&&req.method!=='HEAD')return res.writeHead(405).end();
  if(path!=='/'&&path!=='/index.html')return res.writeHead(404).end();
  try{
    const meta=await stat(html),etag='"'+meta.size+'-'+Math.round(meta.mtimeMs)+'"';
    if(req.headers['if-none-match']===etag)return res.writeHead(304).end();
    const body=await readFile(html);
    res.writeHead(200,{'Content-Type':'text/html; charset=utf-8','X-Content-Type-Options':'nosniff','Referrer-Policy':'no-referrer',
      'Cache-Control':'private, no-cache','ETag':etag,'Content-Length':body.length});
    res.end(req.method==='GET'?body:undefined);
  }catch(e){res.writeHead(500).end('Missing index.html');}
});
listener.listen(port,'0.0.0.0',()=>{
  for(const it of Object.values(networkInterfaces()).flat()){
    if(it.family==='IPv4'&&lan.test(it.address))console.log('http://'+it.address+':'+port+'/');
  }
});
