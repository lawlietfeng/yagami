'use strict';
// 音效由短包络与噪声合成，音乐按小节提前排入音频时钟。
class Sound {
  constructor(){
    this.ctx=null;
    this.enabled=true;
    this.quiet=false;
    this.group=0;
    this.notes=0;
    this.next=0;
    this.last={};
    this.score=[
      [[50,57,62,65],[74,0,69,72,77,76,74,0,69,0,65,69]],
      [[46,53,58,62],[70,0,65,69,74,72,70,0,65,0,62,65]],
      [[43,50,58,62],[67,0,70,74,77,79,77,0,74,0,70,67]],
      [[45,52,57,61],[69,73,76,81,0,79,76,73,69,0,0,0]],
      [[50,57,62,65],[77,0,74,69,72,74,69,0,65,0,69,72]],
      [[48,55,60,64],[76,0,72,67,70,72,67,0,64,0,67,70]],
      [[46,53,58,62],[74,0,70,65,69,70,72,0,76,74,70,67]],
      [[45,52,57,61],[69,0,73,76,0,73,69,0,64,0,61,64]],
      [[43,50,55,58],[70,0,0,74,0,72,70,69,67,0,62,65]],
      [[50,57,62,65],[69,0,0,74,0,69,65,64,62,0,65,69]],
      [[46,53,58,62],[70,0,74,77,0,79,81,0,77,74,0,70]],
      [[48,55,60,64],[72,0,76,79,0,81,82,0,79,76,0,72]],
      [[41,48,53,57],[81,0,77,72,0,77,79,0,76,72,0,76]],
      [[43,50,55,58],[77,0,74,70,0,74,76,0,73,69,0,73]],
      [[45,52,57,61],[76,0,0,81,0,76,73,69,67,64,61,57]],
      [[50,57,62,65],[62,0,65,69,0,74,77,0,0,0,0,0]]
    ];
  }
  start(){
    if(!this.enabled)return;
    if(!this.ctx){
      const AC=window.AudioContext||window.webkitAudioContext;
      if(!AC)return;
      try{
        const a=this.ctx=new AC({latencyHint:'interactive'});
        this.vol=a.createGain();this.vol.gain.value=.53;
        const limiter=a.createDynamicsCompressor();limiter.threshold.value=-12;limiter.ratio.value=4;
        this.vol.connect(limiter);limiter.connect(a.destination);
        this.music=a.createGain();this.music.gain.value=.33;this.music.connect(this.vol);
        this.echo=a.createDelay(.6);this.echo.delayTime.value=.236;
        const echoGain=a.createGain();echoGain.gain.value=.2;
        const lowpass=a.createBiquadFilter();lowpass.frequency.value=2700;
        this.echo.connect(lowpass);lowpass.connect(echoGain);echoGain.connect(this.music);echoGain.connect(this.echo);
        this.noise=a.createBuffer(1,Math.round(a.sampleRate*.75),a.sampleRate);
        const data=this.noise.getChannelData(0);
        for(let i=0;i<data.length;i++)data[i]=Math.random()*2-1;
        this.next=a.currentTime+.06;
      }catch(e){this.ctx=null;return;}
    }
    if(this.ctx.state!=='running')this.ctx.resume().catch(()=>{});
  }
  off(){
    if(this.ctx&&this.ctx.state==='running')this.ctx.suspend().catch(()=>{});
  }
  tone(wave,hz,duration,gain,to=0,delay=0,music=false,attack=.005){
    const a=this.ctx;
    if(!a||!this.enabled)return;
    const now=a.currentTime+delay,osc=a.createOscillator(),env=a.createGain();
    osc.type=wave;osc.frequency.setValueAtTime(hz,now);
    if(to>0)osc.frequency.exponentialRampToValueAtTime(to,now+duration);
    env.gain.setValueAtTime(.0001,now);
    env.gain.linearRampToValueAtTime(gain,now+attack);
    env.gain.exponentialRampToValueAtTime(.0001,now+duration);
    osc.connect(env);env.connect(music?this.music:this.vol);
    if(music)env.connect(this.echo);
    osc.start(now);osc.stop(now+duration+.01);
  }
  hiss(hz,to,duration,gain,delay=0){
    const a=this.ctx;
    if(!a)return;
    const now=a.currentTime+delay,src=a.createBufferSource(),f=a.createBiquadFilter(),env=a.createGain();
    src.buffer=this.noise;
    f.type='bandpass';f.frequency.setValueAtTime(hz,now);f.frequency.exponentialRampToValueAtTime(to,now+duration);
    f.Q.value=.86;
    env.gain.setValueAtTime(.0001,now);env.gain.linearRampToValueAtTime(gain,now+.009);
    env.gain.exponentialRampToValueAtTime(.0001,now+duration);
    src.connect(f);f.connect(env);env.connect(this.vol);src.start(now);src.stop(now+duration+.01);
  }
  bell(notes,spacing=.084,gain=.1){
    notes.forEach((hz,i)=>{
      this.tone('triangle',hz,.46,gain,0,i*spacing);
      this.tone('sine',hz*2,.52,gain*.42,0,i*spacing);
    });
  }
  play(id){
    if(!this.enabled||!this.ctx||this.quiet)return;
    const time=this.ctx.currentTime;
    if(time-(this.last[id]??-1)<.042)return;
    this.last[id]=time;
    switch(id){
      case 'jump':this.tone('triangle',190,.12,.16,465);this.hiss(600,2200,.09,.086);break;
      case 'wing':this.bell([550,830,1100],.043,.12);this.hiss(1800,4000,.2,.12);break;
      case 'land':this.hiss(1700,170,.096,.16);this.tone('triangle',128,.08,.11,37);break;
      case 'step':this.hiss(1300,420,.051,.056);this.tone('triangle',91,.057,.064,53);break;
      case 'sword':this.hiss(4100,380,.19,.36,.026);this.tone('triangle',727,.127,.133,103,.04);break;
      case 'swipe':this.hiss(2200,270,.24,.27);this.tone('sawtooth',230,.158,.04,66);break;
      case 'hit':this.hiss(5200,300,.123,.53);this.tone('square',174,.092,.135,42);this.tone('sine',1150,.115,.103,354);break;
      case 'kill':this.hiss(1600,146,.32,.35);this.tone('triangle',205,.24,.22,47);this.bell([690,960],.06,.05);break;
      case 'hurt':this.hiss(2200,185,.26,.42);this.tone('sawtooth',194,.245,.13,55);this.tone('square',108,.18,.086,49,.04);break;
      case 'dash':this.hiss(1170,4900,.19,.24);this.tone('triangle',130,.16,.17,398);break;
      case 'cast':this.tone('triangle',844,.3,.25,143);this.tone('square',581,.16,.059,1240);this.hiss(2600,430,.31,.23);break;
      case 'get':this.bell([659,988],.046,.071);break;
      case 'pot':this.hiss(4200,1300,.18,.32);this.bell([932,465],.032,.08);break;
      case 'level':this.bell([523,659,784,1046,1318,1568],.082,.115);break;
      case 'shrine':this.bell([440,659,880,988,1318],.094,.114);break;
      case 'door':this.tone('triangle',110,.29,.122,41);this.hiss(380,2200,.22,.12);break;
      case 'fiend':this.tone('sawtooth',313,.24,.066,80);this.hiss(1500,490,.21,.19);break;
      case 'warning':this.tone('square',146,.31,.052,194);this.tone('sine',350,.32,.117,652);break;
      case 'slam':this.hiss(970,155,.38,.59);this.tone('sine',157,.38,.43,25);break;
      case 'boss':this.hiss(1800,78,.72,.64);this.tone('sawtooth',184,.98,.17,32);this.tone('sine',95,1.1,.38,24,.095);break;
      case 'deny':this.tone('triangle',150,.18,.14,84);break;
      case 'pause':this.bell([659,880],.047,.082);break;
      case 'dead':this.bell([440,349,293,220,146],.165,.146);break;
    }
  }
  schedule(g){
    if(!this.ctx||!this.enabled||this.quiet||g.idle||g.end||g.mode!=='play')return;
    const a=this.ctx;if(a.state!=='running')return;
    const boss=g.bossEngaged&&g.boss,under=g.room.grid[1]===2;
    const unit=boss?.129:under?.196:.167;
    if(this.next<a.currentTime)this.next=a.currentTime+.025;
    for(let i=0;i<4 && this.next<a.currentTime+.11;i++){
      const bar=Math.floor(this.notes/12)%this.score.length, n=this.notes%12;
      const [chord,lead]=this.score[bar];
      const wait=this.next-a.currentTime;
      const hz=note=>440*Math.pow(2,(note-69+(boss?-2:under?-5:0))/12);
      if(n%3===0){
        const bass=chord[n===6?1:0]-12;
        this.tone('triangle',hz(bass),unit*4,.25,0,wait,true);
        this.tone('sine',hz(bass-12),unit*3,.21,0,wait,true);
        if(boss||n%6===0)this.tone('sine',100,.139,.17,38,wait,true);
      }
      const arp=chord[[0,2,3,1,2,3,0,1,3,2,3,1][n]];
      this.tone('triangle',hz(arp),unit*2.2,.113,0,wait,true);
      if(n%6===0)for(const k of chord.slice(1))this.tone('sine',hz(k),unit*9,.048,0,wait,true,.16);
      if(lead[n]){
        const f=hz(lead[n]);
        const len=unit*(lead[n+1]?1.36:3.3);
        this.tone('triangle',f,len,.147,0,wait,true,.008);
        this.tone('square',f*.999,len,.027,0,wait,true,.012);
        this.tone('sine',f*2,unit*1.6,.036,0,wait,true);
      }
      this.notes++;this.next+=unit;
    }
  }
}
