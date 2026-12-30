const pw=require('playwright');
const fs=require('node:fs'),assert=require('node:assert/strict');
const url=process.env.GAME_URL||'https://yagami-dusk.pages.dev/';
async function test(name){
  const b=await pw[name].launch({headless:true,...(name==='chromium'?{channel:'chrome'}:{})});
  try{
    const page=await b.newPage({viewport:{width:844,height:390},isMobile:true,hasTouch:true,deviceScaleFactor:2});
    const errors=[];
    page.on('pageerror',e=>errors.push(e.message));
    page.setDefaultTimeout(8000);
    const response=await page.goto(url,{timeout:18000});
    assert.equal(response.status(),200);
    assert.equal(Buffer.compare(await response.body(),fs.readFileSync('index.html')),0);
    await page.waitForFunction(()=>loaded);
    assert.equal(await page.locator('#roomName').textContent(),'暮色长桥');
    await page.locator('.key-a').tap();
    await page.waitForFunction(()=>game.p.y<151);
    await page.locator('.key-b').tap();
    await page.waitForFunction(()=>game.p.attack>0);
    await page.locator('.wing [data-ui="map"]').tap();
    assert.equal(await page.locator('.map text').count(),20);
    await page.locator('#panelContent [data-ui="resume"]').tap();
    assert.equal(await page.evaluate(()=>menu),'');
    await page.reload();await page.waitForFunction(()=>loaded);
    await page.screenshot({path:'/tmp/yb-live-'+name+'.png'});
    assert.deepEqual(errors,[]);
    console.log(name,'HTTP 200，文件内容匹配，横屏触摸跳斩、地图、继续、重新载入均正常');
  }finally{await b.close();}
}
(async()=>{for(const name of ['chromium','webkit'])await test(name)})().catch(e=>{console.error(e);process.exit(1)});
