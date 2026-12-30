'use strict';
const byId=id=>document.getElementById(id);
const view=byId('screen'),deck=byId('device'),overlay=byId('overlay'),content=byId('panelContent');
const pad=byId('dpad'),sound=new Sound();
let game,render,menu='',canSave=true,loaded=false;
let previousTime=0,elapsed=0;
function load(){
  try{return validatedSave(JSON.parse(localStorage.getItem(saveKey)));}
  catch(e){canSave=false;return null;}
}
function storeState(text){
  try{localStorage.setItem(saveKey,text);canSave=true;}
  catch(e){canSave=false;}
}
try{sound.enabled=localStorage.getItem(saveKey+'-sound')!=='off';}catch(e){}
function respond(event,data){
  if(event==='sound')sound.play(data);
  if(event==='save')storeState(data);
  if(event==='room'){
    byId('roomName').textContent=ROOMS[data-1].name;
    byId('roomNumber').textContent=padNum(data);
  }
  if(event==='end')show(data);
}
const mapKeys={
  ArrowLeft:'left',ArrowRight:'right',ArrowUp:'up',ArrowDown:'down',
  KeyZ:'a',Space:'a',KeyA:'a',KeyX:'b',KeyB:'b',KeyQ:'l',KeyL:'l',KeyW:'r',KeyR:'r',
};
const onScreen=Object.fromEntries([...document.querySelectorAll('[data-key],[data-dir]')].map(el=>[el.dataset.key||el.dataset.dir,el]));
const touches=new Map(),keyboard=new Map();
let pressed={},edges={},flashUntil={},padBox=null,buttonsBox=null;
function refreshControls(){
  const now=performance.now(), next={};
  for(const key of keyboard.values())next[key]=true;
  for(const t of touches.values())for(const key of t.keys)next[key]=true;
  for(const name of controlNames){
    if(next[name]&&!pressed[name]){
      edges[name]=true;
      flashUntil[name]=now+68;
    }
  }
  pressed=next;
  paintControls(now);
}
let needPaint=false;
function paintControls(now){
  needPaint=false;
  let arrow=false;
  for(const name of controlNames){
    const hold=flashUntil[name]>now;
    const down=!!pressed[name]||hold;
    if(hold)needPaint=true;
    onScreen[name].classList.toggle('pressed',down);
    if(down&&['left','right','up','down'].includes(name))arrow=true;
  }
  pad.classList.toggle('active',arrow);
}
function clearKeys(){
  touches.clear();keyboard.clear();
  pressed={};edges={};flashUntil={};paintControls(0);
  if(game){
    game.prev={};
    for(const f of ['jumpBuf','slashBuf','evadeBuf','spellBuf','upBuf'])game.p[f]=0;
  }
}
function measure(){
  padBox=pad.getBoundingClientRect();
  buttonsBox=Object.entries(onScreen).filter(([k])=>'ablr'.includes(k)&&k.length===1).map(([k,el])=>[k,el.getBoundingClientRect()]);
}
function dpadKeys(x,y){
  const b=padBox;
  const u=(x-b.left)/b.width-.5,v=(y-b.top)/b.height-.5;
  const ax=Math.abs(u),ay=Math.abs(v);
  if(Math.hypot(ax,ay)<.105||Math.max(ax,ay)>.86)return [];
  const keys=[];
  if(ax>ay*.58)keys.push(u>0?'right':'left');
  if(ay>ax*.58)keys.push(v>0?'down':'up');
  return keys;
}
function hitKey(x,y,extra=1.38){
  let result='',d=Infinity;
  for(const [name,b] of buttonsBox){
    const dx=Math.abs((x-b.left)/b.width-.5)*2,dy=Math.abs((y-b.top)/b.height-.5)*2;
    const norm='ab'.includes(name)?Math.hypot(dx,dy):Math.max(dx,dy);
    if(norm<d&&norm<extra){d=norm;result=name;}
  }
  return result;
}
function onDown(e){
  if(!loaded||menu||e.button!==0||e.target.closest('[data-ui]'))return;
  measure();
  const {clientX:x,clientY:y,pointerId:id}=e;
  let isPad=!!e.target.closest('#dpad');
  if(!isPad){
    const b=padBox;
    isPad=x>b.left-b.width*.11&&x<b.right+b.width*.11&&y>b.top-b.height*.11&&y<b.bottom+b.height*.11;
  }
  const key=e.target.closest('[data-key]')?.dataset.key||hitKey(x,y);
  if(!isPad&&!key)return;
  e.preventDefault();
  sound.start();
  try{deck.setPointerCapture(id);}catch(err){}
  touches.set(id,{pad:isPad,keys:isPad?dpadKeys(x,y):[key]});
  refreshControls();
}
function onMove(e){
  const t=touches.get(e.pointerId);
  if(!t)return;
  e.preventDefault();
  const x=e.clientX,y=e.clientY;
  if(t.pad)t.keys=dpadKeys(x,y);
  else{
    const next=hitKey(x,y,1.65);
    t.keys=next?[next]:[];
  }
  refreshControls();
}
function onUp(e){
  if(touches.delete(e.pointerId))refreshControls();
}
deck.addEventListener('pointerdown',onDown);
deck.addEventListener('pointermove',onMove);
for(const evt of ['pointerup','pointercancel','lostpointercapture'])deck.addEventListener(evt,onUp);
window.addEventListener('resize',()=>{clearKeys();measure();});
window.addEventListener('orientationchange',clearKeys);
for(const type of ['contextmenu','dragstart','selectstart','gesturestart','gesturechange','gestureend']){
  document.addEventListener(type,e=>e.preventDefault(),{passive:false});
}
document.addEventListener('touchmove',e=>{if(!menu||!e.target.closest('.panel'))e.preventDefault();},{passive:false});
document.addEventListener('keydown',e=>{
  if(!loaded||e.ctrlKey||e.metaKey||e.altKey)return;
  const code=e.code;
  if(code==='Escape'||code==='KeyP'||code==='Enter'){
    if(code==='Enter'&&document.activeElement?.matches('button:focus-visible'))return;
    e.preventDefault();
    if(e.repeat)return;
    if(menu==='dead')doAction('revive');
    else if(menu==='win')doAction('explore');
    else if(menu==='reset')show('pause');
    else doAction(menu?'resume':'pause');
    return;
  }
  if(code==='Tab'||code==='KeyM'){
    if(code==='Tab'&&menu&&document.activeElement?.closest('#overlay'))return;
    e.preventDefault();if(e.repeat||['dead','win','reset'].includes(menu))return;
    doAction(menu==='map'?'resume':'map');return;
  }
  if(code==='KeyF'&&!e.repeat){doAction('full');return;}
  if(code==='KeyS'&&!e.repeat){doAction('sound');return;}
  const name=mapKeys[code];
  if(!name)return;
  if(menu){
    if(code==='Space'&&document.activeElement?.matches('button:focus-visible'))return;
    e.preventDefault();
    if(!e.repeat&&['a','b'].includes(name)&&menu!=='reset'){
      doAction(menu==='dead'?'revive':menu==='win'?'explore':'resume');
    }
    return;
  }
  e.preventDefault();
  if(e.repeat)return;
  sound.start();
  keyboard.set(code,name);refreshControls();
});
document.addEventListener('keyup',e=>{if(keyboard.delete(e.code)){e.preventDefault();refreshControls();}});
function suspend(){
  clearKeys();
  if(!loaded)return;
  if(!menu&&!game.idle&&!game.end)show('pause',true);
  sound.off();
}
window.addEventListener('blur',suspend);
document.addEventListener('visibilitychange',()=>{if(document.hidden)suspend();});
window.addEventListener('pagehide',()=>{if(loaded&&!game.end)game.save();sound.off();});
const icon=id=>'<svg aria-hidden="true"><use href="#i-'+id+'"/></svg>';
const heading=title=>'<h2 id="panelTitle">'+title+'</h2>';
const btn=(action,label,cls='',ico='')=>'<button type="button" data-ui="'+action+'" class="btn '+cls+'">'+(ico?icon(ico):'')+label+'</button>';
const ornament='<svg class="orn"><use href="#i-mark"/></svg>';
function mapGraphic(){
  const p=(r)=>[22+r.grid[0]*43,22+r.grid[1]*43];
  let svg='<svg class="map" viewBox="0 0 431 131" role="img" aria-label="二十个房间的路线">';
  for(const r of ROOMS){
    const [x,y]=p(r);
    const links=[...(r.right?[[r.right]]:[]),...(r.links||[]).filter(v=>v[0]>r.id)];
    for(const [n,,,,key] of links){
      const [xx,yy]=p(ROOMS[n-1]),open=game.has(key);
      svg+='<path d="M'+x+' '+y+'L'+xx+' '+yy+'" stroke="'+(open?'#a58a64':'#76465d')+'" stroke-width="2.5" '+(open?'':'stroke-dasharray="3 2"')+'/>';
      if(!open)svg+='<circle cx="'+(x+xx)/2+'" cy="'+(y+yy)/2+'" r="3.5" fill="#d37279"/>';
    }
  }
  for(const r of ROOMS){
    const [x,y]=p(r),visited=game.s.visited.includes(r.id),current=game.room.id===r.id;
    const boss=!!r.seal&&!game.has(r.seal);
    const color=current?'#ffdf95':boss?'#f28a8d':r.shrine?'#7ee7e4':visited?'#d2b688':'#666983';
    const fill=current?'#e8c383':visited?'#4a3c44':'#14182d';
    svg+='<g transform="translate('+x+','+y+')"><rect x="-16" y="-12" width="32" height="24" rx="3" stroke="'+color+'" stroke-width="'+(current?2:1.3)+'" fill="'+fill+'"/>';
    svg+='<text y="-.5" fill="'+(current?'#231933':color)+'">'+padNum(r.id)+'</text>';
    if(r.shrine||boss||current)svg+='<path d="M-4 -14L0 -18L4 -14L0 -10Z" fill="'+color+'"/>';
    svg+='</g>';
  }
  return svg+'</svg>';
}
function abilities(){
  return '<div class="abilities">'+['wing','star','ember'].map(k=>
    '<span class="'+(game.has(k)?k+'-seal':'')+'">'+seals[k][0]+'</span>').join('')+'</div>';
}
function stats(){
  const s=game.s;
  return '<div class="stats"><span>探索<b>'+s.visited.length+' / 20</b></span><span>遗物<b>'+s.relics.length+' / '+ROOMS.filter(r=>r.relic).length+'</b></span><span>击败<b>'+s.kills+'</b></span><span>用时<b>'+shortTime(s.frames/60)+'</b></span></div>';
}
function panelHTML(page){
  const s=game.s, p=game.p;
  const place='<p class="chapter">'+padNum(s.room)+'　'+game.room.name+'　·　LV.'+game.lv+'</p>';
  const goal='<div class="quests"><p class="lead">'+game.goal+'</p>'+abilities()+'</div>';
  const continuation=btn('resume','继续游戏','primary','play');
  if(page==='map')return heading('城堡地图')+place+mapGraphic()+
    '<div class="mapkey"><span><b style="color:#ffe2a0">■</b>当前</span><span><b style="color:#82ebeb">◇</b>祭坛</span><span><b style="color:#f28a8d">◇</b>首领</span><span><b style="color:#d37279">●</b>封印</span></div>'+
    goal+stats()+'<div class="btnrow">'+btn('pause','操作说明')+continuation+'</div>';
  if(page==='pause'){
    const guide=[['← →','左右移动'],['↑','进门 / 使用祭坛'],['A','跳跃 · 长按高跳'],['B','挥剑 · 长按连斩'],['L','后撤闪避'],['R','星火 · 消耗 10 MP'],['↓ + A','滑铲 / 穿下平台'],['↓ + B','蹲下挥剑']];
    return heading('游戏暂停')+place+
      '<div class="stats"><span>生命<b>'+p.hp+'/'+game.maxHp+'</b></span><span>魔力<b>'+Math.floor(p.mp)+'/'+game.maxMp+'</b></span><span>攻击<b>'+game.atk+'</b></span></div>'+
      '<div class="guide">'+guide.map(([k,v])=>'<div><b>'+k+'</b>'+v+'</div>').join('')+'</div>'+
      '<p class="note">'+(canSave?'进房自动保存 · 复活点　'+ROOMS[s.checkpoint-1].name:'此浏览器禁止本地存档，刷新会丢失进度')+'</p>'+
      '<div class="btnrow">'+btn('map','地图','','map')+continuation+'</div>'+
      '<div class="smallrow"><button class="utility sound" data-ui="sound" aria-label="声音">'+icon('volume')+'</button><button class="utility full" data-ui="full" aria-label="全屏">'+icon('full')+'</button><button class="textbtn" data-ui="reset">重新开始</button></div>';
  }
  if(page==='reset')return heading('重新开始')+ornament+'<p>这将清除当前存档，回到暮色长桥。</p><div class="btnrow">'+btn('pause','取消','primary')+btn('restart','清除并开始','danger')+'</div>';
  if(page==='dead')return heading('余火未熄')+ornament+'<p>在「'+ROOMS[s.checkpoint-1].name+'」重新醒来。<br>保留已取得的印记与遗物。</p>'+stats()+'<div class="btnrow">'+btn('revive','复活','primary','play')+'</div>';
  if(page==='win')return heading('暮钟之誓')+ornament+'<p>最后一声钟响，永夜散去。<br>月下城迎来了黎明。</p>'+stats()+abilities()+'<div class="btnrow">'+btn('explore','继续探索','primary','play')+'</div>';
  return '';
}
function show(page,silent=false){
  if(!game)return;
  if(!page){
    overlay.hidden=true;
    menu='';
    game.mode='play';
    sound.quiet=false;
    sound.start();
    if(!silent)sound.play('pause');
    previousTime=0;elapsed=0;clearKeys();
    deck.inert=false;document.querySelector('header').inert=false;
    return;
  }
  if(game.end&&!['dead','win'].includes(page))return;
  if(!silent&&!menu){sound.start();sound.play('pause');}
  menu=page;game.mode=page;
  clearKeys();sound.quiet=true;
  deck.inert=true;document.querySelector('header').inert=true;
  if(!game.end&&!game.transition)game.save();
  content.innerHTML=panelHTML(page);
  overlay.hidden=false;
  byId('close').hidden=page==='win'||page==='dead';
  document.querySelector('.panel').scrollTop=0;
  updateIcons();
}
function isFull(){return !!(document.fullscreenElement||document.webkitFullscreenElement);}
function updateIcons(){
  document.querySelectorAll('.sound').forEach(b=>{
    b.innerHTML=icon(sound.enabled?'volume':'muted');
    b.setAttribute('aria-label',sound.enabled?'关闭声音':'开启声音');
    b.title=sound.enabled?'关闭声音 (S)':'开启声音 (S)';
  });
  const root=document.documentElement;
  document.querySelectorAll('.full').forEach(b=>{
    b.hidden=!(root.requestFullscreen||root.webkitRequestFullscreen);
    b.innerHTML=icon(isFull()?'exit':'full');
    b.setAttribute('aria-label',isFull()?'退出全屏':'进入全屏');
    b.title=isFull()?'退出全屏 (F)':'全屏 (F)';
  });
}
async function fullscreen(){
  const root=document.documentElement;
  try{
    if(isFull()){
      await (document.exitFullscreen||document.webkitExitFullscreen).call(document);
    }else{
      await (root.requestFullscreen||root.webkitRequestFullscreen).call(root);
      if(navigator.maxTouchPoints>0&&screen.orientation?.lock)screen.orientation.lock('landscape').catch(()=>{});
    }
  }catch(e){if(!menu)game.tip('无法全屏','可将手机横过来游玩','#ffc787');}
  updateIcons();
}
document.addEventListener('fullscreenchange',updateIcons);
document.addEventListener('webkitfullscreenchange',updateIcons);
function doAction(action){
  if(!loaded)return;
  if(action==='full'){fullscreen();return;}
  if(action==='sound'){
    sound.enabled=!sound.enabled;
    if(sound.enabled){sound.start();sound.play('pause');}else sound.off();
    try{localStorage.setItem(saveKey+'-sound',sound.enabled?'on':'off');}catch(e){}
    updateIcons();return;
  }
  if(action==='restart'){
    game=new Game(null,respond);game.save();
    show('',true);render.draw(game);return;
  }
  if(action==='revive'){game.respawn();show('',true);sound.play('shrine');return;}
  if(action==='explore'){
    game.end=0;game.idle=false;game.save();show('',true);return;
  }
  if(game.end)return;
  if(action==='resume')show('');
  if(['pause','map','reset'].includes(action))show(action);
}
document.addEventListener('click',e=>{
  const el=e.target.closest('[data-ui]');
  if(el){doAction(el.dataset.ui);el.blur();}
  else if(e.target===overlay&&!game.end)show('');
});
function frame(now){
  if(!previousTime)previousTime=now;
  const dt=Math.min(100,Math.max(0,now-previousTime));
  previousTime=now;
  if(!menu){
    elapsed+=dt;
    let n=0;
    while(elapsed>=1000/60 && !menu && n<6){
      // 极短轻触可能落在相邻两帧之间，至少向逻辑层传递一次方向。
      let input=pressed;
      if((edges.left||edges.right||edges.up||edges.down)){
        input={...pressed};
        if(!input.left&&!input.right){
          if(edges.left)input.left=true;
          else if(edges.right)input.right=true;
        }
        if(!input.up&&!input.down){
          if(edges.up)input.up=true;
          else if(edges.down)input.down=true;
        }
      }
      game.step(input,edges);edges={};n++;
      elapsed-=1000/60;
    }
    if(n)render.draw(game);
    sound.schedule(game);
  }
  if(needPaint)paintControls(now);
  requestAnimationFrame(frame);
}
async function boot(){
  const art={};
  updateIcons();
  await Promise.all(Object.entries(PACK).map(([name,uri])=>new Promise((resolve,reject)=>{
    const im=new Image();
    im.onload=()=>{art[name]=im;resolve();};im.onerror=()=>reject(Error('无法读取场景 '+name));im.src=uri;
  })));
  game=new Game(load(),respond);
  render=new Renderer(byId('world'),byId('labels'),art);
  render.draw(game);
  loaded=true;measure();byId('loader').hidden=true;
  requestAnimationFrame(frame);
}
boot().catch(err=>{byId('loader').textContent='加载失败，请重新打开页面';console.error(err);});
