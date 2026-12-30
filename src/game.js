'use strict';
// 所有时间均以 60 Hz 的逻辑帧计算，绘制刷新率与输入采样相互独立。
const W = 320, H = 192, GROUND = 156;
const clamp = (n, lo, hi) => Math.max(lo, Math.min(hi, n));
const approach = (v, end, delta) => v + clamp(end - v, -delta, delta);
const controlNames = ['left','right','up','down','a','b','l','r'];
const NO_INPUT = Object.freeze({});
const bestiary = {
  // 生命、接触伤害、半宽、身高、经验、动画行
  bat:     [14, 6,  9, 12,  3, 0],
  guard:   [36, 9,  8, 37,  6, 1],
  hound:   [28, 8, 12, 20,  5, 2],
  ghost:   [30, 8,  9, 30,  5, 3],
  slime:   [19, 6, 10, 12,  4, 4],
  eye:     [27, 8, 10, 20,  6, 5],
  mage:    [44,10,  9, 35,  9, 6],
  warden:  [240,12,17,65, 30, 0,'沉渊守卫'],
  oracle:  [300,13,15,47, 35, 1,'星轨先知'],
  smith:   [380,15,19,66, 40, 2,'熔炉巨像'],
  king:    [650,17,18,69,  0, 3,'永夜之王']
};
const seals = {
  wing: ['潮汐之印','在空中再按 A 可二段跳'],
  star: ['星辰之印','R 星火会追踪目标并贯穿敌人'],
  ember:['余烬之印','攻击力提升，星火伤害增加'],
  crown:['暮钟之誓','黑夜散去，钟声再度响起']
};
const relics = { heart: '生命上限 +15', ether: '魔力上限 +15', edge: '攻击力 +3' };
const goals = ['从 02 门庭下行，前往 09 渊底圣堂','在 03 回廊二段跳，登上 12 祈星露台','从 13 门廊下行，前往 16 灰烬王座','穿过 17 三印之门，前往 20 永夜钟楼','永夜已尽，继续探索未尽之地'];
const saveKey = 'oath-of-dusk-v1';
function freshSave(){
  return {v:1,room:1,entry:0,checkpoint:1,hp:100,mp:60,xp:0,visited:[1],seals:[],relics:[],kills:0,frames:0,deaths:0,won:false};
}
function validatedSave(data) {
  const validId = id => Number.isInteger(id) && id>=1 && id<=20;
  if (!data || data.v!==1 || !validId(data.room) || !(data.checkpoint===1 || validId(data.checkpoint) && ROOMS[data.checkpoint-1].shrine)) return null;
  for(const key of ['hp','mp','xp','kills','frames','deaths','entry']) {
    if (!Number.isFinite(data[key]) || data[key]<0) return null;
  }
  if (!['visited','seals','relics'].every(k=>Array.isArray(data[k]))) return null;
  if (!data.visited.every(validId) || !data.relics.every(n=>validId(n)&&ROOMS[n-1].relic) ||
      !data.seals.every(k=>['wing','star','ember','crown'].includes(k))) return null;
  return {...freshSave(), ...data, seals:[...new Set(data.seals)], relics:[...new Set(data.relics)], visited:[...new Set(data.visited)]};
}
function entity(kind, x, y, idx) {
  const [hp,dmg,w,h,xp,row,title]=bestiary[kind];
  return {kind, x,y, x0:x,y0:y, hp,max:hp,dmg,w,h,xp,row,title, dir:-1, vx:0,vy:0,
    boss:!!title, idx, flash:0,stun:0, since:0, state:'wait', wait:title?66:18+idx*11,
    next:0, hit:0, stage:0, anim:idx*15, showHP:0, move:0, aim:0};
}
function collide(player, obj, w=0, h=0){
  return Math.abs(player.x-obj.x)<player.w+obj.w+w && player.y>obj.y-obj.h-h && player.y-player.h<obj.y+h;
}
function shortTime(seconds) {
  return [Math.floor(seconds/60),Math.floor(seconds%60)].map(n=>String(n).padStart(2,'0')).join(':');
}
class Game {
  constructor(save, emit = ()=>{}){
    this.emit=emit;
    this.s=validatedSave(save)||freshSave();
    this.tick=0;
    this.idle=true;
    this.freeze=0;
    this.shake=0;
    this.red=0;
    this.fade=0;
    this.blink=0;
    this.end=0;
    this.transition=null;
    this.tips=[];
    this.mode='play';
    this.prev={};
    this.seed=676324;
    this.stats();
    this.enter(this.s.room,this.s.entry,true);
    this.banner=0;
  }
  rnd() {
    this.seed=(Math.imul(1664525,this.seed)+1013904223)>>>0;
    return this.seed/4294967296;
  }
  has(k){ return !k || this.s.seals.includes(k) || (k==='all' && this.sealCount===3); }
  get sealCount(){return ['wing','star','ember'].filter(k=>this.s.seals.includes(k)).length;}
  get goal(){return goals[this.has('crown')?4:!this.has('wing')?0:!this.has('star')?1:!this.has('ember')?2:3];}
  stats(){
    const count = key=>this.s.relics.filter(n=>ROOMS[n-1].relic[2]===key).length;
    this.lv=Math.min(12,1+Math.floor(this.s.xp/40));
    this.maxHp=100+count('heart')*15+4*(this.lv-1);
    this.maxMp=60+count('ether')*15+2*(this.lv-1);
    this.atk=14+count('edge')*3+(this.lv-1)+(this.has('ember')?4:0);
    this.spell=this.atk+8+(this.has('ember')?12:0);
  }
  pack(){
    if (this.p && this.p.hp>0 && !this.end) {
      this.s.hp=this.p.hp;
      this.s.mp=Math.ceil(this.p.mp);
    }
    return JSON.stringify(this.s);
  }
  save(){this.emit('save',this.pack());}
  sound(name){this.emit('sound',name);}
  tip(title,details='',color='#fff1bb',ttl=150){
    const last=this.tips.at(-1);
    if (last?.title===title && last.life>30) return;
    this.tips.push({title,details,color,life:ttl,max:ttl});
    if (this.tips.length>2)this.tips.shift();
  }
  enter(n,from=0,initial=false){
    const r=this.room=ROOMS[n-1];
    const entry=r.links?.find(l=>l[0]===from);
    const spawnAtSave=from===n && r.shrine;
    const x=entry?entry[1]:spawnAtSave?r.shrine:r.left===from?17:r.right===from?r.w-17:n===1?85:48;
    const y=entry?entry[2]:from===r.right?(r.rightY??GROUND):GROUND;
    this.s.room=n;this.s.entry=from;
    if(!this.s.visited.includes(n))this.s.visited.push(n);
    const hp=this.p?.hp ?? clamp(this.s.hp,1,this.maxHp);
    const mp=this.p?.mp ?? clamp(this.s.mp,0,this.maxMp);
    this.p={x,y,w:6,h:32,dir:r.right===from?-1:1,vx:0,vy:0,ground:true,crouch:false,
      hp,mp,lagHp:hp,inv:initial?0:29, stun:0,dodge:0,dashCD:0,airDash:true,slide:0,cast:0,castCD:0,
      attack:0,low:false,connected:new Set(),double:true,coyote:5,drop:0,jumpAge:0,cut:false,
      jumpBuf:0, slashBuf:0, spellBuf:0, evadeBuf:0, upBuf:0,anim:0,
      dead:0,spellDelay:0,walk:0,trail:[],land:0};
    this.inputDelay=initial?0:7;
    this.mobs=r.enemies.filter(m=>!(r.seal&&this.has(r.seal)&&bestiary[m[0]][6])).map((m,i)=>entity(...m,i));
    this.boss=this.mobs.find(m=>m.boss);
    this.bossEngaged=false;
    this.bossDeath=0;
    this.pots=(r.pots||[]).map(([x,y],i)=>({x,y,w:6,h:15,i,active:true}));
    this.relic=r.relic&&!this.s.relics.includes(n)?{x:r.relic[0],y:r.relic[1]-12,type:r.relic[2]}:null;
    this.particles=[];this.texts=[];this.shots=[];this.drops=[];this.rings=[];this.hazards=[];
    this.spot=null;this.shrineUsed=!!spawnAtSave;this.onShrine=!!spawnAtSave;
    this.banner=115;
    this.tips=[];
    this.cam=clamp(x-W*.5,0,r.w-W);
    this.rise=r.rise||0;
    this.camY=clamp(y-125,-this.rise,0);
    this.anchorY=this.camY;
    this.look=0;
    this.roomAge=0;
    this.emit('room',this.room.id);
    if(!initial)this.save();
  }
  change(n,dir){
    if(this.transition||this.bossDeath||this.end||!n)return;
    this.transition={n,dir,age:0,from:this.room.id};
    this.sound('door');
    this.emit('travel');
  }
  respawn(){
    this.end=0;this.mode='play';this.freeze=0;this.shake=0;this.red=0;
    this.s.hp=this.maxHp;this.s.mp=this.maxMp;
    this.p=null;
    this.enter(this.s.checkpoint,this.s.checkpoint);
    this.fade=12;this.idle=true;this.tips=[];this.banner=0;
    this.sound('shrine');this.prev={};
  }
  rest(){
    const p=this.p;
    p.hp=this.maxHp;p.lagHp=p.hp;p.mp=this.maxMp;
    this.s.checkpoint=this.room.id;
    this.shrineUsed=true;
    this.shots=this.shots.filter(s=>s.good);
    this.burst(p.x,p.y-24,'#65ffde',26,2);
    this.ring(p.x,p.y-24,'#70ffe1',38,22);
    this.tip('已在祭坛存档','生命与魔力已恢复','#96ffed');
    this.sound('shrine');this.save();
  }
  burst(x,y,color,count=8,speed=2,fall=.035){
    for(let i=0;i<count;i++){
      const th=this.rnd()*Math.PI*2, power=(.4+this.rnd()*.8)*speed;
      const life=Math.ceil(9+this.rnd()*15);
      this.particles.push({x,y,vx:Math.cos(th)*power,vy:Math.sin(th)*power-.24,color,life,max:life,fall,sz:this.rnd()>.75?2:1});
    }
  }
  number(x,y,str,color='#fff1be'){
    this.texts.push({x,y,str:String(str),color,life:43});
  }
  ring(x,y,color,r=18,life=13){
    this.rings.push({x,y,color,r,max:life,life});
  }
  feedback(magnitude,stop){
    this.shake=Math.max(this.shake,magnitude);
    this.freeze=Math.max(this.freeze,stop);
  }
  heal(type,value){
    const p=this.p,mp=type==='mp',key=mp?'mp':'hp',cap=mp?this.maxMp:this.maxHp;
    const amount=Math.ceil(Math.min(value,cap-p[key]));
    p[key]=Math.min(cap,p[key]+value);
    const color=mp?'#72e2ff':'#65ffc6';
    if(amount>0)this.number(p.x,p.y-p.h-5,'+'+amount,color);
    this.burst(p.x,p.y-12,color,9,1,-.016);
    this.sound('get');
  }
  gain(xp){
    if(this.lv===12)return;
    this.s.xp+=xp;
    const last=this.lv; this.stats();
    if(last!==this.lv){
      const p=this.p;
      p.hp=Math.min(this.maxHp,p.hp+22);
      p.mp=this.maxMp;
      this.tip('等级提升  LV.'+this.lv,'生命、魔力与攻击力提升','#ffe793',104);
      this.sound('level'); this.ring(p.x,p.y-18,'#ffe886',42,25);
      this.burst(p.x,p.y-12,'#ffe086',24,2,-.015);
    }
  }
  pickup(){
    const p=this.p;
    if(this.relic && Math.abs(p.x-this.relic.x)<14 && Math.abs(p.y-16-this.relic.y)<24){
      const type=this.relic.type;
      this.s.relics.push(this.room.id); this.stats();
      if(type==='heart')p.hp=this.maxHp;
      if(type==='ether')p.mp=this.maxMp;
      this.burst(this.relic.x,this.relic.y,'#ffe9a2',25,2);
      this.relic=null;this.tip('取得遗物',relics[type],'#ffe4a1');this.sound('level');this.save();
    }
    for(const obj of this.drops){
      obj.life--;
      if(obj.life<=0)continue;
      const dx=p.x-obj.x,dy=p.y-p.h*.46-obj.y;
      if(Math.hypot(dx,dy)<58||obj.life<154){
        obj.vx=approach(obj.vx,dx*.2,.52);obj.vy=approach(obj.vy,dy*.2,.52);
        obj.vx=clamp(obj.vx,-4,4);obj.vy=clamp(obj.vy,-4,4);
      }else obj.vy=Math.min(2,obj.vy+.14);
      obj.x+=obj.vx;obj.y=Math.min(obj.y+obj.vy,GROUND-6);
      if(Math.abs(dx)<11&&Math.abs(dy)<18){this.heal(obj.type,obj.value);obj.life=0;}
    }
    this.drops=this.drops.filter(d=>d.life>0);
  }
  drop(x,y,type,value){
    this.drops.push({x,y,life:240,vx:this.rnd()*2-1,vy:-1.9,type,value});
  }
  smash(o){
    if(!o.active)return;
    o.active=false;this.burst(o.x,o.y-7,'#ffb949',14,1.5,.09);
    this.sound('pot');
    const life=this.p.hp<this.maxHp-8 || o.i%2===0;
    this.drop(o.x,o.y-9,life?'hp':'mp',life?18:24);
  }
  hurt(dmg,x){
    const p=this.p;
    if(p.inv||p.dead||this.end||this.bossDeath||this.transition)return;
    p.hp=Math.max(0,p.hp-dmg);
    const dir=x>p.x?-1:1;
    p.inv=68;p.stun=16;p.attack=0;p.cast=0;p.dodge=0;p.slide=0;p.jumpBuf=0;p.crouch=false;
    p.vx=dir*2.65;p.vy=-2.6;p.ground=false;
    this.number(p.x,p.y-p.h-3,'-'+dmg,'#ff8880');this.red=14;
    this.feedback(4.6,5);this.sound('hurt');
    this.burst(p.x,p.y-20,'#ff6068',13,2);
    if(p.hp<=0){
      this.end=1;p.dead=1;
      this.sound('dead');this.freeze=8;
      this.s.deaths++;
      this.s.room=this.s.entry=this.s.checkpoint;
      this.s.hp=this.maxHp;this.s.mp=this.maxMp;this.save();
    }
  }
  damage(m,dmg,dir,magic=false,pointY=0){
    if(m.hp<=0)return;
    m.hp=Math.max(0,m.hp-dmg);m.flash=6;m.showHP=72;
    if(!m.boss){
      m.stun=m.kind==='guard'&&m.state==='wind'?6:11;
      m.vx=dir*(magic?1.3:2.1);
      if(m.state==='rush'&&['hound','slime'].includes(m.kind))m.vy=0;
    }else this.bossEngaged=true;
    const y=pointY?clamp(pointY,m.y-m.h,m.y-2):m.y-m.h*.5;
    this.number(m.x+dir*3,m.y-m.h-3,dmg,magic?'#9cfaff':'#fff4c4');
    this.burst(m.x-dir*5,y,magic?'#56f4ff':'#ffb84d',12,2.9,.055);
    this.burst(m.x-dir*4,y,'#fff9d4',5,3.3,.025);
    this.ring(m.x-dir*4,y,magic?'#7becff':'#fff4c9',13,7);
    this.feedback(magic?1.5:2.1,magic?1:3);
    this.sound('hit');
    if(m.hp===0){
      this.s.kills++;this.gain(m.xp);
      this.burst(m.x,m.y-m.h*.5,'#ea4670',20,2.1,-.024);
      this.ring(m.x,m.y-m.h*.5,'#f8658b',26,14);
      this.sound('kill');
      if(m.boss){
        this.bossDeath=1;this.shots=[];this.hazards=[];
        this.feedback(5.2,8);this.p.inv=140;
        this.blink=14;
        this.sound('boss');
      }else{
        if(this.p.hp<this.maxHp*.6 && this.rnd()<.46)this.drop(m.x,m.y-10,'hp',10);
        else if(this.rnd()<.3)this.drop(m.x,m.y-10,'mp',14);
      }
    }
  }
  grantSeal(){
    const seal=this.room.seal;
    if(!seal||this.has(seal))return;
    this.s.seals.push(seal);
    this.stats();this.p.hp=this.maxHp;this.p.mp=this.maxMp;
    this.p.lagHp=this.maxHp;this.boss=null;this.bossEngaged=false;
    this.bossDeath=0;this.blink=10;
    this.sound('level');
    this.tip(...seals[seal],'#fff2b3',270);
    this.ring(this.p.x,this.p.y-18,'#ffdc74',47,30);
    this.burst(this.p.x,this.p.y-18,'#ffebad',32,2.5,-.032);
    if(seal==='crown'){
      this.s.hp=this.maxHp;this.s.mp=this.maxMp;this.s.won=true;this.end=1;
    }
    this.save();
  }
  buffer(keys,edges){
    const p=this.p;
    for(const [key,field,frames] of [['a','jumpBuf',10],['b','slashBuf',8],['l','evadeBuf',6],['r','spellBuf',7],['up','upBuf',7]]){
      if(edges[key]||keys[key]&&!this.prev[key])p[field]=frames;
    }
    this.prev={...keys};
  }
  jump(second,held){
    const p=this.p;
    p.ground=false;p.vy=second?-4.54:-4.78;p.jumpBuf=0;p.jumpAge=0;p.coyote=0;
    p.cut=false;p.crouch=false;p.slide=0;
    if(second){
      p.double=false;
      this.ring(p.x,p.y-3,'#86e6fc',21,13);this.burst(p.x,p.y,'#bdfdff',18,2,.014);
      this.sound('wing');
    }else{
      this.burst(p.x,p.y-2,'#b9b8cf',5,1.15);this.sound('jump');
    }
  }
  hero(keys){
    const p=this.p,r=this.room;
    for(const timer of ['inv','stun','dashCD','castCD','cast','drop','spellDelay','land'])if(p[timer]>0)p[timer]--;
    if(p.lagHp>p.hp)p.lagHp=Math.max(p.hp,p.lagHp-.45);else p.lagHp=p.hp;
    if(!p.spellDelay)p.mp=Math.min(this.maxMp,p.mp+.105);
    if(this.inputDelay)this.inputDelay--;
    const move=(keys.right?1:0)-(keys.left?1:0);
    if(p.ground)p.coyote=6;else if(p.coyote)p.coyote--;
    if(!p.stun){
      if(p.evadeBuf>0 && p.dashCD===0 && !p.slide && !p.dodge && (p.ground||p.airDash)){
        p.evadeBuf=0;p.dodge=16;p.inv=Math.max(14,p.inv);p.dashCD=33;
        p.attack=0;p.cast=0;p.crouch=false;p.slashBuf=0;
        if(!p.ground){p.airDash=false;p.vy=0;}
        this.sound('dash');
        this.burst(p.x,p.y-4,'#b0a6fe',8,1.5);
      }
      if(p.dodge){
        if(p.dodge%3===0)this.afterimage('dodge');
        p.vx=-p.dir*(1+p.dodge*.21);
        p.dodge--;
      }else if(p.slide){
        if(p.slide%3===0)this.afterimage('slide');
        p.vx=p.dir*(1.45+p.slide*.17);p.slide--;
        if(p.slide<10 && p.jumpBuf && !keys.down)this.jump(false,keys.a);
      }else{
        if(move&&!p.attack&&!p.cast)p.dir=move;
        p.crouch=!!(keys.down&&p.ground&&!p.cast);
        if(p.jumpBuf){
          if(p.ground && keys.down && !p.attack){
            if(p.y<GROUND){
              p.drop=12;p.y+=1;p.ground=false;p.coyote=0;p.vy=1.25;p.crouch=false;p.jumpBuf=0;
            }else if(!p.dashCD){
              p.slide=16;p.dashCD=26;p.jumpBuf=0;p.inv=Math.max(8,p.inv);
              this.burst(p.x,p.y-4,'#c0b3a6',6,1.3);this.sound('dash');
            }
          }else if((!p.attack||p.attack>=11)&&p.cast<=5){
            if(p.coyote>0){p.attack=0;this.jump(false,keys.a);}
            else if(this.has('wing')&&p.double && !p.ground){p.attack=0;this.jump(true,keys.a);}
          }
        }
        if(!p.slide){
          if((p.spellBuf||keys.r)&&!p.castCD&&!p.attack&&p.mp>=10){
            p.cast=15;p.castCD=27;p.mp-=10;p.spellDelay=34;p.spellBuf=0;p.crouch=false;
            const hot=this.has('ember');
            this.projectile(p.x+p.dir*14,p.y-22,p.dir*4.2,0,this.spell,hot?0:1,true,4);
            this.burst(p.x+p.dir*14,p.y-22,hot?'#ff8a52':'#75e5ff',9,1.4);
            this.sound('cast');
          }else if((p.slashBuf||keys.b)&&!p.attack&&p.cast<=4&&!p.slide){
            p.attack=1;p.low=p.crouch;p.slashBuf=0;p.connected.clear();
            this.sound('sword');
          }
        }
        const speed=move*(p.crouch?0:p.ground&&(p.attack||p.cast)?.31:1.78);
        p.vx=approach(p.vx,speed,p.ground?.52:move?.36:.22);
      }
    }else{
      p.vx*=.91;
    }
    p.h=p.slide?14:p.crouch?23:32;
    if(!p.ground){
      p.jumpAge++;
      if(!p.stun && !keys.a && !p.cut && p.vy< -2.22 && p.jumpAge>=3){p.vy=-2.22;p.cut=true;}
    }
    const was=p.ground,oldY=p.y;
    p.x+=p.vx;
    p.vy=Math.min(6.4,p.vy+(p.dodge?.04:.196));
    p.y+=p.vy;
    p.ground=false;
    let floor=GROUND;
    if(!p.drop && p.vy>=0){
      for(const [x,y,w] of r.platforms){
        if(p.x>x-4&&p.x<x+w+4 && oldY<=y+.02 && p.y>=y)floor=Math.min(floor,y);
      }
    }
    if(p.y>=floor){
      if(!was && p.vy>2.7){
        this.sound('land');
        this.burst(p.x,p.y-3,'#abaac0',5,.9);
        p.land=3;
      }
      if(!was && p.attack>=10)p.attack=0;
      p.y=floor;p.vy=0;p.ground=true;p.airDash=true;p.double=true;p.cut=false;
    }
    if(p.y<30-this.rise){p.y=30-this.rise;p.vy=Math.max(0,p.vy);}
    p.anim++;
    if(Math.abs(p.vx)>1&&p.ground&&!p.stun&&!p.slide&&!p.dodge){
      p.walk+=Math.abs(p.vx);
      if(p.walk>=22){
        p.walk-=22;
        this.sound('step');
        this.burst(p.x-p.dir*4,p.y-1,'#9a99ad',2,.65);
      }
    }
    const bounds=this.bossEngaged&&this.boss?.hp>0;
    if(!bounds&&!this.inputDelay&&!this.bossDeath&&!this.end&&!p.stun){
      if(p.x<=1&&r.left&&move<0)this.change(r.left,-1);
      if(p.x>=r.w-1&&r.right&&move>0&&(!this.rise||p.y<=(r.rightY??GROUND)+6))this.change(r.right,1);
    }
    const canRight=r.right && p.y<=(r.rightY??GROUND)+6;
    p.x=clamp(p.x,bounds?12:r.left?1:9,r.w-(bounds?12:canRight?1:9));
    if(p.attack && p.attack>=4 && p.attack<=11)this.strike();
    if(p.attack && ++p.attack>20)p.attack=0;
    for(const time of ['jumpBuf','slashBuf','spellBuf','evadeBuf'])if(p[time])p[time]--;
    p.trail=p.trail.filter(t=>--t.life>0);
    if(!this.transition&&!this.end&&!this.bossDeath)this.interact();
  }
  afterimage(action){
    const p=this.p;
    p.trail.push({x:p.x,y:p.y,dir:p.dir,life:11,action});
  }
  strike(){
    const p=this.p;
    const low=p.low, reach=p.attack===4?23:39,top=p.attack<7?(low?32:43):(low?22:33);
    const hit={x:p.x+p.dir*(reach*.5),y:p.y-(low?1:4),w:reach*.5+2,h:top};
    for(const m of [...this.mobs,...this.pots]){
      if(m.active===false||m.hp<=0||p.connected.has(m)||!collide(hit,m))continue;
      p.connected.add(m);
      if(m.active)this.smash(m);
      else this.damage(m,this.atk,p.dir,false,p.y-(low?11:20));
    }
    for(const proj of this.shots){
      if(!proj.good && proj.parry && Math.abs(proj.x-hit.x)<hit.w+4 && Math.abs(proj.y-(hit.y-top/2))<top*.5+3){
        proj.life=0;this.burst(proj.x,proj.y,'#ffe894',10,2);this.sound('pot');
      }
    }
  }
  interact(){
    const r=this.room,p=this.p;
    for(const [x,w] of r.spikes||[]){
      if(p.y>GROUND-7&&p.x>x-1&&p.x<x+w+1)this.hurt(8,p.x-p.dir);
    }
    if(this.end)return;
    this.pickup();
    this.spot=null;
    const nearRest=r.shrine && Math.abs(p.x-r.shrine)<18 && p.ground&&p.y===GROUND;
    if(nearRest){
      this.spot={type:'shrine',x:r.shrine,y:GROUND};
      if((!this.onShrine && !this.shrineUsed) || p.upBuf>0){
        this.rest();p.upBuf=0;
      }
    }
    this.onShrine=!!nearRest;
    for(const link of r.links||[]){
      const [id,x,y,dir,key]=link;
      if(Math.abs(p.x-x)>22 || Math.abs(p.y-y)>10 || !p.ground)continue;
      this.spot={type:'link',x,y,dir,key,id};
      if(p.upBuf && !this.inputDelay && !p.stun){
        if(this.has(key))this.change(id,0);
        else{
          const desc=key==='all'?'尚缺 '+(3-this.sealCount)+' 枚印记':seals[key][0]+'尚未取得';
          this.tip('封印未解',desc,'#ffc18c',115);this.sound('deny');
        }
        p.upBuf=0;
      }
    }
    if(p.upBuf)p.upBuf--;
  }
  projectile(x,y,vx,vy,dmg,color,good=false,size=4,parry=true){
    const s={x,y,vx,vy,dmg,color,good,w:size,h:size*2,life:good?90:190,parry,pierced:new Set(),age:0};
    this.shots.push(s);
    return s;
  }
  spray(m,speed,count,spacing,color=2,spreadDir=null,parry=true){
    const p=this.p;
    const x=m.x+m.dir*8, y=m.y-m.h*.54;
    const angle=spreadDir??Math.atan2((p.y-p.h*.55)-y,p.x-x);
    for(let j=0;j<count;j++){
      const t=angle+(j-(count-1)*.5)*spacing;
      this.projectile(x,y,Math.cos(t)*speed,Math.sin(t)*speed,m.dmg,color,false,m.boss?4:3,parry);
    }
    this.sound('fiend');this.ring(x,y,['#ff704b','#59d8fe','#f887ff','#ffcf79'][color],14);
  }
  updateShots(){
    const p=this.p;
    for(const s of this.shots){
      if(--s.life<1)continue;
      s.age++;
      if(s.good){
        let target=null,near=190;
        for(const m of this.mobs){
          if(m.hp<=0||s.pierced.has(m))continue;
          const dx=m.x-s.x,dy=m.y-m.h*.52-s.y;
          if((dx*s.vx<0&&Math.abs(dx)>8) || Math.abs(dy)> (this.has('star')?115:42))continue;
          const d=Math.hypot(dx,dy);
          if(d<near){near=d;target=m;}
        }
        if(target){
          const dx=target.x-s.x,dy=target.y-target.h*.48-s.y;
          const level=this.has('star');
          const angle=Math.atan2(dy,Math.abs(dx)+.01);
          const max=level?4.25:2.2;
          s.vy=approach(s.vy,clamp(4.4*Math.sin(angle),-max,max),level?.54:.25);
          s.vx=Math.sign(s.vx)*Math.sqrt(Math.max(.8,19.36-s.vy*s.vy));
        }
      }
      s.x+=s.vx;s.y+=s.vy;
      if(s.x<-12||s.x>this.room.w+12||s.y< -this.rise||s.y>GROUND+3){s.life=0;continue;}
      if(s.good){
        for(const m of [...this.mobs,...this.pots]){
          if(s.pierced.has(m)||m.hp<=0||m.active===false)continue;
          if(Math.abs(s.x-m.x)>s.w+m.w||s.y<m.y-m.h-s.w||s.y>m.y+s.w)continue;
          if(m.active)this.smash(m);
          else this.damage(m,s.dmg,Math.sign(s.vx),true,s.y);
          s.pierced.add(m);
          if(!this.has('star')){s.life=0;break;}
        }
      }else if(Math.abs(p.x-s.x)<p.w+s.w&&s.y>p.y-p.h-s.w&&s.y<p.y+s.w){
        this.hurt(s.dmg,s.x);
        this.burst(s.x,s.y,'#fa8644',6,1.3);s.life=0;
      }
    }
    this.shots=this.shots.filter(s=>s.life>0);
    for(const h of this.hazards){
      if(--h.wait>0)continue;
      if(h.wait===0){
        this.sound('slam');this.feedback(2,0);this.burst(h.x,GROUND-3,'#ff9c55',18,3,-.045);
      }
      if(h.wait>=-17 && Math.abs(p.x-h.x)<h.w+p.w-1 && p.y>GROUND-h.h)this.hurt(h.dmg,h.x);
    }
    this.hazards=this.hazards.filter(h=>h.wait>-24);
  }
  setState(m,state,wait){
    m.state=state;m.since=0;m.wait=wait;
  }
  normalBrain(m,dx,dy){
    const p=this.p,ax=Math.abs(dx),ay=Math.abs(dy);
    const face=dx>=0?1:-1;
    m.since++;
    if(m.wait>0)m.wait--;
    if(m.state==='wait'){
      if(ax>165||ay>135)return;
      m.dir=face;
      if(m.kind==='bat')m.y=m.y0+Math.sin(m.anim*.083)*5;
      if(m.wait<=0)this.setState(m,'seek',0);
    }else if(m.kind==='bat'){
      if(m.state==='seek'){
        m.dir=face;
        m.x+=m.dir*.62;
        m.y=approach(m.y,m.y0+Math.sin(m.anim*.082)*8,1.2);
        if(ax<106&&!m.wait)this.setState(m,'wind',13);
      }else if(m.state==='wind'){
        m.y-=.45;
        if(!m.wait){
          const th=Math.atan2(p.y-15-m.y,dx);
          m.vx=Math.cos(th)*2.3;m.vy=Math.sin(th)*2.3;
          this.setState(m,'rush',50);
        }
      }else{
        m.x+=m.vx;m.y+=m.vy;
        if(!m.wait||m.y>149||m.x<14||m.x>this.room.w-14)this.setState(m,'seek',48);
      }
    }else if(m.kind==='guard'){
      if(m.state==='seek'){
        m.dir=face;
        if(ax>25)m.x+=face*.59;
        if(ax<42 && ay<40&&!m.wait)this.setState(m,'wind',25);
      }else if(m.state==='wind'){
        if(!m.wait){
          this.setState(m,'rush',11);this.sound('swipe');
        }
      }else if(m.state==='rush'){
        m.x+=m.dir*(m.wait>6?1.45:.35);
        if((p.x-m.x)*m.dir>-6 && Math.abs(p.x-m.x)<37 && p.y>m.y-25 && p.y-p.h<m.y-10)this.hurt(m.dmg+2,m.x);
        if(!m.wait)this.setState(m,'recover',29);
      }else if(!m.wait)this.setState(m,'seek',6);
    }else if(m.kind==='hound'){
      if(m.state==='seek'){
        m.dir=face;
        m.x+=face*1.08;
        if(ax<=80 && !m.wait)this.setState(m,'wind',18);
      }else if(m.state==='wind'){
        if(!m.wait){this.setState(m,'rush',30);m.vy=-2.5;this.sound('swipe');}
      }else if(m.state==='rush'){
        m.x+=m.dir*3.15;m.y=Math.min(m.y0,m.y+m.vy);m.vy+=.18;
        if(!m.wait){m.y=m.y0;this.setState(m,'recover',38);}
      }else if(!m.wait)this.setState(m,'seek',12);
    }else if(m.kind==='ghost'){
      m.dir=face;
      m.x+=clamp(dx*.022,-.83,.83);
      m.y+=clamp((p.y-m.y-2)*.026,-.63,.63)+.38*Math.sin(m.anim*.07);
    }else if(m.kind==='slime'){
      if(m.state==='seek'){
        m.dir=face;
        if(!m.wait){m.vy=-3.6;this.setState(m,'rush',50);}
      }else{
        m.x+=m.dir*1.25;
        m.vy+=.17;m.y+=m.vy;
        if(m.y>=m.y0){m.y=m.y0;this.setState(m,'seek',45);}
      }
    }else{
      const eye=m.kind==='eye';
      m.dir=face;
      if(eye){
        m.y=m.y0+Math.sin(m.anim*.04)*10;
        m.x+=face*(ax>120?.51:ax<53?-.4:0);
      }
      if(m.state==='seek' && !m.wait && ax<181 && ay<139){
        this.setState(m,'wind',eye?32:40);
      }else if(m.state==='wind'&&!m.wait){
        this.spray(m,eye?1.64:1.82,eye?1:3,.25,eye?0:2);
        this.setState(m,'seek',eye?98:117);
      }
    }
    m.x=clamp(m.x,18,this.room.w-18);
    m.y=clamp(m.y,31-this.rise,GROUND);
  }
  bossBrain(m,dx,dy){
    const p=this.p,ax=Math.abs(dx),face=dx>=0?1:-1;
    const king=m.kind==='king',oracle=m.kind==='oracle',smith=m.kind==='smith',warden=m.kind==='warden';
    const enraged=m.hp<m.max*.45;
    const left=31,right=this.room.w-31;
    m.since++;
    if(!this.bossEngaged&&(ax<163||m.hp<m.max))this.bossEngaged=true;
    if(!this.bossEngaged)return;
    if(m.wait>0)m.wait--;
    if(m.state==='wait'||m.state==='seek'){
      m.dir=face;
      if(oracle){
        m.x=approach(m.x,this.room.w*.5+Math.sin(m.anim*.021)*102,1.16);
        m.y=approach(m.y,100+Math.sin(m.anim*.044)*24,.93);
      }else if(m.since>10 && ax>46){
        m.x+=face*(smith?.54:king?.87:.71);
      }
      if(!m.wait){
        let pattern=oracle?['spread','beam','dives','spread']:smith?['smash','lava','smash','rush']:king?
          (enraged?['rush','lava','fan','smash','blink','beam']:['fan','rush','smash','blink']):['rush','tide','smash','tide'];
        const attack=pattern[m.next++%pattern.length];
        m.aim=p.x;m.startX=m.x;m.startY=m.y;m.action=attack;m.dir=face;
        if(attack==='blink'){
          m.x=clamp(p.x+((p.x<this.room.w/2)?72:-72),left,right);m.dir=m.x>p.x?-1:1;
          this.burst(m.startX,m.y-37,'#db5afb',24,2.1);
          this.burst(m.x,m.y-37,'#db5afb',24,2.1);
          m.action='smash';
        }
        this.setState(m,'wind',(enraged?27:35)+(smith?10:0));
        this.sound('warning');
        if(m.action==='lava'||m.action==='beam'){
          const count=king&&enraged?5:3;
          for(let i=0;i<count;i++){
            const target=clamp(m.aim+(i-Math.floor(count/2))*58,18,this.room.w-18);
            if(this.hazards.some(h=>Math.abs(h.x-target)<12))continue;
            this.hazards.push({x:target,w:11,h:m.action==='beam'?148:65,wait:m.wait+Math.abs(i-Math.floor(count/2))*5,dmg:m.dmg,kind:m.action});
          }
        }
      }
    }else if(m.state==='wind'){
      if(m.wait===0){
        let active=14;
        if(m.action==='rush'||m.action==='dives'){
          active=37;
          m.startX=m.x;m.startY=m.y;
          m.aim=clamp(m.aim+face*46,left,right);
          m.dir=m.aim>m.x?1:-1;
          this.sound('swipe');
        }
        if(m.action==='smash'){
          m.x=clamp(m.x+m.dir*15,left,right);
          this.sound('slam');this.feedback(4,1);this.burst(m.x+m.dir*40,GROUND-10,'#ffa84e',19,2.5,.05);
          if(smith||king){
            for(const dir of [-1,1])this.projectile(m.x+m.dir*24,GROUND-8,dir*2.45,0,m.dmg,0,false,6,false);
          }
        }
        if(m.action==='tide'){
          this.spray(m,1.77,enraged?5:3,.34,1);
        }
        if(m.action==='spread'||m.action==='fan'){
          this.spray(m,king?1.93:1.69,enraged?7:5,king?.3:.37,king?0:2);
          active=28;
        }
        this.setState(m,'act',active);
      }
    }else if(m.state==='act'){
      if(m.action==='smash' && m.wait>4 && (p.x-m.x)*m.dir>0 && Math.abs(p.x-m.x)<76 && p.y>m.y-46)this.hurt(m.dmg+3,m.x);
      if(m.action==='rush'||m.action==='dives'){
        const t=m.since/37;
        m.x=m.startX+(m.aim-m.startX)*Math.min(1,t*1.16);
        m.y=oracle?m.startY+Math.sin(t*Math.PI)*(149-m.startY):GROUND-Math.sin(t*Math.PI)*(warden?11:4);
        if(m.since%3===0)this.burst(m.x,m.y-22,warden?'#67e3ff':'#ff9578',3,1.5);
      }
      if(m.wait===0){
        if(!oracle)m.y=GROUND;
        this.setState(m,'recover',smith?55:oracle?34:enraged?22:38);
      }
    }else if(!m.wait)this.setState(m,'seek',enraged?26:38);
    m.x=clamp(m.x,left,right);
  }
  enemies(){
    const p=this.p;
    for(const m of this.mobs){
      if(m.hp<=0)continue;
      const dx=p.x-m.x,dy=p.y-m.y;
      if(m.flash)m.flash--;
      if(m.showHP)m.showHP--;
      m.anim++;
      if(!m.boss&&Math.abs(dx)>240)continue;
      if(m.stun>0){
        m.stun--;m.x=clamp(m.x+m.vx,16,this.room.w-16);m.vx*=.83;
        if(!m.stun){m.vx=0;m.vy=0;this.setState(m,'seek',16);}
        if(['hound','slime'].includes(m.kind))m.y=approach(m.y,m.y0,3.2);
        continue;
      }
      if(m.boss)this.bossBrain(m,dx,dy);
      else this.normalBrain(m,dx,dy);
      if(collide(p,m,-2,0))this.hurt(m.dmg,m.x);
      if(this.end)break;
    }
    this.mobs=this.mobs.filter(m=>m.hp>0);
  }
  effects(){
    for(const f of this.particles){
      f.x+=f.vx;f.y+=f.vy;f.vx*=.97;f.vy+=f.fall;f.life--;
    }
    for(const f of this.texts){f.y-=.17+Math.max(f.life-30,0)*.041;f.life--;}
    this.particles=this.particles.filter(f=>f.life>0);
    this.texts=this.texts.filter(f=>f.life>0);
    this.rings=this.rings.filter(f=>--f.life>0);
    if(this.tips.length&&--this.tips[0].life<1)this.tips.shift();
    if(this.red)this.red--;
    if(this.blink)this.blink--;
    if(this.fade)this.fade--;
    if(this.banner)this.banner--;
    this.shake=Math.max(0,this.shake*.82-.035);
  }
  camera(){
    const p=this.p;
    this.look=approach(this.look,p.dir*21,.84);
    let target=clamp(p.x-W*.5+this.look,0,this.room.w-W);
    if(this.bossEngaged&&this.boss?.hp>0){
      target=clamp((p.x+this.boss.x)*.5-W*.5,Math.max(0,p.x-W+48),Math.min(p.x-48,this.room.w-W));
      target=clamp(target,0,this.room.w-W);
    }
    this.cam=clamp(this.cam+clamp((target-this.cam)*.12,-5,5),0,this.room.w-W);
    if(Math.abs(target-this.cam)<.085)this.cam=target;
    if(this.rise){
      // 普通跳跃时留出缓动区，登上更高的平台后才将重心上移。
      if(p.ground)this.anchorY=clamp(p.y-122,-this.rise,0);
      const goal=clamp(this.anchorY,p.y-151,p.y-70);
      this.camY=clamp(this.camY+clamp((goal-this.camY)*.17,-6.4,6.4),-this.rise,0);
      this.camY=clamp(this.camY,p.y-172,p.y-42);
      this.camY=clamp(this.camY,-this.rise,0);
    }
  }
  step(keys=NO_INPUT,edges=NO_INPUT){
    if(this.mode!=='play')return;
    this.tick++;
    if(this.transition){
      const t=this.transition;
      if(++t.age===10)this.enter(t.n,t.from);
      if(t.age>=19)this.transition=null;
      this.prev={...keys};return;
    }
    if(this.idle){
      if(this.fade)this.fade--;
      this.p.anim++;
      if(!Object.values(keys).some(Boolean)&&!Object.values(edges).some(Boolean))return;
      this.idle=false;
    }
    this.buffer(keys,edges);
    if(this.freeze){this.freeze--;return;}
    this.effects();
    if(this.end){
      this.end++;
      if(this.end>(this.p.dead?67:75)){
        this.mode=this.p.dead?'dead':'win';
        this.emit('end',this.mode);
      }
      return;
    }
    this.s.frames++;
    this.roomAge++;
    if(this.bossDeath){
      const m=this.boss;
      if(this.bossDeath%7===1){
        const x=m.x+this.rnd()*34-17,y=m.y-this.rnd()*m.h;
        this.burst(x,y,'#ffe4a0',13,2);
        this.ring(x,y,'#ff7951',28,15);
        this.shake=2;
      }
      if(++this.bossDeath>65)this.grantSeal();
      return;
    }
    this.hero(keys);
    if(!this.transition&&!this.end&&!this.bossDeath){
      this.enemies();
      if(!this.end)this.updateShots();
    }
    this.camera();
  }
}
