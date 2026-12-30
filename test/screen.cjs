const {chromium}=require('playwright'),{resolve}=require('path'),{pathToFileURL}=require('url');
async function run(){
  const browser=await chromium.launch({channel:'chrome',headless:true});
  for(const [width,height,mobile] of [[1440,900,false],[844,390,true],[390,844,true],[667,375,true],[1024,768,false],[768,1024,true],[1366,768,false]]){
    const page=await browser.newPage({viewport:{width,height},isMobile:mobile,hasTouch:mobile,deviceScaleFactor:1});
    page.on('pageerror',e=>console.log('error',e));
    page.on('console',c=>{if(c.type()==='error')console.log(c.text())});
    await page.goto(pathToFileURL(resolve('index.html')).href);
    await page.waitForFunction(()=>loaded);
    await page.waitForTimeout(160);
    console.log(width,height,await page.evaluate(()=>[...document.querySelectorAll('.device,.screen,.wing,#dpad,.action,.system')].map(el=>{const {x,y,width,height}=el.getBoundingClientRect();return [x,y,width,height].map(Math.round).join(',')})));
    await page.screenshot({path:'/tmp/yb-'+width+'.png'});
    if([1440,844,390,667].includes(width)){
      for(const ui of ['map','pause']){
        await page.locator('.wing [data-ui='+ui+']').first().click();
        await page.waitForTimeout(100);
        await page.screenshot({path:'/tmp/yb-'+width+'-'+ui+'.png'});
        console.log(ui,await page.evaluate(()=>{const el=document.querySelector('.panel');return [el.clientHeight,el.scrollHeight]}));
        await page.locator('#close').click();
      }
    }
    await page.close();
  }
  await browser.close();
}
run().catch(e=>{console.error(e);process.exit(1)});
