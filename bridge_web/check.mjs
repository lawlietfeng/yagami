import { Journey } from './game.mjs'
// 只用玩家输入分别走通主线、全收集。测试不改网页里的初始值，也不写入真实存档。
import {readFileSync} from 'node:fs'
import {createRequire} from 'node:module'
import assert from 'node:assert/strict'
import {fresh,restore,DT,PITY,UNIT} from './rules.mjs'

const file=new URL('../output/暮色长桥/暮色长桥-V2.1.html',import.meta.url)
const html=readFileSync(file,'utf8')
const {clips}=JSON.parse(html.match(/^const bundle=(.*);$/m)[1])
const equal=assert.equal

function playthrough(full) {
  const inputs=[]
  const saves=[]
  const j=new Journey(clips,null,{random:()=>.999,save:d=>saves.push(structuredClone(d))})
  const tick=(k={},count=1)=>{
    for (let i=0;i<count;i++) {
      inputs.push(k)
      j.step(k)
      assert.ok(Number.isFinite(j.p.x+j.p.y+j.hp+j.camera))
    }
  }
  function until(done,fn,limit=700) {
    for (let n=0;n<limit;n++) {
      if (done()) return
      tick(fn(n))
    }
    assert.fail(j.id+' '+Math.round(j.p.x)+','+Math.round(j.p.y)+'  '+done)
  }
  function walk(x) {
    const axis=Math.sign(x-j.p.x)
    until(()=>axis*(j.p.x-x)>=0,()=>({axis}))
    tick({},16)
  }
  function jump(x) {
    until(()=>j.p.ground && !j.p.stun && j.freeze<=0,()=>({}))
    tick({axis:Math.sign(x-j.p.x),jump:true,jumpHold:true})
    until(()=>j.p.ground,()=>({axis:Math.abs(x-j.p.x)>14?Math.sign(x-j.p.x):0,jumpHold:true}))
    tick({},10)
  }
  function travel(id,axis=1) {
    until(()=>j.id===id,()=>({axis}))
    tick({},20)
  }
  function press(key) { tick({[key]:true});tick({},29) }
  function combo(n) {
    for (let i=0;i<n;i++) {tick({attack:true});tick({},27)}
    tick({},45)
  }
  travel('span')
  if (full) {
    for (let k=1;k<=PITY;k++) {
      walk(179)
      tick({axis:-1},2)
      until(()=>j.enemies[0].state==='down',()=>({}))
      tick({},29)
      combo(3)
      if (j.data.kills.bat!==k) combo(3)
      equal(j.data.kills.bat,k)
      equal(j.data.skills.bat,k===PITY)
      walk(83);press('use')
      equal(j.hp,j.max)
    }
  }
  walk(442);jump(704);walk(1088);jump(1202)
  if (full) { walk(1050);equal(j.max,125) }
  walk(1295);jump(1482);walk(1755);jump(2010)
  travel('tower')
  if (full) {
    press('use')
    for (let k=1;k<=PITY;k++) {
      walk(213);jump(361)
      tick({},8)
      tick({axis:Math.sign(j.enemies[0].x-j.p.x)},2)
      press('bat');combo(3);tick({},20)
      equal(j.data.kills.spider,k)
      equal(j.data.skills.spider,k===PITY)
      walk(83);press('use')
    }
    walk(212);jump(383);jump(610);jump(412)
    press('use')
    equal(j.id,'nest')
    walk(200);jump(369);jump(575);walk(729);jump(869);jump(872);jump(1040)
    walk(1211)
    equal(j.data.whip,true);equal(j.data.weapon,1)
    press('swap');equal(j.data.weapon,0)
    press('swap');equal(j.data.weapon,1)
    walk(550);jump(310)
    travel('tower',-1)
    equal(j.p.y,147)
  }
  walk(879);jump(890);jump(1140);walk(1260)
  equal(j.data.bridge,false)
  combo(3)
  equal(j.data.bridge,true)
  walk(1690)
  travel('post')
  equal(j.hp,j.max)
  const acts=new Set()
  let prevJump=false
  until(()=>j.mode!=='play',i=>{
    const e=j.boss
    if(!e)return {}
    const gap=e.x-j.p.x,d=Math.abs(gap)
    if(e.state==='wind') acts.add(e.move)
    const axis=(d>(full?111:51)||Math.sign(gap)!==j.p.face)?Math.sign(gap):0
    const now=e.state==='wind'&&e.telegraph-e.age<.22&&e.move==='rush' ||
      e.state==='strike'&&e.move==='slam'&&e.age>.29
    const crouch=e.move==='slash'&&(e.state==='strike'||e.state==='wind'&&e.telegraph-e.age<.21)
    const jump=now&&!prevJump
    prevJump=now
    return {axis,jump,crouch,jumpHold:now || j.p.vy<0,attack:d<=(full?160:126)&&i%31===0,
      spider:full&&!j.p.spider&&d<220&&i%9===0,bat:full&&!j.p.bat&&e.web>0&&i%9===2}
  },120*100)
  equal(j.mode,'won')
  equal(j.data.won,true)
  equal(j.data.whip,full)
  equal(j.data.dew,full)
  equal(j.data.skills.bat,full)
  equal(j.data.skills.spider,full)
  assert.ok(acts.has('slash')&&acts.has('rush')&&acts.has('slam'))
  const win=inputs.length
  const resume=new Journey(clips,saves.at(-1))
  equal(resume.id,'post')
  equal(resume.boss,undefined)
  j.resumeAfterWin()
  walk(711);press('use')
  assert.ok(j.locked && j.data.won)
  while(j.hp>0 && j.time<240) tick({})
  equal(j.hp,0)
  tick({},200)
  equal(j.mode,'dead')
  j.loadAnchor()
  equal(j.hp,j.max)
  equal(j.data.skills.spider,full)
  equal(j.data.weapon,Number(full))
  equal(j.data.won,true)
  console.log(full?'全收集':'初始旧剑','通关、回访、重战、死亡与读档通过')
  return inputs.slice(0,win)
}

function extras() {
  for (const [roll,expect] of [[.299,true],[.3,false]]) {
    const j=new Journey(clips,{...fresh(),anchor:'span'},{random:()=>roll})
    j.hit(j.enemies[0],99,10,'sword')
    equal(j.data.skills.bat,expect)
    const saved=structuredClone(j.data)
    j.hit(j.enemies[0],99,10,'sword')
    assert.deepEqual(saved,j.data)
  }
  equal(restore({v:1,anchor:'other'}),null)
  equal(restore({v:1,anchor:'post',bridge:false}).anchor,'tower')
  const j=new Journey(clips,{...fresh(),anchor:'span'})
  for (let t=0;t<350;t++) j.step({axis:1})
  assert.ok(j.hp<j.max && j.p.x<660)
  j.enter('nest',520,488)
  for (let i=0;i<168;i++) j.step({axis:1})
  assert.ok(j.p.x<=779 && j.p.y===488)
  j.enter('tower',1308,434)
  for (let i=0;i<240;i++) j.step({axis:1,dash:i===0})
  assert.ok(j.p.x<=1424 && !j.data.bridge)
  j.enter('tower',628,242)
  j.step();j.step({jump:true,crouch:true})
  for(let i=0;i<72;i++) j.step()
  assert.ok(j.p.y>242)
  console.log('掉率边界、重复结算、坑底、悬台与吊桥门槛通过')
}

function swordChecks() {
  for(const face of [-1,1]) {
    const trial=()=>{
      const j=new Journey(clips,null,{trial:true})
      j.p.face=face
      j.p.x=475
      j.enemies=[]
      return j
    }
    for(const [move,stop] of [['cross',5],['diagonal',8],['lift',9]]) {
      for(const gap of [22,68,155]){
        const j=trial(),p=j.p
        const target=new Journey(clips,null,{trial:true}).enemies[0]
        target.x=p.x+face*gap
        j.enemies.push(target)
        j.arm(move)
        const a=p.attack
        const hits=[]
        while(p.attack) {
          const hp=target.hp
          j.swing(DT,{})
          if(a.edge) {
            const pose=j.heroPose()
            for(let k=0;k<4;k++) equal(a.edge[k],(k%2?p.y:p.x)+pose[k+8]*UNIT)
          }
          if(target.hp<hp){
            assert.ok(a.edge && j.trails.length)
            equal(hp-target.hp,a.damage)
            equal(Math.ceil(j.freeze/DT),stop)
            hits.push(a.t)
          }
        }
        equal(hits.length,gap===155?0:1,move+' '+gap)
        if(!hits.length) equal(j.freeze,0)
      }
    }
    for(const height of [1,22,53,149]) {
      const j=trial(),p=j.p,ground=p.y
      p.ground=false;p.y-=height
      let strikes=0,swung=false
      j.sound=key=>{if(key==='crash') strikes++}
      for(let n=0;n<90;n++){
        j.step({attack:n===0,crouch:n===0})
        if(p.attack?.edge) {
          swung=true
          assert.ok(p.attack.edge[3]<=ground+1)
        }
      }
      assert.ok(swung && p.ground)
      equal(strikes,1)
    }
    const j=trial()
    for(const [i,key] of [[0,'cross'],[22,'turn2'],[48,'turn3']]){
      const step=(i===22?-1:1)*face
      j.step({attack:true,axis:step})
      const first=j.p.attack.frames[0]
      assert.strictEqual(first,clips['s_'+key+(i===0?'_step':'')+(step>0?'_r':'_l')][0])
      for(let n=1;n<(i?26:22);n++) j.step()
    }
    for(let n=0;n<40;n++) j.step()
    assert.ok(!j.p.attack&&!j.trails.length)
    const run=trial()
    for(let n=0;n<16;n++) run.step({axis:face})
    for(let n=0;n<22;n++) run.step({axis:face,attack:n===0})
    equal(run.p.attack.move,'rush0')
    const tip=run.heroPose().slice(10,12)
    run.step({axis:face,attack:true})
    equal(run.p.attack.move,'diagonal')
    const next=run.heroPose()
    assert.ok(Math.hypot(next[10]-tip[0],next[11]-tip[1])<10)
  }
  console.log('双向近身、常距、挥空、停顿、换向、疾跑接剑、下劈落地和刃尖同步通过')
}

// 同一战场同时测试左右朝向、输入快慢、取消、轻重目标和两种接续方式。
function combatChecks() {
  let writes=0
  const trial=()=>new Journey(clips,null,{trial:true,save:()=>writes++})
  function drive(j,n,fn) {
    const moves=new Set()
    for (let i=0;i<n;i++) {
      j.step(fn(i))
      assert.ok(j.heroPose().length>=8)
      for(const e of j.enemies) if(e.soldier) assert.ok(j.guardPose(e).length>=8)
      const move=j.p.attack?.move||j.p.action?.kind
      if (move) moves.add(move)
    }
    return [...moves]
  }
  for (const dir of [-1,1]) {
    function scene() {
      const j=trial()
      if (dir===-1) {
        j.p.x=960-j.p.x
        j.p.face=-1
        for (const e of j.enemies) {
          e.x=e.home=960-e.x
          e.face=1
        }
      }
      return j
    }
    for(const pace of [16,25,34,44]) {
      const j=scene(),soldier=j.enemies[0]
      const seen=drive(j,Math.max(198,pace*6+9),i=>({attack:i%pace===0&&soldier.hp>0}))
      for(const move of ['cross','diagonal','lift','rise','level','fall']) assert.ok(seen.includes(move),pace+' '+seen)
      equal(soldier.hp,0)
    }
    const jump=scene()
    const acts=drive(jump,154,i=>({up:i<3,attack:[0,29,65,95].includes(i),crouch:i>=95}))
    assert.deepEqual(acts,['lift','rise','level','plunge'])
    assert.ok(jump.p.ground)
    const tap=scene(),reel=scene()
    for(const j of [tap,reel]) j.select()
    const poke=drive(tap,70,i=>({attack:i===0}))
    assert.deepEqual(poke,['cast'])
    assert.ok(tap.enemies[1].hp<tap.enemies[1].max)
    const pull=drive(reel,64,i=>({attack:i===0,attackHold:true}))
    assert.deepEqual(pull,['cast','reel'])
    for(const e of reel.enemies.slice(1)) assert.ok(Math.abs(e.x-reel.p.x)<85 && e.web>0)
    drive(reel,52,()=>({}))
    assert.ok(reel.enemies[0].hp<tap.enemies[0].hp)
    const relay=drive(reel,66,i=>({swap:i===0,attack:i===0||i===31}))
    assert.deepEqual(relay,['lift','rise'])
    const counter=scene()
    counter.select()
    const back=drive(counter,75,i=>({bat:i===0,attack:i===18}))
    assert.deepEqual(back,['mist','cast'])
    assert.ok((counter.p.x-counter.enemies[0].x)*dir>145)
    assert.ok(counter.enemies[0].hp<=60)
    const skill=scene(),g=skill.enemies[0]
    const actions=drive(skill,62,i=>({bat:i===0,attack:i===16}))
    assert.deepEqual(actions,['mist','pierce'])
    equal(skill.p.face,-dir)
    assert.ok((skill.p.x-g.x)*dir>30 && g.hp<g.max*.6 && skill.p.bat<1.6)
    const tether=scene()
    const light=tether.enemies[1]
    const at=tether.p.x
    drive(tether,41,i=>({spider:i===0}))
    assert.ok(light.web>0 && Math.abs(light.x-at)<60)
    equal(tether.p.x,at)
    const guard=trial()
    guard.resetTrial(true)
    if(dir<0) {guard.p.x=655;guard.p.face=dir;guard.boss.x=346;guard.boss.face=1}
    const start=guard.p.x
    const boss=guard.boss
    const skillChain=drive(guard,72,i=>({spider:i===0,attack:i===22}))
    assert.deepEqual(skillChain,['grip','pierce'])
    assert.ok((guard.p.x-start)*dir>200 && boss.hp<boss.max)
    equal(boss.y,boss.floor)
    const cancel=scene()
    drive(cancel,7,i=>({bat:i===0,dash:i===5}))
    equal(cancel.p.action,null)
    assert.ok(cancel.p.dodge>0)
    const air=scene()
    drive(air,53,i=>({jump:i===0,jumpHold:true,bat:i===32,up:true}))
    assert.ok(air.p.y<236 && !air.p.ground && air.p.action.kind==='mist')
    const bridge=new Journey(clips,{...fresh(),anchor:'span',skills:{spider:true}})
    bridge.enter('span',592-188*dir,376,dir)
    bridge.enemies=[]
    const swings=drive(bridge,202,i=>({up:true,spider:i===0}))
    assert.ok(swings.includes('swing'))
    assert.ok((bridge.p.x-592)*dir>=80 && bridge.p.ground && bridge.hp===100)
    const x=dir===1?1420:1078
    bridge.enter('span',x,492,dir)
    bridge.data.skills.bat=true
    bridge.enemies=[]
    drive(bridge,65,i=>({bat:i===0}))
    assert.ok(bridge.p.x>=1011 && bridge.p.x<=1479 && bridge.hp===bridge.max)
  }
  equal(writes,0)
  const noTarget=new Journey(clips,{...fresh(),skills:{spider:true}})
  noTarget.step({spider:true})
  equal(noTarget.p.spider,0)
  equal(noTarget.p.action,null)
  const locked=new Journey(clips)
  locked.step({bat:true,spider:true,swap:true})
  equal(locked.p.action,null)
  equal(locked.data.weapon,0)
  console.log('双向挑空、追斩、下劈、抽鞭、聚怪换剑、化蝠反抽、牵引、荡桥和试招隔离通过')
}
swordChecks()
combatChecks()

extras()
const quick=playthrough(false)
const complete=playthrough(true)

// 可选浏览器回归。接管测试页面的时钟，将上面的每一步还原成键盘事件。
// 不注入人物坐标、进度、掉落或血量。测试页面断网并使用独立临时用户目录。
async function browserRun(name, inputs) {
  const pw=createRequire(import.meta.url)('playwright')
  const browser=await pw[name].launch({headless:true,...(name==='chromium'?{channel:'chrome'}:{})})
  const errors=[]
  try {
    const page=await browser.newPage({viewport:{width:1280,height:720}})
    page.setDefaultTimeout(6000)
    page.on('pageerror',err=>errors.push(err.message))
    page.on('request',req=>{if (/^https?:/.test(req.url())) errors.push(req.url())})
    await page.context().route(/^https?:/,r=>r.abort())
    await page.addInitScript(()=>{
      // 用稳定的零点和很小的正余量，避免浮点误差把一次键盘输入延至下一物理步。
      let time=0
      Object.defineProperty(performance,'now',{value:()=>time})
      const raf=[]
      window.requestAnimationFrame=fn=>raf.push(fn)
      Math.random=()=>.999
      const buttons=new Set()
      const press=(type,code)=>dispatchEvent(new KeyboardEvent(type,{code,bubbles:true,cancelable:true}))
      window.runFrames=(list,dt)=>{
        const eventCodes={attack:'KeyJ',swap:'KeyQ',bat:'KeyL',spider:'KeyI',use:'KeyE',dash:'KeyK'}
        for (let i=0;i<list.length;) {
          const k=list[i]
          const down=new Set()
          if (k.axis>0) down.add('KeyD')
          else if (k.axis<0) down.add('KeyA')
          if (k.crouch) down.add('KeyS')
          if (k.jump || (k.jumpHold && buttons.has('Space'))) down.add('Space')
          for (const code of buttons) if (!down.has(code)) { press('keyup',code);buttons.delete(code) }
          for (const code of down) if (!buttons.has(code)) {press('keydown',code);buttons.add(code)}
          for (const [key,code] of Object.entries(eventCodes)) if (k[key]) {
            press('keydown',code);press('keyup',code)
          }
          let length=1
          while(length<8 && i+length<list.length && !Object.keys(eventCodes).some(key=>k[key])
            && JSON.stringify(k)===JSON.stringify(list[i+length])) length++
          time+=length*dt*1000+.000001
          for (const f of raf.splice(0)) f(time)
          i+=length
        }
        return [time,JSON.parse(localStorage.getItem('dusk.bridge.web.2')),document.querySelector('#endtitle').textContent]
      }
    })
    await page.goto(file.href)
    await page.waitForSelector('#start')
    await page.keyboard.press('Enter')
    let result
    for (let i=0;i<inputs.length;i+=500) {
      result=await page.evaluate(([frames,dt])=>window.runFrames(frames,dt),[inputs.slice(i,i+500),DT])
    }
    console.log(name,result)
    equal(result[1].won,true)
    equal(result[1].whip,inputs===complete)
    equal(result[2],'长桥已通行')
    await page.keyboard.press('Enter')
    await page.keyboard.press('Escape')
    await page.waitForSelector('#pausepage')
    await page.reload()
    await page.waitForSelector('#start')
    equal(await page.locator('#start').textContent(),'继续旅程')
    await page.keyboard.press('Enter')
    await page.keyboard.press('Escape')
    equal(await page.locator('#where').textContent(),'桥头岗')
    await page.locator('#restart').evaluate(el=>el.click())
    await page.locator('#cancel').evaluate(el=>el.click())
    equal(await page.evaluate(()=>JSON.parse(localStorage.getItem('dusk.bridge.web.2')).won),true)
    await page.locator('#restart').evaluate(el=>el.click())
    await page.locator('#reset').evaluate(el=>el.click())
    equal(await page.evaluate(()=>JSON.parse(localStorage.getItem('dusk.bridge.web.2')).won),false)
    assert.deepEqual(errors,[])
  } finally { await browser.close() }
}
if (process.argv.includes('--browser')) {
  await browserRun('chromium',complete)
  await browserRun('webkit',quick)
}
