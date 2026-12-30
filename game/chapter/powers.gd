extends Node2D
## 主动魂投射物、附身和拉开距离后的反击。伤害在物理步内结算。
const Sheet=preload("res://chapter/fauna.png")
const Halo=preload("res://stage/halo.png")
const COST={"暮翼突袭":10,"悬丝摆锤":14,"破阵号音":9,"飞梭":7,"沿流电弧":12}
var g
var fx:=[]
var shadow:=false
var shell:=false
var pounce:=false
var drain:=0.
var attack_queue:=[]
var history:=[]
var phantom=Sprite2D.new()
var counter:=0.
var window_left:=0.
var used:=false
var decoy:=0.
var decoy_pos:=Vector2.ZERO
var dodged:=[]
var numbers:=[]
var shake_timer:=0.
var hit_target:=[]
var last_active:=false
var burst:=0.
var spell_clock:=0.

func _ready() -> void:
	z_index=7
	add_child(phantom)
	phantom.modulate=Color(.5,.8,1.,.48)
	phantom.hide()

func clear() -> void:
	fx.clear()
	numbers.clear()
	shadow=false
	shell=false
	pounce=false
	history.clear()
	attack_queue.clear()
	hit_target.clear()
	dodged.clear()
	counter=0.
	window_left=0.
	decoy=0.
	phantom.hide()

func cancel_form() -> void:
	shadow=false
	shell=false
	history.clear()
	attack_queue.clear()
	phantom.hide()

func form() -> void:
	var kit=g.gear.current()
	if kit[9]=="昨日之影":
		shadow=not shadow and g.route.stats.mp>0
		g.note("昨日之影   ·   "+("附身" if shadow else "解除"))
	elif kit[9]=="瓮甲":
		shell=not shell and g.route.stats.mp>0
		g.note("瓮甲   ·   "+("下蹲格挡" if shell else "解除"))
	elif kit[9]=="猎犬扑袭":
		g.note("猎犬扑袭    S + 空格")
	else:
		g.note("尚未装备附身魂")

func cast() -> void:
	var h=g.hero
	var r=g.route
	var spell:String=g.gear.current()[8]
	if spell not in COST:
		g.note("尚未装备主动魂")
		return
	if r.stats.mp<COST[spell]:
		g.note("魔力不足")
		return
	r.stats.mp-=COST[spell]
	var target:Vector2=h.position+Vector2(150*h.face,-24)
	var nearest:=280.
	for foe in g.fighters:
		var dx:float=foe.position.x-h.position.x
		if foe.hp>0 and dx*h.face>=0 and absf(dx)<nearest:
			nearest=absf(dx)
			target=center(foe)
	var origin:Vector2=h.position-Vector2(0,40)
	match spell:
		"暮翼突袭":
			for i in 3:
				spawn(spell,origin+Vector2(-h.face*45,-97),target,.63,13,i*.18)
		"悬丝摆锤":
			spawn(spell,origin,target,1.4,38)
		"破阵号音":
			spawn(spell,origin,origin+Vector2(h.face*165,0),.53,18)
		"沿流电弧":
			origin.y=257
			spawn(spell,origin,origin+Vector2(h.face*235,0),.74,30)
			if r.area(r.room) in [2,3,4,5]:
				spawn(spell,origin,origin-Vector2(h.face*235,0),.74,30)
		"飞梭":
			target.y=252
			spawn(spell,origin,target,1.9,21)

func center(foe) -> Vector2:
	if foe.has_method("phase"):
		return foe.position
	var h:float=foe.height/2 if "height" in foe else 38
	return foe.position-Vector2(0,h)

func spawn(spell:String,origin:Vector2,target:Vector2,duration:float,damage:int,delay:=0.) -> void:
	fx.append({"spell":spell,"age":-delay,"from":origin,"to":target,"p":origin,"duration":duration,"damage":damage,"hit":[]})

func show_number(pos:Vector2,amount:int,player:=false) -> void:
	if g.route.flags.get("显示伤害",true):
		numbers.append([pos,amount,.69,player])

func harm(foe,damage:int,poise:float,direction:float) -> void:
	if foe.hp<=0:
		return
	var before:int=foe.hp
	foe.take_hit(damage,poise,direction)
	show_number(center(foe)-Vector2(0,32),before-foe.hp)
	if foe.hp==0:
		g.victory(foe)

func jump_impact(at:Vector2,power:float) -> void:
	if not g.is_node_ready() or not g.hero.ground and g.hero.velocity.y<0:
		return
	if power>=.88 and "软泥震落" in g.gear.current():
		burst=.34
		for foe in g.fighters:
			if foe.hp>0 and foe.position.distance_to(at)<79 and not ("boss" in foe and foe.boss):
				foe.position.x+=signf(foe.position.x-at.x)*16
				foe.take_hit(0,3.,signf(foe.position.x-at.x))
	if g.hero.sword.action=="dive" and g.hero.sword.family=="spear":
		for side in [-1,1]:
			spawn("水刃",at-Vector2(0,14),at+Vector2(side*96,-19),.42,14)

func evade() -> void:
	dodged.clear()
	used=false

func strike() -> bool:
	if window_left<=0:
		return false
	counter=.36
	window_left=0.
	g.reverse=0.
	g.special=.54
	g.hero.sword.reset()
	g.hero.sword.drawn=true
	g.hero.sword.start("sweep" if g.hero.sword.family=="whip" else "cut")
	hit_target.clear()
	if "王城旧誓" in g.bonds.live:
		var p:Vector2=g.hero.position-Vector2(0,40)
		spawn("破阵号音",p,p+Vector2(164*g.hero.face,0),.48,18)
	return true

func precise() -> void:
	if used:
		return
	used=true
	window_left=.5
	g.note("精准后撤    J 反击")
	if "未竟之愿" in g.gear.current():
		decoy=.65
		decoy_pos=g.hero.position
		if shadow:
			spawn("残影",decoy_pos-Vector2(0,42),decoy_pos+Vector2(g.hero.face*120,-42),.32,18)
			g.route.flags["昨日与明日"]=true

func tick(dt:float) -> void:
	var h=g.hero
	var kit=g.gear.current()
	var stats=g.route.stats
	spell_clock+=dt
	window_left-=dt
	decoy-=dt
	burst-=dt
	if counter>0:
		counter-=dt
		var span:float={"whip":59.,"daggers":135.,"spear":82.,"tide":76.}.get(h.sword.family,90. if h.sword.guard else 106.)
		var t:=clampf(1.-counter/.36,0.,1.)
		h.move_and_collide(Vector2(h.face*span*dt/.36*1.57*sin(t*PI),0.))
		if h.sword.family=="daggers" and counter<=.16 and counter+dt>.16:
			spawn("残影",h.position-Vector2(0,36),h.position+Vector2(h.face*51,-40),.17,15)
	if (shadow and kit[9]!="昨日之影") or (shell and kit[9]!="瓮甲"):
		cancel_form()
	if shadow or shell:
		drain+=dt*4.
		if drain>=1.:
			stats.mp=maxi(0,stats.mp-1)
			drain-=1.
			if stats.mp<=0:
				cancel_form()
	if shadow:
		var fig=h.figure
		history.append([spell_clock,h.position,fig.texture,fig.hframes,fig.vframes,fig.frame,fig.offset])
		while history.size() and history.front()[0]<=spell_clock-.4:
			var row:Array=history.pop_front()
			phantom.frame=0
			phantom.position=row[1]
			phantom.texture=row[2]
			phantom.hframes=row[3]
			phantom.vframes=row[4]
			phantom.frame=row[5]
			phantom.offset=row[6]
			phantom.show()
		if h.sword.active and not last_active:
			var strength:=.5 if "未竟之愿" in kit else .35
			spawn("残影",h.position+h.sword.hand,h.position+h.sword.tip,.14,roundi(g.gear.damage(g.Battle.DAMAGE.get(h.sword.action,15))*strength),.4)
	last_active=h.sword.active
	if pounce:
		if g.slide<=0:
			pounce=false
		else:
			for foe in g.fighters:
				if foe.hp>0 and foe not in hit_target and absf(h.position.x-foe.position.x)<37:
					hit_target.append(foe)
					harm(foe,32 if h.sword.family=="daggers" else 19,2.,h.face)
	for entry in numbers.duplicate():
		entry[2]-=dt
		entry[0].y-=dt*32
		if entry[2]<=0:
			numbers.erase(entry)
	for f in fx.duplicate():
		f.age+=dt
		if f.age<0:
			continue
		var t:float=f.age/f.duration
		if t>=1:
			fx.erase(f)
			continue
		f.p=f.from.lerp(f.to,t)
		match f.spell:
			"悬丝摆锤":
				f.p=f.to+Vector2(sin(t*TAU)*107,-absf(sin(t*TAU))*48)
			"飞梭":
				var air:=minf(1.,t*3.5)
				f.p=f.from.lerp(f.to,air)-Vector2(0,64*sin(PI*air))
		for foe in g.fighters:
			if foe.hp<=0 or foe in f.hit:
				continue
			var radius:float=22+t*49 if f.spell=="破阵号音" else 35
			if center(foe).distance_to(f.p)<radius:
				f.hit.append(foe)
				harm(foe,f.damage,3. if f.spell=="破阵号音" else 1.,h.face)
	queue_redraw()

func _draw() -> void:
	if not g:
		return
	var h=g.hero
	for f in fx:
		if f.age<0:
			continue
		var t:float=f.age/f.duration
		var pos:Vector2=f.p
		var dir:=1. if f.to.x>f.from.x else -1.
		draw_texture_rect(Halo,Rect2(pos-Vector2(32,32),Vector2(64,64)),false,Color("eb536088"))
		match f.spell:
			"暮翼突袭","悬丝摆锤":
				var web:bool=f.spell=="悬丝摆锤"
				if web:
					draw_line(f.to-Vector2(0,180),pos,Color("ff676c"))
				draw_texture_rect_region(Sheet,Rect2(pos-Vector2(40,32),Vector2(80,64)),Rect2(int(f.age*21)%12*80,128 if web else 0,80,64),Color(2,.6,.75,.89))
			"沿流电弧","水刃":
				for i in 9:
					var q:=pos-Vector2(dir*i*5,sin(i*2.6+t*20)*9)
					draw_line(q,q+Vector2(-dir*5,cos(i*3+t*24)*12),Color("89eaff"),2)
			"破阵号音":
				var a:=0. if dir>0 else PI
				for i in 3:
					draw_arc(pos,13+t*34+i*7,a-1.1,a+1.1,22,Color(1,.78,.41,1.-t),2.)
			"飞梭":
				var axis:=Vector2(0,-38) if t>.28 else Vector2(dir*28,-12+83*t)
				draw_line(pos,pos+axis,Color("3b85a3"),5)
				draw_line(pos,pos+axis,Color("efffff"),2)
			"残影":
				draw_line(f.from,pos,Color("75d7fa"),2.)
	if g.level_light>0.:
		var t:float=1.-g.level_light
		for i in 36:
			var angle:=i*TAU/36.+t*2.5
			var radius:=absf(.38-t)*124.
			var offset:=Vector2(cos(angle)*radius,sin(angle)*radius*1.2)
			draw_rect(Rect2(h.position+offset-Vector2(0,40),Vector2(1,3)),Color(1.,.83,.43,g.level_light))
		draw_texture_rect(Halo,Rect2(h.position-Vector2(76,114),Vector2(152,152)),false,Color(1,.77,.35,g.level_light*.65))
	if burst>0:
		draw_arc(h.position,80*(1.-burst/.35),PI,TAU,27,Color("8cfbfc"),2)
	if shell and h.low_input:
		draw_arc(h.position-Vector2(0,22),28,0,TAU,24,Color("74c6ff"),2)
	if pounce:
		draw_line(h.position-Vector2(0,21),h.position-Vector2(h.face*48,17),Color("48abff"),4)
	if decoy>0:
		draw_texture_rect(Halo,Rect2(decoy_pos-Vector2(24,84),Vector2(48,84)),false,Color(.46,.85,1.,decoy))
