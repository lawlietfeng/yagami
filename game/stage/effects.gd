extends Node2D

const Halo := preload("res://stage/halo.png")
const Lamp := preload("res://stage/lamp.png")
const Lamps := [82.0, 500.0, 913.0, 1315.0]
const LampH := 195.0
const Ground := 270.0
var lanterns: Array[Sprite2D] = []
var pools: Array[Sprite2D] = []
var dust: Array[Dictionary] = []
var sprinkles: Array[Dictionary] = []
var glow: Sprite2D
var current_time := 0.0
var camera := 0.0
var wind := 0.0
var actor_pos := Vector2.ZERO
var orb := Vector2.ZERO
var pointer := Vector2.ZERO
var pointer_time := 0.0
var illumination := true
var posts_enabled := true
var particle_quality := 2
var power := 1.0
var random := RandomNumberGenerator.new()
var history := PackedVector2Array()
var tail_timer := 0.0
var airborne := 0.0


func aura(size: Vector2, at: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = Halo
	s.scale = size / 129.
	s.position = at
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = add
	add_child(s)
	return s


func _ready() -> void:
	z_index = 2
	for x in Lamps:
		var post := Sprite2D.new()
		post.texture = Lamp
		post.position = Vector2(x - 33, 160)
		post.centered = false
		post.z_index = -1
		add_child(post)
		lanterns.append(aura(Vector2(165, 164), Vector2(x, LampH)))
		pools.append(aura(Vector2(226, 28), Vector2(x, 270)))
	glow = aura(Vector2(75, 75), Vector2.ZERO)
	reset()


func reset() -> void:
	random.seed = 71033
	dust.clear()
	sprinkles.clear()
	history.clear()
	pointer_time = 0.
	illumination = true
	tail_timer = 0.
	orb = Vector2(259, 216)
	for i in range(102):
		sprinkles.append(
			{
				"x": random.randf_range(-12, 676),
				"y": random.randf_range(-5, 275),
				"r": random.randf_range(.34, 1.),
				"phase": random.randf_range(0., TAU)
			}
		)


func point_at(p: Vector2) -> void:
	pointer = p
	pointer_time = 5.0


func footfall(at: Vector2, amount: float, push := 0.) -> void:
	for i in range(roundi(amount * (6 + particle_quality * 4))):
		var sign_dir: float = 1.0 if i % 2 == 0 else -1.0
		var v := (
			Vector2(sign_dir * random.randf_range(13, 41), random.randf_range(-48, -12))
			* (.52 + amount * .58)
		)
		v.x += push
		var life := random.randf_range(.16, .61) * (.62 + amount * .46)
		dust.append({"p": at + Vector2(random.randf_range(-4., 4.), 0.), "v": v, "time": 0., "life": life})


func intensity(i: int) -> float:
	var t := current_time * 6.75 + i * 4.8
	return (.84 + .082 * sin(t) + .056 * cos(t * 1.62) + .036 * sin(t * 3.57)) if illumination else 0.0


func advance(
	hero: CharacterBody2D, now: float, offset: float, gust: float, dt: float, sun: Vector2
) -> void:
	actor_pos = hero.position
	airborne = Ground - actor_pos.y
	current_time = now
	camera = offset
	wind = gust
	var closest := 0
	var u := 0
	for x in Lamps:
		if absf(x - actor_pos.x) < absf(Lamps[closest] - actor_pos.x):
			closest = u
		var f := intensity(u)
		lanterns[u].modulate = Color(1., .4, .06, .32 * f)
		pools[u].modulate = Color(1., .62, .26, .24 * f)
		u += 1
	pointer_time = maxf(0., pointer_time - dt)
	var theta := now * 1.21 - .23
	var target := actor_pos + Vector2(-44.0 * cos(theta), -53.0 + 21. * sin(theta) + 4. * sin(4. * theta))
	if pointer_time > 0.:
		target = Vector2(offset + pointer.x, pointer.y)
	orb = orb.lerp(target, 1. - exp(-dt * (18. if pointer_time > 0. else 6.8)))
	power = (.83 + .13 * sin(now * 3.7) + .083 * cos(now * 5.18)) if illumination else 0.
	glow.position = orb.round()
	glow.modulate = Color(.23, .71, 1., .38 * power)
	hero.illuminate(Vector2(Lamps[closest], LampH), intensity(closest), orb, power, sun, illumination)
	tail_timer += dt
	if tail_timer >= .025:
		tail_timer -= .025
		history.push_back(orb.round())
		if history.size() > 9:
			history.remove_at(0)
	for i in range(dust.size() - 1, -1, -1):
		var e := dust[i]
		e.time += dt
		e.p += e.v * dt
		e.v.y += 115. * dt
		if e.time >= e.life or e.p.y > Ground:
			dust.remove_at(i)
	queue_redraw()


func ember(p: Vector2, size: float, c: Color) -> void:
	draw_rect(Rect2(p.round(), Vector2(size, size)), c)


func _draw() -> void:
	# 接触阴影跟着角色的离地高度变淡。
	var x := roundf(actor_pos.x)
	var opacity := 1.0 / (1. + airborne * .026)
	draw_texture_rect(Halo, Rect2(x - 38, 266, 76, 11), false, Color(.055, .025, .10, .94 * opacity))
	if airborne < 1.0:
		draw_line(Vector2(x - 10, 270), Vector2(x + 10, 270), Color(.05, .027, .094, .76), 1.56)
	var t := current_time
	for i in range(Lamps.size() if posts_enabled else 0):
		var cx: float = Lamps[i]
		if cx < camera - 51. or cx > camera + 695.:
			continue
		var wave := sin(t * 11.7 + i * 17.22)
		var d := roundf(cos(t * 8.5 + i * .59) + wind)
		for j in range(8):
			var w := maxf(1., 4. - absf(j - 2.) * .64)
			var height := roundf(LampH + 4. - float(j) * (1.0 + .114 * wave))
			draw_rect(
				Rect2(roundf(cx - w * .5 + d * j / 8.), height, roundf(w), 2.),
				Color("fff5ac") if j < 5 else Color("ffe775")
			)
		ember(Vector2(cx + d, LampH - 4 + wave), 1., Color("ffeb8c"))
	for k in mini(sprinkles.size(),26+38*particle_quality):
		var flake:Dictionary=sprinkles[k]
		var s: float = flake.r
		var u: float = flake.phase
		var xx := (
			camera
			+ fposmod(
				(
					float(flake.x)
					- t * (6. + 13. * s)
					- camera * (.18 + .59 * s)
					+ 4. * sin(u + t * .81)
					+ 2. * wind
				),
				680.
			)
			- 18.
		)
		var yy := fposmod(float(flake.y) - t * (3. + s * 5.) + sin(t * 1.1 + u) * 3.6, 279.)
		var alpha: float = (.60 + .40 * sin(u + 1.84 * t)) * s
		if alpha > .12:
			ember(Vector2(xx, yy), 2. if s > .935 else 1., Color(1., .63 + .23 * s, .27 + .3 * s, alpha))
	for v in dust:
		var fade: float = 1. - v.time / v.life
		ember(v.p, 2. if fade > .6 else 1., Color(.96, .64, .42, fade * .95))
	if illumination:
		for i in range(history.size()):
			var f: float = float(i + 1) / history.size()
			ember(
				history[i] + Vector2(0, sin(t * 5 + i * .7) * (1. - f) * 4.),
				1.,
				Color(.63, .95, 1., f * .59)
			)
		var q := orb.round()
		draw_line(q - Vector2(0, 3), q + Vector2(0, 3), Color(.62, .89, 1., .71), 1.)
		draw_line(q - Vector2(2, 0), q + Vector2(2, 0), Color(.65, .91, 1., .64), 1.)
		ember(q - Vector2(1, 1), 2., Color("edffff"))
