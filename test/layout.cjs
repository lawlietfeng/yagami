const {chromium,webkit}=require('playwright');
const assert=require('node:assert/strict');
const formats=[[320,480],[375,547],[375,812],[390,844],[430,932],[600,800],[820,1180],[1024,1366],[568,320],[667,320],[667,375],[736,414],[812,304],[812,375],[844,320],[844,390],[852,393],[896,414],[926,428],[932,430],[1024,768],[1366,1024],[1024,600],[1213,616],[1920,1080]];
async function check(browserName){
  const browser=await (browserName==='webkit'?webkit:chromium).launch({headless:true,...(browserName==='chromium'?{channel:'chrome'}:{})});
  try{
    const page=await browser.newPage({isMobile:true,hasTouch:true,deviceScaleFactor:1});
    page.setDefaultTimeout(3000);
    await page.goto(process.env.GAME_URL||'http://127.0.0.1:4173');
    await page.waitForFunction(()=>loaded);
    let failures=0;
    for(const [width,height] of formats){
      await page.setViewportSize({width,height});
      const result=await page.evaluate(async({width,height})=>{
        const app=byId('app');
        const landscape=width>height;
        const safe=(landscape&&height<500&&width>760)?44:0;
        app.style.padding=safe?'0 44px 19px':'';
        const state=[];
        const data=[];
        const screen=byId('screen').getBoundingClientRect();
        const screensize=[screen.width,screen.height].map(Math.round);
        if(Math.abs(screen.width/screen.height-320/192)>.012)state.push('比例异常');
        for(const el of document.querySelectorAll('#dpad,[data-key],.system,#screen')){
          const b=el.getBoundingClientRect(),id=el.id||el.dataset.key||el.dataset.ui;
          data.push({x:b.x,y:b.y,w:b.width,h:b.height,id});
          if(b.left<safe-.2||b.right>width-safe+.2||b.top<-.2||b.bottom>height+.2)state.push(id+'越界');
          if(b.width<36&&b.height<36)state.push(id+'按键过小');
          const top=document.elementFromPoint(b.x+b.width/2,b.y+b.height/2);
          if(!(top===el||el.contains(top)))state.push(id+'遮挡');
        }
        for(let i=0;i<data.length;i++)for(let j=i+1;j<data.length;j++){
          const a=data[i],b=data[j];
          if(Math.min(a.x+a.w,b.x+b.w)-Math.max(a.x,b.x)>1&&Math.min(a.y+a.h,b.y+b.h)-Math.max(a.y,b.y)>1)state.push(a.id+'与'+b.id+'重叠');
        }
        const panels={};
        for(const page of ['map','pause','reset','dead','win']){
          show(page,true);
          const root=document.querySelector('.panel');
          const b=root.getBoundingClientRect();
          const diff=root.scrollHeight-root.clientHeight;
          if(diff>1)panels[page]=diff;
          if(b.left<0||b.right>width+.2||b.bottom>height+.2)state.push(page+'越界');
        }
        show('',true);
        return {data,state,panels,screensize};
      },{width,height});
      if(result.state.length||Object.keys(result.panels).length){
        console.log(browserName,width,height,result.state,result.panels,result.screensize);
        if(result.state.length)failures++;
        await page.screenshot({path:'/tmp/yb-issue-'+browserName+width+'-'+height+'.png'});
      }
    }
    console.log(browserName,formats.length+' 种屏幕检查完成');
    assert.equal(failures,0);
  }finally{await browser.close();}
}
(async()=>{for(const name of ['chromium','webkit'])await check(name)})().catch(e=>{console.error(e);process.exit(1)});
