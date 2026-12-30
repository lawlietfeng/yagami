const {chromium}=require('playwright');
const {resolve}=require('path');
const {pathToFileURL}=require('url');
(async()=>{
const browser=await chromium.launch({channel:'chrome',headless:true});
const page=await browser.newPage({viewport:{width:1200,height:768},deviceScaleFactor:1});
page.on('pageerror',e=>console.log(e));
await page.goto(pathToFileURL(resolve('index.html')).href);
await page.waitForFunction(()=>loaded);
await page.evaluate(()=>{
  menu='debug';
  const hold=document.createElement('canvas');
  hold.width=1600;hold.height=960;
  const c=hold.getContext('2d');
  c.imageSmoothingEnabled=false;
  for(let i=1;i<=20;i++){
    game=new Game(null,respond);game.enter(i,0);
    const r=game.room;
    game.idle=false;game.tick=7;game.p.inv=0;
    const cx=r.shrine?r.shrine:r.links?.[0]?.[1]??r.w/2;
    game.p.x=Math.min(r.w-35,Math.max(45,cx-66));game.cam=clamp(cx-160,0,r.w-320);
    game.bossEngaged=!!game.boss;
    render.draw(game);
    const x=(i-1)%4*400,y=Math.floor((i-1)/4)*192;
    c.drawImage(byId('world'),x,y);
    c.drawImage(byId('labels'),x,y,320,192);
    c.fillStyle='#fbfbfb';c.font='16px Arial';c.fillText('R'+i,x+330,y+94);
  }
  window.capture=hold.toDataURL();
});
const data=await page.evaluate(()=>window.capture.split(',')[1]);
require('fs').writeFileSync('/tmp/yb-rooms.png',Buffer.from(data,'base64'));
await browser.close();
})().catch(e=>{console.error(e);process.exit(1)});
