extends SceneTree
## 在 pixelfx-godot 的 godot/ 工程内离线运行，输出独立色片和加法光层。
const Px=preload("res://addons/pixelfx/core/px.gd")
const Slash=preload("res://addons/pixelfx/fx/melee/sword-slash.gd")
const Lib=preload("res://tools/lib/fxlib.gd")
const Melee=preload("res://addons/pixelfx/fx/melee/_lib.gd")
const RAMPS=[
	"303443 4c5766 6c7d8b 92a4b0 b8c6cf d6e0df f1f4ed",
	"302831 4d4040 71594a 9c7e5a bfa277 dac69a f6e8c4",
	"290e2e 5c1739 942046 d23e59 f68483 ffd5ba fff4d7",
	"112238 124450 1f726a 40b19d 85dac2 d3f4d7 fffff0",
	"43172a 842633 c34925 f4832a ffb953 ffe496 fffff1",
	"241745 423477 7054bb a781e4 b5d9fa b2f3ff fdfbff",
	"110d24 232037 483457 886572 cca674 f9dc9f fffce3"]
# 横斩顺着腰线回掠，斜斩从肩上切下，上挑贴地起弧。坐标相对脚底。
# 中心、半径、纵横比、倾角、起止角、最宽处、剑锋走完轨迹所需帧数。
const PATHS={
	"cross":[12.,-46.,56.,.184,-.096,1.49,-1.26,15.,6],
	"diagonal":[20.,-46.,49.,.925,-.12,-1.31,1.23,12.5,6],
	"lift":[15.,-56.,53.,.993,-.06,1.46,-1.68,15.,9],
	"duck":[12.,-13.,55.,.12,-.045,-1.48,1.31,14.,6],
	"rush":[6.,-41.,63.,.215,-.19,1.66,-1.41,16.,7],
	"rise":[14.,-55.,49.,1.04,-.08,1.53,-1.46,13.,7],
	"fall":[16.,-46.,49.,1.09,.04,-1.47,1.22,13.,7]}
const W=192
const H=160
const N=30
var dest:String
var masks:Dictionary={}

func _initialize() -> void:
	dest=OS.get_cmdline_user_args()[0]
	for slot in 7:
		for name in PATHS:
			write(name,slot)
		print("已烘焙 ",slot+1)
	for id in ["impacts/hit-spark","impacts/crit-hit","impacts/parry","melee/double-slash","melee/scythe-reap"]:
		write(id,-1)
	var file:=FileAccess.open(dest.path_join("arcs.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(masks))
	quit()

func span(fx,slot:int,name:String,painter,frame:int,blade_only:=false) -> void:
	var p:Array=PATHS[name]
	var duration:float=p[8]/60.
	var time:=float(frame)/60.
	var progress:=clampf(time/duration,0.,1.)
	# 让亮边与角色经过正前方的时刻一致，原库的余辉时间压到下一剑之前。
	var head:=progress*(.86+.14*progress)
	var main:Dictionary=fx.A
	var echo:Dictionary=fx.E
	if time < duration:
		for band:Dictionary in [echo,main]:
			var lag:float=band.t0
			var tip:float=clampf((head-lag/duration)/(1.-lag/duration),0.,1.)
			Slash.crescent(painter,band,band.a0,(band.a1-band.a0)*tip,band.W,head*.29)
		var xy:=Slash.onArc(main,main.R-2.,lerpf(main.a0,main.a1,head))
		painter.glow(xy[0],xy[1],24.,fx.C[3],.35)
		if not blade_only:
			fx.ps.draw(painter)
	elif blade_only:
		Slash.drawSlash(painter,echo,time)
		Slash.drawSlash(painter,main,time)
	else:
		fx.draw(painter)
	# 同一把剑的细节沿主刃运动，不向画面另贴图案。
	if slot in [2,3,5,6]:
		var ghost := main.duplicate()
		ghost.W=2.4 if slot!=6 else 4.
		ghost.R=main.R*(.69 if slot==3 else 1.065)
		ghost.t0=.028
		ghost.trail=.145
		ghost.hold=.012
		ghost.ramp=fx.C.slice(1,6)
		if slot==5:
			ghost.ramp=Px.fit(["#192450","#20608e","#47c4da","#abf8ff","#ffffff"],5)
			ghost.rot+=.14
		if slot==2:
			ghost.R=main.R*.91
			ghost.ramp=Px.fit(["#672039","#c47651","#f5b467","#fff2c4"],4)
		for j in (3 if slot==3 and name=="lift" else 1):
			if time>=duration+ghost.t0:
				Slash.drawSlash(painter,ghost,time)
			elif time>ghost.t0:
				Slash.crescent(painter,ghost,ghost.a0,(ghost.a1-ghost.a0)*(time-ghost.t0)/duration,ghost.W,.25)
			ghost.R-=5.
			ghost.t0+=.012

# 保留原刃路的淡色底，压窄亮面；挥空不画火星、闪星和散点。
func steel(fx,slot:int,name:String,painter,buffer,frame:int) -> void:
	var sweep:int=PATHS[name][8]
	var fade:=smoothstep(float(sweep),float(sweep+(6 if slot==0 else 8)),float(frame))
	if fade>=1.:
		return
	if frame<=sweep:
		span(fx,slot,name,painter,frame,true)
		for i in buffer.color.size():
			var c:int=buffer.color[i]
			if c!=0:
				buffer.color[i]=(c & 0xffffff) | (roundi(Px.alpha(c)*.30)<<24)
		buffer.light.fill(0)
	var a:Dictionary=fx.A
	var t:=minf(1.,float(frame)/sweep)
	var head:=t*(.86+.14*t)
	var arc:float=a.a1-a.a0
	var width:float=a.W*(.39+.21*sin(PI*t))*(1.-fade*.68)
	Slash.crescent(painter,a,a.a0+arc*fade,arc*(head-fade),width,.26*head+.65*fade)
	var tip:=Slash.onArc(a,a.R-1.,a.a0+arc*head)
	if head>0.:
		painter.glow(tip[0],tip[1],12. if slot==0 else 16.,fx.C[4],.38*(1.-fade))

# 按扫描线记录刃光的实色部分。光晕、迸出的火星、烟雾和命中闪光不写入。
func scan(color:PackedInt32Array) -> Array:
	var runs:=[]
	for y in H:
		var left:=-1
		for x in W+1:
			if x<W and (color[y*W+x]>>24 & 255)>=64:
				if left<0:
					left=x
			elif left>=0:
				runs.append_array([y,left,x])
				left=-1
	return runs

func write(name:String,slot:int) -> void:
	var fx
	var count:=N
	var pivot:=Vector2(66,129)
	var speed:=1.
	if slot>=0:
		var p:Array=PATHS[name]
		var colors:=[]
		for h in RAMPS[slot].split(" "):
			colors.append("#"+h)
		var radius:float=p[2]+(5. if slot==1 else 0.)
		var width:float=p[7]*[.73,1.15,.51,.94,1.04,.84,1.22][slot]
		fx=Slash.new()
		fx.a0=p[5]
		fx.a1=p[6]
		fx.create({"palette":colors,"radius":radius,"sparks":[colors[6],colors[5],colors[3],colors[2]],"seed":23+slot})
		fx.A.merge({"cx":p[0],"cy":p[1],"sy":p[3],"rot":p[4],"W":width,"sweep":p[8]/60.,"hold":.022,"trail":.14 if name!="lift" else .192},true)
		fx.E=fx.A.duplicate()
		fx.E.merge({"R":radius*.81,"W":width*.29,"t0":.016,"hold":.011,"trail":.14,"ramp":fx.C.slice(0,6)},true)
		fx.tip=Slash.tipOf(fx.A)
	else:
		var info:=Lib.loadEffect(name)
		fx=info.mod.new()
		fx.create(info.meta.options.duplicate(true))
		if name.begins_with("impacts"):
			pivot=Vector2(88,76+float(info.meta.options.get("height",24)))
			speed=1.36
		elif name=="melee/scythe-reap":
			pivot=Vector2(96,105)
			speed=3.75
		else:
			pivot=Vector2(52,108)
			speed=1.48
	var label:=str(slot)+"_"+name if slot>=0 else name.get_file()
	var last:=-1
	if slot>=0:
		last=PATHS[name][8]
	elif label=="double-slash":
		last=ceili((fx.up.t0+fx.up.sweep)*60./speed)
	elif label=="scythe-reap":
		last=ceili(fx.T1*60./speed)
	if last>=0:
		masks[label]=[]
	var sheet:=Image.create_empty(W*6,H*10,false,Image.FORMAT_RGBA8)
	var buffer=Px.createFrame(W,H)
	for i in count:
		if i>0:
			var steps:=ceili(2.*speed)
			for j in steps:
				fx.update(speed/(60.*steps))
		buffer.clear()
		var painter=Px.painterFor(buffer).place(pivot.x,pivot.y,false)
		if slot in [0,1]:
			steel(fx,slot,name,painter,buffer,i)
		elif slot>=0:
			span(fx,slot,name,painter,i)
		else:
			fx.drawBack(painter)
			fx.draw(painter)
		var at:=Vector2i((i%6)*W,floori(i/6.)*H)
		for layer in [buffer.color,buffer.light]:
			var img:=Image.create_from_data(W,H,false,Image.FORMAT_RGBA8,layer.to_byte_array())
			sheet.blit_rect(img,Rect2i(0,0,W,H),at)
			at.y+=5*H
		if i<=last:
			buffer.clear()
			if slot>=0:
				span(fx,slot,name,painter,i,true)
			elif label=="double-slash":
				Melee.slash(painter,fx.down,fx.t)
				Melee.slash(painter,fx.up,fx.t)
			else:
				fx.blade(painter,-1.)
				fx.blade(painter,1.)
			masks[label].append(scan(buffer.color))
	if sheet.save_png(dest.path_join(label+".png"))!=OK:
		push_error(label)
