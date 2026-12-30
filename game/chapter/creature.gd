extends "res://battle/sentinel.gd"
## 不读取输入。预备结束前不改变本次攻击的目标。
const BESTIARY={
	6:["hound","铁颚猎犬",58,"猎犬扑袭","赤爪双匕"],
	10:["slime","泡沫软泥",42,"软泥震落","凝胶软靴"],
	14:["eel","蓝脊电鳗",51,"沿流电弧","绝缘指环"],
	15:["ghost","披发溺魂",53,"水印留形","湿发披肩"],
	16:["crab","瓮壳寄蟹",70,"瓮甲","陶纹护腕"],
	19:["fish","梭吻跃鱼",47,"飞梭","梭吻长枪"]}
var role:=""
var kind:=""
var maximum:=0
var reward:=""
var soul:=""
var origin:=0.
var target:=0.
var launch:=0.
var clock:=0.
var counter_phase:=false
var width:=25.
var height:=31.
var arc_x:=0.
var trace:=false
var cracked:=false

func configure(id:int,x:float) -> void:
	var entry:Array=BESTIARY[id]
	role=entry[0]
	kind=entry[1]
	maximum=entry[2]
	soul=entry[3]
	reward=entry[4]
	origin=x
	hp=maximum
	position=Vector2(x,270)
	if role=="ghost":
		height=72
		width=14
	var path:="res://chapter/enemies/"+role
	body.texture=load(path+".png")
	body.hframes=12
	body.vframes=8
	body.offset.y=-32
	light.set_shader_parameter("normal_atlas",load(path+"_n.png"))
	sample()

func sample() -> void:
	if role=="":
		return
	var segment:int=["idle","aim","attack","down"].find(state)
	frame=mini(int(age*15.),11) if segment>0 else int(clock*12.)%12
	body.frame=maxi(0,segment)*12+frame+(48 if face<0 else 0)
	body.position=position.round()-position+recoil.limit_length(3.)
	body.modulate.a=.2 if role=="ghost" and state=="aim" else 1.
	body.visible=hp>0
	light.set_shader_parameter("impact",.9*flash/.054)
	queue_redraw()

func tick(dt:float,hero,alive:bool) -> void:
	advance(dt)
	clock+=dt
	age+=dt
	since_hit+=dt
	if hp<=0:
		return
	var distance:float=absf(hero.position.x-position.x)
	var t:=clampf(age/.78,0.,1.)
	match state:
		"idle":
			face=signf(hero.position.x-position.x)
			if distance<213 and alive:
				aware=true
				target=hero.position.x
				launch=position.x
				change("aim")
		"aim":
			if role=="ghost":
				position.x=target+face*62
			if age>=.78:
				if role=="ghost":
					launch=position.x
					face=-face
				change("attack")
		"attack":
			match role:
				"hound":
					position.x=lerpf(launch,target+face*42,smoothstep(0,.75,t))
					position.y=270.-sin(t*PI)*(43 if counter_phase else 7)
				"slime","fish":
					position.x=lerpf(launch,target,smoothstep(0,1,t))
					position.y=270.-sin(t*PI)*(134 if role=="fish" else 96)
				"crab":
					position.x=lerpf(launch,clampf(target+face*102,139,1030),smoothstep(0,1,t))
				"eel":
					arc_x=launch+face*t*275
				"ghost":
					position.x=lerpf(launch,target+face*39,smoothstep(0,1,t))
			if t>=1.:
				position.y=270
				if role=="hound" and not counter_phase:
					counter_phase=true
					launch=position.x
					face=-face
					change("attack")
					struck=false
					age=0.
				else:
					counter_phase=false
					change("down")
		"down":
			if age>1.35:
				aware=false
				change("idle")
	sample()

func contact(hero) -> bool:
	var s=hero.sword
	if not s.active or s.hit or (role=="ghost" and state=="aim"):
		return false
	var tip:Vector2=hero.position+s.tip
	var hand:Vector2=hero.position+s.hand
	var box:=AABB(Vector3(position.x-width,position.y-height,-1),Vector3(width*2,height,2))
	for start in [hand,hero.position+s.previous_tip]:
		if box.intersects_segment(Vector3(start.x,start.y,0),Vector3(tip.x,tip.y,0))!=null:
			s.hit=true
			return true
	return false

func take_hit(damage:int,weight:float,_direction:float) -> void:
	if role=="crab" and state=="down":
		cracked=true
	if role=="crab" and state!="down":
		damage=maxi(1,damage/3)
	hp=maxi(0,hp-damage)
	since_hit=0
	flash=.06
	poise-=weight
	if hp==0 or poise<=0:
		position.y=270
		poise=3
		change("down")
	sample()

func incoming(hero) -> int:
	if struck or state!="attack" or hp==0:
		return 0
	var box:=Rect2(position.x-width,position.y-height,width*2,height)
	if role=="eel":
		box=Rect2(arc_x-14,252,28,18)
	if role=="hound" and counter_phase and hero.sword.crouched:
		return 0
	var h:=42 if hero.sword.crouched else 66
	if box.intersects(Rect2(hero.position.x-6,hero.position.y-h,12,h)):
		struck=true
		return 16 if role!="crab" else 20
	return 0

func _draw() -> void:
	if hp<=0:
		return
	if role=="eel":
		if state=="aim":
			for i in mini(12,int(age*16)):
				draw_circle(Vector2(face*(20-i*4),-23+sin(i*.4)*5),2,Color("caffff"))
		elif state=="attack":
			for j in 8:
				var a:=Vector2(arc_x-position.x-j*5*face,-10+sin(j*1.72+clock*30)*7)
				draw_line(a,a+Vector2(-5*face,cos(j*1.82)*9),Color("8defff"),2.)
	if state=="aim" and role in ["fish","slime","ghost"]:
		for i in 6:
			var p:=Vector2(target-position.x+sin(i*4)*15,-fmod(30*age+7*i,33))
			draw_arc(p,2+i%3,0,TAU,10,Color("86e7ec"))
	if role=="ghost" and trace:
		draw_line(Vector2(0,-66),Vector2(0,-1),Color("b6f6ed"),1)
