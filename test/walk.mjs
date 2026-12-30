import {Game,ROOMS} from './load.mjs';
import assert from 'node:assert/strict';
import {writeFileSync} from 'node:fs';
const replay=[];
let saves=0,lastSave,trace=process.env.TRACE;
const game=new Game(null,(evt,data)=>{if(evt==='save'){saves++;lastSave=data;}});
const n=()=>game.room.id;
let life=100,currentRoom=0,currentBoss;
let frame=0,firstSeen=0;
const point=()=>[frame,n(),~~game.p.x,~~game.p.y,game.p.hp,Math.floor(game.p.mp),game.lv,game.s.seals.join(',')].join(' ');
function frameStep(keys){
  if(game.end&&game.p.dead)throw Error('阵亡 '+point());
  const code=Object.entries(keys).filter(([k,v])=>v).map(([k])=>k).join(',');
  if(replay.at(-1)?.[0]===code)replay.at(-1)[1]++;
  else replay.push([code,1]);
  frame++;
  game.step(keys);
  if(n()!==currentRoom){
    currentRoom=n();console.log('进入',game.room.name,point());
    firstSeen=frame;
  }
  if(trace&&game.p.hp!==life)console.log('HP',point(),code);
  life=game.p.hp;
}
function step(frames,keys={}){
  for(let i=0;i<frames;i++)frameStep(keys);
}
function combat(target){
  const p=game.p,dir=target>p.x?1:-1;
  const keys={right:dir>0,left:dir<0};
  const focus=game.mobs.filter(m=>m.hp>0&&Math.abs(m.x-p.x)<77&&(m.x-p.x)*dir>-19&&m.y>p.y-53&&m.y-m.h<p.y+16).sort((a,b)=>Math.abs(a.x-p.x)-Math.abs(b.x-p.x))[0];
  if(focus){
    const d=(focus.x-p.x)*dir;
    if(d>=0&&d<47)keys.b=true;
    if(d>=48&&d<77&&p.mp>15&&!p.attack)keys.r=true;
  }
  const obstacle=game.room.spikes?.find(([x,w])=>{
    const delta=(x+(dir<0?w:0)-p.x)*dir;
    return delta>-1&&delta<=15;
  });
  if((obstacle&&p.ground&&p.y>148)||(!p.ground&&p.vy<0))keys.a=true;
  return keys;
}
function to(x,epsilon=2,action=true,stop=true){
  const room=n();
  for(let i=0;i<1200&&n()===room&&!game.transition;i++){
    const d=x-game.p.x;
    if(Math.abs(d)<=epsilon)break;
    frameStep(action?combat(x):{right:d>0,left:d<0});
    if(i===1199)throw Error('超时 '+x+' '+point());
  }
  if(stop&&!game.transition)step(9);
}
function settled(){
  for(let i=0;i<200&&(!game.p.ground||game.freeze||game.p.stun||game.p.attack||game.p.cast||game.transition);i++)step(1);
}
function walk(dest){
  const r=game.room;
  assert.ok(r.right===dest||r.left===dest);
  to(r.right===dest?r.w+4:-5,0);
  step(22);
  assert.equal(n(),dest,point());
}
function use(dest){
  const [id,x,y]=game.room.links.find(link=>link[0]===dest);
  to(x);settled();
  for(let i=0;i<4&&game.p.y!==y;i++){
    if(game.p.y<y){
      step(2,{a:true,down:true});step(2);
    }else{
      step(20,{a:true});step(3);step(28,{a:true});
    }
    settled();to(x);settled();
  }
  assert.equal(game.p.y,y,'入口位置 '+y+' '+point());
  step(2,{up:true});step(23);
  assert.equal(n(),dest,point());
}
function boss(){
  const boss=game.boss,kind=boss.kind;
  let lastHp=boss.hp;
  for(let i=0;i<2400&&game.boss;i++){
    const p=game.p,dx=boss.x-p.x,dist=Math.abs(dx);
    const danger=boss.state==='wind'&&boss.wait<11;
    const ready=p.dir===Math.sign(dx);
    let keys={left:dx<0,right:dx>=0};
    if(dist<42&&ready){
      keys={};
      if(dist<24&&!p.attack&&!p.cast&&p.dashCD===0)keys.l=true;
    }
    if(danger&&dist<76&&p.dashCD===0&&ready)keys.l=true;
    if((boss.action==='lava'||boss.action==='beam')&&boss.state==='wind'&&boss.wait<23){
      keys={left:p.x>game.room.w*.5,right:p.x<=game.room.w*.5};
    }else if(dist>34&&p.mp>=10&&ready)keys.r=true;
    else if(dist<51&&ready)keys.b=true;
    if((boss.kind==='oracle'&&boss.y<p.y-40&&dist<80)||(danger&&dist<74&&!keys.l)||(!p.ground&&p.vy<0))keys.a=true;
    frameStep(keys);
    if(lastHp!==boss.hp&&trace)console.log(kind,boss.hp,point());
    lastHp=boss.hp;
  }
  assert.ok(!game.boss,point());
  console.log('击败',kind,point());
}
function leap(x,y,double=true){
  for(let i=0;i<6;i++){
    settled();
    step(2);
    if(game.p.y<=y&&Math.abs(game.p.x-x)<24)return;
    if(game.p.y-y>106){
      const via=game.room.platforms.filter(([px,py,w])=>py>y&&py<game.p.y&&game.p.y-py<101)
        .sort(([ax,ay,aw],[bx,by,bw])=>Math.abs(ax+aw/2-x)-Math.abs(bx+bw/2-x))[0];
      if(via)leap(via[0]+via[2]/2,via[1]);
    }
    let air=false, jumped=false, count=0;
    for(let f=0;f<124;f++){
      const p=game.p,dx=x-p.x;
      const keys={right:dx>3,left:dx<-3};
      if(!game.freeze){
        if(!air)keys.a=true;
        else{
          count++;
          keys.a=count<18||double&&count>=23;
          if(count===23)jumped=true;
        }
      }
      if(air&&p.y<y+48&&f>10&&f!==22&&game.mobs.some(m=>Math.abs(m.x-p.x)<43&&Math.abs(p.y-m.y)<39))keys.b=true;
      if(jumped&&p.mp>14&&p.y<y+18&&p.dir===Math.sign(dx)&&Math.abs(dx)>24)keys.r=true;
      frameStep(keys);
      if(!p.ground)air=true;
      if(air&&p.ground)break;
    }
    if(trace)console.log('跳',x,y,point());
  }
  assert.ok(game.p.y<=y&&Math.abs(x-game.p.x)<20,'平台 '+x+'/'+y+' '+point());
}
const collect=!!process.env.COLLECT;
function checkRelic(id){
  assert.ok(game.s.relics.includes(id),'遗物未收集 '+id+' '+point());
  console.log('遗物',game.s.relics);
}
if(collect){
  to(358);leap(384,124,false);
  to(409);leap(474,92,false);checkRelic(1);
}
walk(2);use(6);walk(7);
if(collect){
  to(270);leap(290,117,false);leap(345,81,false);checkRelic(7);
}
walk(8);walk(9);boss();
walk(8);use(4);
if(collect){
  to(400);leap(445,87);checkRelic(4);
}
walk(3);use(10);to(115);leap(209,83);leap(318,47);
if(collect){leap(296,-47);checkRelic(10);}
leap(430,2);walk(11);walk(12);boss();use(5);walk(13);
if(collect){to(372);leap(414,84);checkRelic(13);}
use(15);
if(collect){to(482);leap(548,75);checkRelic(15);}
walk(16);boss();use(14);
walk(17);use(18);to(136);leap(236,79);leap(325,38);leap(403,-37);leap(520,-8);
if(collect){
  to(612);settled();
  for(let j=0;j<3&&game.p.y<26;j++){step(2,{a:true,down:true});step(4);settled();}
  if(game.p.y>27)leap(613,27);
  to(624);checkRelic(18);
}
leap(599,-66);walk(19);walk(20);boss();step(95);
if(collect)assert.equal(game.s.relics.length,7);
assert.equal(game.mode,'win');
assert.equal(game.s.visited.length,20);
assert.equal(game.s.seals.length,4);
assert.equal(game.s.won,true);
assert.ok(new Game(JSON.parse(lastSave)).s.won);
console.log('通关',point(),'存档次数',saves,'通关秒数',~~(frame/60),'遗物',game.s.relics);
if(process.env.REPLAY)writeFileSync(process.env.REPLAY,JSON.stringify(replay));
