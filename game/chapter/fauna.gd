extends Node2D
## 暮翼蝠在收翼时记录目标，吊索蛛沿固定悬点做圆弧摆动。
const Sheet=preload("res://chapter/fauna.png")
var home:=Vector2.ZERO
var prey:=Vector2.ZERO
var start:=Vector2.ZERO
var hp:=38
var maximum:=38
var spider:=false
var age:=0.
var clock:=0.
var state:="sleep"
var aware:=false
var struck:=false
var avoided:=false
var frame:=0
var face:=1.
var since_hit:=10.
var flash:=0.
var angle:=0.
var origin:=Vector2.ZERO
var arc:=0.
var was_cut:=false
var grounded_kill:=false
var kind:="暮翼蝠"

func spawn(x:float,web:bool) -> void:
	spider=web
	maximum=58 if web else 38
	hp=maximum
	home=Vector2(x,128 if web else 139)
	position=home
	origin=Vector2(x,21)
	kind="吊索蛛" if web else "暮翼蝠"
	z_index=3

func phase(next:String) -> void:
	state=next
	start=position
	age=0
	struck=false

func tick(dt:float,hero,alive:bool) -> void:
	age+=dt
	clock+=dt
	since_hit+=dt
	flash=maxf(0,flash-dt)
	if hp<=0:
		visible=age<.55
		queue_redraw()
		return
	face=signf(hero.position.x-position.x)
	var distance:float=absf(hero.position.x-home.x)
	match state:
		"sleep":
			position=home+Vector2(8*sin(clock*1.8),4*sin(clock*3.))
			if distance<202 and alive:
				aware=true
				prey=Vector2(clampf(hero.position.x,home.x-194,home.x+194),251)
				arc=signf(prey.x-home.x)
				phase("aim")
		"aim":
			position=start.lerp(home+Vector2(-arc*30,-20),smoothstep(0,.46,age))
			if age>.61:
				phase("strike")
		"strike":
			if spider:
				var t:=clampf(age/1.18,0,1)
				angle=sin(t*TAU)*arc*.92
				position=origin+Vector2(sin(angle),cos(angle))*lerpf(87,216,smoothstep(0,.19,t))
				if t>=1:
					phase("recover")
			else:
				position=start.lerp(prey,clampf(age/.45,0,1))
				if age>=.45:
					phase("down")
		"cut":
			position=start.lerp(Vector2(start.x,247),pow(minf(age/.29,1.),2))
			if age>.29:
				phase("down")
		"down":
			if age>1.38:
				phase("recover")
		"recover":
			position=start.lerp(home,smoothstep(0,.91,age))
			if age>1.16:
				aware=false
				phase("sleep")
	frame=int(clock*22)%12
	queue_redraw()

func contact(hero) -> bool:
	var s=hero.sword
	if not s.active or s.hit:
		return false
	var tip:Vector2=hero.position+s.tip
	var grip:Vector2=hero.position+s.hand
	var box:=AABB(Vector3(position.x-21,position.y-19,-1),Vector3(42,38,2))
	var previous:Vector2=hero.position+s.previous_tip
	if box.intersects_segment(Vector3(grip.x,grip.y,0),Vector3(tip.x,tip.y,0))!=null or box.intersects_segment(Vector3(previous.x,previous.y,0),Vector3(tip.x,tip.y,0))!=null:
		s.hit=true
		return true
	if spider and state in ["aim","strike","sleep"] and Geometry2D.segment_intersects_segment(grip,tip,origin,position)!=null:
		phase("cut")
		was_cut=true
		s.hit=true
	return false

func incoming(hero) -> int:
	if struck or state!="strike" or hp<=0:
		return 0
	var height:=40 if hero.sword.crouched else 66
	var box:=Rect2(hero.position-Vector2(19,height+11),Vector2(38,height+20))
	if not box.has_point(position):
		return 0
	struck=true
	return 15 if spider else 12

func take_hit(damage:int,weight:float,_direction:float) -> void:
	hp=maxi(0,hp-damage)
	since_hit=0.
	flash=.105
	if hp==0:
		grounded_kill=state=="down"
		phase("dead")
	elif weight>=2 and state!="down":
		phase("cut")

func _draw() -> void:
	if hp==0:
		for i in 16:
			var p:=Vector2.from_angle(i*2.4)*age*(30+i*8)+Vector2(0,100*age*age)
			draw_rect(Rect2(p.round(),Vector2(3,3)),Color(1,.53,.32,maxf(0,1.-age*2)))
		return
	if spider and state not in ["cut","down"]:
		draw_line(origin-position,Vector2.ZERO,Color("b8b5d4"),1.)
	if state=="aim":
		var pulse:=3+int(age*18)%4
		draw_arc(Vector2.ZERO,19+pulse,0,TAU,24,Color(1,.62,.21,.65))
		if not spider:
			var dest:=prey-position
			draw_line(dest-Vector2(10,0),dest+Vector2(10,0),Color("ff9152"),2)
			draw_line(dest-Vector2(0,5),dest+Vector2(0,5),Color("ffcf83"))
	var row:=2 if spider else (1 if state in ["aim","strike"] else 0)
	var col:=5 if state=="down" else frame
	var tint:=Color(2,1.5,1.5) if flash>0 else Color.WHITE
	draw_texture_rect_region(Sheet,Rect2(-40,-32,80,64),Rect2(col*80,row*64,80,64),tint)
