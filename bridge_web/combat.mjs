// 战斗动作都在 120 Hz 的同一条时间线上执行。轨迹、命中和画面读取同一组挂点。
import { W,H,DT,UNIT,SKILLS,WINCH,BOSS_GUARD,RINGS,MOVES,clamp,mix,smooth,sign,near,phase,centre,rightOrLeft,touches,swept } from './rules.mjs'

const valid = e => e.hp>0 && (!e.boss || e.active)
const floorY = e => e.soldier ? e.floor : (e.base ?? e.floor)-19
const onSide = (e,p,d) => (e.x-p.x)*d
// 停顿用物理步计数。第二剑压下、第三剑上挑，冲击方向跟随出力方向。
const SWORD_HITS = {
  cross:[5,3.6,-.12], rush0:[6,4.3,-.26], diagonal:[8,5.7,.85], lift:[9,6.1,-1],
  duck:[5,3.1,0], level:[5,3.6,-.12], rise:[6,4.6,-.69], fall:[8,5.6,.84],
  pierce:[7,5.2,0], plunge:[9,6.3,1]
}
const pos = (p,a,i) => {
  const sample=clamp(a.t*a.fps,0,a.frames.length-1)
  const lo=a.frames[Math.floor(sample)], hi=a.frames[Math.ceil(sample)]
  return (i%2?p.y:p.x)+mix(lo[i],hi[i],sample%1)*UNIT
}
function bezier(s,a,b,c,d) {
  const r=1-s
  return r*r*r*a+3*s*r*r*b+3*s*s*r*c+s*s*s*d
}

// 以手腕为原点的三阶曲线。先抽回鞭梢、掠过头顶，再把弯折向末端传递。
// 以等弧长分节，尖端和回击过程中每一节都参与实机碰撞。
const THROW = [
  [0,  19,28,  -26,48, -48,35],
  [3,  25,20,  -54,76, -80,46],
  [5, -27,-33,-106,12,-118,58],
  [7, -17,-77,-149,-56,-120,15],
  [8,  81,-85, -10,-133,-88,-76],
  [9,  81,-16, 146,-99,  78,-82],
  [10, 71,12,  132,-40, 180,-20],
  [11, 72,4,   144,-5,  209,0],
  [12, 69,-7,  139,3,   208,0],
  [15, 64,-20, 128,19,  179,9],
  [18, 50,-31,  43,44,  119,19],
  [22, 28,21,   -9,61,   -3,26],
  [26, 19,28,  -26,48,  -48,35]
]
const RETURN = [
  [0,  64,-20,128,19,179,9],
  [3,  42,11, 134,31,179,5],
  [6, -24,-9, 86,42,146,10],
  [8, -71,-20,30,57,75,22],
  [10,-43,22,-84,64,-105,14],
  [12,-6,34, -71,72, -80,42],
  [13,44,16, 115,31, 162,8],
  [15,52,-35,111,-54,146,-41],
  [17,26,-81, 33,-115,-42,-87],
  [20,-30,-76,-76,-42,-93,-24],
  [25,8,23,    -36,72,-75,23],
  [29,19,28,  -26,48,-48,35]
]
function whipCurve(track,t) {
  let i=1
  while (i<track.length-1 && t>track[i][0]) i++
  const a=track[i-1],b=track[i]
  const u=clamp((t-a[0])/(b[0]-a[0]),0,1)
  return a.slice(1).map((v,j)=>mix(v,b[j+1],u))
}
function chain(x,y,dir,coords,base) {
  const [a,b,c,d,e,f]=coords
  const path=[[x,y]],dist=[0]
  for(let i=1;i<=36;i++) {
    const t=i/36
    const nx=x+dir*bezier(t,0,a,c,e)
    const ny=Math.min(base, y+bezier(t,0,b,d,f))
    const last=path[i-1]
    dist.push(dist[i-1]+Math.hypot(nx-last[0],ny-last[1]))
    path.push([nx,ny])
  }
  const links=[path[0]]
  let j=1
  for(let i=1;i<=19;i++){
    const at=dist[36]*i/19
    while(j<36 && dist[j]<at) j++
    const t=(at-dist[j-1])/Math.max(.001,dist[j]-dist[j-1])
    links.push([mix(path[j-1][0],path[j][0],t),mix(path[j-1][1],path[j][1],t)])
  }
  return links
}
export class Combat {
  // 选取同一侧最合适的目标。明确输入方向时，不会因为另一个敌人更近而反向出招。
  target(dir,range,rise,allowBehind=false) {
    const p=this.p
    let best=null,closest=Infinity
    for(const e of this.enemies) {
      const dx=onSide(e,p,dir), dy=centre(e)-(p.y-42)
      if (!valid(e) || (!allowBehind && dx< -14) || Math.abs(dy)>rise ||
        e.x<this.camera-28 || e.x>this.camera+W+28 || e.x>this.rightLimit) continue
      const d=Math.hypot(dx,dy)
      const score=d+(dx< -14?180:0)
      if(d<range && score<closest) { best=e;closest=score }
    }
    return best
  }
  get rings() {
    return this.data.skills.spider ? RINGS[this.id]||[] : []
  }
  hookTarget(axis=0,up=false) {
    const p=this.p, dir=axis||p.face
    let foe=this.target(dir,376,220,!axis)
    // 正贴着重甲敌人时已不需要借力接近，优先把它身后的轻敌拉过来。
    if (foe?.soldier && Math.abs(foe.x-p.x)<83) {
      const light=this.enemies.filter(e=>valid(e) && !e.soldier && onSide(e,p,dir)>0 &&
        e.x<this.rightLimit && Math.hypot(e.x-p.x,centre(e)-p.y+42)<349)
      if (light.length) foe=light.sort((a,b)=>Math.abs(a.x-p.x)-Math.abs(b.x-p.x))[0]
    }
    const options=this.rings.filter(([x,y]) =>
      (x-p.x)*dir>10 && x<=this.rightLimit && y<p.y-73 && Math.abs(x-p.x)<287 &&
      Math.hypot(x-p.x,y-p.y+62)<391)
    const ring=options.sort((a,b)=>Math.abs(a[0]-p.x)-Math.abs(b[0]-p.x))[0]
    if (ring && (up || !foe || onSide(foe,p,dir)<-16)) return {kind:'swing',ring,x:ring[0],y:ring[1]}
    if (!foe) return null
    return {kind:foe.soldier?'grip':'tether',enemy:foe,x:foe.x,y:centre(foe)}
  }
  // 瞄准标识和按下瞬间共用同一套优先级。
  holdTarget(e,tx,ty,duration,mode) {
    e.pull={x:e.x,y:e.y,tx:clamp(tx,20,this.room.w-20),ty,age:0,duration,mode}
    e.base=null
    e.vx=e.vy=0
    phase(e,'pulled')
  }
  toss(e,vy,vx,ground) {
    e.pull=null
    if (e.state!=='toss') e.flight=0
    phase(e,'toss')
    e.vx=vx
    e.vy=vy
    if (!e.soldier) e.base=ground??this.surface(e.x,this.p.y)
  }
  // 人形敌人按脚底定位，飞敌按身体中心定位。两者采用同样的抛物线和落地时机。
  displaced(e,dt) {
    if (e.state==='pulled') {
      const t=e.pull, v=clamp((t.age+=dt)/t.duration,0,1)
      e.x=mix(t.x,t.tx,smooth(v))
      e.y=mix(t.y,t.ty,smooth(v))-Math.sin(Math.PI*v)*20
      if (v>=1) {
        this.toss(e,t.mode==='hook'?-82:-22,0,this.surface(e.x,this.p.y))
        e.web=Math.max(e.web,1.28)
      }
      return true
    }
    if (e.state!=='toss') return false
    e.flight+=dt
    e.x=clamp(e.x+e.vx*dt,23,this.room.w-23)
    e.vy+=dt*1100
    e.y+=e.vy*dt
    const limit=e.soldier?107:41
    if (e.y<limit) { e.y=limit;e.vy=Math.max(0,e.vy) }
    if(e.vy>=0 && e.y>=floorY(e)) {
      e.y=floorY(e)
      if(e.soldier) {
        e.active=true
        e.poise=0
        e.landing=true
        phase(e,'hurt')
      } else phase(e,'down')
      if(e.vy>315) {
        this.particles(e.x,e.soldier?e.y:e.y+18,'#d3b8a1',7,110)
        this.sound('land')
      }
      e.vx=e.vy=0
    }
    return true
  }
  hit(e,damage,poise,kind,dir=1,contact=null) {
    if (!valid(e)) return false
    const p=this.p
    const shadow=kind==='mist', cord=kind==='hook'
    const whip=['lash','tip','reel'].includes(kind)
    const launched=e.state==='toss'
    const burst=!shadow&&!cord && e.mark>0
    const web=e.web>0 && ['lift','pierce','reel','tip'].includes(kind)
    const stagger=e.state==='hurt'
    const behind=e.boss && (p.x-e.x)*e.face<-16
    // 鞭梢恰好抽到蓄力中的重甲时可以绕过正面格挡，贴身用鞭身则不能。
    const bypass=kind==='tip' && e.boss && e.state==='wind'
    const guarded=e.boss && !shadow && !cord && !burst && !web && !behind && !bypass &&
      ['alert','wind','strike'].includes(e.state)
    const sword=SWORD_HITS[kind]
    const strong=['tip','diagonal','lift','reel','pierce','plunge','fall'].includes(kind)
    const bonus=burst || web || behind || stagger || kind==='tip'
    const points=Math.round(damage*(burst?1.65:web?1.32:1)*(guarded?.24:stagger?1.24:behind?1.18:1))
    e.hp=Math.max(0,e.hp-points)
    e.flash=.088
    const label=guarded?'格挡 ':burst?'穿影 ':web?'裂丝 ':bypass?'绕甲 ':kind==='tip'?'鞭梢 ':behind?'背击 ':kind==='reel'?'回扫 ':''
    if (points) this.num(e.x+dir*5,centre(e)-e.height*.55,label+points,
      guarded?'blue':burst?'violet':bonus?'gold':'light',bonus)
    const color=shadow||burst?'#dba7ff':cord||web?'#81ffe2':whip?'#ffba56':'#b4efff'
    if (shadow) e.mark=1.12
    if (burst) {
      e.mark=0
      p.bat=Math.max(0,p.bat-.88)
      this.sound('echo')
    }
    if(web) e.web=0
    const [hx,hy]=contact||[e.x,centre(e)]
    this.particles(hx,hy,color,shadow||cord||sword?6:strong?16:9,strong?255:159,dir)
    this.pulse(hx,hy,color,strong?56:33)
    if (!shadow && !cord) {
      const stop=guarded?.016:sword?sword[0]*DT:kind==='tip'?.059:kind==='reel'?.073:whip?.016:.032
      this.freeze=Math.max(this.freeze,stop)
      this.kick(dir,guarded?1.6:sword?sword[1]:strong?5.3:whip?1.2:2.4,sword?.[2]||0)
      this.sound(guarded?'block':whip?'whipHit':e.soldier?'strike':'cut')
      if(sword && !guarded) this.sound(strong?'cleaveHit':'edgeHit')
      const life=sword && !guarded ? .174 : .145
      this.strikes.push({x:hx,y:hy,color,dir,kind,t:life,max:life,big:strong||bonus,guarded,angle:sword?.[2]})
    }
    if (!e.hp) {
      phase(e,'dead')
      e.pull=null
      this.particles(e.x,centre(e),color,e.boss?55:17,220)
      this.reward(e)
      return true
    }
    if (shadow || cord) return true
    if (kind==='reel') p.relay=.72
    // 挑起后再按攻击会自动追到空中。重甲首领不失重，改为削韧和打断。
    if (kind==='lift' && !e.boss && (!e.soldier || e.state!=='strike')) {
      this.toss(e,-500,dir*29,this.surface(e.x,p.y))
      e.web=0
      p.pursuit=.59;p.launch=e
      this.sound('launch')
      this.sweepLight(e.x,centre(e),'rise',dir)
      return true
    }
    if (!e.boss && (launched || !e.soldier) && ['rise','level','fall','plunge'].includes(kind)) {
      const down=kind==='fall'||kind==='plunge'
      this.toss(e,down?772:kind==='rise'?-235:-130,dir*(down?47:18),e.base??e.floor)
      if (!down && p.airborneHits<2) {
        p.vy=Math.min(p.vy,-109)
        p.airborneHits++
      }
      return true
    }
    if (e.soldier) {
      const limit=e.boss?BOSS_GUARD:42
      if (!stagger) e.poise=Math.min(limit,e.poise+poise*(guarded?.72:burst||web?1.7:1))
      if (e.poise>=limit && !stagger && e.state!=='strike' && !launched) {
        e.landing=false
        phase(e,'hurt')
        e.poise=0
        e.y=e.floor
        this.num(e.x,centre(e)-e.height*.75-19,'破势','gold',true)
        this.sound('break')
        this.kick(dir,5.6)
      }
      e.recoil=(e.boss?16:kind==='reel'?238:68)*dir
    } else if (kind==='reel') {
      this.toss(e,-230,dir*122,this.surface(e.x,p.y))
    } else if (!['down','pulled','toss'].includes(e.state)) {
      this.toss(e,kind==='tip'?94:-28,dir*12,this.surface(e.x,p.y))
    }
    return true
  }
  kick(dir,power,vert=0) {
    if(!this.impact || this.impact.force*this.impact.life/.145<=power)
      this.impact={dx:dir*(1-.6*Math.abs(vert)),dy:vert||-.18,force:power,life:.145}
  }
  sweepLight(x,y,kind,dir) {
    this.wakes.push({x,y,dir,kind,t:.25,max:.25})
  }
  arm(move,extra={}) {
    const p=this.p
    const name=(this.data.weapon?'w_':'s_')+move
    const [first,last,next,fps,damage,poise]=MOVES[name]
    const step=!this.data.weapon && extra.step && ['cross','diagonal','lift'].includes(move)
    const anim=extra.anim || name+(step?'_step':'')
    const side=rightOrLeft(p.face)
    let frames=this.clips[anim+side]
    if(extra.entry) {
      const entry=this.clips[extra.entry+side]
      frames=entry.concat(frames.slice(entry.length))
    }
    p.attack={name,frames,move,t:0,frame:0,first,last,next,fps,damage,poise,whip:!!this.data.weapon,
      hit:new Set(),line:null,air:!p.ground,...extra}
    p.chain=next/fps+.36
    this.pending.attack=0
    if (move==='plunge') {p.vy=-80;p.chase=0;this.sound('dive')}
    else if (move==='reel') this.sound('reel')
    else if (this.data.weapon) this.sound('unfold')
    else this.sound(move==='lift'||move==='rise'&&!p.chase?'upper':move==='pierce'?'thrust':
      move==='diagonal'||move==='fall'||move==='rise'?'cleave':'drawEdge')
  }
  beginAttack(axis,k) {
    const p=this.p
    const previous=p.attack,oldFace=p.face
    const pursuit=p.pursuit>0 && p.launch?.hp>0 && p.launch.state==='toss' && Math.abs(p.x-p.launch.x)<153
    const turn=p.riposte>0 && p.follow?.hp>0 && Math.abs(p.follow.x-p.x)<286
    if (turn) p.face=sign(p.follow.x-p.x,p.face)
    else if (axis) p.face=axis
    else if (this.id==='tower' && !this.data.bridge && near(p,...WINCH,81)) p.face=sign(WINCH[0]-p.x,p.face)
    if (this.data.weapon) {
      const aim=this.target(p.face,290,159)
      const low=p.ground && p.low
      const move=low?'low':p.ground?'cast':'air'
      const dy=aim?centre(aim)-p.y:0
      const aimed=low?-19:aim?clamp(dy,-148,move==='air'?126:-19):move==='air'?30:-42
      // 化蝠后用剑贴身回刺，用鞭借惯性反抽。脚下没有连续地面时不自动退进深坑。
      const counter=turn && move==='cast' && p.follow.mark>0
      const retreat=counter?clamp(183-Math.abs(p.follow.x-p.x),0,129):0
      this.arm(move,{aimed,links:null,caught:[],shift:-retreat})
      if (!p.ground && p.airborneHits<1) {p.vy=Math.min(p.vy,0);p.airborneHits++}
      p.combo=0;p.riposte=0
      return
    }
    const relay=p.relay>0 && p.ground && !p.low && !turn && this.target(p.face,189,101)
    let move=''
    if(p.ground && pursuit && !p.low) {
      p.face=sign(p.launch.x-p.x,p.face)
      p.vy=-485;p.jumpReleased=true;p.ground=false;p.coyote=0;p.chase=.285
      p.pursuit=0
      this.particles(p.x,p.y,'#b8eafa',9,115)
      move='rise'
    } else if(!p.ground) {
      if (k.crouch) move='plunge'
      else if(p.chase>0 || p.airborneHits===1) move='level'
      else if(p.airborneHits>=2) move='fall'
      else move=p.vy< -145?'rise':p.vy>178?'fall':'level'
    } else if(p.low) move='duck'
    else if(k.up || relay) move='lift'
    else if(turn) move='pierce'
    else move=[p.face*p.vx>224?'rush0':'cross','diagonal','lift'][p.chain>0?p.combo:0]
    p.combo=['cross','rush0','pierce'].includes(move)?1:move==='diagonal'?2:0
    if (move==='lift') p.pursuit=0
    const shift=turn && move==='pierce'?clamp(Math.abs(p.x-p.follow.x)-54,0,139):
      relay && move==='lift'?clamp(onSide(relay,p,p.face)-51,0,110):0
    p.riposte=0;p.relay=0
    const linked=previous && previous.frame<=previous.next+2
    const turnBack=linked && oldFace!==p.face
    const across=linked && (previous.move==='cross' || previous.move==='rush0')
    const low=linked && previous.move==='diagonal'
    let entry=null,anim=null
    if (move==='diagonal') {
      if (!across) entry='s_raise'
      else if (turnBack) entry='s_turn2'
    } else if (move==='lift') {
      if (!low) anim='s_open'
      else if (turnBack) entry='s_turn3'
    } else if (move==='rise' && p.chase>0) anim='s_chase'
    this.arm(move,{step:axis===p.face || shift>0,shift,anim,entry})
  }
  // 同一剑的刃面、护手到剑锋，以及相邻时刻扫过的扇面只结算一次。
  swing(dt,k) {
    const p=this.p, a=p.attack
    a.t+=dt
    // 同一物理步仅读取一次动作帧，鞭节仍按连续时间求解。
    let f=a.t*a.fps+(a.whip?0:1e-7)
    if (a.move==='plunge' && !a.landed) {
      // 远处保持俯冲，离平台两帧时开始递膝、展腕，避免剑锋插进地面。
      const gap=a.floorY-p.y
      f=f<7 || gap>30 ? Math.min(f,11) : gap>15?12:gap>7?13:14
    }
    a.frame=f
    if (f>=a.frames.length) {p.attack=null;return}
    if(a.whip) { this.lash(a,f,k);return }
    if (f<a.first-2 || f>=a.last+1) {a.edge=null;return}
    // 动作以整帧烘焙。用当前显示的握点和剑尖，物理步间的位移由扫掠补齐。
    const pose=a.frames[Math.floor(f)]
    const gx=p.x+pose[8]*UNIT,gy=p.y+pose[9]*UNIT
    const fx=p.x+pose[10]*UNIT,fy=p.y+pose[11]*UNIT
    const dx=fx-gx,dy=fy-gy,len=Math.max(1,Math.hypot(dx,dy))
    const extension=a.move==='pierce'?22:Math.min(12,len*.31)
    const tx=fx+dx/len*extension,ty=Math.min(p.ground?p.y+1:H+50,fy+dy/len*extension)
    const line=[gx,gy,tx,ty]
    const active=f>=a.first
    if(a.line && f>=a.first-1) {
      const travel=Math.hypot(tx-a.line[2],ty-a.line[3])
      const life=a.move==='diagonal'||a.move==='lift'||a.move==='plunge'?.133:.101
      if(travel>.25)
        this.trails.push({a:a.line,b:line,t:life,max:life,move:a.move,frame:Math.floor(f)})
      if(active && a.move==='pierce' && !a.thrust) {
        this.sweepLight(p.x,gy,'pierce',p.face)
        a.thrust=true
      }
    }
    a.edge=active?[gx,gy,fx,fy,tx,ty]:null
    if (active) {
      for (const e of this.enemies) {
        if (!valid(e) || a.hit.has(e)) continue
        const airborne=a.air && e.state==='toss'
        const hit=swept(line,a.line,e.x,centre(e),e.radius+(airborne?14:6),e.height*.5+(airborne?18:8))
        if (hit) {
          a.hit.add(e)
          const vx=tx-gx,vy=ty-gy
          const contact=clamp(((e.x-gx)*vx+(centre(e)-gy)*vy)/Math.max(1,vx*vx+vy*vy),0,1)
          this.hit(e,a.damage,a.poise,a.move,p.face,[gx+vx*contact,gy+vy*contact])
        } else this.cutSilk(e,line)
      }
      this.checkRope(line,a.line)
    }
    a.line=line
  }
  checkRope(line,prev) {
    if (this.id==='tower' && !this.data.bridge && swept(line,prev,WINCH[0],WINCH[1]-53,13,44)) this.bridgeDown()
  }
  cutSilk(e,line) {
    if(e.kind==='spider' && ['aim','strike','idle'].includes(e.state) &&
       touches(...line,e.x,e.y/2,2,e.y/2)) {
      this.toss(e,168,0,e.floor)
      this.particles(e.x,line[1],'#dafffd')
    }
  }
  plunge() {
    const p=this.p,a=p.attack
    a.t=15/a.fps;a.air=false;a.landed=true
    this.kick(1,6.1,1)
    this.sweepLight(p.x,p.y,'plunge',p.face)
    this.sound('crash')
    this.particles(p.x,p.y,'#b0e6ff',21,196)
    for (const e of this.enemies) {
      if (valid(e) && !a.hit.has(e) && Math.abs(centre(e)-p.y)<=92 && Math.abs(e.x-p.x)<98) {
        a.hit.add(e)
        this.hit(e,28,39,'plunge',sign(e.x-p.x,p.face))
      }
    }
  }
  lash(a,f,k) {
    const p=this.p, dir=p.face, reel=a.move==='reel', low=a.move==='low', air=a.move==='air'
    const prev=a.links
    const tx=pos(p,a,10),ty=pos(p,a,11)
    const frame=f*(low?26/22:air?26/23:1)
    const shape=whipCurve(reel?RETURN:THROW,frame)
    if (!reel) {
      const lift=(a.aimed-(ty-p.y))*smooth((frame-6)/4)*(1-smooth((frame-15)/8))
      shape[1]+=lift*.25;shape[3]+=lift*.69;shape[5]+=lift
      if(low) {shape[1]*=.45;shape[3]*=.45;shape[5]*=.45}
      if(frame>9 && frame<17) {
        const ratio=clamp(1-Math.abs(a.aimed+40)/510,.78,1)
        shape[4]*=mix(1,ratio,smooth((frame-9)/2)*(1-smooth((frame-14)/3)))
      }
    }
    a.links=chain(tx,ty,dir,shape,p.ground?p.y-3:H)
    const tip=a.links[19]
    if (!a.cracked && frame>=(reel?13:10.7)) {
      a.cracked=true
      this.sound(reel?'sweep':'snap')
      if (!reel) this.pulse(tip[0],tip[1],'#ffcd71',31)
    }
    if (reel || frame>=8) {
      if (prev && f>=a.first && f<a.last+1) {
        this.streaks.push({points:a.links,t:.116,max:.116,reel})
      }
    }
    // 收鞭可以主动打断。拖拽和伤害都沿当前链条移动，回扫不重复计算抽击。
    if (reel && !a.yanked && f>=2) {
      a.yanked=true
      const group=a.caught.filter(e=>valid(e) && !e.soldier)
      if(group.length) p.relay=.72
      group.forEach((e,index)=>{
        this.holdTarget(e,p.x+dir*(62+index*15),p.y-43,.148,'reel')
        e.web=1.55
      })
    }
    if (f>=a.first && f<a.last+1) {
      for(const e of this.enemies) {
        if(!valid(e) || a.hit.has(e)) continue
        let contact=0
        for(let i=19;i>=1;i--) {
          const line=[...a.links[i-1],...a.links[i]]
          const last=prev?[...prev[i-1],...prev[i]]:null
          if (swept(line,last,e.x,centre(e),e.radius+4,e.height*.5+5)) {contact=i;break}
        }
        if (contact) {
          a.hit.add(e)
          const sweet=!reel && contact>=14 && onSide(e,p,dir)>135
          const close=!reel && onSide(e,p,dir)<67
          const force=sweet?38:close?9:a.damage
          this.hit(e,force,sweet?49:a.poise,reel?'reel':sweet?'tip':'lash',dir)
          if (!reel && !e.soldier && e.hp>0) a.caught.push(e)
        } else this.cutSilk(e,[tx,ty,...tip])
      }
      for(let i=1;i<a.links.length;i++) this.checkRope([...a.links[i-1],...a.links[i]],null)
    }
    // 当次按住才卷回，连点的下一次按键不被当作长按。
    if (!k.attackHold) a.released=true
    if (!reel && !air && !low && f>=14.5 && !a.released) {
      for (const e of this.enemies) {
        if (!valid(e) || e.soldier || a.caught.includes(e)) continue
        const dx=onSide(e,p,dir),dy=centre(e)-p.y
        if (dx>5 && dx<237 && dy>-143 && dy<20) {
          a.caught.push(e)
          e.web=1.5
        }
      }
      this.arm('reel',{caught:a.caught,links:a.links,aimed:-40})
    }
  }
  hangingWhip() {
    const p=this.p
    if(p.attack?.links) return p.attack.links
    if(!this.data.weapon || p.action || this.hp<=0) return null
    const f=this.heroPose()
    if (f.length<12) return null
    const x=p.x+f[10]*UNIT,y=p.y+f[11]*UNIT
    const speed=clamp(Math.abs(p.vx)/240,0,1)
    const sway=Math.sin(this.time*4)*4
    const bent=[19-21*speed,28,-26-43*speed,48+sway,-48-44*speed,35+sway]
    if(!p.ground) {
      bent[5]-=clamp(p.vy*.085,-25,61)
      bent[3]-=clamp(p.vy*.066,-20,41)
    }
    return chain(x,y,p.face,bent,p.ground?p.y-2:H)
  }
  // 化蝠和蛛丝占用实际的身体动作。收势时先兑现预输入，再交还方向控制。
  cast(type,k) {
    const p=this.p,info=SKILLS[type]
    if(!this.data.skills[type]) {
      this.teach(type,'尚未学会'+info.name,'反复击败'+info.foe+'，第 5 次必学。','hint',2.25)
      return
    }
    if(p[type]>.001) return
    const dir=k.axis || p.face
    let action
    if(type==='bat') {
      const aim=this.target(dir,245,100,false)
      const up=k.up?-1:k.crouch&&!p.ground?1:0
      const reach=aim&&!up?clamp(onSide(aim,p,dir)+57,95,276):up?165:225
      const tx=this.limitX(p.x+dir*reach,p.y)
      const ty=clamp(p.y+up*117,86,Math.max(490,p.y))
      const arc=aim && !up && !aim.soldier ? clamp(p.y-40-centre(aim),11,86) : 11
      action={kind:'mist',age:0,dir,ox:p.x,oy:p.y,tx,ty,arc,hits:new Set()}
      p.face=dir
      p.iframe=Math.max(p.iframe,.31)
      p.bat=SKILLS.bat.cd
      this.pulse(p.x,p.y-40,'#a85bed',93)
      this.particles(p.x,p.y-40,'#cc92fe',12,166,-dir)
      this.sound('veil')
    } else {
      const target=this.hookTarget(k.axis,k.up)
      if (!target) {
        this.teach('need','蛛丝需要落点','靠近敌人施放，或朝吊环按住上方向再出招。','hint',1.8)
        this.sound('dry')
        return
      }
      p.face=sign(target.x-p.x,dir)
      action={...target,age:0,dir:p.face,ox:p.x,oy:p.y}
      p.spider=target.ring ? .85 : SKILLS.spider.cd
      p.silkTime=p.spider
      this.sound('cast')
    }
    p.action=action
    p.attack=null;p.low=false;p.chain=0;p.chase=0;p.pursuit=0;p.riposte=0
    p.vx=0;p.vy=0
    p.ground=false;p.coyote=0;p.momentum=0
    this.pending.jump=0
  }
  limitX(x,y) {
    x=clamp(x,this.locked?24:14,this.rightLimit)
    if (this.id==='nest' && y>417.01) x=clamp(x,403,779)
    // 判断当前身处哪段桥洞，再限制目标坐标。远距位移不能跨过检测区跳到墙内。
    if (this.id==='span' && y>376.01) {
      const from=this.p.x
      if (from>958 && from<1540) x=clamp(x,1011,1479)
      else if(from>530 && from<658) x=clamp(x,537,651)
      else if(from>1830 && from<1960) x=clamp(x,1837,1953)
    }
    return x
  }
  releaseAction(a) {
    const p=this.p
    p.action=null
    p.afterglow=.13
    if (a.kind==='mist') {
      p.vx=0;p.vy=0;p.land=.10
      const behind=Array.from(a.hits).reverse().find(e=>valid(e)&&onSide(e,p,a.dir)<0)
      if (behind) {
        p.face=-a.dir
        p.follow=behind
        p.riposte=.52
        if (centre(behind)<p.y-93) {
          this.toss(behind,108,0,this.surface(behind.x,p.y))
          p.launch=behind;p.pursuit=.47
        }
      }
      this.particles(p.x,p.y-40,'#cf8aff',17,143,a.dir)
      this.pulse(p.x,p.y-44,'#cdb7ff',75)
      this.sound('form')
    } else if(a.kind==='grip') {
      p.vx=0
      p.vy=0
      p.face=sign(a.enemy.x-p.x,p.face)
      p.follow=a.enemy;p.riposte=.4
      p.iframe=Math.max(p.iframe,.09)
    }
    if (a.kind!=='swing') {
      // 高速位移跨断桥只落到实际存在的平台，严禁在空中凭空站稳。
      const on=this.floor.find(f=>p.x>=f[0]-5 && p.x<=f[1]+5 && Math.abs(p.y-f[2])<=3)
      if (on) {
        p.ground=true;p.y=on[2];p.on=on;p.coyote=.09;p.airborneHits=0
      }
    }
  }
  mist(a,dt) {
    const p=this.p, t=a.age, prevX=p.x,prevY=p.y
    const u=clamp((t-.025)/.19,0,1)
    const s=.3*u+.7*smooth(u)
    p.x=this.limitX(mix(a.ox,a.tx,s),p.y)
    p.y=a.landed??Math.max(80,mix(a.oy,a.ty,s)-Math.sin(u*Math.PI)*a.arc)
    if(!a.landed && a.ty>a.oy) {
      for(const [l,r,y] of this.floor)
        if (p.x>=l && p.x<=r && prevY<=y && p.y>=y) a.landed=p.y=y
    }
    a.u=u
    if (u>0 && u<1) {
      for(const e of this.enemies) {
        if(!valid(e)||a.hits.has(e)) continue
        if(touches(prevX,prevY-40,p.x,p.y-40,e.x,centre(e),e.radius+10,e.height/2+34)) {
          a.hits.add(e)
          this.hit(e,10,0,'mist',a.dir)
        }
      }
    }
    if(t>=.273) this.releaseAction(a)
  }
  // 计算吊环约束。先收紧垂绳，以切向速度入摆，松开时保留速度和方向。
  swingOnRing(a,dt,k) {
    const p=this.p, elapsed=a.age-.102
    if (!a.rope) {
      this.tips.add('swung')
      const dx=a.ox-a.x, dy=Math.max(1,a.oy-a.y-67)
      const r=Math.hypot(dx,dy)
      const floor=this.surface(a.x,a.oy)
      const length=clamp(Math.min(r,floor-a.y-118),74,235)
      a.rope={r,length,angle:Math.atan2(dx,dy),speed:a.dir*(2.65+.37*Math.abs(dx/r))}
      a.startAngle=a.rope.angle
    }
    const b=a.rope
    const arc=clamp(elapsed/.126,0,1)
    const radius=mix(b.r,b.length,smooth(arc))
    b.speed+=(-1230/radius*Math.sin(b.angle)+1.38*(k.axis||0))*dt
    b.speed*=1-.09*dt
    b.angle+=b.speed*dt*(.25+.75*smooth(arc))
    p.x=this.limitX(a.x+radius*Math.sin(b.angle),p.y)
    p.y=clamp(a.y+67+radius*Math.cos(b.angle),81,Math.min(495,Math.max(a.oy,a.y+120)))
    a.u=clamp((b.angle-a.startAngle)*a.dir/(Math.abs(a.startAngle)+.81),0,1)
    const jump=this.pending.jump>0
    if (elapsed>.085 && (jump || this.pending.attack>0 || b.angle*a.dir>.84 || elapsed>.79)) {
      p.vx=clamp(b.speed*radius*Math.cos(b.angle),-490,490)
      p.vy=clamp(-Math.abs(b.speed*radius*Math.sin(b.angle))*.55-(jump?215:28),-490,-96)
      p.jumpReleased=true
      p.momentum=.27
      this.pending.jump=0
      this.sound('release')
      this.releaseAction(a)
    }
  }
  driveAction(dt,k) {
    const p=this.p, a=p.action
    a.age+=dt
    if (a.kind==='mist') {this.mist(a,dt);return}
    const e=a.enemy
    if (e && !valid(e)) {this.releaseAction(a);return}
    if (e) {a.x=e.x;a.y=centre(e)}
    a.extend=clamp(a.age/.102,0,1)
    if(a.extend<1) return
    if(!a.linked) {
      a.linked=true
      this.pulse(a.x,a.y,'#77ffdc',44)
      this.sound('link')
      if (a.kind==='tether') {
        this.hit(e,7,0,'hook',a.dir)
        if(!e.hp) {this.releaseAction(a);return}
        e.web=1.85
        this.holdTarget(e,p.x+a.dir*54,p.y-49,.172,'hook')
      } else if (a.kind==='grip') {
        e.web=1.58
        p.iframe=Math.max(.13,p.iframe)
      }
    }
    if(a.kind==='swing') {this.swingOnRing(a,dt,k);return}
    const u=a.u=clamp((a.age-.102)/(a.kind==='grip'?.211:.184),0,1)
    if (a.kind==='grip') {
      const edge=e.boss?61:49
      const tx=e.x-a.dir*edge
      const destY=e.boss?e.floor:e.y
      p.x=this.limitX(mix(a.ox,tx,smooth(u)),p.y)
      p.y=clamp(mix(a.oy,destY,smooth(u))-Math.sin(Math.PI*u)*51,81,H-25)
      if(Math.floor(a.age*120)%4===0) this.ghosts.push({x:p.x,y:p.y,frame:this.heroPose(),t:.128,max:.128})
    }
    if(u>=1) this.releaseAction(a)
  }
  skillPose(a,get) {
    if(a.kind==='mist') return get('mist',a.age*70)
    if(a.age<.102) return get('thread',a.age*72)
    if(a.kind==='swing') return get('swing',(a.u||0)*29)
    if(a.kind==='grip') return get('grip',(a.u||0)*18)
    return get('thread',7+(a.u||0)*15)
  }
}
