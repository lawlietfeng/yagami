extends Node2D

# 以世界坐标做绳长约束。根结跟随 Blender 导出的挂点，尾端保留上一时刻的速度。
const COUNT := 18
const LENGTH := 2.89
var pts := PackedVector2Array()
var prev := PackedVector2Array()
var clock := 0.0
var glow := 0.0
var back := 0.0
var flutter_strength := 0.0
var phase := 0.0
var cloth := PackedVector2Array()


func initialise(pin: Vector2, face: float) -> void:
	pts.resize(COUNT + 1)
	prev.resize(COUNT + 1)
	back = -face
	flutter_strength = 0.
	phase = 0.
	for i in range(COUNT + 1):
		var f := float(i) / COUNT
		pts[i] = pin + Vector2(back * 14. * (1. - exp(-4. * f)), 49. * f)
		prev[i] = pts[i]
	position = pin.round()
	shape_cloth()
	queue_redraw()


func advance(pin: Vector2, face: float, speed: Vector2, wind: float, now: float, dt: float, ground_y := INF) -> void:
	clock = now
	position = pin.round()
	# 肩部只约束布的起始方向，风向与人物朝向无关。
	back = move_toward(back, -face, 8. * dt)
	var pace := minf(1., absf(speed.x) / 138.)
	var descent := clampf(speed.y / 320., -1., 1.)
	var damping := exp(-dt * lerpf(13., 8.5, pace))
	var drag := speed.x * (3. + 4.5 * pace)
	flutter_strength = lerpf(flutter_strength, maxf(pace, .56 * absf(descent)), 1. - exp(-dt * 12.))
	phase += dt * (2.4 + 10.5 * flutter_strength)
	for i in range(1, COUNT + 1):
		var u := float(i) / COUNT
		var p := pts[i]
		var motion := (p - prev[i]) * damping
		prev[i] = p
		var wave := sin(clock * 8. - 9. * u) + .34 * sin(clock * 12. - 14. * u)
		var flow := Vector2(
			wind * (32. + 96. * u) - drag,
			1120. - 700. * pace - 1080. * descent + wave * pace * (280. + 1120. * u)
		)
		# 静止时靠背垂下，缓慢收住余摆，跑跳时放开尾端。
		# 换向时让布尾从背后回摆，减小向脚边俯冲的幅度。
		var ahead := maxf(0., (p.x - pin.x) * face)
		flow.y -= ahead * pace * 48.
		flow.x -= ahead * face * pace * 64.
		var rest := pin + Vector2(back * 15. * (1. - exp(-4. * u)), 49. * u)
		var settle := (1. - pace) * (1. - absf(descent))
		flow.x += (rest.x - p.x) * (54. * settle + 520. * exp(-12. * u))
		flow.y += (rest.y - p.y) * 76. * settle
		pts[i] = p + motion + flow * dt * dt
	for rep in range(13):
		pts[0] = pin
		for i in range(1, COUNT + 1):
			var v := pts[i] - pts[i - 1]
			var diff := v - v.normalized() * LENGTH
			if i == 1:
				pts[i] -= diff
			else:
				pts[i - 1] += diff * 0.5
				pts[i] -= diff * 0.5
		if rep % 4 == 0:
			for i in range(1, COUNT):
				pts[i] = pts[i].lerp((pts[i - 1] + pts[i + 1]) * 0.5, 0.21)
	pts[0] = pin
	# 突然下落时从固定端再校正一次，防止第一段被拉长。
	for i in range(1, COUNT + 1):
		# 蹲下时多余的长度顺着桥面向身后铺开。
		if pts[i].y > ground_y:
			var spill := pts[i].y - ground_y
			pts[i].y = ground_y
			pts[i].x -= face * minf(spill, LENGTH)
			prev[i].y = ground_y
		var d := pts[i] - pts[i - 1]
		# 减速时布尾在重力下展开，避免压缩成反折的尖角。
		var limit := LENGTH * (.42 * pace + .35 * absf(descent))
		if d.y < -limit:
			var fold := -limit - d.y
			pts[i].y += fold
			prev[i].y += fold * .8
			d.y = -limit
		# 高速横移时限制布条向下折叠，换向时让多余长度留在身后。
		var drop := LENGTH * (1.06 - .59 * pace * pace * (1. - maxf(0., -descent)))
		if d.y > drop:
			var offset := Vector2(-face * .6, -1.) * (d.y - drop)
			pts[i] += offset
			prev[i] += offset * .8
			d += offset
		# 迎风反折的段逐步顺回气流，保留换向瞬间的惯性。
		if d.x * face > 0.:
			var unwind := d.x * (1. - exp(-14. * pace * pace * dt))
			d.x -= unwind
			pts[i].x -= unwind
			prev[i].x -= unwind * .8
		if d.length() > LENGTH * 1.06:
			var correction := d - d.normalized() * LENGTH * 1.06
			pts[i] -= correction
			prev[i] -= correction * .37
	shape_cloth()
	queue_redraw()


# 沿惯性骨架逐段旋转，保持长度不变。波从肩部传到自由端，停下后逐渐散去。
func shape_cloth() -> void:
	cloth.resize(COUNT + 1)
	cloth[0] = pts[0] - position
	for i in range(1, COUNT + 1):
		var u := (float(i) - .5) / COUNT
		var tangent := pts[i] - pts[i - 1]
		var ripple := sin(phase - 9.3 * u) + .32 * sin(phase * 1.43 - 14. * u + 1.2)
		var bend := (.14 + .43 * flutter_strength) * (.26 + .74 * u) * ripple
		cloth[i] = cloth[i - 1] + tangent.rotated(bend * back)


func _draw() -> void:
	if pts.size() < 2:
		return
	var shadow := Color("681130").lerp(Color("942133"), glow)
	var red := Color("ce1b32").lerp(Color("e92b2b"), glow)
	var light := Color("ff503c").lerp(Color("ff7136"), glow)
	var last := PackedVector2Array()
	var normal := Vector2.UP
	for i in range(COUNT + 1):
		var u := float(i) / COUNT
		var p := cloth[i]
		var tangent := (cloth[mini(COUNT, i + 1)] - cloth[maxi(i - 1, 0)]).normalized()
		var side := Vector2(tangent.y, -tangent.x)
		if i > 0 and normal.dot(side) < 0.:
			side = -side
		normal = side
		# 布面翻卷时两侧错开，暗面露出。末端开衩，两边长度和摆幅不同。
		var twist := sin(phase * .81 - 8.2 * u + .6) * (.36 + .64 * flutter_strength)
		var width := (3.6 + 1.65 * smoothstep(.0, .23, u) - .6 * u) * (1. - .40 * twist * twist)
		var hem := smoothstep(.70, 1., u)
		var fold := p + side * width * (.46 * twist - .1)
		var flick := sin(phase * 1.24 - 11. * u) * flutter_strength
		var edge_a := p + side * (width + hem * (1.1 + flick)) + tangent * hem * 3.8
		var edge_b := p - side * (width + hem * (1.6 - flick)) - tangent * hem * 3.2
		# 开衩两侧沿各自的布边收尖，边缘反卷时也不会交换内外顺序。
		var split := smoothstep(.72, 1., u)
		var inner_a := fold.lerp(edge_a, .82 * split) - tangent * split * 2.3
		var inner_b := fold.lerp(edge_b, .92 * split) - tangent * split * 1.7
		var row := PackedVector2Array([
			edge_a, edge_a.lerp(inner_a, .61 - .26 * twist),
			inner_a, inner_b,
			edge_b.lerp(inner_b, .56 + .28 * twist), edge_b
		])
		if i > 0:
			var sun := .5 + .5 * twist
			var colors := [
				red.lerp(light, .26 + .72 * sun), red.lerp(shadow, .77 * sun),
				shadow.lerp(red, .69 * sun), red.lerp(light, .81 * (1. - sun))
			]
			# 分片画出折线，弯曲或换向时无需对整条凹多边形做三角剖分。
			for j in [0, 1, 3, 4]:
				var color: Color = colors[j if j < 2 else j - 1]
				if (edge_a.y > edge_b.y and j == 0) or (edge_a.y <= edge_b.y and j == 4):
					color = color.lerp(shadow, .62)
				draw_primitive(
					PackedVector2Array([last[j], last[j + 1], row[j + 1], row[j]]),
					PackedColorArray([color]), PackedVector2Array()
				)
			if i in [10, 11]:
				draw_line(last[0].lerp(last[1], .25), row[1], Color("ffb360"), 1.)
		last = row
