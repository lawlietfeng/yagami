extends Node2D
## 石桥试剑用的绑绳木靶。受击偏移由弹簧复位，命中点留在世界坐标。
const START := Vector2(347, 270)
var recoil := Vector2.ZERO
var force := Vector2.ZERO
var flash := 0.
var contact_point := Vector2.ZERO
var cut_axis := Vector2.RIGHT
var sparks: Array[Dictionary] = []
var hits := 0


func reset() -> void:
	position = START
	z_index = 1
	recoil = Vector2.ZERO
	force = Vector2.ZERO
	flash = 0.
	hits = 0
	sparks.clear()
	queue_redraw()


func advance(dt: float) -> void:
	force -= (recoil * 150. + force * 14.) * dt
	recoil += force * dt
	flash = maxf(0., flash - dt)
	for s in sparks:
		s.pos += s.speed * dt
		s.speed.y += 153. * dt
		s.life -= dt
	while not sparks.is_empty() and sparks.front().life <= 0.:
		sparks.pop_front()
	if sparks.size() or recoil.length_squared() > .00001 or flash > 0.:
		queue_redraw()


func contact(hero) -> bool:
	var sword = hero.sword
	if not sword.active or sword.hit:
		return false
	var corner := position + recoil + Vector2(-10, -61)
	var volume := AABB(Vector3(corner.x, corner.y, -1), Vector3(20, 55, 2))
	var grip: Vector2 = hero.position + sword.hand
	# 横扫从身侧掠过，手臂伸直前的近身区域也在挥击路径上。
	if sword.action in ["sweep", "air", "low"]:
		grip.x = hero.position.x + hero.face * 6.
	var tip: Vector2 = hero.position + sword.tip
	var previous: Vector2 = hero.position + sword.previous_tip
	var segments := [[grip, tip]]
	# 冲刺只从剑锋切到身前时开始，不能把身后拖剑的轨迹也算成攻击。
	if sword.action != "dash" or sword.frame() > sword.MOVES.dash[0]:
		segments.append([previous, tip])
	# 下压伸臂时剑根可能在相邻两帧之间越过贴身目标。
	if sword.action == "press":
		segments.append([sword.previous_grip_world, grip])
	for line in segments:
		var intersection = volume.intersects_segment(Vector3(line[0].x, line[0].y, 0), Vector3(line[1].x, line[1].y, 0))
		if intersection == null:
			continue
		var point := Vector2(intersection.x, intersection.y)
		sword.hit = true
		hits += 1
		var heavy: bool = sword.action == "sweep"
		var press: bool = sword.action == "press"
		var dive: bool = sword.action == "dive"
		var direction: float = hero.face
		var impulse := Vector2(142., 65.)
		if heavy:
			impulse = Vector2(288., -24.)
		elif sword.action == "dash":
			impulse = Vector2(194., -128.)
		elif press:
			impulse = Vector2(68., 136.)
		elif dive:
			impulse = Vector2(132., 167.)
		elif sword.action in ["air", "low"]:
			impulse = Vector2(145., -10.)
		impulse.x *= direction
		force = impulse
		contact_point = point - position
		cut_axis = impulse.normalized() * (21. if heavy else (17. if dive else 13.))
		flash = .054
		for i in range(18 if heavy or sword.action == "dash" else (12 if press else 8)):
			var angle := i * 2.4 + hits * .81
			var speed := Vector2.from_angle(angle) * (45. + (i * 17) % 79)
			speed += impulse * .42
			sparks.append({"pos": point - position, "speed": speed, "life": .21})
		queue_redraw()
		return true
	return false


func block(x: float, y: float, w: float, h: float, color: String) -> void:
	draw_rect(Rect2(x, y, w, h), Color(color))


func _draw() -> void:
	draw_set_transform(Vector2.ZERO)
	block(-15, -3, 31, 3, "241826")
	block(-12, -5, 24, 3, "654039")
	draw_line(Vector2(0, -4), Vector2(0, -34) + recoil, Color("291925"), 7.)
	draw_line(Vector2(-2, -4), Vector2(-2, -34) + recoil, Color("966042"), 2.)
	draw_set_transform(recoil.round(), recoil.x * .006)
	block(-17, -44, 34, 6, "261927")
	block(-16, -43, 32, 2, "a06a46")
	block(-8, -62, 16, 13, "271c27")
	block(-7, -61, 14, 10, "956045")
	block(-6, -61, 10, 2, "d6a263")
	block(-9, -56, 18, 3, "712735")
	block(-7, -56, 11, 1, "da5141")
	block(-11, -49, 22, 30, "301d25")
	block(-9, -48, 18, 28, "795041")
	for x in range(-9, 9, 3):
		block(x, -48, 2, 30 + (x * x) % 5, "b4814f" if x < 1 else "956344")
		block(x, -47, 1, 20, "dca265" if x < 0 else "664039")
	for y in [-46, -26]:
		block(-11, y, 22, 5, "3b2631")
		block(-10, y, 20, 1, "c79057")
		block(-9, y + 2, 18, 1, "966039")
	draw_circle(Vector2(0, -34), 7., Color("37222b"))
	draw_circle(Vector2(0, -34), 6., Color("ae3934"))
	draw_circle(Vector2(0, -34), 4., Color("dca86c"))
	draw_circle(Vector2(0, -34), 2., Color("822c32"))
	if flash > 0.:
		draw_rect(Rect2(-10, -48, 20, 28), Color(1., .87, .64, .42))
	draw_set_transform(Vector2.ZERO)
	draw_impacts()


func draw_impacts() -> void:
	for s in sparks:
		var p: Vector2 = s.pos
		var v: Vector2 = s.speed
		draw_line(p.round(), (p + v * s.life * .35).round(), Color("ffdc80") if s.life > .1 else Color("ec7041"), 1.)
	# 命中停顿时仍能读到切入方向，恢复播放后亮芯迅速收短。
	if flash > 0.:
		var edge := cut_axis * (flash / .054)
		var cross := edge.orthogonal() * .16
		var p := contact_point
		draw_colored_polygon(PackedVector2Array([p - edge, p + cross, p + edge, p - cross]), Color("fff3c4"))
		draw_line((p - cross * 2.).round(), (p + cross * 2.).round(), Color("fffbdf"), 1.)
