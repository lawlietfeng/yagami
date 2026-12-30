extends "res://stage/practice.gd"
## 残魂使用旅人原骨架与当前装备图集，按距离决策，不读取玩家按键。
var kind:="残魂"
var maximum:=40
var hp:=40
var face:=-1.
var since_hit:=10.
var aware:=false
var struck:=false
var avoided:=false
var frame:=0
var actor
var copy_game
var cooldown:=.7
var stun:=0.
var clock:=0.
var mirror:=false
var age:=0.
var equipment:=[]
var floor_x:=0.

func configure(game,x:float,kit:Array,challenge:bool) -> void:
	copy_game=game
	equipment=kit.duplicate()
	mirror=challenge
	add_child_actor()
	actor.position=Vector2(x,270)
	position=actor.position
	floor_x=x
	actor.sword.equip_item(equipment[0])
	actor.face=-1.
	actor.show_pose("idle",0)
	maximum=roundi(game.gear.max_hp()*.4)
	hp=maximum
	actor.modulate=Color(.38,.62,.96,.79)
	actor.scarf.modulate=Color(.36,.68,1.,.74)
	actor.z_index=3
	z_index=5

func add_child_actor() -> void:
	var source=copy_game.hero
	actor=preload("res://actors/traveller/traveller.gd").new()
	var shape=CollisionShape2D.new()
	shape.name="Body"
	shape.shape=source.get_node("Body").shape.duplicate()
	actor.add_child(shape)
	copy_game.world.add_child(actor)
	actor.collision_layer=0
	actor.collision_mask=1

func _exit_tree() -> void:
	if is_instance_valid(actor):
		if is_instance_valid(actor.scarf):
			actor.scarf.queue_free()
		actor.queue_free()

func tick(dt:float,hero,alive:bool) -> void:
	age+=dt
	clock+=dt
	since_hit+=dt
	stun-=dt
	cooldown-=dt
	if hp<=0:
		actor.hide()
		actor.scarf.hide()
		return
	advance(dt)
	var gap:float=hero.position.x-actor.position.x
	aware=absf(gap)<208 and alive
	var axis:=0.
	if not actor.sword.attacking() and stun<=0:
		if aware and absf(gap)>40:
			axis=signf(gap)
		elif aware and cooldown<=0:
			actor.face=signf(gap)
			actor.sword.queued=.15
			cooldown=1.18
			struck=false
		elif not aware and absf(actor.position.x-floor_x)>12:
			axis=signf(floor_x-actor.position.x)
	actor.advance(dt,axis,false,false,false,clock,copy_game.wind())
	if actor.position.y>330:
		actor.position=Vector2(floor_x,270)
		actor.velocity=Vector2.ZERO
	position=actor.position
	face=actor.face
	actor.light.set_shader_parameter("impact",maxf(0,1.-since_hit*8))
	queue_redraw()

func incoming(hero) -> int:
	if struck or hp<=0 or not actor.sword.active:
		return 0
	var tip:Vector2=actor.position+actor.sword.tip
	var hand:Vector2=actor.position+actor.sword.hand
	var p:Vector2=hero.position
	var h:=42 if hero.sword.crouched else 66
	var box:=AABB(Vector3(p.x-7,p.y-h,-1),Vector3(14,h,2))
	if box.intersects_segment(Vector3(hand.x,hand.y,0),Vector3(tip.x,tip.y,0))==null:
		return 0
	struck=true
	return 9

func take_hit(damage:int,_weight:float,_direction:float) -> void:
	hp=maxi(0,hp-damage)
	since_hit=0
	stun=.16
	if hp<=0:
		actor.hide()
		actor.scarf.hide()

func illuminate(fx,sun:Vector2) -> void:
	actor.illuminate(position-Vector2(0,40),.5,fx.orb,fx.power,sun,fx.illumination)

func _draw() -> void:
	if hp<=0:
		return
	var p:=Vector2(0,-46)
	draw_texture_rect(preload("res://stage/halo.png"),Rect2(p-Vector2(25,25),Vector2(50,50)),false,Color("ffcb71"))
	draw_circle(p,2,Color("ffe3a4"))
	draw_impacts()
