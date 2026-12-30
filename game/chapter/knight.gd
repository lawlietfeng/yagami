extends "res://battle/sentinel.gd"
## 时间轴与枪尖、剑尖坐标来自同一份骨架采样。蓄力后锁朝向。
const TYPES={5:["herald","残号传令兵",62],6:["scout","逐影卫士",120],10:["slider","潜井猎卫",128],29:["guardian","沉渊守卫",420]}
var kind:=""
var role:=""
var maximum:=0
var boss:=false
var stage:=1
var wave:=0.
var wave_origin:=0.
var wave_face:=1.
var frozen:=0.
var surge:=0.
var tide_time:=0.
var collapsed:=false
var spent:=false
var shield:=60
var mask_broken:=false
var helm:=38
var shards:=[]
var clock:=0.
var action_count:=0

func configure(id:int) -> void:
	role=TYPES[id][0]
	kind=TYPES[id][1]
	maximum=TYPES[id][2]
	boss=id==29
	var p:="res://chapter/enemies/"+role
	poses=JSON.parse_string(FileAccess.get_file_as_string(p+".json"))
	body.texture=load(p+".png")
	body.offset.y=-58
	light.set_shader_parameter("normal_atlas",load(p+"_n.png"))
	if boss:
		body.scale=Vector2.ONE*1.76
	spawn(657 if boss else 520)
	hp=maximum

func cycle_stage(next:int) -> void:
	stage=next
	surge=1.25
	tide_time=0
	for i in 36:
		shards.append([Vector2(0,-75),Vector2.from_angle(-PI*(.1+i*.8/36.))*(60+i%7*21),1.5])
	if stage==3:
		collapsed=true
		body.self_modulate=Color(1.25,1.08,.93)

func tick(dt:float,hero,alive:bool) -> void:
	clock+=dt
	wave=maxf(0,wave-dt)
	surge=maxf(0,surge-dt)
	if stage>=2:
		tide_time+=dt
	for v in shards:
		v[0]+=v[1]*dt
		v[1].y+=268*dt
		v[2]-=dt
	while shards.size() and shards[0][2]<0:
		shards.pop_front()
	if frozen>0 and hp>0:
		frozen-=dt
		age+=dt
		since_hit+=dt
		sample()
		return
	super.tick(dt*(1.21 if stage==3 else 1.),hero,alive)
	if hp<=0:
		return
	if boss:
		if hp<=maximum*.35 and stage<3:
			cycle_stage(3)
		elif hp<=maximum*.7 and stage<2:
			cycle_stage(2)
	if state not in ["stab","slash"]:
		spent=false
		return
	if frame>=17 and not spent:
		spent=true
		if role=="herald" or (boss and state=="stab"):
			wave=.98
			wave_origin=position.x
			wave_face=face
	if role=="slider" and state=="stab" and frame in range(15,26):
		position.x+=face*214*dt
	if boss and state=="slash" and frame in range(16,25):
		position.x+=face*305*dt
		if (face<0 and position.x<340) or (face>0 and position.x>950):
			frozen=1.56
			change("hurt")
	if role=="scout" and state=="slash":
		if frame<9:
			position.x-=face*157*dt
		elif frame>=15 and frame<=22:
			position.x+=face*273*dt

func decide(dt:float,x:float) -> void:
	var gap:=absf(x-position.x)
	if state in TIMES and age<TIMES[state]:
		return
	if state=="turn":
		face*=-1
	if state in ["slash","stab"]:
		cooldown=.94 if role=="herald" else .57
		change("idle")
	if not aware:
		if gap<(295 if boss else 225):
			aware=true
			change("alert")
		return
	if gap>400:
		aware=false
		change("idle")
		return
	if (x-position.x)*face<0:
		change("turn")
		return
	var reach:=205 if role=="herald" else (192 if boss else 84)
	if gap>reach:
		walk(dt,52.)
	elif cooldown<=0:
		action_count+=1
		change("stab" if role=="slider" or (boss and action_count%2==0) else "slash")
	elif state!="idle":
		change("idle")

func incoming(hero) -> int:
	if hp<=0:
		return 0
	var x:float=hero.position.x
	var height:float=270.-hero.position.y
	if wave>0 and absf(x-wave_x())<17 and height<22:
		wave=0
		return 24 if boss else 14
	if role=="herald" or struck or state not in ["stab","slash"] or frame<18 or frame>25:
		return 0
	if height>54 or (state=="stab" and height>28):
		return 0
	var gap:float=(x-position.x)*face
	if gap<0 or gap>blade[2]*body.scale.x+5:
		return 0
	struck=true
	return 26 if boss else 18

func wave_x() -> float:
	return wave_origin+wave_face*(.98-wave)*330

func hit_helm(damage:int) -> void:
	if mask_broken:
		return
	helm-=damage
	if helm<=0:
		mask_broken=true
		frozen=.64
		for i in 11:
			shards.append([Vector2(0,-119),Vector2(-64+i*12,-71-i*6),1.])

func take_hit(damage:int,weight:float,direction:float) -> void:
	if boss:
		if mask_broken:
			damage=roundi(damage*1.26)
		if shield>0:
			shield-=damage
			damage=maxi(1,roundi(damage*.78))
			if shield<=0:
				for i in 13:
					shards.append([Vector2(0,-90),Vector2(i*13-76,-70-i*6),1.2])
		weight*=.48
	super.take_hit(damage,weight,direction)

func _draw() -> void:
	if body.visible:
		draw_set_transform(Vector2.ZERO,0,Vector2(1,.22))
		draw_circle(Vector2.ZERO,40 if boss else 20,Color("170e2680"))
		draw_set_transform(Vector2.ZERO)
	if state in ["slash","stab"] and frame>=10 and frame<18:
		var p:=Vector2(face*blade[2],blade[3])*body.scale.x
		var r:=2.+sin(frame*.4)*2.
		draw_line(p-Vector2(7+r,0),p+Vector2(7+r,0),Color("ffbd64"))
		draw_line(p-Vector2(0,7+r),p+Vector2(0,7+r),Color("fff7de"))
	if boss and hp>0 and shield<=0:
		var ember:=Vector2(9*face,-91+sin(clock*2)*2.)
		draw_texture_rect(preload("res://stage/halo.png"),Rect2(ember-Vector2(23,23),Vector2(46,46)),false,Color(.3,.83,1.,.67))
		draw_line(ember-Vector2(2,4),ember+Vector2(2,4),Color("8ee5ef"),1.5)
		if mask_broken:
			draw_circle(Vector2(10*face,-118),4,Color("91ffff"))
	if wave>0:
		var pos:=Vector2(wave_x()-position.x,-3)
		for i in 4:
			draw_arc(pos-Vector2(i*4*wave_face,0),20-i*3,PI,TAU,18,Color("87e6ff") if boss else Color("ffe58c"),2)
	for v in shards:
		draw_rect(Rect2(v[0],Vector2(3,6)),Color("c49f76") if v[1].x>0 else Color("82a9ac"))
	draw_impacts()
