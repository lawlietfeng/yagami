'use strict';
// 小字与生命条直接绘在像素网格上，中文提示单独在高分辨率层绘制。
const digits = {
 '0':'75557','1':'26227','2':'71747','3':'71717','4':'55711','5':'74717','6':'74757','7':'71122','8':'75757','9':'75717',
 'A':'25755','B':'65656','C':'34443','D':'65556','E':'74647','F':'74644','G':'34553','H':'55755','I':'72227',
 'J':'11152','K':'55655','L':'44447','M':'57755','N':'57775','O':'25552','P':'65644','Q':'75571','R':'65655',
 'S':'34716','T':'72222','U':'55557','V':'55552','W':'55775','X':'55255','Y':'55222','Z':'71247','/':'11244','+':'02720',
 '-':'00700','.':'00002',':':'02020',' ':'00000'
};
const padNum=n=>String(n).padStart(2,'0');
const hexes=['#ff6a45','#5adefc','#ec8afe','#ffdb77'];
function makeLayer(w,h){
  const el=document.createElement('canvas');el.width=w;el.height=h;
  const ctx=el.getContext('2d');ctx.imageSmoothingEnabled=false;
  return ctx;
}
function flashSheet(image,color){
  const ctx=makeLayer(image.width,image.height);
  ctx.drawImage(image,0,0);ctx.globalCompositeOperation='source-in';
  ctx.fillStyle=color;ctx.fillRect(0,0,image.width,image.height);return ctx.canvas;
}
const animHero={idle:0,run:1,jump:2,crouch:3,attack:4,low:5,air:6,cast:7,dodge:8,hurt:9,slide:10,dead:11};
const animEnemy={bat:5,guard:10,hound:5,ghost:10,slime:7,eye:8,mage:13};
class Renderer{
  constructor(canvas, labels, art){
    this.c=canvas.getContext('2d',{alpha:false});
    this.c.imageSmoothingEnabled=false;
    this.font=labels.getContext('2d');
    this.art=art;
    art.foesFlash=flashSheet(art.foes,'#fffbe5');
    art.tyrantsFlash=flashSheet(art.tyrants,'#ffe5d1');
    art.shadow=flashSheet(art.knight,'#96a1fa');
    this.glows=new Map();
    this.dust=Array.from({length:46},(_,k)=>[k*37.7%320,k*71.78%167,.08+(k*9%11)*.024]);
    this.vignette=makeLayer(W,H);
    const v=this.vignette;
    const grad=v.createRadialGradient(160,100,79,160,100,183);
    grad.addColorStop(0,'#01021b00');grad.addColorStop(.67,'#01041614');grad.addColorStop(1,'#02021460');
    v.fillStyle=grad;v.fillRect(0,0,W,H);
    this.worldX=0;
  }
  rect(x,y,w,h,color){
    this.c.fillStyle=color;this.c.fillRect(Math.round(x),Math.round(y),Math.round(w),Math.round(h));
  }
  pix(txt,x,y,color='#fff8d6',shadow=true){
    const c=this.c;
    x=Math.round(x);y=Math.round(y);
    for(let j=shadow?1:0;j>=0;j--){
      c.fillStyle=j?'#150b1b':color;
      let xx=x;
      for(const char of String(txt)){
        const d=digits[char]||'00000';
        for(let k=0;k<5;k++){
          let b=+d[k];
          for(let i=0;i<3;i++)if(b&(4>>i))c.fillRect(xx+i+j,y+j+k,1,1);
        }
        xx+=4;
      }
    }
  }
  glow(x,y,r,color,alpha=.6){
    const key=r+color;
    if(!this.glows.has(key)){
      const tmp=makeLayer(r*2,r*2),g=tmp.createRadialGradient(r,r,0,r,r,r);
      g.addColorStop(0,color+'eb');g.addColorStop(.29,color+'70');g.addColorStop(.7,color+'19');g.addColorStop(1,color+'00');
      tmp.fillStyle=g;tmp.fillRect(0,0,r*2,r*2);
      this.glows.set(key,tmp.canvas);
    }
    const c=this.c;
    c.save();c.globalCompositeOperation='lighter';c.globalAlpha*=alpha;
    c.drawImage(this.glows.get(key),Math.round(x)-r,Math.round(y)-r);
    c.restore();
  }
  star(x,y,n,color){
    this.rect(x-n,y,n*2+1,1,color);this.rect(x,y-n,1,n*2+1,color);
    this.rect(x,y,1,1,'#fffce6');
  }
  line(x1,y1,x2,y2,color,size=1){
    const count=Math.ceil(Math.max(Math.abs(x2-x1),Math.abs(y2-y1)))||1;
    this.c.fillStyle=color;
    for(let i=0;i<=count;i++)this.c.fillRect(Math.round(x1+(x2-x1)*i/count),Math.round(y1+(y2-y1)*i/count),size,size);
  }
  arc(x,y,r,start,end,color,size=1,sy=1){
    const n=Math.ceil(Math.abs(end-start)*r*1.36);
    this.c.fillStyle=color;
    for(let i=0;i<=n;i++){
      const a=start+(end-start)*i/n;
      this.c.fillRect(Math.round(x+Math.cos(a)*r),Math.round(y+Math.sin(a)*r*sy),size,size);
    }
  }
  stamp(sx,sy,w,h,x,y){
    this.c.drawImage(this.art.items,sx,sy,w,h,Math.round(x),Math.round(y),w,h);
  }
  sprite(atlas,row,col,x,y,dir,big=false){
    const c=this.c,w=big?160:96,h=big?112:80;
    x=Math.round(x);y=Math.round(y);
    if(dir===-1){c.save();c.translate(x,0);c.scale(-1,1);x=0;}
    c.drawImage(this.art[atlas],col*w,row*h,w,h,x-w/2,y-(big?98:66),w,h);
    if(dir===-1)c.restore();
  }
  scene(g){
    const c=this.c,r=g.room,t=g.tick;
    const bx=Math.round(this.worldX*.315);
    const by=this.art[r.theme].height>H?Math.round(-(g.rise+this.worldY)):0;
    c.drawImage(this.art[r.theme],-bx,by);
    if(['bridge','terrace','eclipse','garden','spire','stars'].includes(r.theme)){
      for(let k=0;k<19;k++){
        const u=(k*151.58+15)%440-bx,v=k*k*31%87;
        const opacity=.5+.49*Math.sin(t*.045+k*14);
        if(u<0||u>W||opacity<.53)continue;
        c.globalAlpha=opacity*.84;
        this.star(u,v,opacity>.965?1:0,'#fff4ce');
      }
      c.globalAlpha=1;
      if(r.theme==='bridge'){
        for(let j=0;j<5;j++){
          const x=345-(t*.22+j*11)%420-bx*.4, y=69+Math.sin((t+38*j)*.025)*6-j*3;
          const v=Math.round(Math.sin(t*.18+j*3)*1.65);
          this.line(x-2,y-v,x,y,'#192954');this.line(x,y,x+2,y-v,'#192954');
        }
      }
    }
    if(['well','crypt','canal','sanctum','lava','forge'].includes(r.theme)){
      for(let j=0;j<65;j++){
        const u=((j*34.53+t*.4)%380)-20-bx%22;
        const v=135+j*19.74%21-this.worldY;
        c.globalAlpha=.11+.08*Math.sin(t*.05+j);
        this.rect(u,v,3+(j*19%7),1,r.theme==='lava'||r.theme==='forge'?'#ffbb60':'#a7faff');
      }
      c.globalAlpha=1;
    }
    c.save();c.translate(-this.worldX,-this.worldY);
    c.drawImage(this.art['s'+r.id],0,-g.rise);
    for(const [type,x,y] of r.props){
      const blue=type==='blue',yy=type==='torch'?y:y-31;
      const v=(Math.floor((t+x*.2)/5))%6;
      this.glow(x,yy-5,33,blue?'#35c8ff':'#ff6616',.52+.12*Math.sin((x+t)*.15));
      this.glow(x,yy-5,16,blue?'#79f8ff':'#ffac32',.59);
      this.stamp(332+v*23,83+(blue?32:0),20,22,x-10,yy-20);
      this.rect(x+Math.sin(t*.12+x)*4,yy-13-(t+x)%23,1,1,blue?'#bbffff':'#ffe078');
    }
    if(r.rightY!==undefined){
      const xx=r.w-18+Math.round(2*Math.sin(t*.07));
      const yy=r.rightY-19;
      this.glow(xx,yy,20,'#54c7ff',.62);
      for(const u of [0,6]){
        this.line(xx+u-5,yy-4,xx+u,yy,'#b7fdff',2);
        this.line(xx+u,yy,xx+u-5,yy+4,'#b7fdff',2);
      }
    }
    for(const link of r.links||[])this.gate(g,link);
    if(r.shrine)this.shrine(g,r.shrine);
    for(const pot of g.pots)if(pot.active){
      this.stamp(316,49,16,18,pot.x-8,pot.y-17);
      if((t+pot.x)%127<6)this.star(pot.x-3,pot.y-10,2,'#fff2ac');
    }
    if(g.relic){
      const f=g.relic,idx={heart:2,ether:0,edge:3}[f.type];
      const y=f.y-4+Math.sin(t*.064)*2;
      this.glow(f.x,y,23,hexes[[1,2,0,3][idx]],.7);
      this.stamp(267+idx*24,9,19,31,f.x-9,y-15);
      this.star(f.x+Math.cos(t*.064)*10,y+Math.sin(t*.064)*9,1,'#fff9ce');
    }
    for(const d of g.drops){
      this.glow(d.x,d.y,11,d.type==='hp'?'#3bf8c0':'#54cdff',.64);
      this.stamp(d.type==='hp'?316:268,49,16,18,d.x-8,d.y-9);
    }
    c.restore();
  }
  gate(g,link){
    const t=g.tick, [id,x,y,dir,key]=link, open=g.has(key);
    const color=open?'#55eafa':'#ff7855';
    const type=open?1:2;
    this.stamp(64*type,0,64,77,x-32,y-76);
    this.glow(x,y-27,31,color,open?.38:.12);
    for(let i=0;i<12;i++){
      const xx=x+Math.sin(32*i+t*.02)*12;
      const yy=y-7-((t*.21+i*17)%35);
      this.rect(xx,yy,1,2,open?'#84e0fc':'#de7c51');
    }
    if(open){
      for(let d=0;d<2;d++){
        const sign=dir==='up'?1:-1,yy=y-27+d*6+Math.round(Math.sin(t*.08)*1.7);
        this.line(x-5,yy+sign*3,x,yy,'#9af6ff',2);this.line(x,yy,x+5,yy+sign*3,'#9af6ff',2);
      }
    }else{
      this.arc(x,y-29,4,Math.PI,Math.PI*2,'#f1be84',2);
      this.rect(x-5,y-29,12,9,'#a45639');this.rect(x-4,y-29,10,7,'#ffd480');
      this.rect(x,y-27,2,4,'#5b2733');
    }
    const slots=key==='all'?['wing','star','ember']:key?[key]:[];
    slots.forEach((k,i)=>{
      const xx=x+12*(i-(slots.length-1)/2);
      const tint={wing:'#64eefe',star:'#f091fc',ember:'#ff9360'}[k];
      this.arc(xx,y-62,4,0,Math.PI*2,'#e5b271');
      this.rect(xx-2,y-64,5,5,g.has(k)?tint:'#170f24');
      if(g.has(k))this.glow(xx,y-62,12,tint);
    });
  }
  shrine(g,x){
    const t=g.tick;
    this.stamp(192,0,64,77,x-32,80);
    const y=119+Math.sin(t*.055)*2;
    this.glow(x,y,46,'#37ffe1',.33);this.glow(x,y,23,'#32d7ff',.57);
    this.stamp(267,9,19,31,x-9,y-15);
    for(let j=0;j<8;j++){
      const th=t*.03+j*.92;
      const xx=x+Math.cos(th)*17, yy=141-(t*.24+15*j)%44;
      this.star(xx,yy,j%4===0?1:0,'#85ffef');
    }
  }
  shadow(x,y,w){
    this.rect(x-w+2,y-2,w*2-4,2,'#06051bab');this.rect(x-w,y-1,w*2,2,'#06051b96');
  }
  hero(g){
    const p=g.p,c=this.c;
    for(const v of p.trail){
      c.globalAlpha=v.life/26;
      this.sprite('shadow',animHero[v.action],0,v.x,v.y,v.dir);
    }
    c.globalAlpha=1;
    let row='idle',col=Math.floor(p.anim/9)%6;
    if(p.ground||p.dead)this.shadow(p.x,p.y,13);
    if(p.dead){row='dead';col=0;}
    else if(p.stun){row='hurt';col=0;}
    else if(p.dodge){row='dodge';col=0;}
    else if(p.slide){row='slide';col=0;}
    else if(p.attack){
      row=p.low?'low':p.ground?'attack':'air';
      col=p.attack<=2?0:p.attack<=4?1:p.attack<=6?2:p.attack<=9?3:p.attack<=13?4:5;
    }else if(p.cast){row='cast';col=0;}
    else if(p.crouch){row='crouch';col=0;}
    else if(!p.ground){row='jump';col=p.vy<-2?0:p.vy<.6?1:p.vy<3?2:3;}
    else if(Math.abs(p.vx)>.4){row='run';col=Math.floor(p.anim/4)%8;}
    if(p.inv&&!p.dead&&!p.dodge&&!p.slide&&p.inv%5<2)c.globalAlpha=.42;
    if(p.attack>=4&&p.attack<14){
      const a=p.attack, x=Math.round(p.x),y=Math.round(p.y-(p.low?14:21));
      c.save();c.translate(x,y);c.scale(p.dir,1);
      const start=-1.88+(a-4)*.19,end=Math.min(.92,-.43+(a-4)*.29);
      c.globalAlpha*=Math.min(1,(14-a)/4);
      for(let i=3;i<=12;i++)this.arc(1,1,39-i,start+i*.06,end,'#71ddff42',2,.74);
      this.arc(0,0,39,start,end,'#9feeff',2,.74);
      this.arc(0,0,40,start+.45,end,'#fcffea',1,.74);
      this.arc(0,0,36,start+.18,end,'#f8ffff',1,.74);
      this.arc(0,0,43,start+.27,end-.21,'#80d6fb',1,.74);
      c.restore();
    }
    this.sprite('knight',animHero[row],col,p.x,p.y,p.dir);
    c.globalAlpha=1;
    if(p.attack>=6&&p.attack<=9)this.star(p.x+p.dir*36,p.y-(p.low?13:20),2,'#f9ffff');
    if(p.cast)this.glow(p.x+p.dir*15,p.y-23,17,g.has('ember')?'#ff8256':'#57eafa',.7);
  }
  enemy(g,m){
    const t=g.tick,c=this.c;
    let frame=Math.floor((g.idle?t+m.idx*45:m.anim)/(animEnemy[m.kind]||11))%(m.boss||m.kind==='guard'?4:6);
    const x=m.x, y=g.idle&&m.kind==='bat'?m.y+Math.sin(t*.055)*4:m.y;
    if(m.y===GROUND||m.y===m.y0&&m.kind==='mage')this.shadow(x,y,m.boss?25:12);
    if(m.state==='wind'){
      if(m.boss||m.kind==='guard')frame=4;
      const glowX=x+m.dir*(m.kind==='mage'?15:m.boss?5:0),glowY=y-m.h*.77;
      this.glow(glowX,glowY,m.boss?35:18,'#ff4329',.43+.25*Math.sin(t*.34));
      if(m.wait%8<6){
        const yy=y-m.h-11;
        this.rect(x-1,yy,3,5,'#ff9e55');this.rect(x,yy,1,5,'#fff5bc');
        this.rect(x-1,yy+6,3,2,'#ff9e55');
      }
      if(m.boss&&(m.action==='rush'||m.action==='dives')){
        for(let i=30;i<Math.abs(m.aim-x)+36;i+=9)this.rect(x+i*m.dir,GROUND-4,5,1,'#fc663a');
      }
    }
    if(m.state==='act'||m.kind==='guard'&&m.state==='rush')frame=5;
    if(m.boss&&m.kind==='oracle')this.glow(x,y-31,37,'#ef69f9',.27);
    if(m.kind==='ghost')c.globalAlpha=.89;
    if(m.hp<=0)c.globalAlpha=Math.max(0,1-g.bossDeath/62);
    this.sprite((m.boss?'tyrants':'foes')+(m.flash>2?'Flash':''),m.row,frame,x,y,m.dir,m.boss);
    c.globalAlpha=1;
    if(m.showHP&&!m.boss&&m.hp<m.max){
      this.rect(x-9,y-m.h-6,18,3,'#150919');this.rect(x-8,y-m.h-5,16*m.hp/m.max,1,'#ff565c');
    }
    if(m.state==='act'&&m.action==='smash'){
      c.save();c.translate(Math.round(x),Math.round(y-30));c.scale(m.dir,1);
      c.globalAlpha=m.wait/15;this.arc(0,0,69,-1.9,.27,'#ffb862',3,.93);
      this.arc(0,0,67,-1.5,.27,'#fffec1',2,.93);c.restore();
    }
  }
  fx(g){
    const t=g.tick,c=this.c;
    for(const s of g.shots){
      const v=Math.floor(t/4)%6;
      c.save();c.translate(Math.round(s.x),Math.round(s.y));c.rotate(Math.atan2(s.vy,s.vx));
      if(!s.good)c.scale(.7,.7);
      this.glow(0,0,22,hexes[s.color],.44);
      this.stamp(2+v*50,86+22*s.color,46,18,-34,-9);c.restore();
    }
    for(const h of g.hazards){
      if(h.wait>0){
        c.globalAlpha=.6+.34*Math.sin(t*.5);this.rect(h.x-h.w,GROUND-3,h.w*2,3,'#ff5038');
        for(let j=0;j<9;j++)this.rect(h.x+Math.cos(j*5+t*.03)*h.w,GROUND-(t*.63+j*15)%32,1,3,'#ff8654');
        c.globalAlpha=.13;this.rect(h.x-h.w,GROUND-h.h,h.w*2,h.h,'#ff564a');
      }else{
        c.globalAlpha=Math.min(1,(24+h.wait)/8);
        for(let i=0;i<9;i++){
          const hh=h.h*(h.kind==='beam'?1:.9+.08*Math.cos(t*.41+i));
          this.rect(h.x-h.w+i*2.5,GROUND-hh,3,hh,['#fd4f37','#ff7b41','#ffad4b','#ffe387','#fffac9'][4-Math.abs(i-4)]);
        }
      }
      c.globalAlpha=1;
    }
    for(const f of g.rings){
      c.globalAlpha=f.life/f.max;
      this.arc(f.x,f.y,1+f.r*Math.sqrt(1-f.life/f.max),0,Math.PI*2,f.color,f.life>f.max*.65?2:1);
    }
    for(const f of g.particles){
      c.globalAlpha=Math.min(1,f.life*.19);this.rect(f.x,f.y,f.sz,f.sz,f.color);
    }
    for(const f of g.texts){
      c.globalAlpha=Math.min(1,f.life*.14);
      this.pix(f.str,f.x-f.str.length*2,f.y,f.color);
    }
    c.globalAlpha=1;
  }
  hud(g){
    const p=g.p;
    this.stamp(0,188,135,36,1,1);
    const x=32;
    const hp=clamp(p.hp/g.maxHp,0,1),mp=clamp(p.mp/g.maxMp,0,1);
    for(let j=0;j<5;j++){
      const w=91-j;
      this.rect(x,13+j,w,1,'#330e20');
      this.rect(x,13+j,w*Math.max(hp,p.lagHp/g.maxHp),1,'#ffba68');
      this.rect(x,13+j,w*hp,1,['#ff9285','#ff4c54','#e72b46','#ce1835','#911333'][j]);
    }
    for(let j=0;j<3;j++){
      this.rect(x,24+j,74-j,1,'#0d193e');this.rect(x,24+j,(74-j)*mp,1,['#81e4ff','#2cacfb','#195acc'][j]);
    }
    for(let i=0;i<3;i++){
      const key=['wing','star','ember'][i],color=['#6cffff','#ec97ff','#ff9766'][i],x=60+i*9;
      for(let j=-3;j<=3;j++)this.rect(x-3+Math.abs(j),33+j,7-Math.abs(j)*2,1,'#231224');
      for(let j=-2;j<=2;j++)this.rect(x-2+Math.abs(j),33+j,5-Math.abs(j)*2,1,g.has(key)?color:'#967250');
      if(!g.has(key))this.rect(x-1,32,3,3,'#2d1c32');else this.rect(x-1,32,1,1,'#fffce7');
    }
    if(p.hp<g.maxHp*.24&&!p.dead)this.glow(21,19,20,'#ff2a31',.46+.32*Math.sin(g.tick*.18));
    if(g.bossEngaged&&g.boss){
      const m=g.boss;
      const w=154,x=(W-w)/2,y=180;
      this.rect(x-3,y-3,w+6,10,'#0d0718');this.rect(x-2,y-2,w+4,8,'#be8a57');
      this.rect(x-1,y-1,w+2,6,'#170a26');
      for(let i=0;i<4;i++)this.rect(x,y+i,w*m.hp/m.max,1,['#ff9a81','#f34b69','#ca1b54','#90133d'][i]);
      this.star(x-3,y+2,4,'#ffd888');this.star(x+w+2,y+2,4,'#ffd888');
    }
  }
  label(x,y,txt,size=9,fill='#fff6d5',align='center',weight=650){
    const c=this.font;
    c.textAlign=align;c.textBaseline='middle';
    c.font=weight+' '+size+'px "PingFang SC","Microsoft YaHei",system-ui,sans-serif';
    c.lineJoin='round';c.strokeStyle='#07091b';c.lineWidth=1.7;
    c.strokeText(txt,x,y);c.fillStyle=fill;c.fillText(txt,x,y);
  }
  plate(x,y,w,h,alpha=1){
    const c=this.font;
    const grad=c.createLinearGradient(x,0,x+w,0);
    grad.addColorStop(0,'#08081800');grad.addColorStop(.13,'#090919dd');grad.addColorStop(.5,'#0d0b1df5');
    grad.addColorStop(.87,'#090919dd');grad.addColorStop(1,'#08081800');
    c.save();c.globalAlpha*=alpha;c.fillStyle=grad;c.fillRect(x,y,w,h);
    for(const yy of [y,y+h-.4]){
      const g=c.createLinearGradient(x,0,x+w,0);
      g.addColorStop(0,'#bf814700');g.addColorStop(.5,'#eebc73');g.addColorStop(1,'#bf814700');
      c.fillStyle=g;c.fillRect(x,yy,w,.45);
    }
    c.restore();
  }
  labels(g){
    const c=this.font,r=g.room;
    c.setTransform(4,0,0,4,0,0);
    c.clearRect(0,0,W,H);
    const p=g.p;
    c.font='bold 7.65px -apple-system, "Helvetica Neue", Arial, sans-serif';
    c.textAlign='left';c.textBaseline='middle';c.lineJoin='round';c.lineWidth=1.46;c.strokeStyle='#0e0c1e';
    for(const [text,x,y,color] of [
      ['HP',34,15.9,'#fff2d3'],[p.hp+' / '+g.maxHp,49,15.9,'#fff8ed'],
      ['MP',34,25.6,'#d8f8ff'],[Math.floor(p.mp)+' / '+g.maxMp,49,25.6,'#f0f8ff'],
      ['LV. '+padNum(g.lv),32,34.35,'#ffdc96']
    ]){
      c.strokeText(text,x,y);c.fillStyle=color;c.fillText(text,x,y);
    }
    if(g.transition||g.fade)return;
    const boss=g.bossEngaged&&g.boss;
    if(boss)this.label(160,171,g.boss.title,8.2,'#ffe6bd');
    const spot=g.spot,tip=g.tips[0];
    if(tip&&!g.end){
      const y=42;
      c.globalAlpha=clamp(Math.min((tip.max-tip.life+1)*.16,tip.life*.08),0,1);
      this.plate(61,y,198,tip.details?28:17);
      this.label(160,y+8.7,tip.title,9.5,tip.color);
      if(tip.details)this.label(160,y+20.3,tip.details,7.7,'#fff0da','center',500);
      c.globalAlpha=1;
    }else if(g.banner&&g.roomAge>0&&!g.end){
      c.globalAlpha=Math.min(1,g.banner/20,(115-g.banner)/8);
      this.plate(93,42,134,19);
      this.label(160,52,r.name.split('').join(' '),10.4,'#ffe6ac');
      c.globalAlpha=1;
    }
    if(r.rightY!==undefined&&g.p.x>r.w-128&&g.p.y>r.rightY+36&&!tip){
      this.plate(213,157,102,15);this.label(264,165,'↑  出口在高处',8,'#b7fdff');
    }
    if(spot&&!boss&&!g.transition&&!g.end){
      const open=g.has(spot.key),id=spot.id;
      let label=spot.type==='shrine'?'↑  回复 · 存档':open?
        '↑  前往 '+ROOMS[id-1].name:spot.key==='all'?'需要三枚印记  '+g.sealCount+'/3':'需要'+seals[spot.key][0];
      const y=spot.y-this.worldY<110?166:spot.y-this.worldY-65;
      const x=clamp(spot.x-this.worldX,64,W-64);
      this.plate(x-62,y,124,16);this.label(x,y+8.5,label,8.4,open?'#c4fff6':'#ffc491');
    }
  }
  draw(g){
    const c=this.c;
    this.worldX=Math.round(g.cam);
    this.worldY=Math.round(g.camY);
    const offX=Math.round(Math.sin(g.tick*2.74)*g.shake),offY=Math.round(Math.cos(g.tick*1.87)*g.shake*.68);
    c.save();c.fillStyle='#0c0a1a';c.fillRect(0,0,W,H);
    c.translate(offX,offY);
    this.scene(g);
    c.save();c.translate(-this.worldX,-this.worldY);
    for(const m of g.mobs)if(m.hp>0)this.enemy(g,m);
    if(g.bossDeath)this.enemy(g,g.boss);
    this.hero(g);
    this.fx(g);
    c.restore();
    for(const [u,v,f] of this.dust){
      const x=((u+f*g.tick-this.worldX*.7)%335+335)%335-7;
      const y=(v+172-(f*g.tick*.29)%172+Math.cos(x*.09)*3)%172;
      c.globalAlpha=.44+.32*Math.sin(g.tick*.053+u);
      this.rect(x,y,1,1,f>.24?'#ffe3a3':'#95bcfd');
    }
    c.globalAlpha=1;c.restore();
    c.drawImage(this.vignette.canvas,0,0);
    if(g.red||g.blink){
      c.globalAlpha=(g.red||g.blink)*.022;
      this.rect(0,0,W,H,g.red?'#fd2342':'#fff9e5');c.globalAlpha=1;
    }
    this.hud(g);this.labels(g);
    if(g.transition||g.fade){
      c.globalAlpha=g.transition?1-Math.abs(10-g.transition.age)/10:g.fade/12;
      this.rect(0,0,W,H,'#070717');c.globalAlpha=1;
    }
  }
}
