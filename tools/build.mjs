import {readFileSync,writeFileSync,readdirSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
process.chdir(fileURLToPath(new URL('../',import.meta.url)));
const read=file=>readFileSync('src/'+file,'utf8');
const uri=name=>'data:image/png;base64,'+readFileSync('assets/'+name+'.png').toString('base64');
const pack={};
for(const filename of readdirSync('assets').sort()){
  if(filename.endsWith('.png')&&!['logo.png','icon.png'].includes(filename)){
    const id=filename.slice(0,-4);pack[id]=uri(id);
  }
}
const parts={
  CODE:['game.js','render.js','audio.js','app.js'].map(read).join('\n'),
  CSS:read('style.css'),
  ART:JSON.stringify(pack),
  ROOMS:JSON.stringify(JSON.parse(read('rooms.json'))),
  LOGO:uri('logo'),ICON:uri('icon')
};
const html=read('page.html').replace(/@@(\w+)@@/g,(_,id)=>parts[id]);
writeFileSync('index.html',html);
console.log('index.html · '+(Buffer.byteLength(html)/1024).toFixed(0)+' KiB · '+Object.keys(pack).length+' 组内嵌素材');
