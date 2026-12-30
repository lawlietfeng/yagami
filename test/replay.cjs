const {chromium,webkit}=require('playwright');
const fs=require('node:fs'),assert=require('node:assert/strict');
async function play(browserName){
  const browser=await (browserName==='webkit'?webkit:chromium).launch({headless:true,...(browserName==='chromium'?{channel:'chrome'}:{})});
  try{
    const page=await browser.newPage({viewport:{width:844,height:390},isMobile:true,hasTouch:true,deviceScaleFactor:1});
    const errors=[];
    page.on('pageerror',e=>errors.push(e.message));
    const url=process.env.GAME_URL||'http://127.0.0.1:4173/';
    await page.addInitScript(()=>{
      localStorage.setItem('oath-of-dusk-v1-sound','off');
      const original=window.requestAnimationFrame.bind(window);
      window.requestAnimationFrame=callback=>{
        if(callback.name==='frame'){window.doFrame=callback;return 0;}
        return original(callback);
      };
    });
    await page.goto(url);
    await page.waitForFunction(()=>loaded&&window.doFrame);
    const input=JSON.parse(fs.readFileSync(process.env.REPLAY||'/tmp/yb-run.json','utf8'));
    const trace=await page.evaluate(async controls=>{
      const coords={left:'ArrowLeft',right:'ArrowRight',up:'ArrowUp',down:'ArrowDown',a:'KeyZ',b:'KeyX',l:'KeyQ',r:'KeyW'};
      let keys=[],count=0,now=1000;
      doFrame(now);
      const rooms=[],events=[];
      const fire=(name,down)=>document.dispatchEvent(new KeyboardEvent(down?'keydown':'keyup',{code:coords[name],bubbles:true,cancelable:true}));
      const start=performance.now();
      for(const [code,ticks] of controls){
        const active=code?code.split(','):[];
        for(const name of keys)if(!active.includes(name))fire(name,false);
        for(const name of active)if(!keys.includes(name))fire(name,true);
        keys=active;
        for(let j=0;j<ticks;j++){
          doFrame(now+=1000/60+.0001);count++;
          if(game.room.id!==rooms.at(-1))rooms.push(game.room.id);
          if(count%600===0)await new Promise(r=>setTimeout(r,0));
        }
      }
      return {count,ms:Math.round(performance.now()-start),mode:game.mode,sealCount:game.sealCount,rooms,won:game.s.won,visited:game.s.visited,relics:game.s.relics,stored:JSON.parse(localStorage.getItem(saveKey))};
    },input);
    console.log(browserName,trace);
    await page.screenshot({path:'/tmp/yb-'+browserName+'-ending.png'});
    assert.deepEqual(errors,[]);assert.equal(trace.won,true);assert.equal(trace.stored.won,true);
    assert.equal(trace.mode,'win');assert.equal(trace.sealCount,3);assert.equal(trace.visited.length,20);
    assert.equal(trace.relics.length,7);
    await page.locator('[data-ui="explore"]').tap();
    assert.equal(await page.evaluate(()=>game.mode),'play');
    await page.reload();
    await page.waitForFunction(()=>loaded);
    assert.equal(await page.evaluate(()=>game.s.room===20&&game.s.won&&game.p.hp===game.maxHp&&!game.boss&&game.s.relics.length===7),true);
    console.log(browserName,'通关后继续探索、刷新存档通过');
  }finally{await browser.close();}
}
(async()=>{
  for(const name of ['chromium','webkit'])await play(name);
})().catch(e=>{console.error(e);process.exit(1)});
