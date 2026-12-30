const {chromium}=require('playwright');
(async()=>{
  const browser=await chromium.launch({channel:'chrome',headless:true});
  const page=await browser.newPage({viewport:{width:1450,height:860},deviceScaleFactor:1});
  page.on('pageerror',e=>console.log(e));
  await page.goto('http://127.0.0.1:4173/');
  await page.waitForFunction(()=>loaded);
  const img=await page.evaluate(()=>{
    menu='test';
    const out=document.createElement('canvas');out.width=1320;out.height=800;
    const ctx=out.getContext('2d');ctx.imageSmoothingEnabled=false;
    let k=0;
    for(const [r,x,y] of [[6,68,-6],[6,137,25],[6,206,57],[6,389,123],[10,62,156],[10,218,83],[10,349,47],[10,456,2],[18,111,114],[18,345,38],[18,390,-37],[18,605,-66],[11,566,156],[15,602,156],[18,628,156],[18,528,-121]]){
      game=new Game(null,respond);game.enter(r,0);game.s.seals.push('wing');game.idle=false;game.p.x=x;game.p.y=y;game.tick=250;game.p.inv=0;
      game.interact();
      for(let i=0;i<90;i++)game.camera();
      render.draw(game);
      ctx.drawImage(byId('world'),k%4*330,Math.floor(k/4)*200);
      ctx.drawImage(byId('labels'),k%4*330,Math.floor(k/4)*200,320,192);
      k++;
    }
    return out.toDataURL().split(',')[1];
  });
  require('fs').writeFileSync('/tmp/yb-towers.png',Buffer.from(img,'base64'));
  await browser.close();
})().catch(e=>{console.error(e);process.exit(1)})
