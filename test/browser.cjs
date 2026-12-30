const {chromium,webkit}=require('playwright');
const assert=require('node:assert/strict');
const base=process.env.GAME_URL||'http://127.0.0.1:4173/';
const results={};
async function test(browserName,width,height,cdp){
  const browser=await (browserName==='webkit'?webkit:chromium).launch({headless:true,...(browserName==='chromium'?{channel:'chrome'}:{})});
  try{
    const page=await browser.newPage({viewport:{width,height},isMobile:true,hasTouch:true,deviceScaleFactor:2});
    page.setDefaultTimeout(5000);
    const errors=[],requests=[];
    page.on('pageerror',err=>errors.push(err.message));page.on('request',req=>requests.push(req.url().slice(0,80)));
    await page.goto(base);
    await page.waitForFunction(()=>loaded);
    assert.equal(await page.evaluate(()=>game.s.room),1);
    await page.evaluate(()=>{
      window.actionsLog=[];
      const old=game.emit;
      game.emit=(type,data)=>{
        if(type==='sound')window.actionsLog.push(data);
        old(type,data);
      };
    });
    const coord=async (selector,rx,ry)=>{
      const rect=await page.locator(selector).boundingBox();
      return {x:Math.round(rect.x+rx*rect.width),y:Math.round(rect.y+ry*rect.height)};
    };
    const right=await coord('#dpad',.83,.5),left=await coord('#dpad',.16,.5);
    const ne=await coord('#dpad',.82,.18),down=await coord('#dpad',.5,.82);
    const a=await coord('.key-a',.5,.5),b=await coord('.key-b',.5,.5);
    const r=await coord('[data-key="r"]',.5,.5),l=await coord('[data-key="l"]',.5,.5);
    let last;
    if(cdp){
      const cd=await page.context().newCDPSession(page);
      const touch=(type,...points)=>cd.send('Input.dispatchTouchEvent',{type,touchPoints:points.map((pt,id)=>({...pt,id:id+1,radiusX:4,radiusY:4,force:1}))});
      await touch('touchStart',right);
      await page.waitForFunction(()=>game.p.x>=89);
      await touch('touchStart',right,a);
      await page.waitForFunction(()=>game.p.y<136);
      assert.equal(await page.evaluate(()=>pressed.right&&pressed.a),true);
      await touch('touchMove',right,b);
      await page.waitForFunction(()=>game.p.attack>2);
      assert.equal(await page.evaluate(()=>pressed.right&&pressed.b&&!pressed.a),true);
      await page.screenshot({path:'/tmp/yb-'+width+'-swing.png'});
      await touch('touchMove',ne,b);
      assert.equal(await page.evaluate(()=>pressed.right&&pressed.up&&pressed.b),true);
      await touch('touchMove',left,b);
      assert.equal(await page.evaluate(()=>pressed.left&&!pressed.right&&pressed.b),true);
      await touch('touchEnd');
      assert.equal(await page.evaluate(()=>touches.size),0);
      await touch('touchStart',right);
      await touch('touchCancel');
      assert.equal(await page.evaluate(()=>Object.values(pressed).length),0);
    }else{
      await page.touchscreen.tap(a.x,a.y);
      await page.waitForFunction(()=>window.actionsLog.includes('jump'));
      await page.touchscreen.tap(b.x,b.y);
      await page.waitForFunction(()=>window.actionsLog.includes('sword'));
    }
    await page.waitForFunction(()=>game.p.ground&&!game.p.attack&&!game.p.stun);
    await page.touchscreen.tap(l.x,l.y);
    await page.waitForFunction(()=>window.actionsLog.includes('dash'));
    await page.waitForFunction(()=>!game.p.dodge&&!game.p.stun);
    await page.touchscreen.tap(r.x,r.y);
    await page.waitForFunction(()=>window.actionsLog.includes('cast'));
    assert.ok(await page.evaluate(()=>game.p.mp<game.maxMp));
    assert.equal(await page.evaluate(()=>sound.ctx?.state),'running');
    await page.locator('.wing [data-ui="pause"]').tap();
    assert.equal(await page.evaluate(()=>menu),'pause');
    const time=await page.evaluate(()=>game.tick);
    await page.waitForTimeout(100);
    assert.equal(time,await page.evaluate(()=>game.tick));
    await page.locator('#panelContent .sound').tap();
    assert.ok(await page.evaluate(()=>!sound.enabled));
    await page.locator('#panelContent [data-ui="map"]').tap();
    assert.equal(await page.evaluate(()=>menu),'map');
    assert.equal(await page.locator('.map text').count(),20);
    await page.locator('#panelContent [data-ui="resume"]').tap();
    assert.equal(await page.evaluate(()=>menu),'');
    await page.keyboard.down('ArrowRight');
    await page.waitForFunction(()=>game.p.x>95);
    await page.keyboard.up('ArrowRight');
    await page.evaluate(()=>{
      game.enter(8,7);
      game.s.seals.push('wing');game.p.x=306;game.step({});
    });
    await page.waitForFunction(()=>game.s.checkpoint===8);
    await page.reload();await page.waitForFunction(()=>loaded);
    assert.equal(await page.evaluate(()=>game.has('wing')&&game.s.room===8&&game.s.checkpoint===8&&!sound.enabled),true);
    await page.evaluate(()=>{game.idle=false;game.p.hp=1;game.hurt(5,game.p.x-10);});
    await page.waitForFunction(()=>menu==='dead');
    await page.locator('[data-ui="revive"]').tap();
    await page.waitForTimeout(320);
    assert.ok(await page.evaluate(()=>game.p.hp===game.maxHp&&game.has('wing')&&game.room.id===8&&game.fade===0));
    await page.keyboard.press('Escape');
    assert.equal(await page.evaluate(()=>menu),'pause');
    await page.locator('[data-ui="reset"]').tap();
    await page.locator('[data-ui="restart"]').tap();
    assert.equal(await page.evaluate(()=>game.s.visited.length===1&&game.s.seals.length===0&&game.p.x===85),true);
    await page.reload();await page.waitForFunction(()=>loaded);
    await page.keyboard.press('Tab');await page.waitForFunction(()=>menu==='map');
    await page.keyboard.press('Tab');await page.waitForFunction(()=>menu==='');
    assert.deepEqual(errors,[]);
    assert.ok(requests.every(url=>url.startsWith(base)||url.startsWith('data:')));
    results[browserName+width]='通过';
    console.log('浏览器测试',browserName,width,height,'通过');
  }finally{await browser.close();}
}
(async()=>{
  for(const params of [['chromium',844,390,true],['chromium',390,844,true],['webkit',844,390,false],['webkit',375,667,false]]){
    try{await test(...params);}catch(e){console.error(params,e);process.exitCode=1;}
  }
  console.log(results);
})();
