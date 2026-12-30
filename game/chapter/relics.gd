extends Node2D
## 每个房间保留未捡的实物。未完成吸收的魂在跨房时结算。
const DROPS={
	"暮翼蝠":["暮翼突袭","听风耳坠","小型魔力药"],
	"吊索蛛":["悬丝摆锤","悬丝鞭刃","解毒草"],
	"枯骨哨兵":["低姿反击","旧卫长剑","小型生命药"],
	"残号传令兵":["破阵号音","传令胸甲","面包"],
	"铁颚猎犬":["猎犬扑袭","赤爪双匕","风干肉"],
	"泡沫软泥":["软泥震落","凝胶软靴","小型生命药"],
	"蓝脊电鳗":["沿流电弧","绝缘指环","小型魔力药"],
	"瓮壳寄蟹":["瓮甲","陶纹护腕","小型生命药"],
	"梭吻跃鱼":["飞梭","梭吻长枪","盐渍鱼干"],
	"披发溺魂":["水印留形","湿发披肩","小型魔力药"],
	"残魂":["昨日之影","未竟之愿","力量药水"]}
const COLORS={"主动魂":Color("ff485d"),"附身魂":Color("55b4ff"),"被动魂":Color("50f5b6"),"能力魂":Color("ffbb4d")}
const Halo=preload("res://stage/halo.png")
const Icons=preload("res://chapter/icons.png")
var game
var r
var flight:=[]
var sparks:=[]
var pulse:=0.
var clock:=0.
var recent:=""
var preview_time:=0.

func setup(parent_game) -> void:
	game=parent_game
	r=game.route
	if not r.flags.has("地面"):
		r.flags["地面"]={}
	flight.clear()
	sparks.clear()
	preview_time=0.
	z_index=8

func materialize(item:String,x:float) -> void:
	var drops:Array=r.flags["地面"].get(r.room,[])
	drops.append([item,x,0.])
	r.flags["地面"][r.room]=drops

func release(enemy:String,origin:Vector2,force_soul:=false) -> void:
	var loot:Array=DROPS[enemy]
	var luck:=.05 if r.flags.get("幸运",0.)>0 else 0.
	if not r.bag.has(loot[0]) and (force_soul or r.drop(enemy,true,randf(),luck)):
		spirit(loot[0],origin)
	if r.drop(enemy,false,randf(),luck):
		materialize(loot[1],origin.x+13)
	if randf()<.24:
		materialize(loot[2],origin.x-13)
	for j in 13:
		sparks.append([origin,Vector2(randf_range(-73,73),-randf_range(43,140)),randf_range(.3,.74)])

func spirit(item:String,origin:Vector2) -> void:
	var color:Color=COLORS[game.gear.CATALOG[item][0]] if game.gear.CATALOG.has(item) else COLORS["能力魂"]
	flight.append({"name":item,"time":0.,"origin":origin,"trail":[],"color":color})
	# 先记录归属，离场或中途退出不会丢失唯一掉落。
	if game.gear.CATALOG.has(item):
		r.bag[item]=1
		game.gear.auto_soul(item)
	else:
		r.flags[item]=true

func take(item:String) -> void:
	var category:String=game.gear.CATALOG[item][0]
	if category=="消耗品":
		r.bag[item]=r.bag.get(item,0)+1
		game.note("行囊   ·   "+item+" × 1")
	elif r.acquire(item,35,category=="饰品"):
		recent=item
		preview_time=4.
		game.note(item+"    Enter 装备    R 试用")
	else:
		game.note(item+"    +35 金币")
	game.persist()

func shortcut(preview:bool) -> void:
	if preview_time<=0:
		return
	var category:String=game.gear.CATALOG[recent][0]
	var slot:int=game.gear.SLOTS.find(category)
	if category=="饰品" and game.gear.current()[6]!="":
		slot=7
	if game.gear.put(slot,recent,preview):
		game.apply_gear()
		game.note("Enter 确认    Backspace 恢复" if preview else "已装备   ·   "+recent)
		preview_time=0.

func tick(dt:float) -> void:
	clock+=dt
	preview_time-=dt
	pulse-=dt
	var hero=game.hero
	var drops:Array=r.flags["地面"].get(r.room,[])
	for item in drops.duplicate():
		item[2]+=dt
		if item[2]>.33 and absf(item[1]-hero.position.x)<34 and hero.position.y>214:
			drops.erase(item)
			take(item[0])
	for fx in flight.duplicate():
		fx.time+=dt
		var t:=smoothstep(.32,1.1,fx.time)
		var from:Vector2=fx.origin-Vector2(0,20*smoothstep(0,.32,fx.time))
		var to:Vector2=hero.position-Vector2(0,46)
		var p:Vector2=from.lerp(to,t)-Vector2(0,42*sin(t*PI))
		fx.trail.append(p)
		if fx.trail.size()>24:
			fx.trail.pop_front()
		if fx.time>=1.1:
			pulse=.33
			flight.erase(fx)
			if game.gear.CATALOG.has(fx.name):
				var info:Array=game.gear.CATALOG[fx.name]
				game.note(info[0]+"  ·  "+fx.name+"    "+info[2])
	for spark in sparks.duplicate():
		spark[0]+=spark[1]*dt
		spark[1].y+=346*dt
		spark[2]-=dt
		if spark[2]<=0:
			sparks.erase(spark)
	queue_redraw()

func _draw() -> void:
	for item in r.flags["地面"].get(r.room,[]):
		var p:=Vector2(item[1],252-22*sin(minf(1.,item[2]*3.)*PI)+sin(clock*3.)*2)
		var idx:int=game.gear.CATALOG[item[0]][1]
		draw_texture_rect(Halo,Rect2(p-Vector2(26,26),Vector2(52,52)),false,Color("ffd974"))
		draw_texture_rect_region(game.panel.Extra if idx>=16 else Icons,Rect2(p-Vector2(12,12),Vector2(24,24)),Rect2(idx%4*96,floori((idx%16)/4.)*96,96,96))
	for fx in flight:
		if fx.trail.is_empty():
			continue
		var p:Vector2=fx.trail.back()
		for j in range(1,fx.trail.size()):
			draw_line(fx.trail[j-1],fx.trail[j],Color(fx.color,j/24.),1+j*.07)
		draw_texture_rect(Halo,Rect2(p-Vector2(30,30),Vector2(60,60)),false,fx.color)
		draw_set_transform(p,clock*6.)
		draw_arc(Vector2.ZERO,8,0,4.9,18,fx.color,1.5)
		draw_circle(Vector2.ZERO,4,fx.color)
		draw_circle(Vector2.ZERO,2,Color.WHITE)
		draw_set_transform(Vector2.ZERO)
	if pulse>0:
		draw_arc(game.hero.position-Vector2(0,46),44*(1.-pulse/.33),0,TAU,36,Color(1,.86,.56,pulse*3.),2.)
	for spark in sparks:
		draw_rect(Rect2(spark[0],Vector2(2,2)),Color(1,.68,.35,spark[2]))
