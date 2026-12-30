extends Node2D
## 远景上的静态建筑放在角色下层。交互物统一用世界坐标，准星与投影不会随镜头错位。
const PROPS=[preload("res://chapter/props/0.png"),preload("res://chapter/props/1.png"),preload("res://chapter/props/2.png"),preload("res://chapter/props/3.png"),preload("res://chapter/props/4.png"),preload("res://chapter/props/5.png"),preload("res://chapter/props/6.png"),preload("res://chapter/props/7.png")]
const GATES={1:"吊桥",6:"后撤",10:"滑铲",17:"绞盘",25:"潮汐之印",29:"潮汐之印"}
const Halo=preload("res://stage/halo.png")
const Wheel=preload("res://chapter/props/wheel.png")
const Lift=preload("res://chapter/props/bridge.png")
const Merchant=preload("res://chapter/props/shop.png")
const Visitor=preload("res://chapter/props/nomad.png")
var opening:=-1.
var g
var clock:=0.
var stage:=1
var tide:=0.
var wave_delay:=0.
var ferry:=[]
var heights:=[]
var collapse:=0.
var warp:=0
var shake:=0.
var sites:=[]
var old_x:=0.
var drift:=0.
var float_phase:=0.
var shimmer:=0.

func setup(game) -> void:
	g=game
	z_index=-1

func room() -> void:
	opening=-1.
	ferry.clear()
	heights.clear()
	stage=1
	collapse=0
	wave_delay=0.
	tide=0
	var id:int=g.route.room
	if id==29 and g.route.flags.has("潮汐之印") and not g.mirror_trial:
		stage=4
		collapse=1
	if id in [11,17,19,29]:
		var centers:Array={11:[650.],17:[420.,640.,864.],19:[346.,536.,756.],29:[443.,668.,870.]}[id]
		for x in centers:
			var body=AnimatableBody2D.new()
			body.sync_to_physics=false
			var shape=CollisionShape2D.new()
			shape.shape=RectangleShape2D.new()
			shape.shape.size=Vector2(111 if id!=19 else 50,10)
			shape.one_way_collision=true
			body.add_child(shape)
			body.position=Vector2(x,398)
			g.world.add_child(body)
			g.terrain_nodes.append(body)
			ferry.append(body)
			heights.append(393.)
	queue_redraw()

func gate_name(id:int) -> String:
	return "门"+str(id)

func open_gate() -> void:
	var r=g.route
	var id:int=r.room
	if not r.flags.has(GATES[id]):
		g.note("门上的刻印还未亮起")
		return
	r.flags[gate_name(id)]=true
	g.persist()
	if not r.flags.has("潮汐之印"):
		g.note("印记已点亮   ·   等待潮水回返")
		return
	sites.clear()
	for n in GATES:
		if r.flags.has(gate_name(n)) and n!=id:
			sites.append(n)
	if sites.is_empty():
		g.note("还需在另一处点亮传送门")
		return
	warp=0
	g.menu="warp"

func pick(key:int) -> void:
	if key==KEY_ESCAPE:
		g.menu=""
		return
	if key in [KEY_W,KEY_UP,KEY_DOWN,KEY_S]:
		warp=posmod(warp+(1 if key in [KEY_DOWN,KEY_S] else -1),sites.size())
	if key in [KEY_ENTER,KEY_J,KEY_SPACE]:
		g.menu=""
		g.route.room=sites[warp]
		g.last_entry=Vector2(1024,270)
		g.hero.reset()
		g.hero.position=g.last_entry
		g.build_room()
		g.persist()

func tick(dt:float) -> void:
	clock+=dt
	if opening>=0:
		opening+=dt
		if opening>=.71:
			opening=-1.
			g.stone(620,270,190,100)
			g.shake=.12
	var r=g.route
	var id:int=r.room
	if id==29:
		var next:=stage
		for foe in g.fighters:
			if "boss" in foe and foe.boss:
				next=foe.stage if foe.hp>0 else 4
		if stage!=next:
			stage=next
			wave_delay=1.65
			g.shake=.42
			g.note({2:"潮水涌入",3:"圣堂崩塌",4:"潮汐退去"}.get(stage,""))
		if stage>=3:
			collapse=minf(1.,collapse+dt*.9)
		wave_delay=maxf(0.,wave_delay-dt)
		var depth:float=(38.+19*sin(clock*1.35)) if stage in [2,3] else 0.
		tide=move_toward(tide,depth,dt*58)
	for i in ferry.size():
		var body=ferry[i]
		var old_y:float=heights[i]
		var h:=250.
		if id==29:
			h=270.-tide-5.+4.*sin(i*PI*.65+clock*2.5) if tide>10 else 380.
			h=move_toward(old_y,h,dt*122)
		elif id==17:
			h=209+50*sin(clock*.98+i*2.09)
			body.position.x=420+222*i+52*cos(clock*.98+i*2.09)
		else:
			h=252+7*sin(clock*2+i)
		var player=g.hero
		if player.ground and absf(player.position.y-old_y)<1.5 and absf(player.position.x-body.position.x)<52 and absf(h-old_y)<5.:
			player.position.y+=h-old_y
		body.position.y=h+5
		heights[i]=h
	queue_redraw()

func prop(index:int,x:float,y:float,tint:=Color.WHITE) -> void:
	var tex:Texture2D=PROPS[index]
	draw_texture(tex,Vector2(x-tex.get_width()*.5,y-tex.get_height()).round(),tint)

func animated(tex:Texture2D,at:Vector2,frame:int) -> void:
	var size:=tex.get_width()/6
	draw_texture_rect_region(tex,Rect2(at.round(),Vector2(size,size)),Rect2((frame%6)*size,floori(frame/6.)*size,size,size))

func _draw() -> void:
	if not g:
		return
	var r=g.route
	var id:int=r.room
	if id==1:
		var frame:=0
		if opening>=0:
			frame=mini(23,floori(24*opening/.71))
		elif r.flags.has("吊桥"):
			frame=23
		animated(Lift,Vector2(606,64),frame)
	if id==17:
		animated(Wheel,Vector2(492,41),int(clock*13)%24)
	if r.flags.has("灯的归处"):
		var shore:bool=r.flags["灯的归处"]==1
		if (shore and id==23) or (not shore and id==4):
			var x:=550.+sin(clock*.7)*42 if shore else 456.
			var p:=Vector2(x,253+sin(clock*2)*2)
			draw_texture_rect(Halo,Rect2(p-Vector2(36,41),Vector2(72,72)),false,Color("ffb96a"))
			draw_rect(Rect2(p-Vector2(4,11),Vector2(8,14)),Color("ffe5aa"))
			draw_rect(Rect2(p-Vector2(5,11),Vector2(10,14)),Color("84533a"),false,1)
	if id in r.ALTARS:
		prop(2,381,270)
		draw_texture_rect(Halo,Rect2(319,149,124,124),false,Color(1,.58,.16,.44+.10*sin(clock*4)))
	if id in [4,12,23]:
		prop(3,745,270)
		animated(Merchant if id==4 else Visitor,Vector2(600,184),int(clock*12)%24)
	if id==22:
		prop(0,548,270)
	if id in [8,20]:
		prop(7,554,270)
	if id in GATES:
		var lit:bool=r.flags.has(gate_name(id))
		prop(1,1024,270,Color.WHITE if lit else Color(.65,.58,.55))
		if lit:
			draw_texture_rect(Halo,Rect2(971,121,106,186),false,Color(.3,.65,1.,.62+.2*sin(clock*3.)))
	if id==29:
		prop(5,340,270)
		if collapse>0:
			draw_set_transform(Vector2(942,270),-smoothstep(0.,1.,collapse)*1.34)
			prop(6,0,0)
			draw_set_transform(Vector2.ZERO)
		else:
			prop(5,942,270)
		if wave_delay>0 and stage in [2,3]:
			for j in 20:
				var y:=fmod(clock*151+j*53.,274)
				draw_rect(Rect2(309+31*j,y,4+j%3,6),Color("998769"))
	if r.area(id)>=2:
		for n in 13+g.controls.prefs[1]*11:
			var x:=fmod(n*117+sin(n*1.14)*82,1240)
			var y:=fmod(clock*(39+n%16)+n*51.,280.)
			draw_line(Vector2(x,y),Vector2(x,y+3+n%5),Color(.67,.85,1.,.14))
	if tide>0 or id in [11,14,15,16,17,19,23,24,26]:
		var level:=270.-tide if id==29 else 262.
		for i in range(0,1290,4):
			var h:=level+sin(i*.042+clock*3.8)*2+sin(i*.11+clock*2.2)
			draw_rect(Rect2(i,h,4,360-h),Color(.095,.36,.51,.57))
			draw_rect(Rect2(i,h,4,1.4),Color(.47,.89,1.,.59))
	for i in ferry.size():
		var x:float=ferry[i].position.x
		if heights[i]<300:
			if id==19:
				draw_texture_rect(PROPS[4],Rect2(roundf(x)-25,roundf(heights[i]),50,16),false)
			else:
				prop(4,x,heights[i]+PROPS[4].get_height(),Color(.64,.79,.95))
