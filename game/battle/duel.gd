extends Node2D
## 桥头岗单场战斗。奖励保留到重置，重新挑战只恢复生命和站位。
const DAMAGE := {"draw":15,"cut":15,"press":18,"sweep":25,"dash":19,"air":15,"dive":24,"low":14}
const GUARD_COMBO := {"draw":19,"cut":19,"press":22,"sweep":30}
const BLADE := preload("res://battle/guard/blade.png")
const FRAGMENTS := [preload("res://battle/piece0.png"),preload("res://battle/piece1.png"),
	preload("res://battle/piece2.png"),preload("res://battle/piece3.png"),preload("res://battle/piece4.png")]
var scene
var hero
var foe := preload("res://battle/sentinel.gd").new()
var hud := preload("res://battle/hud.gd").new()
var hp := 100
var stun := 0.
var safe := 0.
var fallen := 0.
var force := 0.
var mode := true
var force_soul := true
var force_sword := true
var numbers := true
var sound := true
var soul := false
var owned := false
var counter := false
var kills := 0
var soul_misses := 0
var sword_misses := 0
var flight := -1.
var pulse := 0.
var origin := Vector2.ZERO
var trail: Array[Vector2] = []
var bits: Array[Dictionary] = []
var loot := false
var pickup := Vector2.ZERO
var vial := false
var bottle := Vector2.ZERO
var seen := false
var pickup_delay := 0.
var pending_swap := false
var was_cut := false
var audio: Dictionary = {}
var rng := RandomNumberGenerator.new()


func setup(root) -> void:
	scene = root
	hero = scene.hero
	scene.world.add_child(foe)
	scene.world.add_child(self)
	z_index = 7
	hud.duel = self
	hud.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	scene.add_child(hud)
	for key in ["alert","cut","strike","swing","hurt","break","soul","pickup","down"]:
		var player := AudioStreamPlayer.new()
		player.stream = load("res://battle/" + key + ".wav")
		player.volume_db = -10. if key not in ["cut","alert","swing"] else -16.
		player.max_polyphony = 3
		add_child(player)
		audio[key] = player
	restart(true)


func play(key: String) -> void:
	if sound:
		audio[key].play()


func restart(full: bool) -> void:
	if full:
		hero.sword.equip(false)
		owned = false
		soul = false
		kills = 0
		soul_misses = 0
		sword_misses = 0
		pickup_delay = 0.
		loot = false
		vial = false
		flight = -1.
		trail.clear()
		pulse = 0.
		hud.clear()
	hp = 100
	stun = 0.
	safe = 0.
	force = 0.
	fallen = 0.
	counter = false
	pending_swap = false
	scene.freeze = 0.
	scene.shake = 0.
	scene.look = 0.
	scene.camera = 0.
	scene.touch.clear()
	scene.pressed = false
	scene.was_held = false
	scene.effects.reset()
	hero.modulate = Color.WHITE
	hero.scarf.modulate = Color.WHITE
	hero.light.set_shader_parameter("impact",0.)
	hero.reset()
	foe.spawn()
	seen = false
	was_cut = false
	bits.clear()
	hud.numbers.clear()
	queue_redraw()
	hud.queue_redraw()


func command(key: int) -> void:
	match key:
		KEY_T:
			mode = not mode
			restart(true)
			scene.paused = false
			hud.notice("演练模式" if mode else "常规掉落")
		KEY_1:
			if mode:
				force_soul = not force_soul
		KEY_2:
			if mode:
				force_sword = not force_sword
		KEY_H:
			numbers = not numbers
			hud.numbers.clear()
		KEY_M:
			sound = not sound
			if not sound:
				for p in audio.values():
					p.stop()
		KEY_N:
			if mode or hp == 0 or foe.hp == 0:
				# 快速再战也要结算击杀。未捡的剑仍留在桥面，不直接送入背包。
				if foe.hp == 0 and not seen:
					scatter()
				if flight >= 0.:
					absorb()
				pickup_delay = 0.
				vial = false
				restart(false)
				scene.paused = false
		KEY_Q:
			if hp == 0 or scene.paused or stun > 0.:
				return
			if not owned and not mode:
				hud.notice("尚未获得旧卫长剑")
			elif hero.sword.attacking():
				pending_swap = not pending_swap
			else:
				hero.sword.equip(not hero.sword.guard)
				hero.show_pose("idle",0)
				pending_swap = false
				play("pickup")
				if hero.sword.guard:
					hud.notice("已装备  旧卫长剑","三连 19 / 22 / 30    攻速 90%    削韧 +25%    蹲姿低刺")
				else:
					hud.notice("已装备  旅人旧剑","三连 15 / 18 / 25    攻速 100%    蹲姿横斩")
	hud.queue_redraw()


func before(dt: float) -> void:
	if pending_swap and not hero.sword.attacking() and hp > 0 and stun <= 0.:
		command(KEY_Q)
	stun = maxf(0.,stun-dt)
	safe = maxf(0.,safe-dt)
	var state: String = foe.state
	var f := foe.frame
	foe.tick(dt,hero,hp>0)
	if state != foe.state and foe.state == "alert":
		play("alert")
	if foe.state in ["slash","stab"] and f < 17 and foe.frame >= 17:
		play("swing")
	if hp == 0:
		fallen += dt
		foe.struck = true
	hero.reaction = "down" if hp == 0 else ("wound" if stun > 0. else "")
	hero.reaction_time = fallen if hp == 0 else .26-stun
	if stun > 0. or hp == 0:
		hero.sword.queued = 0.
		hero.buffer = 0.
		hero.low_input = false
		hero.position.x = clampf(hero.position.x+force*dt,hero.LO,hero.HI)
		force = move_toward(force,0.,dt*580.)


func after(dt: float) -> void:
	var s = hero.sword
	if hp > 0 and foe.hp > 0 and hero.position.y > 210.:
		var dx: float = hero.position.x - foe.position.x
		if absf(dx) < 19.:
			var side := signf(dx) if dx != 0. else foe.face
			hero.position.x = clampf(foe.position.x + side*19.,hero.LO,hero.HI)
			foe.position.x = hero.position.x-side*19.
			if hero.velocity.x*side < 0.:
				hero.velocity.x = 0.
	if s.active and not was_cut:
		play("cut")
	was_cut = s.active
	if hp > 0 and foe.hp > 0:
		if foe.contact(hero):
			var amount: int = GUARD_COMBO.get(s.action,DAMAGE[s.action]) if s.guard else DAMAGE[s.action]
			var weight := (1.25 if s.guard else 1.) + (2. if counter else 0.)
			counter = false
			foe.take_hit(amount,weight,hero.face)
			hud.number(foe.position-Vector2(0,108),amount,false)
			scene.freeze = s.MOVES[s.action][3]
			scene.shake = scene.freeze*1.7
			play("strike")
			if foe.hp == 0:
				kills += 1
		var incoming := foe.incoming(hero)
		if incoming > 0 and safe <= 0.:
			hurt(incoming)
		if soul and foe.avoided and not foe.struck and foe.frame >= 25:
			counter = true
	if hp == 0:
		hero.modulate.a = 1. - smoothstep(.85,1.7,fallen)*.8
		hero.scarf.modulate.a = hero.modulate.a
	hero.light.set_shader_parameter("impact", .8*clampf((safe-.59)*12.,0.,1.))
	if hp > 0:
		hero.modulate.a = .69+.28*cos(safe*35.) if safe > 0. else 1.
	if foe.hp == 0 and foe.age >= .31 and not seen:
		scatter()
	advance_loot(dt)
	hud.tick(dt)
	queue_redraw()


func hurt(damage: int) -> void:
	hp = maxi(0,hp-damage)
	var drawn: bool = hero.sword.drawn
	hero.reaction_set = ("guard" if hero.sword.guard else "old") if drawn else ("case" if hero.sword.guard else "rest")
	hero.sword.reset()
	hero.sword.drawn = drawn
	hero.buffer = 0.
	hero.prep_time = 0.
	hero.velocity.x = 0.
	hero.begin("")
	stun = .26
	safe = .68
	force = 148.*foe.face
	scene.freeze = .062
	scene.shake = .17
	play("down" if hp == 0 else "hurt")
	hud.number(hero.position-Vector2(0,82),damage,true)


func scatter() -> void:
	seen = true
	play("break")
	origin = foe.position-Vector2(0,34)
	for i in 6:
		var p := origin + Vector2((i-2)*3.,i*3.-12.)
		var v := Vector2((i-2.4)*32.*foe.death_direction,-98.-absf(i-3.)*24.)
		bits.append({"p":p,"v":v,"spin":i*1.6-3.,"angle":0.,"age":0.,"i":i})
	if not soul:
		soul_misses += 1
		if (mode and force_soul) or soul_misses >= 12 or rng.randf() < .1:
			flight = 0.
			trail.clear()
	if not owned and not loot:
		sword_misses += 1
		loot = (mode and force_sword) or sword_misses >= 20 or rng.randf() < .05
		if loot:
			pickup = foe.position+Vector2(33.*foe.death_direction,-5.)
			pickup_delay = .67
	if not vial and rng.randf() < .25:
		vial = true
		bottle = foe.position+Vector2(-24.*foe.death_direction,-7.)


func absorb() -> void:
	soul = true
	flight = -1.
	pulse = .5
	trail.clear()
	play("soul")
	hud.notice("获得被动魂  ·  低姿反击","蹲下避过攻击后，下一次近战额外削韧")


func gain_sword() -> void:
	owned = true
	loot = false
	play("pickup")
	hud.notice("获得  ·  旧卫长剑","按 Q 切换武器，蹲下攻击使出低刺")


func advance_loot(dt: float) -> void:
	for b in bits:
		b.age += dt
		b.v.y += 618.*dt
		b.p += b.v*dt
		b.angle += b.spin*dt
		if b.p.y > 264.:
			b.p.y = 264.
			b.v.y *= -.36
			b.v.x *= .69
			b.spin *= .48
		if b.i == 5 and loot and pickup_delay > 0. and b.age > .36:
			b.p = b.p.lerp(pickup, minf(1.,dt*13.))
			b.angle = lerp_angle(b.angle,-.13,dt*13.)
	if not bits.is_empty() and bits[0].age > 3.:
		bits.clear()
	pulse = maxf(0.,pulse-dt)
	if flight >= 0.:
		flight += dt
		var t := smoothstep(.19,1.04,flight)
		var p := origin.lerp(hero.position-Vector2(0,49),t)
		p.y -= 54.*sin(t*PI)+minf(1.,flight*5.)*22.*(1.-t)
		p += Vector2.from_angle(flight*18.)*6.*(1.-t)
		trail.push_front(p)
		if trail.size()>25:
			trail.pop_back()
		if t >= 1.:
			absorb()
	pickup_delay = maxf(0.,pickup_delay-dt)
	if hp > 0 and pickup_delay <= 0.:
		if loot and pickup.distance_to(hero.position)<27.:
			gain_sword()
		if vial and bottle.distance_to(hero.position)<23.:
			vial = false
			hp = mini(100,hp+25)
			play("pickup")
			hud.notice("小型生命药  ·  恢复生命")


func _draw() -> void:
	for b in bits:
		if b.i == 5 and (owned or (loot and pickup_delay <= 0.)):
			continue
		var tex: Texture2D = FRAGMENTS[b.i] if b.i < 5 else BLADE
		draw_set_transform(b.p.round(),b.angle)
		draw_texture(tex,-tex.get_size()*.5,Color(1.,1.,1.,1.-smoothstep(2.,3.,b.age)))
	draw_set_transform(Vector2.ZERO)
	if loot and pickup_delay <= 0.:
		draw_circle(pickup,17.,Color(1.,.65,.19,.09))
		draw_set_transform(pickup,-.13)
		draw_texture(BLADE,-BLADE.get_size()*.5)
		draw_set_transform(Vector2.ZERO)
		var p := pickup-Vector2(0,14+sin(scene.time*5.)*2.)
		draw_line(p-Vector2(3,3),p,Color("ffc766"))
		draw_line(p+Vector2(3,-3),p,Color("ffc766"))
	if vial:
		draw_circle(bottle,4.,Color("ff6363"))
		draw_rect(Rect2(bottle-Vector2(2,6),Vector2(4,3)),Color("ffcb78"))
	for i in trail.size():
		var t := 1.-i/25.
		draw_circle(trail[i],t*3.,Color(.14,1.,.61,t*.73))
	if not trail.is_empty():
		var p := trail[0]
		draw_circle(p,11.,Color(.1,.94,.63,.15))
		draw_circle(p,3.,Color("e5ffdc"))
		draw_arc(p,6.,flight*19.,flight*19.+4.7,14,Color("75ffc4"),1.6)
	if pulse > 0.:
		draw_arc(hero.position-Vector2(0,49),(.52-pulse)*77.,0.,TAU,36,Color(.36,1.,.7,pulse*1.8),2.)
