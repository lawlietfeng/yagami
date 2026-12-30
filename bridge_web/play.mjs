import { Journey } from './game.mjs'
import { fresh, restore, SKILLS, PITY, ROOMS, WEAPONS, DT, W, H } from './rules.mjs'
import { Painter } from './paint.mjs'

const $=id=>document.getElementById(id)
const SAVE='dusk.bridge.web.2', MUTE=SAVE+'.muted'
let writable=true, resumed=null, muted=false
try {
  muted=localStorage.getItem(MUTE)==='yes'
  resumed=restore(JSON.parse(localStorage.getItem(SAVE)||'null'))
  localStorage.setItem(MUTE,muted?'yes':'no')
} catch { writable=false }
function save(data) {
  resumed=restore(data)
  if (!writable) return
  try { localStorage.setItem(SAVE,JSON.stringify(data)) }
  catch { writable=false; warn('浏览器未允许存档，本次进度仅在此页面有效。') }
}
let alertTimer
function warn(text) {
  $('audio-note').textContent=text
  $('audio-note').hidden=false
  clearTimeout(alertTimer)
  alertTimer=setTimeout(()=>$('audio-note').hidden=true,4700)
}

// 音效只在玩家第一次操作后启动。浏览器禁用声音时，游戏仍可继续。
const audioSamples={}
let audioCtx=null, master=null, air=null
function unlockSound() {
  if (muted) return
  try {
    if (audioCtx) {
      if (audioCtx.state==='suspended') audioCtx.resume().catch(()=>{})
      return
    }
    audioCtx=new (window.AudioContext||window.webkitAudioContext)({latencyHint:'interactive'})
    master=audioCtx.createGain()
    master.gain.value=.62
    const limiter=audioCtx.createDynamicsCompressor()
    limiter.threshold.value=-10
    limiter.knee.value=5
    limiter.ratio.value=7
    limiter.attack.value=.003
    limiter.release.value=.13
    master.connect(limiter).connect(audioCtx.destination)
    air=audioCtx.createBuffer(1,Math.floor(audioCtx.sampleRate*.62),audioCtx.sampleRate)
    const samples=air.getChannelData(0)
    let seed=6117
    for(let i=0;i<samples.length;i++) {
      seed=(Math.imul(1664525,seed)+1013904223)>>>0
      samples[i]=seed/2147483648-1
    }
    for (const [key,url] of Object.entries(bundle.audio)) {
      const bytes=Uint8Array.from(atob(url.split(',')[1]),c=>c.charCodeAt(0))
      audioCtx.decodeAudioData(bytes.buffer).then(buf=>{audioSamples[key]=buf}).catch(()=>{})
    }
  } catch { audioCtx=null }
}
function tone(hz,len,level,delay=0,end=hz) {
  if (!audioCtx || muted || !master) return
  const at=audioCtx.currentTime+delay, node=audioCtx.createOscillator(), g=audioCtx.createGain()
  node.frequency.setValueAtTime(hz,at)
  node.frequency.exponentialRampToValueAtTime(end,at+len)
  g.gain.setValueAtTime(.0001,at)
  g.gain.exponentialRampToValueAtTime(level,at+.009)
  g.gain.exponentialRampToValueAtTime(.0001,at+len)
  node.connect(g);g.connect(master)
  node.start(at);node.stop(at+len+.03)
}
function bell(base,delay=0) {
  for (const [mul,vol,time] of [[1,.13,3],[2.01,.075,1.9],[2.74,.035,1.4],[4.04,.015,.66]])
    tone(base*mul,time,vol,delay)
}
// 一小段带通气流加速到触点，峰值跟随腕部弹开和鞭梢伸直的瞬间。
function rush(from,to,duration,volume,peak=.15,delay=0) {
  if(!air) return
  const t=audioCtx.currentTime+delay, s=audioCtx.createBufferSource()
  const bp=audioCtx.createBiquadFilter(), amp=audioCtx.createGain()
  s.buffer=air
  bp.type='bandpass'
  bp.Q.value=.86
  bp.frequency.setValueAtTime(from,t)
  bp.frequency.exponentialRampToValueAtTime(to,t+duration)
  amp.gain.setValueAtTime(.0001,t)
  amp.gain.linearRampToValueAtTime(volume,t+duration*peak)
  amp.gain.exponentialRampToValueAtTime(.0001,t+duration)
  s.connect(bp).connect(amp).connect(master)
  s.start(t)
  s.stop(t+duration)
}
const combatSounds={
  unfold() { rush(310,2300,.19,.25,.54);tone(266,.07,.039,.03,591) },
  snap() {
    rush(6400,2100,.09,.79,.02)
    rush(1450,196,.14,.48,.04,.007)
    tone(191,.088,.21,0,47)
    tone(3420,.102,.041,.011,2010)
  },
  reel() {rush(490,1840,.217,.31,.48);tone(417,.17,.047,.04,722)},
  sweep() {rush(1850,128,.29,.54,.11);tone(160,.18,.22,0,52)},
  whipHit() {rush(3210,490,.093,.38,.03);tone(105,.1,.17,0,36)},
  drawEdge() {rush(830,4120,.143,.46,.52);rush(465,98,.135,.32,.34,.033)},
  cleave() {rush(2840,188,.202,.69,.46);tone(241,.131,.11,.052,54)},
  upper() {rush(355,3110,.208,.49,.47);tone(170,.16,.105,.019,451)},
  edgeHit() {tone(162,.084,.22,0,49);rush(4150,914,.058,.38,.04)},
  cleaveHit() {
    tone(136,.159,.32,0,39)
    rush(3180,342,.095,.51,.02)
    tone(1780,.16,.046,.008,1200)
  },
  launch() {rush(175,1400,.27,.28,.13);tone(86,.17,.18,0,49);tone(670,.25,.045,0,1313)},
  thrust() {rush(2754,566,.112,.52,.41);tone(222,.078,.1,0,85)},
  dive() {rush(1821,224,.231,.32,.49);tone(396,.165,.07,0,92)},
  crash() {rush(614,196,.39,.72,.05);tone(144,.3,.42,0,32);tone(1678,.33,.039,0,1523)},
  block() {rush(3825,1330,.079,.23);tone(1516,.11,.084);tone(2210,.17,.049)},
  veil() {
    rush(2080,120,.32,.37,.12)
    for(let i=0;i<4;i++) rush(340+86*i,1800,.097,.17,.39,i*.045)
    tone(225,.238,.114,0,64)
  },
  form() {rush(270,2748,.151,.33,.36);tone(380,.172,.062,0,154)},
  echo() {tone(880,.3,.061);tone(1320,.21,.044,.02);rush(2149,197,.158,.22)},
  cast() {rush(490,4051,.139,.34,.3);tone(354,.108,.076,0,958)},
  link() {tone(686,.251,.064);tone(1031,.13,.064);rush(3121,297,.23,.28,.18)},
  release() {rush(2617,399,.242,.26,.09);tone(543,.16,.06,0,300)},
  dry() {tone(277,.11,.044,0,158)}
}
function sound(name) {
  if (!audioCtx || !master || muted) return
  if(Object.hasOwn(combatSounds,name)) { combatSounds[name]();return }
  if (name==='start' || name==='rest') return bell(name==='start'?220:330)
  if (name==='win') { bell(220);bell(329.63,.32);bell(440,.67); return }
  if (name==='boss') { bell(98);tone(78,.94,.28,.05,43);return }
  if (name==='jump') return tone(122,.18,.055,0,251)
  if (name==='land') return tone(93,.12,.1,0,48)
  const [key,rate,level]=({
    dash:['swing',.78,.29],wing:['swing',1.55,.18],
    equip:['pickup',1.5,.25],bridge:['break',.72,.69],hurt:['hurt',1,.49],
    strike:['strike',1,.49],soul:['soul',1,.66],down:['down',1,.76]
  })[name]||[name,1,.37]
  if (audioSamples[key]) {
    const s=audioCtx.createBufferSource(), g=audioCtx.createGain()
    s.buffer=audioSamples[key];s.playbackRate.value=rate;g.gain.value=level
    s.connect(g);g.connect(master);s.start()
  }
}
function soundIcon() {
  $('audio').classList.toggle('off',muted)
  $('audio').setAttribute('aria-label',muted?'开启声音':'关闭声音')
  $('audio').title=muted?'开启声音':'关闭声音'
}

let game, view, screenMode='loading', live=false, showTouch=matchMedia('(pointer:coarse)').matches
let last=0, acc=0
const keysDown=new Set(),finger=new Map()
let pressed={}
function clearKeys() {
  keysDown.clear();finger.clear();pressed={}
  for (const element of document.querySelectorAll('[data-btn]')) element.classList.remove('pressed')
  game?.resetButtons()
}
function down(key) {
  return keysDown.has(key) || Array.from(finger.values()).includes(key)
}
function sample() {
  // 同一渲染帧内按下再释放的组合键也需要保留方向。
  const k={...pressed,axis:Number(down('right')||!!pressed.right)-Number(down('left')||!!pressed.left),
    crouch:down('crouch')||!!pressed.crouch,up:down('up')||!!pressed.up,
    jumpHold:down('jump'),attackHold:down('attack')}
  pressed={}
  return k
}
function screen(next) {
  clearKeys()
  screenMode=next
  for (const id of ['loading','title','pausepage','finish','confirm']) $(id).hidden=next!==id
  $('pause').hidden=next!=='play'
  $('utility').hidden=next==='loading'
  $('touch').hidden=!showTouch || next!=='play'
  if (view) view.touch=showTouch
  if (document.activeElement instanceof HTMLButtonElement) document.activeElement.blur()
  last=performance.now();acc=0
}
function start(reset=false,trial=false) {
  unlockSound()
  game=new Journey(bundle.clips,reset||trial?fresh():resumed,{save,sound,trial})
  live=true
  game.save()
  if (!writable && !trial) warn('当前浏览器不能本地存档，关页后进度将丢失。')
  screen('play')
  sound('start')
  showFrame()
}
function title() {
  live=false
  game=new Journey(bundle.clips)
  $('start').textContent=resumed?'继续旅程':'开始旅程'
  const next=resumed?(resumed.anchor==='gate'?'吊桥塔':ROOMS[resumed.anchor].name):'桥头礼拜堂'
  $('entryhint').textContent='T  全武器与招式　　 ·　　 Enter  '+next
  screen('title')
  showFrame()
}
function resetTrial(change=false) {
  if (!game.trial) return
  game.resetTrial(change?!game.duel:game.duel)
  screen('play')
  sound('equip')
  showFrame()
}
function guide() {
  if(game.trial) return game.duel?'卫长蓄力时化蝠绕背，或保持距离，用鞭梢绕过正面格挡。':'按住 J 卷回后，按 Q 切剑接 J 挑空。E 切换对手，R 重试。'
  const d=game.data,r=game.id
  if (r==='chapel') return '沿烛光向右，穿过破损的拱门。'
  if (r==='span') return '跨过断桥，前往吊桥塔。经过祭坛时可以休息，让附近怪物再次出现。'
  if (r==='nest') return d.whip?'回到左侧出口，带着鞭刃返回吊桥塔。':'沿屋梁向右，寻找悬丝鞭刃。'
  if (r==='tower') {
    if (!d.bridge) return '左上方的门通往鸦巢。登上右侧高台，攻击绞盘上方的吊索。'
    return d.whip?'穿过落下的吊桥，去桥头岗挑战守桥卫长。':'左上方的门通往鸦巢。右侧吊桥通往桥头岗。'
  }
  return game.locked || !d.won?'卫长蓄力时会格挡正面攻击。闪到身后，或等他收势再反击。':'长桥已通行。向左返回探索，或到破旗下再次挑战。'
}
function journal() {
  const d=game.data
  $('where').textContent=game.trial?'桥头岗 · 试招':game.room.name
  $('weapon').textContent=WEAPONS[d.weapon]+(d.whip?'  ·  Q 切换':'')
  $('equip').disabled=!d.whip
  $('weaponText').textContent=d.weapon?'点按抽击，远端更强。按住卷回并横扫。':'W + J 挑起，J 追斩。空中 S + J 下劈。'
  for (const k of Object.keys(SKILLS)) {
    const skill=SKILLS[k],has=d.skills[k]
    $(k).textContent=(has?skill.key+'  ·  ':'')+skill.name
    $(k+'Text').textContent=has?(k==='bat'?'穿敌后按 J，剑回身刺，鞭后撤反抽。':'拉回轻敌，借重敌近身。W + I 荡过吊环。'):
      skill.foe+'  '+d.kills[k]+' / '+PITY+'　每次 30%，第 5 次必学'
  }
  $('collection').textContent=game.trial?'已开放两把武器和两种招式':'武器 '+(d.whip?2:1)+'/2　招式 '+(Number(d.skills.bat)+Number(d.skills.spider))+'/2　秘密 '+Number(d.dew)+'/1'
  $('guide').textContent=guide()
  $('restart').textContent=game.trial?'重置试招':'重新开始'
  $('savehint').textContent=game.trial?'试招不影响冒险存档':writable?'进度已保存在本机浏览器中':'本次进度仅在页面打开期间保留'
}
function pause() {
  if (screenMode==='play' && game.mode==='play' && game.hp>0 && !game.victoryTime) {
    journal()
    screen('pausepage')
  } else if (screenMode==='pausepage') screen('play')
}
function ending() {
  const d=game.data, won=game.mode==='won'
  $('endtitle').textContent=won?'长桥已通行':'烛火未熄'
  $('result').textContent=won?'守桥卫长的破旗垂落，城门在暮色中开启。':'已获得的武器、招式和学招进度全部保留。'
  $('summary').textContent=won?'武器 '+(1+Number(d.whip))+'/2　招式 '+(Number(d.skills.bat)+Number(d.skills.spider))+'/2　秘密 '+Number(d.dew)+'/1　倒下 '+d.deaths+' 次':
    game.id==='post'?'横扫时蹲下，突刺和震波时起跳。':'在烛台旁按 E 休息，可以恢复体力并重新刷招。'
  $('proceed').textContent=won?'继续探索':game.id==='post'?'再战卫长':'从此处重试'
  $('again').hidden=!won
  $('retreat').hidden=won||game.id!=='post'
  if (game.trial) {
    $('endtitle').textContent=won?'守桥卫长已败':'烛火未熄'
    $('result').textContent=won?'换一把武器，再试一轮。':'试试化蝠穿身，或用蛛丝抢回主动。'
    $('summary').textContent='试招进度独立于冒险'
    $('proceed').textContent='再次试招'
    $('again').textContent='回到标题'
    $('again').hidden=false
    $('retreat').hidden=true
  } else $('again').textContent='再战卫长'
  screen('finish')
}
function proceed() {
  if(game.trial) return resetTrial()
  if (game.mode==='won') game.resumeAfterWin()
  else if (game.id==='post') retryBoss()
  else game.loadAnchor()
  screen('play')
}
function retryBoss() {
  game.mode='play'
  if (game.data.won) {
    game.enter('post',720,413)
    game.interact()
  } else game.loadAnchor()
  screen('play')
}
function returnToTower() {
  game.mode='play'
  game.hp=game.max
  game.enter('tower',1770,434,-1)
  screen('play')
}
async function toggleFull() {
  try {
    if (document.fullscreenElement) await document.exitFullscreen()
    else await document.documentElement.requestFullscreen()
  } catch { warn('当前浏览器没有允许全屏。') }
}
function refreshTouch() {
  const d=game.data
  for (const [key,has] of [['swap',d.whip],['bat',d.skills.bat],['spider',d.skills.spider]]) {
    const button=document.querySelector('[data-btn="'+key+'"]')
    button.hidden=!has
    const left=game.p[key]||0
    button.style.opacity=left>0?.56:1
  }
  $('interact').hidden=!game.trial && game.context()?.[0]!=='E'
  const label=game.trial?'换敌':'交互'
  if($('interact').textContent!==label) $('interact').textContent=label
  $('againTouch').hidden=!game.trial
}
function showFrame() {
  view.draw(game,live)
  if (live && showTouch) refreshTouch()
}
function animate(now) {
  const delta=Math.max(0,Math.min(.1,(now-last)/1000))
  last=now
  if (screenMode==='play'||screenMode==='title') {
    acc+=delta
    while (acc>=DT) {
      if (live) game.step(sample())
      else { game.time+=DT;game.cloth(DT) }
      acc-=DT
      if (game.mode!=='play') { ending();break }
    }
    showFrame()
  }
  requestAnimationFrame(animate)
}

const KEYMAP={
  ArrowLeft:'left',ArrowRight:'right',ArrowDown:'crouch',ArrowUp:'up',
  KeyA:'left',KeyD:'right',KeyW:'up',KeyS:'crouch',Space:'jump',KeyJ:'attack',
  KeyK:'dash',KeyQ:'swap',KeyL:'bat',KeyI:'spider',KeyE:'use'
}
window.addEventListener('keydown',e=>{
  if (e.metaKey||e.ctrlKey||e.altKey || screenMode==='loading') return
  const key=e.code, action=KEYMAP[key], enter=key==='Enter'||key==='NumpadEnter'
  if (key==='KeyT' && screenMode==='title' && !e.repeat) { e.preventDefault();start(false,true);return }
  if (key==='KeyR' && game.trial && !e.repeat) { e.preventDefault();resetTrial();return }
  if (key==='KeyF') {
    e.preventDefault()
    if (!e.repeat && document.fullscreenEnabled) toggleFull()
    return
  }
  if (key==='Escape' || (key==='Tab' && screenMode==='play')) {
    e.preventDefault()
    if (e.repeat) return
    if (screenMode==='confirm') screen('pausepage')
    else pause()
    return
  }
  if ((enter||key==='Space') && document.activeElement instanceof HTMLButtonElement) return
  if (!action && !enter) return
  e.preventDefault()
  if (e.repeat) return
  if (screenMode==='confirm') return
  if (screenMode==='title') {
    if (!enter && !action) return
    start()
    if (enter || key==='Space') return
  } else if (screenMode==='finish') {
    if (enter || key==='Space') proceed()
    return
  } else if (screenMode==='pausepage') {
    if (enter) pause()
    if (action==='swap' && game.data.whip) {game.select();journal();showFrame()}
    return
  }
  if (screenMode==='play' && action) {
    if (game.trial && action==='use') {resetTrial(true);return}
    keysDown.add(action);pressed[action]=true
  }
})
window.addEventListener('keyup',e=>{keysDown.delete(KEYMAP[e.code])})
function loseFocus() {
  clearKeys()
  if (screenMode==='play') pause()
}
window.addEventListener('blur',loseFocus)
document.addEventListener('visibilitychange',()=>{ if (document.hidden) loseFocus() })
window.addEventListener('resize',()=>{ if (view) {view.resize();showFrame()} })
document.addEventListener('fullscreenchange',()=>{
  $('expand').setAttribute('aria-label',document.fullscreenElement?'退出全屏':'进入全屏')
  $('expand').blur()
})
$('stage').addEventListener('contextmenu',e=>e.preventDefault())
$('stage').addEventListener('pointerdown',e=>{
  if (e.pointerType==='touch' && !showTouch) {
    showTouch=true
    if (view) view.touch=true
    if (screenMode==='play') $('touch').hidden=false
  }
  if (screenMode==='play') unlockSound()
})
function releaseFinger(id) {
  const key=finger.get(id)
  finger.delete(id)
  if (key && !down(key)) document.querySelector('[data-btn="'+key+'"]').classList.remove('pressed')
}
function hold(button,id) {
  if (finger.get(id)===button.dataset.btn) return
  releaseFinger(id)
  finger.set(id,button.dataset.btn)
  button.classList.add('pressed')
  pressed[button.dataset.btn]=true
}
for (const element of document.querySelectorAll('[data-btn]')) {
  element.addEventListener('pointerdown',e=>{
    if (screenMode!=='play') return
    e.preventDefault()
    element.setPointerCapture(e.pointerId)
    hold(element,e.pointerId)
  })
  element.addEventListener('pointermove',e=>{
    if (!['left','right','crouch','up'].includes(finger.get(e.pointerId))) return
    const at=document.elementFromPoint(e.clientX,e.clientY)
    if (at?.closest('.left-pad') && at.dataset.btn) hold(at,e.pointerId)
  })
  for (const type of ['pointerup','lostpointercapture','pointercancel'])
    element.addEventListener(type,e=>releaseFinger(e.pointerId))
}
$('start').onclick=()=>start()
$('trial').onclick=()=>start(false,true)
$('againTouch').onclick=()=>resetTrial()
$('home').onclick=title
$('pause').onclick=pause
$('resume').onclick=pause
$('restart').onclick=()=>game.trial?resetTrial():screen('confirm')
$('cancel').onclick=()=>screen('pausepage')
$('reset').onclick=()=>start(true)
$('proceed').onclick=proceed
$('again').onclick=()=>game.trial?title():retryBoss()
$('retreat').onclick=returnToTower
$('equip').onclick=()=>{game.select();journal();showFrame();$('equip').blur()}
$('expand').hidden=!document.fullscreenEnabled
$('expand').onclick=()=>{toggleFull();$('expand').blur()}
$('audio').onclick=()=>{
  muted=!muted
  unlockSound()
  if (master) master.gain.value=muted?0:.62
  if (!muted) tone(440,.25,.1)
  try { localStorage.setItem(MUTE,muted?'yes':'no') } catch {}
  soundIcon()
  $('audio').blur()
}

async function ready() {
  const art={}
  await Promise.all(Object.entries(bundle.art).map(async ([name,url])=>{
    const im=new Image()
    im.src=url
    await im.decode()
    art[name]=im
  }))
  game=new Journey(bundle.clips)
  view=new Painter($('scene'),art)
  soundIcon()
  title()
  requestAnimationFrame(animate)
}
ready().catch(err=>{
  console.error(err)
  $('loading').textContent='无法加载游戏资源，请在新版 Safari 或 Chrome 中打开完整文件。'
})
