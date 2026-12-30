const pw=require('playwright'),{resolve}=require('node:path'),{pathToFileURL}=require('node:url'),assert=require('node:assert/strict');
(async()=>{
 for(const name of ['webkit','chromium']){
 const b=await pw[name].launch({headless:true,...(name==='chromium'?{channel:'chrome'}:{})});
 try{
 const p=await b.newPage({viewport:{width:812,height:375},isMobile:true,hasTouch:true});
 const errors=[],requests=[];
 p.on('pageerror',e=>errors.push(e.message));
 p.on('request',r=>requests.push(r.url().slice(0,64)));
 await p.context().route(/^https?:/,route=>route.abort());
 if(name==='chromium')await p.context().setOffline(true);
 await p.goto(pathToFileURL(resolve('index.html')).href);
 await p.waitForFunction(()=>loaded,null,{timeout:3600});
 const pad=await p.locator('#dpad').boundingBox();
 let x=[];for(let i=0;i<4;i++){
 await p.touchscreen.tap(pad.x+pad.width*.83,pad.y+pad.height/2);
 await p.waitForTimeout(85);x.push(await p.evaluate(()=>game.p.x));
 }
 await p.keyboard.down('ArrowRight');await p.waitForTimeout(340);await p.keyboard.up('ArrowRight');
 await p.keyboard.press('KeyZ');
 await p.waitForTimeout(75);
 console.log(name,requests,errors,'tap x',x,'hold movement',await p.evaluate(()=>[game.p.x,game.p.y,game.p.hp]));
 assert.ok(x.every((v,i)=>v>(i?x[i-1]:85)));
 assert.deepEqual(errors,[]);
 assert.ok(requests.every(url=>!url.startsWith('http')));
 assert.equal(await p.evaluate(()=>game.p.x>100&&game.p.y<151),true);
 }finally{await b.close();}
 }
})().catch(e=>{console.error(e);process.exit(1)});
