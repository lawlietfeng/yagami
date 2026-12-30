// 所有坐标都用同一套世界单位。按固定物理步长模拟，画帧与显示刷新率分开。
export const W = 960, H = 540, DT = 1 / 120, UNIT = 1.15
export const clamp = (n, a, b) => Math.max(a, Math.min(b, n))
export const mix = (a, b, t) => a + (b - a) * t
export const smooth = t => { t = clamp(t, 0, 1); return t * t * (3 - 2 * t) }
export const approach = (a, b, delta) => a + clamp(b - a, -delta, delta)
export const near = (a, x, y, r = 58) => Math.abs(a.x - x) < r && Math.abs(a.y - y) < 28
export const sign = (x, fallback = 1) => Math.sign(x) || fallback
export const TAU = Math.PI * 2
export const SKILLS = {
  bat: {name: '暮翼突袭', foe: '暮翼蝠', key: 'L', cd: 2.4},
  spider: {name: '悬丝牵引', foe: '吊索蛛', key: 'I', cd: 1.85}
}
export const PITY = 5, CHANCE = 0.30
export const BOSS_GUARD = 268
export const WEAPONS = ['旅人旧剑', '悬丝鞭刃']

// 平台依次为左界、右界、落脚高度与材质。支路和主线共用一座吊桥塔。
export const ROOMS = {
  chapel: {
    name: '桥头礼拜堂', w: 960, floor: [[0,960,419,'chapel']],
    altars: [], enemies: [], right: 'span'
  },
  span: {
    name: '西岸长桥', w: 2380, left: 'chapel', right: 'tower',
    floor: [[0,530,376,'span'],[658,1130,376,'span'],[1360,1830,376,'span'],
      [1960,2380,376,'span'],[1000,1490,492,'lower'],
      [902,1056,279,'ledge'],[1124,1262,203,'ledge'],[1344,1490,279,'ledge']],
    altars: [[92,376]], enemies: [
      ['bat',374,376],['bat',811,376],['bat',1205,203],['guard',1534,376],
      ['bat',1740,376],['bat',2162,376]]
  },
  tower: {
    name: '吊桥塔', w: 1950, left: 'span', right: 'post',
    floor: [[0,1440,434,'stone'],[1660,1950,434,'stone'],
      [280,485,338,'ledge'],[558,732,242,'ledge'],[320,474,147,'ledge'],
      [795,978,324,'ledge'],[1050,1400,222,'ledge']],
    altars: [[94,434],[1764,434]], enemies: [
      ['spider',401,338],['spider',696,434],['bat',886,324],
      ['spider',1140,222],['spider',1310,434]]
  },
  nest: {
    name: '鸦巢', w: 1410, left: 'tower',
    floor: [[0,392,417,'stone'],[392,790,488,'lower'],[790,1410,417,'stone'],
      [285,448,318,'ledge'],[526,714,235,'ledge'],[771,934,329,'ledge'],
      [993,1341,230,'ledge']],
    altars: [], enemies: [['bat',260,417],['bat',585,235],['spider',874,329],
      ['spider',1095,230]]
  },
  post: {
    name: '桥头岗', w: 960, left: 'tower', floor: [[0,960,413,'stone']],
    altars: [], enemies: []
  }
}
export const DOOR = [396,147], WINCH = [1320,222], WHIP = [1203,230], DEW = [1045,492]
export const START = {
  chapel: ['chapel',318,419], span: ['span',58,376], tower: ['tower',55,434],
  nest: ['nest',72,417], gate: ['tower',1770,434], post: ['post',78,413]
}
export const fresh = () => ({
  v:1, anchor:'chapel', weapon:0, whip:false, dew:false, bridge:false, won:false,
  kills:{bat:0,spider:0}, skills:{bat:false,spider:false}, deaths:0, visits:['chapel']
})
export function restore(raw) {
  const d = fresh()
  if (!raw || raw.v !== 1 || !Object.hasOwn(START, raw.anchor)) return null
  for (const key of ['whip','dew','bridge','won']) d[key] = raw[key] === true
  d.weapon = Number(d.whip && raw.weapon === 1)
  d.anchor = !d.bridge && ['gate','post'].includes(raw.anchor) ? 'tower' : raw.anchor
  const count = n => Number.isSafeInteger(n) && n >= 0 ? n : 0
  d.deaths = count(raw.deaths)
  for (const type of Object.keys(SKILLS)) {
    d.kills[type] = count(raw.kills?.[type])
    d.skills[type] = raw.skills?.[type] === true || d.kills[type] >= PITY
  }
  if (Array.isArray(raw.visits)) d.visits = Object.keys(ROOMS).filter(r => raw.visits.includes(r))
  return d
}

// 挂环附在现有断桥和塔顶，不改变原有步行通路。
export const RINGS = {
  span: [[592,128],[1240,87],[1894,127]],
  tower: [[538,79],[1071,76],[1552,148]],
  nest: [[597,83],[982,78]],
  post: [[482,135]]
}

// 招式的起落帧以各自图集为准，连击只在收招窗口接入。
export const MOVES = {
  // 首个有效帧，末个有效帧，可接续帧，帧率，伤害，削韧
  s_cross: [4,9,11,60,16,14], s_diagonal: [6,10,13,60,19,20],
  s_lift: [5,10,13,60,25,35], s_rush0: [4,9,11,60,19,16],
  s_rise: [4,10,11,60,24,19], s_level: [4,9,12,60,23,18],
  s_fall: [5,10,12,60,26,23], s_duck: [4,9,11,60,19,17],
  s_pierce: [4,10,12,60,37,42], s_plunge:[5,13,23,60,34,42],
  w_cast: [7,13,21,60,18,17], w_reel: [10,17,24,60,35,47],
  w_air: [6,14,18,58,25,20], w_low: [6,13,18,58,20,18]
}
export const rightOrLeft = face => face > 0 ? '_r' : '_l'
export function traveller(x,y,face) {
  return {x,y,face,vx:0,vy:0,ground:true,low:false,step:0,air:0,land:0,slide:0,
    dodge:0, dodgeCd:0, iframe:0, stun:0, flash:0, coyote:.09, drop:null,
    combo:0, chain:0, attack:null, bat:0, spider:0, jumpReleased:false,
    action:null, launch:null, pursuit:0, chase:0, riposte:0, relay:0,
    airborneHits:0, follow:null, momentum:0, afterglow:0, change:0,
    safeX:x,safeY:y}
}
export function foe(kind,x,y) {
  const boss = kind === 'boss', soldier = boss || kind === 'guard'
  const max = {bat:43,spider:80,guard:128,boss:1120}[kind]
  return {kind, boss, soldier, x, y:soldier?y:y-(kind==='bat'?122:108),
    home:x, spawnY:y, floor:y, face:-1, state:'idle', age:0, time:0, max, hp:max,
    poise:0, flash:0, recoil:0, web:0, mark:0, pull:null, active:false, delay:0, serial:0, phase:1,
    radius:boss?33:soldier?21:24, height:boss?116:soldier?75:34,
    size:boss?1.66:1.1, telegraph:0, vx:0, vy:0, strike:false}
}
export const phase = (e, state) => { e.state=state; e.age=0; e.strike=false }
export const centre = e => e.soldier ? e.y - e.height*.5 : e.y

// 线段对扩大的受击框。武器根部及相邻采样间扫过的部分都纳入判定。
export function touches(ax,ay,bx,by,x,y,w,h) {
  const dx=bx-ax, dy=by-ay, ox=(ax+bx)*.5-x, oy=(ay+by)*.5-y
  return Math.abs(ox)<=w+Math.abs(dx)*.5 && Math.abs(oy)<=h+Math.abs(dy)*.5 &&
    Math.abs(ox*dy-oy*dx)<=w*Math.abs(dy)+h*Math.abs(dx)+.001
}
export function swept(line, prev, x,y,w,h) {
  if (touches(...line,x,y,w,h)) return true
  if (!prev) return false
  for (let t=0; t<=1; t+=.25) {
    if (touches(mix(prev[0],prev[2],t),mix(prev[1],prev[3],t),
        mix(line[0],line[2],t),mix(line[1],line[3],t),x,y,w,h)) return true
  }
  return false
}

