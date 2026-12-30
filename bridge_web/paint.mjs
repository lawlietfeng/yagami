import { W,H,UNIT,BOSS_GUARD,SKILLS,WEAPONS,DOOR,WINCH,WHIP,DEW,clamp,mix,smooth,centre } from './rules.mjs'

const C = {
  gold:'#ffdf9b',mint:'#8ffddf',violet:'#ddbdff',red:'#ff8d72',
  light:'#fff3d6',hint:'#e8d8bc',blue:'#92dbff'
}
const PI=Math.PI, FULL=PI*2
const SERIF='"Songti SC","STSong","Noto Serif CJK SC","SimSun",serif'
const SANS='"PingFang SC","Microsoft YaHei",sans-serif'

export class Painter {
  constructor(canvas,art) {
    this.canvas=canvas
    this.c=canvas.getContext('2d',{alpha:false})
    this.art=art
    this.lights=new Map()
    // 在两像素一格的独立画布上画剑光和碎片，最后用最近邻放大。
    const blade=document.createElement('canvas')
    blade.width=W/2;blade.height=H/2
    this.blade=blade.getContext('2d')
    this.lowMotion=matchMedia('(prefers-reduced-motion: reduce)').matches
    this.touch=false
    this.resize()
  }
  resize() {
    const scale=this.canvas.clientWidth*devicePixelRatio>1200?2:1.5
    const w=W*scale
    if (this.canvas.width!==w) {
      this.canvas.width=w
      this.canvas.height=H*scale
    }
    this.c.setTransform(scale,0,0,scale,0,0)
  }
  txt(value,x,y,size,color,align='center',face=SANS,weight=600) {
    const c=this.c
    c.font=weight+' '+size+'px '+face
    c.textAlign=align
    c.textBaseline='middle'
    c.fillStyle=color
    c.fillText(value,x,y)
  }
  line(ax,ay,bx,by,color,width=1) {
    const c=this.c
    c.beginPath(); c.moveTo(ax,ay); c.lineTo(bx,by)
    c.lineWidth=width; c.strokeStyle=color; c.stroke()
  }
  poly(coords,color) {
    const c=this.c
    c.beginPath()
    for (let i=0;i<coords.length;i+=2) c.lineTo(coords[i],coords[i+1])
    c.closePath()
    c.fillStyle=color
    c.fill()
  }
  diamond(x,y,r,color) { this.poly([x-r,y,x,y-r,x+r,y,x,y+r],color) }
  ring(x,y,r,color,width=1,amount=1) {
    const c=this.c
    c.beginPath()
    c.arc(x,y,r,-PI*.5,amount*FULL-PI*.5)
    c.strokeStyle=color;c.lineWidth=width;c.stroke()
  }
  glow(x,y,r,color,alpha=.45) {
    if (alpha<=0 || r<=0) return
    const c=this.c
    if (!this.lights.has(color)) {
      const im=document.createElement('canvas')
      im.width=im.height=128
      const pen=im.getContext('2d')
      const g=pen.createRadialGradient(64,64,0,64,64,64)
      g.addColorStop(0,color);g.addColorStop(.31,color+'77');g.addColorStop(1,color+'00')
      pen.fillStyle=g;pen.fillRect(0,0,128,128)
      this.lights.set(color,im)
    }
    c.save()
    c.globalCompositeOperation='lighter'
    c.globalAlpha*=clamp(alpha,0,1)
    c.drawImage(this.lights.get(color),x-r,y-r,r*2,r*2)
    c.restore()
  }
  shadow(x,y,w=27,a=.62) {
    const c=this.c
    c.save()
    c.fillStyle='#100e18';c.globalAlpha*=a;c.beginPath();c.ellipse(x,y,w,4,0,0,FULL);c.fill()
    c.restore()
  }
  frame(sprite,x,y,s=UNIT) {
    const c=this.c
    const [sx,sy,w,h,ox,oy]=sprite
    c.drawImage(this.art.actors,sx,sy,w,h,x+ox*s,y+oy*s,w*s,h*s)
  }
  prop(name,x,y,h) {
    const im=this.art[name],w=im.width*h/im.height
    this.c.drawImage(im,x-w*.5,y-h,w,h)
  }
  shade(top,bottom,from,to) {
    const c=this.c, g=c.createLinearGradient(0,top,0,bottom)
    g.addColorStop(0,from);g.addColorStop(1,to)
    c.fillStyle=g;c.fillRect(0,top,W,bottom-top)
  }
  night(j) {
    const c=this.c,a=this.art, x=j.camera,t=j.time
    c.drawImage(a.eclipse,-28,0)
    c.drawImage(a.clouds,-20-x*.01+7*Math.sin(t*.04),0)
    c.drawImage(a.city0,-20-x*.054,0)
    c.drawImage(a.cathedral,48-x*.10,7,210,360)
    c.drawImage(a.city1,-24-x*.19,0)
    c.drawImage(a.boughs,1206-x*.30,120)
    this.shade(230,540,'#30192700','#0d1024f5')
    this.glow(482,170,210,'#ff7a31',.052)
    this.shade(0,112,'#09091770','#110a1400')
  }
  backdrop(j) {
    const c=this.c,a=this.art,t=j.time
    c.fillStyle='#080c19';c.fillRect(-16,-16,W+32,H+32)
    c.imageSmoothingEnabled=true
    if (j.id==='chapel') {
      c.drawImage(a.chapel,0,0,W,H)
      for (const [x,y] of [[238,381],[253,361],[272,355],[354,373],[376,380],[390,395]]) {
        this.glow(x,y,13+Math.sin(7*t+x)*3,'#ff983e',.23+.07*Math.sin(t*14+x))
      }
      this.glow(305,393,94,'#ff941e',.06+.018*Math.sin(t*3.1))
    } else if (j.id==='span') this.night(j)
    else {
      const offset=j.camera/Math.max(1,j.room.w-W)
      const key=j.id==='nest'?'room3':j.id==='post'?'room6':'room1'
      c.drawImage(a[key],j.id==='post'?-70:-137*offset,0,1100,H)
      c.fillStyle=j.id==='nest'?'#06082568':j.id==='tower'?'#0f102552':'#160b2054'
      c.fillRect(0,0,W,H)
      this.shade(280,H,'#0c102300','#0e0a19df')
      if (j.id==='post') {
        this.glow(476,235,254,'#e57e53',.16)
        this.shade(0,167,'#170c1b9a','#130c1a00')
      }
    }
    const v=c.createRadialGradient(473,275,235,473,275,595)
    v.addColorStop(0,'#08081200');v.addColorStop(1,'#0506159c')
    c.fillStyle=v;c.fillRect(0,0,W,H)
    for (let k=1;k<=39;k++) {
      const x=(k*359.12+t*(4+k%7)-j.camera*.14+W)%W
      const y=492-((t*(8+k%14)+k*28.1)%500)
      const amber=j.id==='chapel'&&x>208&&x<400 || j.id==='span' || j.id==='post'
      c.globalAlpha=.2+.24*(1+Math.sin(x-k+t*1.37))
      c.fillStyle=amber?'#ffbb70':'#b4d5ff'
      c.fillRect(x+Math.sin(y*.06+k)*5,y,k%3===0?1.8:1,1.4)
    }
    c.globalAlpha=1
  }
  flag(x,y,h,t,dir=1) {
    const c=this.c,w=h*.285
    this.line(x,y+4,x,y-h,'#201828',4)
    this.line(x-1,y+1,x-1,y-h,'#b48956',1)
    this.diamond(x,y-h,5,'#e5b66a')
    c.save()
    c.translate(x,y-h+6);c.scale(dir,1)
    for (let i=0;i<14;i++) {
      const u=i/14, sway=Math.sin(t*2.8-u*5)*6*u, l=i*w/14
      const len=h*(.37-.16*u+.08*Math.sin(i*1.7))
      c.fillStyle=['#722235','#932434','#ad393a','#c64542','#a33136','#742139'][Math.floor((Math.sin(u*6+t*2)+1)*2.98)]
      c.fillRect(l,-sway,w/14+1,len)
      c.fillStyle='#e89755';c.fillRect(l,4-sway,w/14+1,1)
    }
    c.restore()
  }
  platform(j,a) {
    const c=this.c,art=this.art,[x,end,y,kind]=a,w=end-x
    if (kind==='chapel' || x>j.camera+W+15 || end<j.camera-15) return
    if (kind==='span') {
      const height=(x===658 || x===1360)?56:126
      c.drawImage(art.causeway,(x*1.23)%785,239,w/1.1,121,x,y-34,w,133)
      if (height<100) {
        c.fillStyle='#0c0f1a94';c.fillRect(x,y+36,w,78)
      }
      this.line(x,y,end,y,'#e6ab69',1.6)
      return
    }
    if (kind==='planks') {
      c.save()
      c.translate(x,y)
      c.rotate(-PI/2*smooth(j.opening/.68))
      c.fillStyle='#1e1721';c.fillRect(0,-1,w,24)
      for (let i=0;i<w;i+=20) {
        c.fillStyle=i%40?'#804735':'#713e35'
        c.fillRect(i,1,18,15)
        this.line(i,2,i+18,2,'#f3ae62',2)
        this.line(i,8,i+14,8,'#b97348',1)
      }
      this.line(0,18,w,18,'#b08462',2)
      c.restore()
      return
    }
    if (kind==='ledge') {
      const gold=j.id==='nest'?'#ffe5aa':'#edba78'
      for (const base of [x+16,end-16]) {
        this.line(base,0,base,y,'#21101b91',1.7)
        for (let i=y-12;i>0;i-=12) c.drawImage(art.floor,4,5,3,5,base-1.5,i,3,5)
      }
      c.fillStyle='#0a0c17';c.fillRect(x-3,y,w+6,21)
      c.drawImage(art.floor,0,0,w,18,x,y,w,18)
      this.line(x-2,y+.5,end+2,y+.5,gold,2.5)
      for (const base of [x+2,end-2]) {
        this.diamond(base,y+9,7,'#1b101a')
        this.diamond(base,y+9,4,gold)
        this.poly([base-5,y+20,base+5,y+20,base,y+35],'#2f2330')
      }
      return
    }
    const tile=kind==='lower'?1:j.id==='nest'?3:j.id==='post'?0:4
    const height=kind==='lower'?65:104
    c.fillStyle='#0d0d14';c.fillRect(x,y,w,H-y+10)
    for (let i=0;i<w;i+=732) {
      const width=Math.min(w-i,732)
      c.drawImage(art.floor,0,tile*90,width,90,x+i,y,width,height)
    }
    c.fillStyle=kind==='lower'?'#21547839':'#120d153c'
    c.fillRect(x,y,w,height)
    this.line(x,y,end,y,kind==='lower'?'#92cecc':'#edc08b',2)
    this.line(x,y+4,end,y+4,'#d3965455')
  }
  token(x,y,t,color,icon) {
    const lift=4*Math.sin(t*3.2)
    this.glow(x,y-28,73,color,.32)
    this.glow(x,y-25+lift,30,color,.5)
    this.ring(x,y-27+lift,21,color+'88',.8)
    for (let i=0;i<5;i++) {
      const f=(t*.62+i*.2)%1
      this.diamond(x+Math.sin(i*2.4+f*2)*20,y-72*f,(1-f)*2.4,color)
    }
    if (icon==='whip') this.weapon(x,y-28+lift,true,color,1.15)
    else {
      this.diamond(x,y-27+lift,9,color)
      this.diamond(x,y-27+lift,5,'#ecffff')
    }
  }
  scenery(j) {
    const c=this.c,t=j.time
    if (j.id==='span') {
      for (const x of [264,705,1632,2112,2320]) {
        this.prop('lamp',x,375,116)
        this.glow(x,294,47,'#ff8737',.48+Math.sin(t*6)*.07)
      }
      this.flag(944,376,155,t,-1)
      this.flag(2020,376,137,t+.3,-1)
      c.fillStyle='#121426';c.fillRect(999,390,491,122)
      c.drawImage(this.art.room1,370,74,380,178,1000,376,490,118)
      c.fillStyle='#11162b99';c.fillRect(1000,390,490,119)
    }
    if (j.id==='post') {
      this.prop('pillar',69,417,221)
      this.prop('pillar',890,417,221)
      this.flag(735,413,246,t,-1)
    }
    if (j.id==='tower') {
      this.prop('door',DOOR[0],DOOR[1]+1,115)
      this.glow(DOOR[0],DOOR[1]-45,51,'#9e79ff',.33)
      if (j.p.y>185 || Math.abs(j.p.x-DOOR[0])>68) this.label('鸦巢',396,112,'#e7d4ff')
      this.prop('winch',WINCH[0],WINCH[1]+3,58)
      const end=j.data.bridge?60:WINCH[1]-12
      for (let i=0;i<end;i+=10) {
        this.line(1320,i,1320,i+11,'#1c1021',7)
        this.line(1318,i,1318,i+7,'#bd8452',2)
        this.line(1322,i+3,1322,i+10,'#9c6654',1.5)
      }
      if (!j.data.bridge) {
        this.diamond(1320,167,11,'#582b22')
        this.diamond(1320,167,7,'#ffda88')
        this.glow(1320,167,42,'#ffba64',.54)
        this.line(1320,167,1440,214,'#332130',3)
      }
    }
    if (j.id==='nest') this.prop('door',70,417,148)
    for (const [x,y] of j.room.altars) {
      this.prop('altar',x,y,92)
      this.glow(x,y-68,54,'#ffa64a',.41+Math.sin(t*5)*.04)
      this.diamond(x,y-99+Math.sin(t*2)*3,4,C.gold)
    }
    for (const b of j.floor) this.platform(j,b)
    if (j.id==='tower' && !j.data.bridge) {
      c.save()
      c.fillStyle='#170e1c'; c.fillRect(1436,213,27,222)
      for(let y=213;y<434;y+=20) {
        c.fillStyle='#7a4135'; c.fillRect(1438,y,20,18)
        this.line(1439,y,1439,y+17,'#e2a873',2.4)
      }
      c.restore()
    }
    if (j.id==='span' && !j.data.dew) this.token(...DEW,t,'#71f6e8','dew')
    if (j.id==='nest' && !j.data.whip) {
      this.token(...WHIP,t,'#ffcf75','whip')
      this.label('悬丝鞭刃',WHIP[0],WHIP[1]-78,C.gold)
    }
    if (j.id==='post' && !j.boss && j.data.won) this.token(718,413,t,'#efaa67','seal')
  }
  label(str,x,y,color) {
    const c=this.c
    c.font='600 13px '+SERIF
    const hw=Math.ceil(c.measureText(str).width*.5)+17
    this.poly([x-hw-5,y,x-hw,y-11,x+hw,y-11,x+hw+5,y,x+hw,y+11,x-hw,y+11],'#0c0c1ad9')
    this.line(x-hw+4,y-11,x+hw-4,y-11,'#efcd9966')
    this.txt(str,x,y+1,13,color,'center',SERIF)
  }
  ribbon(j) {
    const pts=j.rag
    for (let i=pts.length-1;i>=1;i--) {
      const f=i/pts.length, p=pts[i-1],q=pts[i]
      const dx=q.x-p.x, dy=q.y-p.y, length=Math.hypot(dx,dy)||1
      const w=3.9-1.45*f+Math.sin(j.time*7-f*6)*.45
      const ox=-dy/length*w, oy=dx/length*w
      this.poly([p.x+ox-dx*.15,p.y+oy-dy*.15,q.x+ox,q.y+oy,q.x-ox,q.y-oy,p.x-ox-dx*.15,p.y-oy-dy*.15],
        Math.sin(f*6+j.time*5)>.4?'#cf302e':'#9e1422')
      this.line(p.x+ox,p.y+oy,q.x+ox,q.y+oy,'#fa7451',1.1)
      this.line(p.x-ox,p.y-oy,q.x-ox,q.y-oy,'#500d1a',1.3)
    }
  }
  // 每节的轴向沿实际的曲线切线，末端更重。用同一套轨迹画前挥和回扫。
  whip(j) {
    const p=j.p, links=j.hangingWhip(), c=this.c
    c.save()
    c.lineJoin='round'
    c.lineCap='round'
    for(const trace of j.streaks) {
      const f=trace.t/trace.max
      c.globalAlpha=f*.18
      c.strokeStyle=trace.reel?'#ff9a4e':'#ffc550'
      c.lineWidth=f*3
      c.beginPath()
      for(const pt of trace.points.slice(6)) c.lineTo(...pt)
      c.stroke()
    }
    if (links) {
      const casting=!!p.attack
      c.globalAlpha=1
      for(let i=1;i<links.length;i++) {
        const [x,y]=links[i-1], [x2,y2]=links[i]
        const dx=x2-x,dy=y2-y,len=Math.max(.01,Math.hypot(dx,dy))
        const ux=dx/len,uy=dy/len
        const midX=x+dx*.35,midY=y+dy*.35
        const r=i===19?4.2:i%3===0?2.5:1.7
        this.line(x,y,x2,y2,'#2a1520',r*1.8)
        this.poly([x,y,midX+uy*r,midY-ux*r,x2,y2,midX-uy*r,midY+ux*r],
          i%3?'#b47338':'#ffe6ac')
        this.line(midX+uy*r,midY-ux*r,x2,y2,casting?'#fff9c8':'#d9b47b',1.08)
        if (i%2===0) this.diamond(x2,y2,1.33,'#ffdf93')
      }
      const [x,y]=links[19]
      this.glow(x,y,casting?23:9,'#ffb337',casting?.45:.3)
      if(casting) {
        const a=p.attack, f=a.t*a.fps
        if(a.cracked && f<15 && a.move!=='reel') {
          const r=21*(15-f)/4.3
          this.poly([x-r*1.7,y,x-2,y-1,x+3,y-r,x+1,y-1,x+r,y,x+1,y+2,x-3,y+r,x-2,y+1],'#fff4b2')
        }
        if(a.move==='reel' && f<13) for (const e of a.caught) {
          if (e.hp<=0) continue
          const end=centre(e)
          this.silk(links[0], [e.x,end],.36-j.time,.15,'#ffbb65')
          for(let k=0;k<2;k++){
            c.beginPath()
            c.ellipse(e.x,end+k*9-4,26,9,.15,0,FULL)
            c.strokeStyle='#ffd686';c.lineWidth=1.7;c.stroke()
          }
        }
      }
    }
    c.restore()
  }
  silk(from,to,clock,slack,color) {
    const c=this.c,[x,y]=from,[tx,ty]=to
    const dx=tx-x,dy=ty-y,d=Math.max(1,Math.hypot(dx,dy))
    c.save()
    for(let i=0;i<3;i++){
      c.beginPath()
      const strength=(i?1:-1)*slack + (i===1?.25:0)
      for(let k=0;k<=30;k++){
        const f=k/30
        const wave=Math.sin(f*PI)*strength*(Math.sin(f*10+clock*25+i)*9+6)
        c.lineTo(x+dx*f-wave*dy/d,y+dy*f+wave*dx/d)
      }
      c.strokeStyle=i===2?'#fcffec':color
      c.lineWidth=i===0?3.2:1
      c.globalAlpha=i===0?.37:i===1?.65:1
      c.stroke()
    }
    this.glow(tx,ty,23,color,.46)
    c.restore()
  }
  anchors(j) {
    if (!j.data.skills.spider) return
    const c=this.c,p=j.p
    const near=j.hookTarget(j.axis,true)?.ring
    for(const ring of j.rings){
      const [x,y]=ring
      if (x<j.camera-28 || x>j.camera+W+28) continue
      const selected=ring===near && p.spider<=0
      const active=ring===p.action?.ring
      c.save()
      c.globalAlpha=selected||active?.97:.56
      this.line(x,0,x,y-12,'#17121c',4)
      c.setLineDash([5,4])
      this.line(x,0,x,y-12,'#b98b5f',1.65)
      c.setLineDash([])
      this.ring(x,y,12,'#171422',6)
      this.ring(x,y,11.8,'#c18a49',3)
      this.ring(x,y,10.6,selected||active?'#bcfff7':'#ffde94',1.3)
      this.diamond(x,y-14,4,'#efc984')
      if (selected||active) {
        this.diamond(x,y,3,'#d8ffef')
        this.glow(x,y,36+3*Math.sin(j.time*7),'#52fbce',active?.65:.29)
        if (selected && j.aimUp && !p.action) this.ring(x,y,18,C.mint,1.2)
      }
      c.restore()
    }
    const chosen=j.hookTarget(j.axis,j.aimUp)?.enemy
    if (chosen && !p.action && !p.spider && !chosen.boss && !p.attack && !p.dodge) {
      const x=chosen.x,y=centre(chosen), r=chosen.soldier?26:25
      c.save();c.globalAlpha=.7;c.lineWidth=1.2;c.strokeStyle=C.mint
      for(let i=-1;i<=1;i+=2) {
        c.beginPath();c.moveTo(x+i*(r-3),y-6);c.lineTo(x+i*r,y);c.lineTo(x+i*(r-3),y+6);c.stroke()
      }
      c.restore()
    }
  }
  mist(j,a) {
    const c=this.c,p=j.p
    const t=clamp(a.age/.273,0,1), spread=Math.sin(t*PI)
    this.glow(p.x,p.y-41,67,'#b98aff',.36*spread)
    c.save()
    for(let n=0;n<11;n++) {
      const angle=n*2.399+t*5.4
      const f=spread*(n%2===0?.87:1)
      const x=p.x+(Math.cos(angle)*(19+(n%4)*11)-a.dir*(n*5-9))*f
      const y=p.y-40+Math.sin(angle)*(14+n*2.8)*f
      const top=n%3===0
      c.globalAlpha=clamp(spread*(top?1.7:1.22),0,1)
      this.poly([x-a.dir*48*f,y+7,x,y-2.8,x+a.dir*13,y-4,x,y+2],top?'#c583fc8a':'#251338b5')
      c.save()
      c.translate(x,y)
      c.rotate(Math.cos(angle*2)*.36)
      this.fauna(false,0,0,(Math.floor(a.age*43)+n*3)%12,false,(.26+(n%4)*.09)*(.43+spread*.57))
      this.diamond(0,0,1.3,'#ecd6fd')
      c.restore()
    }
    c.restore()
  }
  hero(j) {
    const c=this.c,p=j.p, a=p.action
    const mist=a?.kind==='mist'
    const below=j.floor.filter(([l,r,h])=>p.x>=l && p.x<=r && h>=p.y-1).map(f=>f[2])
    if (below.length) {
      const ground=Math.min(...below)
      this.shadow(p.x,ground,27,Math.max(.1,.64-(ground-p.y)*.0038))
    }
    for (const g of j.ghosts) {
      c.globalAlpha=g.t/g.max*.34
      this.frame(g.frame,g.x,g.y)
    }
    c.globalAlpha=1
    const art=j.heroPose()
    c.save()
    if(mist) c.globalAlpha=1-smooth((a.age-.018)/.055)+smooth((a.age-.19)/.073)
    this.ribbon(j)
    if (p.flash>0) c.filter='brightness(1.9) sepia(.75)'
    if (p.iframe>0 && !p.dodge && !a && !p.afterglow && j.hp>0 && p.iframe<1 && Math.sin(j.time*35)>0) c.globalAlpha=.57
    this.frame(art,p.x,p.y)
    c.restore()
    if(mist) this.mist(j,a)
    else if (a) {
      const hand=[p.x+art[10]*UNIT,p.y+art[11]*UNIT]
      const t=smooth(a.extend)
      const end=[mix(hand[0],a.x,t),mix(hand[1],a.y,t)]
      this.silk(hand,end,a.age,1.04-.96*t,'#64f7d3')
      this.glow(...hand,23,'#74efdb',.4)
      this.diamond(...end,3.2,'#effff8')
    }
    this.whip(j)
    if (p.pursuit>0 && p.launch?.hp>0 && p.launch.state==='toss' && !p.action) {
      const target=p.launch,x=target.x,y=target.y-(target.soldier?target.height:14)-26
      if (y>60) this.label(this.touch?'攻 追斩':'J 追斩',x,y,'#b7f3ff')
    }
  }
  swordLight(j) {
    const edge=j.p.attack?.edge
    if(!edge && !j.trails.length && !j.strikes.some(h=>h.angle!=null)) return
    const b=this.blade, camera=Math.round(j.camera)
    b.clearRect(0,0,W/2,H/2)
    // 由大到小的一串方块，末端保留单格锐角。
    const ray=(x,y,dx,dy,width,taper=0)=>{
      const n=Math.ceil(Math.max(Math.abs(dx),Math.abs(dy))*.5)||1
      for(let i=0;i<=n;i++){
        const t=i/n,s=Math.max(1,Math.round(width*(1-t*taper)))
        b.fillRect(Math.round((x-camera+dx*t-s)*.5),Math.round((y+dy*t-s)*.5),s,s)
      }
    }
    for(const v of j.trails) {
      const [ax,ay,px,py]=v.a,[bx,by,qx,qy]=v.b
      const f=v.t/v.max,dx=qx-px,dy=qy-py,span=Math.hypot(dx,dy)
      const flat=['cross','rush0','level','duck'].includes(v.move)
      const thrust=v.move==='pierce'
      const steps=Math.ceil(span*.66)
      // 高速时补齐两帧之间的弧。横斩保留窄刃面，纵斩沿刃朝握点收细。
      for(let i=0;i<steps;i++){
        const t=i/steps
        const x=mix(px,qx,t),y=mix(py,qy,t)
        const u=x-mix(ax,bx,t),w=y-mix(ay,by,t),len=Math.hypot(u,w)||1
        const bow=flat||thrust?0:Math.min(9,span*span/(8*len))*4*t*(1-t)
        const tx=x+u/len*bow,ty=y+w/len*bow
        const width=(.25+.75*f)*Math.min(1,span/12+.2)
        const reach=flat?13:thrust?19:Math.min(30,len*.64)
        const rx=-u/len*reach*width,ry=flat?7*width:-w/len*reach*width
        b.globalAlpha=.43*f
        b.fillStyle=thrust?'#9859ff':'#166ed3'
        ray(tx,ty,rx,ry,flat?3:4,1)
        b.globalAlpha=.8*f
        b.fillStyle=thrust?'#daa5ff':'#52dcff'
        ray(tx,ty,rx*.55,ry*.55,3*width,.9)
        b.globalAlpha=Math.min(1,f*1.6)
        b.fillStyle='#f1ffff'
        ray(tx,ty,rx*.16,ry*.16,2*width,.85)
        if(f>.33 && span>14 && (i+v.frame*3)%11<4) {
          b.globalAlpha=f*.78
          b.fillStyle='#94f2ff'
          ray(tx-rx*.31,ty-ry*.31,dx/span*3,dy/span*3,1)
        }
      }
    }
    if(edge){
      const [gx,gy,fx,fy,x,y]=edge
      b.globalAlpha=.93
      b.fillStyle='#eaffff'
      ray(fx,fy,x-fx,y-fy,2,1)
      ray(x,y,(gx-x)*.77,(gy-y)*.77,1)
      this.glow(x,y,22,'#65daff',.49)
    }
    for(const h of j.strikes){
      if(h.angle==null) continue
      const f=h.t/h.max,t=1-f,scale=(h.guarded?.53:h.big?1.17:.9)*(this.lowMotion?.75:1)
      const angle=h.angle*1.3
      const length=scale*(26+18*Math.sin(PI*t))*f
      b.globalAlpha=Math.min(1,f*1.8)
      // 碎屑依次离开接触点。停顿期间锁定位置，恢复后继续飞散。
      for(let k=0;k<(h.big?11:8);k++){
        const a=angle+k*2.4+.21
        const dx=h.dir*Math.cos(a),dy=Math.sin(a)
        const dist=(8+(1-f*f)*(31+k%4*10))*scale
        const size=(4+k%3*4)*f*scale
        b.fillStyle=k%3?'#ffbf51':'#fff7ba'
        ray(h.x+dist*dx,h.y+dist*dy+19*t*t,size*dx,size*dy,2*f,1)
      }
      for(const side of [-1,1]){
        const dx=side*h.dir*Math.cos(angle),dy=side*Math.sin(angle)
        const reach=length*(side>0?1.25:.76)
        b.fillStyle='#ffab3c'
        ray(h.x,h.y,dx*reach,dy*reach,6*f*scale,1)
        b.fillStyle='#fff4ae'
        ray(h.x,h.y,-dy*length*.6,dx*length*.6,4*f*scale,1)
        b.fillStyle='#ffffff'
        ray(h.x,h.y,dx*reach*.93,dy*reach*.93,4*f*scale,1)
        ray(h.x,h.y,-dy*length*.36,dx*length*.36,3*f*scale,1)
      }
    }
    b.globalAlpha=1
    this.c.drawImage(b.canvas,camera,0,W,H)
  }
  accents(j) {
    const c=this.c
    c.save()
    c.globalCompositeOperation='lighter'
    for(const hit of j.strikes) {
      if(hit.angle!=null) continue
      const f=hit.t/hit.max
      c.save();c.translate(hit.x,hit.y)
      c.rotate(hit.kind==='lift'?-1.18*hit.dir:hit.kind==='plunge'?1.43:hit.dir*-.42)
      const l=(hit.big?41:23)*f
      c.globalAlpha=f*.68
      this.poly([-l,0,-4,-2,0,-.55*l,2,-3,l*1.18,0,3,2,0,.44*l,-2,2],hit.color)
      c.fillStyle='#fff8dd';c.fillRect(-l*.47,-1,l,2)
      c.restore()
    }
    for (const e of j.wakes) {
      const f=e.t/e.max,t=1-f
      c.save(); c.translate(e.x,e.y); c.scale(e.dir,1)
      c.globalAlpha=f*.69
      if(e.kind==='plunge') {
        for(let i of [-1,1]){
          const x=i*105*smooth(t)
          this.poly([0,0,x*.69,-7,x,-31*f,x*.89,-4,x*1.2,0],'#96ddff')
        }
      } else if(e.kind==='pierce') {
        const x=95+44*t
        this.poly([-29,-3,31,-6,x,0,47,4,-74,1],'#beb6ff')
        this.line(-36,0,x,0,'#fefbff',1.9)
      } else {
        for(let n=0;n<3;n++) {
          const x=10*n-8,y=-95*smooth(t)+6*n
          c.beginPath();c.moveTo(x,9)
          c.quadraticCurveTo(x+15,-17,x+5,y)
          c.strokeStyle='#9ad8ff';c.lineWidth=f*2;c.stroke()
        }
      }
      c.restore()
    }
    c.restore()
  }
  warning(j,e) {
    const c=this.c
    if (e.state==='wind') {
      const t=e.age/e.telegraph, slash=e.move==='slash'
      const gold=slash?'#ffc267':e.move==='slam'?'#ff614d':'#ff8d68'
      const y=e.y-(slash?47:17)*e.size
      let message
      if (e.move==='slam') {
        c.fillStyle='#ee3d292e'
        c.fillRect(e.tx-78,e.floor-19,156,19)
        this.line(e.tx-80,e.floor-1,e.tx+80,e.floor-1,gold,3)
        this.diamond(e.tx,e.floor-17-t*39,6,gold)
        message='砸地 · 跳过震波'
      } else {
        const to=e.tx+e.face*e.size*74
        this.line(e.x,y,to,y,gold+'40',12)
        this.line(e.x,y,to,y,gold+'cc',1.5)
        this.line(e.x,y,mix(e.x,to,t),y,'#fff5c8',2.5)
        this.poly([to+e.face*9,y,to-e.face*5,y-6,to-e.face*5,y+6],gold)
        message=slash?'横扫 · 蹲下':'突刺 · 跳跃'
      }
      this.label(message,clamp(e.x,j.camera+86,j.camera+W-86),e.y-e.height-(e.boss?78:49),gold)
      this.glow(e.x,e.y-e.height*.68,52,gold,.24+.15*t)
    }
    if (e.state==='strike' && e.move==='slam') {
      this.glow(e.tx,e.floor,71,'#ff7446',.43)
      this.line(e.tx-80,e.floor-1,e.tx+80,e.floor-1,'#ff9779',3)
    }
    if (e.state==='aim') {
      const r=clamp(e.age/.65,0,1)
      this.ring(e.x,e.y,27,'#321f2c',3)
      this.ring(e.x,e.y,27,'#ffba68',2.1,r)
      this.diamond(e.x,e.y-35,4,'#ffe0a6')
      if (e.kind==='bat') {
        c.setLineDash([4,8])
        this.line(e.x,e.y,e.tx,e.ty,'#ffa05799',1.4)
        c.setLineDash([])
        this.ring(e.tx,e.ty,14-5*r,'#ffb37a',1.7)
        this.line(e.tx-17,e.ty,e.tx+17,e.ty,'#ffbe84',1.5)
      } else {
        this.line(e.x-124,e.floor-30,e.x+124,e.floor-30,'#ff824564',1.4)
      }
    }
  }
  fauna(spider,x,y,col,aim=false,scale=1) {
    const row=spider?2:aim?1:0
    this.c.drawImage(this.art.fauna,col*80,row*64,80,64,x-40*scale,y-32*scale,80*scale,64*scale)
  }
  monster(j,e) {
    if (e.x<j.camera-240 || e.x>j.camera+W+240 || e.age>.53 && !e.hp) return
    const c=this.c
    if (!e.hp && !e.soldier) return
    c.save()
    if (e.state==='dead') c.globalAlpha=clamp((.49-e.age)/.19,0,1)
    const spider=e.kind==='spider'
    if (e.soldier) {
      this.shadow(e.x,e.floor,e.boss?46:28,e.state==='toss'?.3:.62)
      if (e.boss && e.hp>0) {
        const x=e.x-e.face*15,y=e.y-100
        this.poly([x,y,x-e.face*19,y+6,x-e.face*44,y+88,x-e.face*27,y+75,x-e.face*29,y+91,x+e.face*7,y+52],
          e.phase===1?'#701428':'#ad1e1a')
        if (e.phase===2) this.glow(e.x,e.y-69,80,'#ed5126',.26)
      }
    } else if (spider && ['idle','aim','strike','recover'].includes(e.state)) {
      const sx=e.state==='strike'?e.home:e.x, sy=e.state==='strike'?e.floor-203:0
      this.line(sx,0,sx,sy,'#c8c3ddaa',1.1)
      this.line(sx,sy,e.x,e.y,'#bebedd',1.45)
    }
    if (e.state==='down') this.shadow(e.x,e.y+18,23,.39)
    if (e.flash>.01) c.filter='brightness(2.3) saturate(.5)'
    if (e.soldier) {
      const pose=j.guardPose(e)
      this.frame(pose,e.x,e.y,e.size)
      if (e.state==='strike' && e.move!=='slam') {
        const y=e.y+pose[9]*e.size
        const x=e.x+pose[10]*e.size
        this.line(e.x+pose[8]*e.size,y,x,y,'#ff914d',5)
        this.line(e.x+pose[8]*e.size,y,x,y,'#ffffbd',1.6)
        this.glow(x,y,33,'#ff7938',.54)
      }
    } else {
      this.fauna(spider,e.x,e.y,e.state==='down'?5:Math.floor(e.time*21)%12,
        e.state==='aim' || e.state==='strike' || e.state==='down',1.12)
    }
    c.restore()
    if (!e.hp) return
    if (e.mark>0) {
      this.glow(e.x,centre(e),39,'#c389ff',.36)
      const x=e.x, y=centre(e)
      this.poly([x-13,y-9,x-1,y-2,x+13,y-9,x+6,y+3,x,y+10,x-6,y+3],'#a553d7')
      this.diamond(x,y,4,'#ffe0fd')
    }
    if (e.web>0) {
      const y=centre(e), r=e.radius+2
      this.ring(e.x,y,r,'#a3f8e4',1,e.web/1.85)
      for (let i=0;i<3;i++) {
        const a=j.time*1.7+i*FULL/3
        this.line(e.x+r*Math.cos(a),y+r*Math.sin(a),
          e.x+r*Math.cos(a+2.07),y+r*Math.sin(a+2.07),'#89efd685',1.3)
      }
    }
    if (!e.boss && e.hp<e.max) {
      const y=e.y-(e.soldier?e.height+17:34),x=e.x-21
      c.fillStyle='#1c0e1f';c.fillRect(x-1,y-1,44,6)
      c.fillStyle='#f7a389';c.fillRect(x,y,42*e.hp/e.max,4)
    }
    this.warning(j,e)
  }
  effects(j) {
    const c=this.c
    for (const a of j.projectiles) {
      if (a.age<0) continue
      if (a.kind==='soul') {
        const f=smooth(a.age/.59),x=mix(a.x,j.p.x,f),y=mix(a.y,j.p.y-46,f)-Math.sin(f*PI)*81
        const tone=a.type==='bat'?'#cc99ff':'#64fcdc'
        this.glow(x,y,41,tone,.78)
        this.diamond(x,y,6,'#fef7ff')
      } else if (a.kind==='wave') {
        for (let q=0;q<5;q++) {
          const x=a.x-a.dir*q*10,h=(5-q)*6
          this.poly([x-9,a.y,x,a.y-h,x+10,a.y],q?'#ff733888':'#ffcf80')
        }
        this.glow(a.x,a.y-8,47,'#ff6116',.59)
      }
    }
    this.accents(j)
    this.swordLight(j)
    for (const f of j.flashes) this.glow(f.x,f.y,f.r,f.color,f.t/f.max*.49)
    for (const s of j.sparks) {
      c.globalAlpha=Math.min(1,s.t*6)
      this.line(s.x,s.y,s.x-s.vx*.022,s.y-s.vy*.022,s.color,s.size)
    }
    c.globalAlpha=1
    for (const n of j.numbers) {
      c.save()
      c.globalAlpha=clamp(n.t/.16,0,1)
      c.shadowColor='#0f0d19';c.shadowBlur=5
      const size=n.big?17:14
      c.lineWidth=3;c.strokeStyle='#0d0b17d9'
      c.font='700 '+size+'px '+SANS;c.textAlign='center';c.textBaseline='middle'
      c.strokeText(n.text,n.x,n.y)
      this.txt(n.text,n.x,n.y,size,C[n.tone],'center',SANS,700)
      c.restore()
    }
  }
  weapon(x,y,whip,col,s=1) {
    const c=this.c
    c.save()
    c.translate(x,y);c.scale(s,s)
    if (whip) {
      c.beginPath();c.moveTo(-10,9)
      c.bezierCurveTo(-3,1,9,4,9,-5)
      c.bezierCurveTo(9,-16,-9,-13,-9,-5)
      c.bezierCurveTo(-9,2,2,0,2,-5)
      c.strokeStyle=col;c.lineWidth=2.1;c.stroke()
      this.line(-6,4,-13,13,col,3.1)
      this.diamond(2,-5,3.6,col)
    } else {
      c.rotate(.74)
      this.poly([-1.9,4,-2.2,-10,0,-16,2.2,-10,1.9,4],col)
      this.line(0,2,0,11,col,2.6)
      this.line(-6,3,6,3,col,2)
      this.diamond(0,12,2.1,col)
    }
    c.restore()
  }
  status(j) {
    const p=j.p,c=this.c,d=j.data, low=j.hp<=j.max*.25
    this.shade(0,93,'#070713aa','#08061800')
    this.poly([18,35,45,8,71,35,45,62],'#b78e5b')
    this.poly([20,35,45,10,69,35,45,60],'#13111f')
    this.ring(45,35,18,'#cfab746b')
    this.weapon(45,35,d.weapon,C.gold)
    this.poly([62,30,271,30,260,45,62,45],'#ae814b')
    this.poly([63,31.5,268,31.5,259,43.5,63,43.5],'#160f19')
    const width=Math.max(0,193*j.hp/j.max)
    c.fillStyle=low?'#ff5238':'#b32a40'
    c.fillRect(66,33,width,9)
    c.fillStyle='#ffaf83aa';c.fillRect(66,33,width,1.6)
    if (p.dodgeCd>0) {
      this.line(66,47,66+193*(1-p.dodgeCd/.57),47,'#84cfff',1.9)
    }
    this.txt(WEAPONS[d.weapon]+(d.whip?'   Q':' '),70,20,13,C.light,'left',SERIF)
    this.txt(j.hp+' / '+j.max,263,20,12,low?'#ff9483':C.light,'right')
    let sx=78
    for (const k of ['bat','spider']) {
      if (!d.skills[k]) continue
      const ready=p[k]<=0, x=sx, y=63
      const col=k==='bat'?C.violet:C.mint
      c.fillStyle='#0c0a18d6'; c.fillRect(x-11,y-11,92,22)
      this.ring(x,y,9,ready?col:'#7b6971',1.3)
      const cd=k==='spider'&&p.silkTime?p.silkTime:SKILLS[k].cd
      if (!ready) this.ring(x,y,9,col,1.7,1-p[k]/cd)
      this.txt(SKILLS[k].key,x,y+.3,11,col)
      this.txt(ready?SKILLS[k].name:p[k].toFixed(1)+' 秒',x+17,y+.4,12,ready?C.light:'#e5d9d3','left')
      sx+=99
    }
    if (j.trial) {
      const title=j.duel?'守桥卫长':'桥头岗'
      this.label('试招  ·  '+title,W/2,28,C.gold)
      if (!j.locked) {
        this.shade(425,H,'#08081500','#070919ed')
        const hint=p.relay>0 && !p.action?
          this.touch?d.weapon?'切换 → 攻击　踏步上挑':'攻击　踏步上挑':
            d.weapon?'Q 换剑　→　J 踏步上挑':'J 踏步上挑　→　J 腾空追斩':
          this.touch?
          d.weapon?'轻点抽击　长按卷回群敌':'连按攻击挑空追斩　空中蹲 + 攻下劈':
          d.weapon?'轻点 J  鞭梢抽击　　　长按 J  卷回群敌　　　Q  换剑':
          '连按 J  挑空追斩　　　空中 S + J  下劈　　　Q  换鞭'
        this.txt(j.clearTime>0?'敌人已清空 · 即将再战':hint,W/2,465,15,C.light,'center',SERIF)
        this.txt(this.touch?'化蝠穿敌　蛛丝牵引　上 + 蛛丝荡过吊环':'L  化蝠穿敌　　 I  蛛丝牵引　　 W + I  荡过吊环',W/2,494,13,'#e3e8f5')
      }
      if (!this.touch) this.txt('R  重试　 ·　 E  换对手',W/2,54,12,'#e7d4b8')
      if (j.waiting && j.duel)
        this.label(this.touch?'蛛丝近身 · 化蝠穿背':'I 牵引近身　 ·　 L 穿背　 ·　 J 追击',W/2,95,'#c9faee')
    }
    if (j.intro>0 && !j.locked) {
      c.globalAlpha=Math.min(1,j.intro*2)
      this.label(j.room.name,W*.5,36,C.light)
      c.globalAlpha=1
    }
    if (j.locked) {
      const b=j.boss, y=this.touch?475:491
      this.shade(y-52,H,'#100b1800','#080614ed')
      this.txt('守 桥 卫 长',W/2,y-7,17,C.light,'center',SERIF)
      const w=this.touch?338:451,x=(W-w)*.5
      c.fillStyle='#be925d';c.fillRect(x-2,y+10,w+4,12)
      c.fillStyle='#1b0e1c';c.fillRect(x-1,y+11,w+2,10)
      c.fillStyle=b.phase===2?'#ed6438':'#b52c3f';c.fillRect(x,y+12,w*b.hp/b.max,8)
      this.line(x,y+12,x+w*b.hp/b.max,y+12,'#ffaf7c')
      this.diamond(x-5,y+16,7,'#e4bc82');this.diamond(x+w+5,y+16,7,'#e4bc82')
      this.line(x,y+26,x+w*b.poise/BOSS_GUARD,y+26,'#ffdb91',2.3)
    }
    if (j.mode==='play' && j.hp>0 && !j.victoryTime) this.message(j)
  }
  message(j) {
    const c=this.c,n=j.notices[0], context=j.context()
    const urgent=['rope','nest','back','replay'].includes(context?.[2])
    if (n && !j.locked) {
      const x=W/2,y=j.p.y<206?365:103
      c.save()
      c.globalAlpha=clamp(n.left/.24,0,1)
      const g=c.createLinearGradient(252,0,708,0)
      for (const [f,color] of [[0,'#08091200'],[.16,'#080912e8'],[.84,'#080912e8'],[1,'#08091200']])
        g.addColorStop(f,color)
      c.fillStyle=g;c.fillRect(252,y-27,456,56)
      this.txt(n.title,x,y-9,17,C[n.tone],'center',SERIF)
      const detail=this.touch?n.detail.replace('W + I','上 + 蛛丝').replace('按 L','按化蝠').replace('按 I','按蛛丝').replace('按 Q','点切换'):n.detail
      this.txt(detail,x,y+14,13,'#ffeedc','center',SANS,500)
      c.restore()
    }
    if (context && !j.locked && (!n || urgent || !this.touch)) {
      let [key,tip]=context
      if (this.touch) {
        key=({'E':'交互','J':'攻击','空格':'跳跃','A / D':'← / →','S + J':'蹲 + 攻','W + I':'上 + 蛛丝','W + J':'上 + 攻','L → J':'化蝠 → 攻'})[key] || key
        tip=tip.replace('按 J','按攻击')
        if (j.id==='chapel' && key==='← / →') tip='向右走出礼拜堂'
      }
      const y=j.p.y>447?38:this.touch?464:490
      this.label(key+'    '+tip,W/2,y,C.light)
    }
  }
  draw(j,hud=true) {
    const c=this.c
    c.save()
    this.backdrop(j)
    const m=this.lowMotion?0:j.shake*12
    const impact=j.impact
    const u=impact?impact.life/.145:0
    const recoil=impact && !this.lowMotion?impact.force*u*u*Math.cos((1-u)*9):0
    c.translate(-Math.round(j.camera)+Math.sin(j.time*77)*m-recoil*(impact?.dx||0),
      Math.cos(j.time*116)*m-recoil*(impact?.dy||0))
    c.imageSmoothingEnabled=false
    this.scenery(j)
    this.anchors(j)
    for (const e of j.enemies) this.monster(j,e)
    this.hero(j)
    this.effects(j)
    c.restore()
    if (j.red>0) {
      const g=c.createRadialGradient(480,270,191,480,270,581)
      g.addColorStop(0,'#9b071600');g.addColorStop(1,'#a1101a')
      c.globalAlpha=j.red*1.65;c.fillStyle=g;c.fillRect(0,0,W,H);c.globalAlpha=1
    }
    if (hud) this.status(j)
    if (hud && j.fade>0) {
      c.fillStyle='rgba(6,6,16,'+j.fade*3.1+')'
      c.fillRect(0,0,W,H)
    }
  }
}
