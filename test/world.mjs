import assert from 'node:assert/strict';
import {Game,ROOMS,freshSave,validatedSave,run} from './load.mjs';
assert.equal(ROOMS.length,20);
const full=['wing','star','ember','crown'];
const unique=new Set(ROOMS.map(r=>r.grid.join(',')));
assert.equal(unique.size,20);
const nextOf=r=>[r.left,r.right,...(r.links??[]).map(v=>v[0])].filter(Boolean);
const room=n=>ROOMS[n-1];
const defaultSave=(id,extra={})=>({...freshSave(),room:id,seals:full,visited:ROOMS.map(r=>r.id),...extra});
let connections=0;
for(const r of ROOMS){
  assert.equal(r,room(r.id));assert.ok(r.w>=320);
  if(r.left)assert.equal(room(r.left).right,r.id);
  if(r.right)assert.equal(room(r.right).left,r.id);
  for(const [x,y,w] of r.platforms){
    assert.ok(x>=0&&x+w<=r.w&&y<156&&y>=35-(r.rise||0),'平台越界 '+r.id);
  }
  if(r.shrine)assert.ok(validatedSave(defaultSave(r.id,{checkpoint:r.id})));
  for(const id of nextOf(r)){
    assert.ok(nextOf(room(id)).includes(r.id));
    const g=new Game(defaultSave(r.id));
    const side=[r.left,r.right].includes(id);
    if(side){
      g.p.x=r.left===id?2:r.w-2;
      g.p.y=r.right===id?(r.rightY??156):156;
      g.step({left:r.left===id,right:r.right===id});
      g.step({left:r.left===id,right:r.right===id});
    }else{
      const link=r.links.find(v=>v[0]===id);
      const [dest,x,y,dir,key]=link;
      const back=room(id).links.find(v=>v[0]===r.id);
      assert.equal(back[4],key);
      assert.notEqual(back[3],dir);
      g.p.x=x;g.p.y=y;
      g.step({up:true});
      if(key){
        const closed=new Game(defaultSave(r.id,{seals:[]}));
        closed.p.x=x;closed.p.y=y;closed.step({up:true});
        assert.equal(closed.transition,null,'封印被绕过 '+r.id);
      }
    }
    assert.ok(g.transition,'房间未切换 '+r.id+'→'+id);
    run(g,20);
    assert.equal(g.room.id,id);assert.ok(g.p.ground,'进门落空 '+r.id+'→'+id);
    assert.ok(g.p.y-g.camY>32&&g.p.y-g.camY<192);
    connections++;
  }
}
for(const seals of [[],['wing'],['wing','star'],['ember'],['wing','star','ember']]){
  const found=new Set([1]);
  for(const r of found){
    const here=room(r);
    const g=new Game(defaultSave(r,{seals}));
    if(here.left)found.add(here.left);
    if(here.right)found.add(here.right);
    for(const [n,,,,key] of here.links||[])if(g.has(key))found.add(n);
  }
  assert.equal(found.has(12),seals.includes('wing'));
  assert.equal(found.has(20),seals.length===3);
  if(seals.length===3)assert.equal(found.size,20);
}
console.log('已验证双向房间切换',connections,'次，封印与全图连通性正常');
for(const id of [1,4,7,10,13,15,18]){
  const g=new Game(defaultSave(id));
  const [x,y,key]=g.room.relic;
  assert.ok(g.room.platforms.some(([px,py,w])=>y===py&&x>=px&&x<=px+w));
  const prev=[g.maxHp,g.maxMp,g.atk];
  g.p.x=x;g.p.y=y;
  g.step({b:true});
  assert.deepEqual(g.s.relics,[id]);
  assert.equal(g.relic,null);
  const delta=[g.maxHp,g.maxMp,g.atk].map((v,i)=>v-prev[i]);
  assert.deepEqual(delta,key==='heart'?[15,0,0]:key==='ether'?[0,15,0]:[0,0,3]);
  const again=new Game(JSON.parse(g.pack()));
  assert.equal(again.relic,null);
}
console.log('7 件遗物数值、存档与防重领检查通过');
for(const id of [2,8,11,14,15,19]){
  const g=new Game(defaultSave(id));
  g.p.hp=5;g.p.mp=0;g.p.x=g.room.shrine;
  g.step({up:true});
  assert.equal(g.s.checkpoint,id);assert.equal(g.p.hp,g.maxHp);assert.equal(g.p.mp,g.maxMp);
  g.p.hp=1;g.hurt(20,0);run(g,94);
  assert.equal(g.mode,'dead');
  g.respawn();run(g,18);
  assert.equal(g.room.id,id);assert.equal(g.p.hp,g.maxHp);assert.equal(g.fade,0);
  assert.equal(g.p.x,g.room.shrine);assert.equal(g.s.deaths,1);
  assert.equal(new Game(JSON.parse(g.pack())).room.id,id);
}
console.log('6 个祭坛恢复、死亡及复活均正常');
for(const bad of [null,[],{},1,NaN,{...freshSave(),room:21},{...freshSave(),seals:55},{...freshSave(),relics:[3]}]){
  assert.equal(validatedSave(bad),null);
  assert.equal(new Game(bad).room.id,1);
}
const h=new Game();
run(h,600);
assert.equal(h.p.hp,100);assert.equal(h.p.x,85);assert.equal(h.s.frames,0);
function high(keys,wing=false){
  const t=new Game();if(wing)t.s.seals.push('wing');
  let peak=156;
  for(let f=0;f<90;f++){t.step({a:keys(f)});peak=Math.min(peak,t.p.y);}
  return 156-peak;
}
const short=high(n=>n===0),tall=high(n=>n<18),twice=high(n=>n<17||n>=23,true);
assert.ok(short<30&&short>19);assert.ok(tall>50&&tall<60);assert.ok(twice>100&&twice<110);
assert.equal(high(n=>n<17||n>=23),tall);
const l=new Game();l.step({l:true});const x=l.p.x;
l.hurt(24,0);assert.equal(l.p.hp,l.maxHp);run(l,18);assert.ok(l.p.x<x-33);
const magic=new Game();magic.step({r:true});assert.equal(magic.p.mp,50);assert.equal(magic.shots.length,1);
const slash=new Game();slash.p.x=230;run(slash,4,{b:true});assert.ok(slash.freeze>0);assert.equal(slash.mobs.find(m=>m.kind==='guard').hp,22);run(slash,10);assert.equal(slash.mobs.find(m=>m.kind==='guard').hp,22);
const buffered=new Game();buffered.step({b:true});buffered.step({a:true});run(buffered,13);assert.ok(!buffered.p.ground);
const drop=new Game();drop.p.x=365;drop.p.y=124;drop.step({down:true,a:true});run(drop,22);assert.equal(drop.p.y,156);
const slide=new Game();slide.step({down:true,a:true});assert.ok(slide.p.slide);run(slide,17);assert.ok(slide.p.x>122);
const edge=new Game();edge.step({}, {a:true});assert.ok(!edge.p.ground);
const dodge=new Game();dodge.step({l:true});assert.ok(dodge.p.dodge&&dodge.p.inv);
const damage=new Game();damage.hurt(10,100);damage.hurt(10,100);assert.equal(damage.p.hp,90);
console.log('长短跳、二段跳、按键缓冲、后撤、魔法、命中停顿、下穿、滑铲与受击无敌通过');
let seed=1452;
const rand=()=>{seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296;};
for(const id of ROOMS.map(r=>r.id)){
  const g=new Game(defaultSave(id,{seals:['wing','star','ember'].filter(k=>k!==room(id).seal)}));
  let keys={};
  for(let f=0;f<3800;f++){
    if(f%8===0)keys={left:rand()<.27,right:rand()<.56,up:rand()<.07,down:rand()<.13,a:rand()<.46,b:rand()<.53,r:rand()<.33,l:rand()<.08};
    g.step(keys);
    if(g.mode==='dead')g.respawn();
    const r=g.room,p=g.p;
    assert.ok(g.cam>=0&&g.cam<=r.w-320&&g.camY>=-(r.rise||0)&&g.camY<=0);
    assert.ok(p.x>0&&p.x<r.w&&p.y<=156&&p.y>=30-(r.rise||0));
    assert.ok(p.hp>=0&&p.hp<=g.maxHp&&p.mp>=0&&p.mp<=g.maxMp);
    assert.ok(p.y-g.camY>=29&&p.y-g.camY<=173);
    for(const m of g.mobs)assert.ok(Number.isFinite(m.x)&&Number.isFinite(m.y));
  }
}
console.log('76,000 帧随机组合输入通过');
