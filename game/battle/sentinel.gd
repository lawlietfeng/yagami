extends "res://stage/practice.gd"
## 以桥头岗为中心巡逻。攻击判定、预兆与剑尖共用烘焙帧。
const HOME := 462.
const DATA := "res://battle/sentinel.json"
const TIMES := {"alert": .41, "turn": .26, "slash": 1.26, "stab": 1.31, "hurt": .58, "fall": .31}
var poses: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
var body := Sprite2D.new()
var light := ShaderMaterial.new()
var hp := 80
var poise := 3.
var face := -1.
var state := "idle"
var age := 0.
var since_hit := 10.
var aware := false
var returning := false
var patrol := 1.
var patrol_origin := HOME
var cooldown := 0.
var gait := 0.
var attacks := 0
var struck := false
var avoided := false
var push := 0.
var death_direction := 1.
var blade: Array
var frame := 0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	body.texture = preload("res://battle/sentinel.png")
	body.hframes = 16
	body.vframes = 22
	body.offset.y = -44
	light.shader = preload("res://actors/traveller/traveller.gdshader")
	light.set_shader_parameter("normal_atlas", preload("res://battle/normal.png"))
	body.material = light
	add_child(body)
	z_index = 2


func spawn(x: float = HOME, side: float = -1.) -> void:
	super.reset()
	position.x = x
	patrol_origin = x
	z_index = 2
	hp = 80
	poise = 3
	face = side
	aware = false
	returning = false
	patrol = 1.
	attacks = 0
	cooldown = 0.
	push = 0.
	gait = 0.
	since_hit = 10.
	change("idle")
	sample()


func change(next: String) -> void:
	state = next
	age = 0.
	struck = false
	avoided = false


func sample() -> void:
	var clip: Array = poses.clips[state]
	var t := fmod(age / 1.9, 1.)
	if state == "walk":
		t = fmod(gait, 1.)
	elif TIMES.has(state):
		t = minf(age / TIMES[state], .999)
	frame = floori(t * clip[1])
	var index := int(clip[0]) + frame
	blade = poses.blade[index]
	body.frame = index + (int(poses.opposite) if face < 0. else 0)
	body.position = (position + recoil.limit_length(3.)).round() - position
	body.visible = state != "fall" or age < .31
	light.set_shader_parameter("impact", .8 * flash / .054)
	queue_redraw()


func walk(dt: float, speed: float) -> void:
	if state != "walk":
		change("walk")
	var dx := speed * dt
	position.x += face * dx
	gait += dx / 40.


func tick(dt: float, hero, alive: bool) -> void:
	super.advance(dt)
	age += dt
	cooldown = maxf(0., cooldown - dt)
	since_hit += dt
	if since_hit > 2.1:
		poise = 3
	position.x = clampf(position.x + push * dt, 21., 1515.)
	push = move_toward(push, 0., dt * 650.)
	if hp > 0 and alive:
		decide(dt, hero.position.x)
	sample()


func decide(dt: float, x: float) -> void:
	var gap := absf(x - position.x)
	var behind := (x - position.x) * face < 0.
	if TIMES.has(state):
		if age < TIMES[state]:
			if state in ["slash","stab"] and frame in [16,17,18,19] and gap > 30. and not behind:
				position.x += face * 58. * dt
			return
		if state == "turn":
			face *= -1.
			behind = (x - position.x) * face < 0.
		if state in ["slash","stab","hurt"]:
			cooldown = rng.randf_range(.27,.56)
		change("idle")
	if aware and (gap > 290. or absf(position.x - HOME) > 342.):
		aware = false
		returning = true
	if returning:
		if absf(position.x - HOME) < 3.:
			returning = false
			change("idle")
		elif (HOME - position.x) * face < 0.:
			change("turn")
		else:
			walk(dt, 42.)
		return
	if not aware:
		if gap < (88. if behind else 126.):
			aware = true
			change("alert")
		else:
			patrol -= dt
			if patrol <= 0.:
				patrol = rng.randf_range(1.,1.8)
				change("turn")
			elif patrol < .82 and (position.x-patrol_origin)*face < 23.:
				walk(dt, 23.)
		return
	if behind:
		change("turn")
	elif gap > 59.:
		walk(dt, 48.)
	elif cooldown <= 0.:
		attacks += 1
		change("stab" if attacks % 3 == 0 or (attacks > 1 and gap > 53. and rng.randf() < .28) else "slash")
	elif state != "idle":
		change("idle")


func take_hit(damage: int, weight: float, direction: float) -> void:
	hp = maxi(0, hp - damage)
	aware = true
	returning = false
	since_hit = 0.
	poise -= weight
	push = direction * (52. if weight >= 3. else 31.)
	if hp == 0:
		death_direction = direction
		change("fall")
		push = direction * 131.
	elif poise <= 0:
		poise = 3
		if state not in ["slash","stab"] or frame < 18 or frame > 25:
			change("hurt")
			push = direction * 78.
	sample()


func incoming(hero) -> int:
	if struck or state not in ["slash","stab"] or frame < 18 or frame > 24:
		return 0
	var along: float = (hero.position.x - position.x) * face
	if along < 0. or along > blade[2] + 6.:
		return 0
	var height: float = hero.position.y - position.y - blade[3]
	if height < -1.:
		return 0
	if state == "slash" and (hero.sword.crouched or hero.sword.action == "low") and height > 41.:
		avoided = true
		return 0
	if height > 67.:
		return 0
	struck = true
	return 18 if state == "slash" else 25


func illuminate(fx, sun: Vector2) -> void:
	var index := 0
	for i in fx.Lamps.size():
		if absf(fx.Lamps[i]-position.x) < absf(fx.Lamps[index]-position.x):
			index = i
	light.set_shader_parameter("lantern", Vector2(fx.Lamps[index],fx.LampH))
	light.set_shader_parameter("lantern_strength", fx.intensity(index))
	light.set_shader_parameter("wisp", fx.orb)
	light.set_shader_parameter("wisp_strength", fx.power)
	light.set_shader_parameter("eclipse_side", clampf((sun.x-position.x)/147.,-1.,1.))
	light.set_shader_parameter("powered", float(fx.illumination))


func _draw() -> void:
	if body.visible:
		draw_set_transform(Vector2.ZERO,0.,Vector2(1.,.19))
		draw_circle(Vector2.ZERO,21.,Color(0.05,0.02,0.08,.58))
		draw_set_transform(Vector2.ZERO)
	if state in ["slash","stab"] and frame >= 12 and frame <= 25:
		var tip := Vector2(face*blade[2],blade[3])
		if frame < 18:
			var radius := 1.+sin((frame-12)*.6)*3.
			draw_line(tip-Vector2(radius,0),tip+Vector2(radius,0),Color("ffda86"))
			draw_line(tip-Vector2(0,radius),tip+Vector2(0,radius),Color("fffee5"))
		else:
			draw_line(Vector2(face*blade[0],blade[1]),tip,Color(1.,.63,.26,.54),3.)
	draw_impacts()
