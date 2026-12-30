import { W,H,DT,UNIT,SKILLS,PITY,CHANCE,WEAPONS,ROOMS,DOOR,WINCH,WHIP,DEW,START,clamp,mix,smooth,sign,TAU,approach,near,fresh,restore,traveller,foe,phase,centre,rightOrLeft } from './rules.mjs'
import { Combat } from './combat.mjs'

export class Journey extends Combat {
  constructor(clips, data = null, {save=()=>{}, sound=()=>{}, random=Math.random,trial=false}={}) {
    super()
    this.trial=trial
    this.clips=clips
    this.data=restore(data) || fresh()
    this.save=()=>{ if(!this.trial) save(this.data) }
    this.sound=sound
    this.roll=random
    this.mode='play'
    this.time=0
    this.hp=this.max
    this.tips=new Set()
    if(trial) this.resetTrial(false)
    else this.loadAnchor()
  }
  resetTrial(boss=this.duel) {
    if(!this.trial) return
    this.duel=boss
    this.mode='play'
    this.data.whip=true
    this.data.bridge=true
    this.data.won=false
    this.data.skills={bat:true,spider:true}
    this.hp=this.max
    this.enter('post',boss?305:222,413,1,false)
    this.waiting=true
    this.intro=0
    this.fade=.11
    if (boss) {
      this.boss.x=614
      this.boss.active=true
      phase(this.boss,'alert')
    } else {
      this.enemies=[foe('guard',285,413),foe('bat',400,413),foe('spider',449,413)]
      this.enemies[1].delay=1.16
      this.enemies[2].delay=1.46
    }
  }
  get max() { return this.data.dew ? 125 : 100 }
  get boss() { return this.enemies.find(e=>e.boss && e.hp>0) }
  get locked() { return this.id==='post' && !!this.boss?.active }
  get rightLimit() { return this.id==='tower' && !this.data.bridge ? 1424 : this.room.w-14 }
  loadAnchor() {
    this.mode='play'
    this.hp=this.max
    this.enter(...START[this.data.anchor],1,false)
  }
  enter(id,x,y,face=1,persist=true) {
    const before=this.p
    this.id=id
    this.room=ROOMS[id]
    this.p=traveller(x,y,face)
    if (persist && before) {
      this.p.bat=before.bat
      this.p.spider=before.spider
    }
    this.floor=this.room.floor.slice()
    if (id==='tower' && this.data.bridge) this.floor.push([1440,1660,434,'planks'])
    this.enemies=this.room.enemies.map(a=>foe(...a))
    if (id==='post' && !this.data.won) this.enemies.push(foe('boss',710,413))
    this.projectiles=[]
    this.sparks=[]
    this.numbers=[]
    this.trails=[]
    this.streaks=[]
    this.strikes=[]
    this.wakes=[]
    this.impact=null
    this.clearTime=0
    this.aimUp=false
    this.axis=0
    this.flashes=[]
    this.ghosts=[]
    this.notices=[]
    this.pending={}
    this.shake=0
    this.red=0
    this.freeze=0
    this.opening=0
    this.intro=2.05
    this.fade=.22
    this.camera=clamp(x-W/2,0,this.room.w-W)
    this.look=0
    this.rag=[]
    this.lastExit=.22
    this.deathTime=0
    this.victoryTime=0
    if (!this.data.visits.includes(id)) this.data.visits.push(id)
    if (persist) {
      this.data.anchor=id==='tower' && x>1660?'gate':id
      this.save()
    }
    this.cloth(0)
  }
  exit(dir) {
    if (this.trial) return
    const to=dir>0?this.room.right:this.room.left
    if (!to || this.locked || this.lastExit>0) return
    let x=dir>0?38:ROOMS[to].w-38
    let y=ROOMS[to].floor.find(a=>x>=a[0] && x<=a[1])[2]
    if (this.id==='nest') [x,y]=DOOR
    if (to==='post' && !this.data.won) this.hp=this.max
    this.enter(to,x,y,dir)
  }
  notice(title,detail='',tone='gold',duration=2.9) {
    const old=this.notices.at(-1)
    if (old?.title===title) { old.left=duration; old.detail=detail; return }
    this.notices.push({title,detail,tone,left:duration,duration})
  }
  teach(topic,...msg) {
    if (this.tips.has(topic)) return
    this.tips.add(topic)
    this.notice(...msg)
  }
  num(x,y,text,tone='light',big=false) {
    // 快速连中时错开上一个数字，避免同一点重叠。
    for(const n of this.numbers) {
      if(Math.abs(x-n.x)<45 && Math.abs(y-n.y)<17) n.y=y-18
    }
    this.numbers.push({x,y,text,tone,big,t:.64,max:.64})
  }
  particles(x,y,color,count=8,speed=136,dir=0) {
    for (let i=0;i<count;i++) {
      const a=Math.random()*TAU, v=(.32+Math.random()*.68)*speed, life=.18+Math.random()*.3
      this.sparks.push({x,y,vx:Math.cos(a)*v+dir*speed*.35,vy:Math.sin(a)*v-52,
        color,t:life,max:life,size:1+Math.random()*2})
    }
  }
  pulse(x,y,color,r=55) { this.flashes.push({x,y,color,r,t:.28,max:.28}) }
  resetButtons() { this.pending={} }
  select() {
    if (!this.data.whip) {
      this.teach('find','第二把武器','找找吊桥塔高处通往鸦巢的门。')
      return
    }
    this.data.weapon=1-this.data.weapon
    this.p.change=!this.data.weapon && this.p.attack?.move==='reel' && this.p.attack.t<.36 ? .122 : 0
    this.p.attack=null
    this.p.combo=0
    this.p.chain=0
    this.pending.attack=0
    this.sound('equip')
    this.numbers=this.numbers.filter(n=>!WEAPONS.includes(n.text))
    this.num(this.p.x,this.p.y-80,WEAPONS[this.data.weapon],'gold',true)
    this.save()
  }
  context() {
    const p=this.p, d=this.data
    if (this.mode!=='play' || this.locked) return null
    if (this.trial) return null
    if (this.id==='tower') {
      if (near(p,...DOOR)) return ['E','进入鸦巢','nest']
      if (!d.bridge && near(p,...WINCH,79)) return ['J','斩断吊索','rope']
      if (!d.bridge && p.x>1190 && p.y>365) return ['←','先跳上左侧悬台，再到绞盘处斩断吊索','guide']
    }
    if (this.id==='nest' && p.x<145 && p.y>380) return ['E','返回吊桥塔','back']
    if (this.id==='post' && d.won && near(p,720,413,96)) return ['E','再战守桥卫长','replay']
    if (this.room.altars.some(a=>near(p,...a,63))) return ['E','休息 · 恢复体力并刷新敌人','rest']
    if (p.x>this.room.w-140 && this.room.right)
      return ['→',ROOMS[this.room.right].name,this.room.right]
    if (this.id==='chapel') {
      if (p.x<538) return ['A / D','移动      空格  跳跃      J  攻击      K  闪避','guide']
      return ['W + J','上挑，命中后再按 J 腾空追斩','guide']
    }
    if (this.id==='span' && p.x>160 && p.x<=407 && !d.kills.bat)
      return ['W + J','挑起落地的暮翼蝠，再按 J 追斩','guide']
    if (this.id==='span' && p.x>1360 && p.x<1660 && !p.attack && !p.action && d.skills.bat)
      return ['L → J','化蝠穿到哨兵身后，回身突刺','guide']
    if (d.skills.spider && this.hookTarget(0,true)?.ring && !this.tips.has('swung') && !p.action)
      return ['W + I','抓住吊环，空格提前松手','guide']
    if (this.id==='span' && p.x>407 && p.x<555 && p.ground) return ['空格','助跑跳过断桥','guide']
    if (this.id==='span' && p.y>450) return !d.dew ?
      ['←','石拱下有微光','guide'] : ['空格','长按起跳，回到桥面','guide']
    if (this.id==='tower' && p.x>231 && p.x<553 && p.y>=302 && !d.kills.spider)
      return ['J','跳起攻击，斩落吊索蛛','guide']
    if (this.id==='tower' && !d.bridge && p.x>485 && p.x<809 && p.y<=250)
      return ['↖','鸦巢     ·     吊桥机关  ↗','guide']
    if (this.id==='nest' && d.whip && p.x>1180) return ['←','回到塔内','guide']
    return null
  }
  interact() {
    if(this.trial) { this.resetTrial(!this.duel);return }
    const action=this.context()?.[2]
    if (action==='nest') this.enter('nest',82,417)
    else if (action==='back') this.enter('tower',...DOOR,1)
    else if (action==='replay') {
      this.hp=this.max
      this.enter('post',166,413)
      this.enemies.push(foe('boss',710,413))
      this.startBoss(this.boss)
    } else if (action==='rest') {
      const p=this.p
      this.enter(this.id,p.x,p.y,p.face)
      this.intro=0
      this.hp=this.max
      this.p.bat=this.p.spider=0
      this.p.iframe=.64
      this.pulse(p.x,p.y-35,'#ffdf9a',91)
      this.notice('烛火复燃','体力已恢复，附近的怪物重新出现。','gold',1.85)
      this.sound('rest')
    }
  }
  bridgeDown() {
    if (this.data.bridge) return
    this.data.bridge=true
    this.opening=.68
    this.floor.push([1440,1660,434,'planks'])
    this.shake=.27
    this.particles(WINCH[0],WINCH[1]-52,'#ffda91',27,215)
    this.notice('吊桥已落下','穿过右侧吊桥，前往桥头岗。')
    this.sound('bridge')
    this.save()
  }
  pickups() {
    const p=this.p, d=this.data
    if (this.id==='tower' && d.bridge && p.x>1695 && d.anchor!=='gate') {
      d.anchor='gate'
      this.save()
      this.teach('gate','桥头岗就在前面','进入时自动恢复体力。')
    }
    if (this.id==='span' && !d.dew && near(p,...DEW,47)) {
      d.dew=true
      this.hp=this.max
      this.sound('pickup')
      this.pulse(p.x,p.y-38,'#84f9db',133)
      this.notice('隐藏奖励 · 祈愿圣露','体力上限永久增加 25，体力已回满。','mint')
      this.save()
    }
    if (this.id==='nest' && !d.whip && near(p,...WHIP,54)) {
      d.whip=true
      d.weapon=1
      p.attack=null
      p.combo=0
      this.sound('pickup')
      this.pulse(p.x,p.y-40,'#ffdc91',130)
      this.notice('获得悬丝鞭刃','轻点 J 用鞭梢抽击，按住 J 卷回群敌。Q 切换武器。','gold',4.1)
      this.enemies.push(foe('bat',878,329))
      this.save()
    }
  }
  startBoss(e) {
    e.active=true
    phase(e,'alert')
    this.intro=0
    this.sound('boss')
    this.shake=.17
  }
  reward(e) {
    const d=this.data, type=e.kind
    if (e.boss) {
      d.won=true
      d.anchor='post'
      this.victoryTime=1.55
      this.projectiles=[]
      this.notices=[]
      this.p.iframe=4
      if(this.p.action?.kind==='mist') this.pulse(this.p.x,this.p.y-40,'#d79cff',85)
      this.p.action=null
      this.shake=.38
      this.freeze=.13
      this.sound('win')
    } else {
      this.hp=Math.min(this.max,this.hp+5)
      if (SKILLS[type]) {
        const n=++d.kills[type]
        if (!d.skills[type]) {
          const skill=SKILLS[type]
          if (n>=PITY || this.roll()<CHANCE) {
            d.skills[type]=true
            this.notices=this.notices.filter(n=>n.tone!=='hint')
            this.notice('学会 '+skill.name,'按 '+skill.key+'  '+(type==='bat'?
              '化蝠穿敌，重聚时按 J 回身追击。':'轻敌拉到身边，重敌拉近自己。W + I 抓吊环。'),
              type==='bat'?'violet':'mint',3.9)
            this.projectiles.push({kind:'soul',x:e.x,y:centre(e),age:0,type})
            this.sound('soul')
          } else {
            this.num(e.x,centre(e)-27,skill.foe+'  '+n+' / '+PITY,'gold')
            this.teach('drop','击败同类有机会学招','每次 30% · 第 5 次必学。休息或重进房间可再战。','hint',3.25)
          }
        }
      }
    }
    this.save()
  }
  harm(amount,dir,force=false) {
    const p=this.p
    if ((p.iframe>0 && !force) || this.hp<=0 || this.victoryTime>0) return
    this.hp=Math.max(0,this.hp-amount)
    p.action=null;p.chase=0;p.momentum=0;p.pursuit=0;p.riposte=0;p.relay=0
    p.stun=.205
    p.iframe=.94
    p.flash=.18
    p.vx=dir*210
    p.dodge=0
    p.combo=0
    p.attack=null
    this.pending={}
    this.red=.33
    this.shake=.23
    this.freeze=.057
    this.num(p.x,p.y-72,'−'+amount,'red',true)
    this.particles(p.x,p.y-39,'#ff7771',10,119,dir)
    this.sound(this.hp?'hurt':'down')
    if (this.hp<=0) {
      this.data.deaths++
      this.save()
      this.deathTime=1.18
      this.notices=[]
    }
  }
  surface(x,nearY) {
    let best=Infinity, y=nearY
    for (const [l,r,h] of this.floor) {
      if (x>=l && x<=r && Math.abs(h-nearY)<best) { y=h; best=Math.abs(h-nearY) }
    }
    return y
  }
  spells(dt) {
    for (const a of this.projectiles.slice()) {
      const t=a.age+=dt
      if (t<0 || a.dead) continue
      if (a.kind==='soul') {
        if (t>.59) { a.dead=true; this.pulse(this.p.x,this.p.y-48,'#b6efef',64) }
        continue
      }
      if (a.kind==='wave') {
        a.x+=a.dir*345*dt
        if (Math.abs(this.p.x-a.x)<28 && this.p.y>a.y-29) {
          if (this.p.iframe<=0) this.harm(13,a.dir)
          a.dead=true
        }
        if (a.x<-20||a.x>W+20||t>2.9) a.dead=true
        continue
      }
    }
    this.projectiles=this.projectiles.filter(a=>!a.dead)
  }
  heroPose() {
    const p=this.p, left=rightOrLeft(p.face), family=this.data.weapon?'w_':'s_'
    const get=(key,f)=>{ const list=this.clips[key+left]; return list[clamp(Math.floor(f),0,list.length-1)] }
    const reaction=this.data.weapon?'w_':''
    if (this.hp<=0) return get(reaction+'down',(1.18-this.deathTime)*30)
    if (p.stun>0) return get(reaction+'wound',(.205-p.stun)*35)
    if (p.dodge>0) return get(reaction+'retreat',(.22-p.dodge)*48)
    if (p.action) return this.skillPose(p.action,get)
    if (p.attack) {
      const a=p.attack
      return a.frames[Math.min(a.frames.length-1,Math.floor(a.frame))]
    }
    if (!p.ground) return get(family+(Math.abs(p.vx)>100?'leap':'jump'), (p.vy+604)/1208*15)
    if (p.change>0) return get('s_change',(.122-p.change)*65)
    if (p.low) return get(family+'crouch',p.slide*52)
    if (Math.abs(p.vx)>28) return get(family+'run',(p.step%1)*20)
    if (p.land>0) return get(family+'land',(.115-p.land)*50)
    return get(family+'idle',(this.time*12)%(this.data.weapon?24:30))
  }
  cloth(dt) {
    const p=this.p, pose=this.heroPose()
    const x=p.x+pose[6]*UNIT, y=p.y+pose[7]*UNIT
    const count=15
    if (!this.rag.length) {
      for (let i=0;i<=count;i++) this.rag.push({x:x-i*p.face*4.55,y:y+i*1.7,ox:x-i*p.face*4.55,oy:y+i*1.7})
    }
    const root=this.rag[0]
    root.x=x;root.y=y
    if (!dt) return
    const speed=Math.min(1,Math.abs(p.vx)/260)
    for (let i=1;i<=count;i++) {
      const q=this.rag[i]
      const wind=Math.sin(this.time*5.7-i*.5)*366 + Math.sin(this.time*3.4-i*.37)*236
      const ax=-560-p.face*(170*(1-speed)+speed*1250)
      const ay=409-397*speed+wind-clamp(p.vy,-510,510)*1.6
      const nx=q.x+(q.x-q.ox)*.94+ax*dt*dt, ny=q.y+(q.y-q.oy)*.92+ay*dt*dt
      q.ox=q.x;q.oy=q.y;q.x=nx;q.y=ny
    }
    for (let round=0;round<5;round++) {
      for (let i=1;i<=count;i++) {
        const a=this.rag[i-1], b=this.rag[i], dx=b.x-a.x, dy=b.y-a.y
        const dist=Math.hypot(dx,dy)||1, f=(dist-4.9)/dist
        const move=i===1?1:.58
        b.x-=dx*f*move; b.y-=dy*f*move
        a.x+=dx*f*(1-move);a.y+=dy*f*(1-move)
        b.y=Math.min(b.y,p.y-3)
      }
    }
  }
  move(dt,k) {
    const p=this.p, held=this.pending
    const axis=clamp(k.axis||0,-1,1)
    for (const key of ['land','coyote','dodge','dodgeCd','stun','iframe','flash','bat','spider','chain','pursuit','chase','afterglow','riposte','momentum','relay','change'])
      p[key]=Math.max(0,p[key]-dt)
    this.aimUp=!!k.up;this.axis=axis
    if (p.ground) { p.coyote=.09;p.air=0;p.airborneHits=0 }
    else p.air+=dt
    if (held.swap) {
      const queued=held.attack
      held.swap=0
      this.select()
      if (queued) held.attack=queued
    }
    if (!p.stun) {
      if (held.use && !p.action) {
        held.use=0
        this.interact()
        if (this.p!==p) return
      }
      if (held.dash && !p.dodgeCd) {
        held.dash=0
        p.dodge=.22
        p.dodgeCd=.57
        p.dodgeDir=axis||-p.face
        if (axis) p.face=axis
        p.vy=0
        p.iframe=Math.max(.24,p.iframe)
        p.attack=null
        p.chain=0;p.chase=0;p.pursuit=0;p.riposte=0;p.momentum=0
        p.action=null
        this.sound('dash')
      }
      if (!p.dodge) {
        if (!p.action) {
          for (const type of ['bat','spider']) if (held[type]) {
            this.cast(type,held[type+'Input']||k)
            held[type]=0
            if (p.action) break
          }
        }
        if (p.action) {
          this.driveAction(dt,k)
          if (!p.action && held.attack) this.beginAttack(held.attackInput?.axis || axis,held.attackInput||k)
          return
        }
        if (held.jump && p.coyote>0) {
          held.jump=0
          if (k.crouch && p.on?.[3]==='ledge') {
            p.drop=p.on
            p.vy=70
            p.y+=3
          } else {
            p.vy=-612
            p.jumpReleased=false
            this.particles(p.x,p.y,'#e1c6a2',5,55)
            this.sound('jump')
          }
          p.ground=false
          p.coyote=0
          p.attack=null
          p.land=0
        }
        p.low=p.ground && !!k.crouch
        p.slide=p.low && !p.attack?p.slide+dt:0
        if (!p.attack && axis && !(p.riposte>.36)) p.face=axis
        // 短按跑跳也能越过第一处断桥，长按保留最高点和滞空时长。
        if (!k.jumpHold && p.vy< -452 && !p.jumpReleased) {
          p.vy=-452
          p.jumpReleased=true
        }
        if (held.attack && (!p.attack || p.attack.frame>=p.attack.next))
          this.beginAttack(held.attackInput?.axis || axis,held.attackInput||k)
      }
    }
    if (p.stun) p.vx=approach(p.vx,0,dt*880)
    else if (p.dodge) {
      p.low=false
      p.vx=p.dodgeDir*(424+350*(p.dodge/.22))
      if (Math.floor(p.dodge*120)%4===0)
        this.ghosts.push({x:p.x,y:p.y,frame:this.heroPose(),t:.14,max:.14})
    } else {
      const a=p.attack
      const weight=p.low?0:p.ground && a && a.move!=='rush0'?(a.whip?.17:.53):1
      const speed=p.momentum>0?480:298
      const drag=p.momentum>0?535:(axis?2410:3320)
      p.vx=approach(p.vx,axis*speed*weight,drag*dt)
      if (p.chase>0 && p.launch?.hp>0 && (!axis || axis===p.face))
        p.vx=clamp((p.launch.x-p.x-p.face*38)*12,-249,249)
      if (a?.shift) {
        const duration=a.whip?.144:.115
        if(a.t<duration) {
          const delta=a.shift*(smooth((a.t+dt)/duration)-smooth(a.t/duration))
          const next=p.x+p.face*delta
          const safe=this.floor.some(([l,r,y])=>Math.abs(y-p.y)<2 && next>=l+3 && next<=r-3)
          p.vx=safe?p.face*delta/dt:0
          if (a.whip && Math.floor(a.t*120)%4===0)
            this.ghosts.push({x:p.x,y:p.y,frame:this.heroPose(),t:.109,max:.109})
        }
      }
    }
    p.x=this.limitX(p.x+p.vx*dt,p.y)
    if (!p.dodge && !p.iframe && p.ground) {
      for (const e of this.enemies) {
        if (!e.soldier || !e.hp || e.state==='toss' || e.state==='strike' || Math.abs(e.y-p.y)>20) continue
        const gap=e.boss?38:22
        if (Math.abs(p.x-e.x)<gap) p.x=e.x+sign(p.x-e.x,-p.face)*gap
      }
    }
    p.step+=Math.abs(p.vx*dt)/(92*UNIT)
    const old=p.y
    if (p.dodge) p.vy=0
    else if(p.attack?.move==='plunge' && !p.attack.landed) {
      const a=p.attack
      a.floorY=Infinity
      for(const floor of this.floor){
        const [l,r,y]=floor
        if(floor!==p.drop && p.x>=l-6 && p.x<=r+6 && y>=p.y) a.floorY=Math.min(a.floorY,y)
      }
      // 极低位置起劈也要先经过挥剑段，随后在接触地面的物理步结算震击。
      p.vy=a.frame<5?-55:Math.min(878,(a.floorY-p.y)/Math.max(dt,7/a.fps-a.t))
    } else p.vy=Math.min(835,p.vy+1370*dt)
    p.y+=p.vy*dt
    if (p.y<80) { p.y=80;p.vy=Math.max(p.vy,0) }
    // 平台只从上方落脚。斜向离边保留短暂起跳余量。
    let on=null
    if (p.vy>=0) {
      for (const a of this.floor) {
        if (a===p.drop || p.x<a[0]-6 || p.x>a[1]+6 || old>a[2]+.01 || p.y<a[2]) continue
        p.y=a[2]
        on=a
      }
    }
    if (p.drop && p.y>p.drop[2]+9) p.drop=null
    if (on) {
      if (!p.ground) {
        if (p.vy>310) {
          this.sound('land')
          this.particles(p.x,p.y,'#ecc59e',6,62)
        }
        p.land=.115
        if (p.attack?.move==='plunge') this.plunge()
        else if (p.attack?.air) p.attack=null
        p.chase=0
        p.momentum=0
      }
      p.vy=0
      if (p.x>on[0]+18 && p.x<on[1]-18 && !p.dodge && !p.stun) {
        p.safeX=p.x;p.safeY=p.y
      }
    }
    p.ground=!!on
    p.on=on
    if (p.y>H+65) {
      p.x=p.safeX; p.y=p.safeY; p.vy=0; p.vx=0; p.ground=true
      this.harm(10,0,true)
      p.iframe=1.3
      this.rag=[]
      this.cloth(0)
      return
    }
    if (p.attack) this.swing(dt,k)
    this.pickups()
    if (!p.stun && !this.victoryTime) {
      if (p.x>=this.room.w-15 && axis>0) this.exit(1)
      else if (p.x<=15 && axis<0) this.exit(-1)
    }
  }
  insect(e,dt) {
    const p=this.p, spider=e.kind==='spider'
    const homeY=e.floor-(spider?108:122)
    if (e.state==='idle') {
      e.x=e.home+Math.sin(e.time*2.3+e.home)*9
      e.y=homeY+Math.cos(e.time*3.7)*9
      if (Math.abs(p.x-e.home)<(spider?174:252) && Math.abs(p.y-e.floor)<145 && e.age>.44) {
        e.dir=sign(p.x-e.x)
        e.tx=clamp(p.x,e.home-235,e.home+235)
        e.ty=clamp(this.surface(e.tx,p.y)-24,75,H-22)
        e.sx=e.x; e.sy=e.y
        phase(e,'aim')
      }
    } else if (e.state==='aim') {
      const r=smooth(e.age/.58)
      e.x=e.sx-e.dir*(spider?0:32)*r
      e.y=e.sy-r*20
      if (e.age>(spider?.7:.65)) {
        e.sx=e.x;e.sy=e.y
        phase(e,'strike')
        this.sound('wing')
      }
    } else if (e.state==='strike') {
      const u=clamp(e.age/(spider?1.34:.42),0,1)
      if (spider) {
        const a=Math.sin(u*TAU)*e.dir*.87
        e.x=e.home+Math.sin(a)*178
        e.y=mix(e.sy,e.floor-203+Math.cos(a)*178,smooth(u*6))
        if (e.age>.645 && e.age-dt<=.645) e.strike=false
      } else {
        e.x=mix(e.sx,e.tx,u)
        e.y=mix(e.sy,e.ty,u*u)
      }
      const low=p.low?37:71
      if (!e.strike && Math.abs(e.x-p.x)<33 && e.y>p.y-low-11 && e.y<p.y+12) {
        e.strike=true
        this.harm(spider?14:11,sign(p.x-e.x,e.dir))
      }
      if (u>=1) { phase(e,'down'); e.vy=0; e.base=spider?e.floor:e.ty+24 }
    } else if (e.state==='down') {
      const ground=e.base ?? this.surface(e.x,e.floor)
      e.y=Math.min(ground-19,e.y+(e.vy+=dt*870)*dt)
      if (e.age>(spider?1.07:1.3) && e.web<=0) {
        phase(e,'recover')
        e.sx=e.x; e.sy=e.y; e.floor=e.spawnY
        e.base=null
      }
    } else if (e.state==='recover') {
      const r=smooth(e.age/.79)
      e.x=mix(e.sx,e.home,r);e.y=mix(e.sy,homeY,r)
      if (r>=1) phase(e,'idle')
    }
  }
  guardPose(e) {
    let pose=e.state,t=0
    if (e.state==='idle') t=(e.time*.64)%1
    else if (e.state==='walk') t=(e.time*1.8)%1
    else if (e.state==='alert') t=e.age/.85
    else if (e.state==='hurt') {
      if(e.landing) pose='land'
      t=Math.min(1,e.age/.48)
    } else if (e.state==='toss') {
      pose='air'
      // 首次上挑展开身体，后续追击维持滞空姿势，接近地面才收腿。
      const drop=e.vy>0?smooth((e.y-e.floor+94)/90):0
      t=clamp(e.flight*1.12,0,.57)+.4*drop
    }
    else if (e.state==='dead') { pose='fall';t=e.age/.48 }
    else {
      pose=e.move==='rush'?'stab':'slash'
      if (e.state==='wind') t=.46*smooth(e.age/e.telegraph)
      if (e.state==='strike') t=.46+.23*clamp(e.age/e.duration,0,1)
      if (e.state==='cool') t=.69+.31*smooth(e.age/e.wait)
    }
    const list=this.clips['g_'+pose+rightOrLeft(e.face)]
    return list[clamp(Math.floor(t*list.length),0,list.length-1)]
  }
  guard(e,dt) {
    const p=this.p, gap=p.x-e.x, dist=Math.abs(gap), boss=e.boss
    if (!e.active) {
      if (boss) { if (p.x>186 || dist<331) this.startBoss(e); else return }
      else if (dist<251 || e.hp<e.max) { e.active=true;phase(e,'alert') }
      else return
    }
    const l=boss?69:e.home-141, r=boss?W-69:e.home+181
    e.x=clamp(e.x+e.recoil*dt,l,r)
    e.recoil=approach(e.recoil,0,dt*360)
    const fierce=e.phase===2
    if (e.state==='alert'||e.state==='hurt') {
      const wait=e.state==='alert'?(boss?.62:.33):(boss?.98:.54)
      if (e.age>wait) phase(e,'walk')
      return
    }
    if (e.state==='walk'||e.state==='idle') {
      if (boss && !fierce && e.hp<=e.max*.5) {
        e.phase=2
        e.serial=0
        this.num(e.x,e.y-137,'破旗震响','red',true)
        this.sound('boss')
        this.pulse(e.x,e.y-60,'#fa7356',128)
        phase(e,'alert')
        return
      }
      e.face=sign(gap,e.face)
      const sequence=fierce?['slam','rush','slash','rush','slam','slash']:['slash','rush','slash','slam']
      const move=boss?sequence[e.serial%sequence.length]:e.serial%2?'rush':'slash'
      const range=move==='slam'?600:move==='rush'?(boss?376:192):(boss?117:85)
      if (dist<=range || (boss && e.age>1.85 && dist<464)) {
        e.move=dist>range?'rush':move
        e.serial++
        e.telegraph=(e.move==='slash'?.58:e.move==='rush'?.72:.88)*(fierce?.82:1)
        e.duration=e.move==='slash'?.205:e.move==='rush'?.32:.55
        e.wait=(boss?(e.move==='slam'?1.05:e.move==='slash'?.81:.97):.89)*(fierce?.75:1)
        e.sx=e.x
        e.tx=clamp(e.move==='slam'?p.x:e.x+e.face*(e.move==='slash'?31:Math.min(boss?325:123,dist+(boss?105:30))),l,r)
        phase(e,'wind')
        this.sound('alert')
      } else {
        if (e.state!=='walk') phase(e,'walk')
        e.x=clamp(e.x+e.face*(boss?(fierce?194:149):77)*(e.web>0?.43:1)*dt,l,r)
      }
    } else if (e.state==='wind') {
      if (e.age>=e.telegraph) {
        phase(e,'strike')
        this.sound('swing')
      }
    } else if (e.state==='strike') {
      const t=clamp(e.age/e.duration,0,1)
      e.x=mix(e.sx,e.tx,smooth(t))
      const front=(p.x-e.x)*e.face
      if (e.move==='slam') {
        e.y=e.floor-Math.sin(t*Math.PI)*151
        if (t>=1) {
          e.y=e.floor
          this.shake=.29
          this.sound('bridge')
          this.particles(e.x,e.y,'#ffb974',32,254)
          this.pulse(e.x,e.y,'#ff9d5c',92)
          for(const dir of [-1,1]) this.projectiles.push({kind:'wave',x:e.x,y:e.y,dir,age:0})
          if (Math.abs(p.x-e.x)<82 && p.y>e.y-38) this.harm(fierce?24:19,sign(p.x-e.x))
        }
      } else {
        const high=e.move==='slash', y=e.y-(high?47:17)*e.size
        const inHeight=p.y>=y-5 && p.y-(p.low?37:75)<=y+9
        if (!e.strike && t>.14 && front>=-15 && front<e.size*77+15 && inHeight) {
          e.strike=true
          this.harm(boss?(high?19:22)+(fierce?2:0):12,e.face)
        }
      }
      if (t>=1) phase(e,'cool')
    } else if (e.state==='cool' && e.age>e.wait) phase(e,'walk')
  }
  tickEnemies(dt) {
    for (const e of this.enemies) {
      e.time+=dt;e.age+=dt
      e.flash=Math.max(0,e.flash-dt)
      e.web=Math.max(0,e.web-dt)
      e.mark=Math.max(0,e.mark-dt)
      if (e.hp<=0 || this.displaced(e,dt)) continue
      if(e.delay>0) { e.delay-=dt;continue }
      if (e.soldier) this.guard(e,dt)
      else this.insect(e,dt)
      if (this.deathTime>0) break
    }
    this.enemies=this.enemies.filter(e=>e.hp>0 || e.age<.62)
  }
  visual(dt) {
    for (const n of this.sparks) {
      n.x+=n.vx*dt;n.y+=n.vy*dt;n.vy+=dt*475
    }
    for (const n of this.numbers) n.y-=dt*(22+55*n.t)
    if (this.impact && (this.impact.life-=dt)<=0) this.impact=null
    for (const key of ['sparks','numbers','flashes','ghosts','trails','streaks','wakes','strikes']) {
      if (this[key].length) this[key]=this[key].filter(n=>(n.t-=dt)>0)
    }
    if (this.notices.length && (this.notices[0].left-=dt)<=0) this.notices.shift()
    for (const key of ['shake','red','intro','fade','lastExit','opening']) this[key]=Math.max(0,this[key]-dt)
    this.cloth(dt)
  }
  step(input={}) {
    if (this.mode!=='play') return
    const dt=DT,p=this.p
    if (input.swap && this.data.whip) this.pending.attack=0
    for (const key of ['jump','attack','dash','bat','spider','use','swap']) {
      if (!input[key]) continue
      this.pending[key]=key==='attack'?(p.action ? .34 : .196):.135
      if(key==='attack'||key==='bat'||key==='spider')
        this.pending[key+'Input']={axis:input.axis||0,up:!!input.up,crouch:!!input.crouch}
    }
    // 命中停顿期间继续接收操作，缓冲从恢复的第一帧开始消耗。
    if (this.freeze>0) { this.freeze=this.freeze<=dt+1e-9?0:this.freeze-dt; return }
    this.time+=dt
    if(this.waiting) {
      if (!input.axis && !input.jump && !input.attack && !input.bat && !input.spider && !input.dash) {
        if (input.swap) { this.select();this.pending.swap=0 }
        if (input.use) this.resetTrial(!this.duel)
        this.aimUp=!!input.up
        this.visual(dt)
        return
      }
      this.waiting=false
    }
    if(this.trial && !this.duel && this.hp>0 && this.enemies.length===0) {
      this.clearTime+=dt
      if(this.clearTime>1.52) {this.resetTrial(false);return}
    }
    if (this.deathTime>0 || this.victoryTime>0) {
      if (this.deathTime>0 && (this.deathTime-=dt)<=0) this.mode='dead'
      if (this.victoryTime>0 && (this.victoryTime-=dt)<=0) this.mode='won'
      for (const e of this.enemies) if (!e.hp) e.age+=dt
      this.visual(dt)
      return
    }
    this.move(dt,input)
    if (this.p!==p) return
    if (this.hp>0) this.spells(dt)
    if (this.hp>0 && !this.victoryTime) this.tickEnemies(dt)
    this.look=mix(this.look,p.vx*.27,dt*4.9)
    const dest=clamp(p.x-W/2+this.look,0,this.room.w-W)
    this.camera=mix(this.camera,dest,1-Math.exp(-dt*8))
    for (const key in this.pending) if (typeof this.pending[key]==='number')
      this.pending[key]=Math.max(0,this.pending[key]-dt)
    this.visual(dt)
  }
  resumeAfterWin() {
    this.mode='play'
    this.hp=this.max
    this.enter('post',424,413)
    this.notice('暮色长桥 · 已通关','向左返回继续探索，或在破旗下再战。')
  }
}
