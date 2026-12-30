extends Node2D
## 武器与人物在同一张图集中。判定和剑光共用 Blender 采样的三维刃轨。

var Depth = preload("res://actors/traveller/sword/depth.png")
const TrailShader = preload("res://actors/traveller/sword/trail.gdshader")
var Bodies = preload("res://actors/traveller/sword/traveller.png")
var Normals = preload("res://actors/traveller/sword/normals.png")
const PATH := "res://actors/traveller/sword/"
# 出剑起始帧、结束帧、可接招帧、命中停顿。每段只消耗一次按键。
const MOVES := {
	"dash": [5, 12, 15, .067],
	"draw": [7, 11, 14, .05], "cut": [7, 11, 14, .05],
	"press": [7, 10, 12, .065], "sweep": [11, 15, 19, .10],
	"air": [8, 13, 16, .05], "dive": [7, 18, 19, .083], "low": [4, 7, 11, .05],
}
var atlas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH + "clips.json"))
var sockets: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH + "sockets.json"))
var shade := ShaderMaterial.new()
var grip3 := Vector3.ZERO
var point3 := Vector3.ZERO
var action := ""
var age := 0.
var drawn := false
var dash_draw := false
var dash_run := false
var quiet := 0.
var queued := 0.
var air_count := 0
var crouched := false
var crouch_time := 0.
var hit := false
var trail: Array[Dictionary] = []
var previous_grip_world := Vector2.ZERO
var grip_world := Vector2.ZERO
var previous_tip := Vector2.ZERO
var tip := Vector2.ZERO
var hand := Vector2.ZERO
var active := false
var show_light := true
var strike_id := 0
var reverse_chain := false
var queued_axis := 0.
var next_move := ""
var reconnect := false
var cloth_impulse := 0.
const LIFE := .125
const GLOW := 1.12
const GUARD_RATE := .90
const SILVER := [Color("437bc7"), Color("85ddff"), Color("fffef4")]
const BRONZE := [Color("8d381a"), Color("de852b"), Color("ffdf8d")]


var guard := false
var family := ""
const FAMILIES = {"悬丝鞭刃":"whip","赤爪双匕":"daggers","梭吻长枪":"spear","沉潮长枪":"tide"}
const RIBBONS={
	"daggers":[Color("ae253f"),Color("ff8c66"),Color("fff0c2")],
	"whip":[Color("583895"),Color("bf97fc"),Color("f1e9ff")],
	"spear":[Color("145973"),Color("69d0e5"),Color("ebf9ff")],
	"tide":[Color("5b6084"),Color("53e7df"),Color("fff5bd")]}
const RATES = {"whip":.85,"daggers":1.45,"spear":.87,"tide":.82}

func equip_item(item: String) -> void:
	var next:String=FAMILIES.get(item,"")
	if next=="":
		equip(item=="旧卫长剑")
	elif next!=family:
		reset()
		guard=false
		family=next
		drawn=true
		equip_path("res://chapter/arms/"+family+"/")



func equip(use_guard: bool) -> void:
	if guard == use_guard and family=="":
		return
	reset()
	guard = use_guard
	family=""
	equip_path("res://battle/guard/" if guard else PATH)

func equip_path(path: String) -> void:
	Bodies = load(path + "traveller.png")
	Normals = load(path + "normals.png")
	Depth = load(path + "depth.png")
	atlas = JSON.parse_string(FileAccess.get_file_as_string(path + "clips.json"))
	sockets = JSON.parse_string(FileAccess.get_file_as_string(path + "sockets.json"))
	update_material()


func _ready() -> void:
	update_material()


func update_material() -> void:
	shade.shader = TrailShader
	shade.set_shader_parameter("depth_atlas", Depth)
	shade.set_shader_parameter("origin", Vector2(atlas.origin[0], atlas.origin[1]))
	shade.set_shader_parameter("cell_size", float(atlas.cell))
	material = shade


func reset() -> void:
	action = ""
	age = 0.
	drawn = false
	dash_draw = false
	dash_run = false
	queued = 0.
	quiet = 0.
	air_count = 0
	crouched = false
	crouch_time = 0.
	active = false
	hit = false
	strike_id = 0
	reverse_chain = false
	queued_axis = 0.
	next_move = ""
	reconnect = false
	cloth_impulse = 0.
	trail.clear()
	queue_redraw()


func attacking() -> bool:
	return MOVES.has(action) or next_move != ""


func frame() -> int:
	if action == "":
		return 0
	return floori(age * float(atlas.clips[action + "_r"].fps) + .00001)


func start(move: String) -> void:
	dash_draw = move == "dash" and not drawn
	dash_run = false
	if MOVES.has(move):
		strike_id += 1
	action = move
	age = 0.
	queued = 0.
	drawn = true
	quiet = 0.
	hit = false
	active = false


func pose_key() -> String:
	if action == "dash":
		if dash_draw and frame() < 5:
			return "dash_draw"
		if dash_run and frame() >= 18:
			return "dash_run"
	return action


func advance(dt: float, grounded: bool, jump: bool, low: bool, axis: float, face: float, running: bool) -> void:
	var moving := axis != 0.
	reverse_chain = false
	if queued > 0. and axis != 0.:
		queued_axis = signf(axis)
	cloth_impulse = move_toward(cloth_impulse, 0., dt * 600.)
	for edge in trail:
		edge.life -= dt
	while not trail.is_empty() and trail.front().life <= 0.:
		trail.pop_front()
	queue_redraw()
	quiet += dt
	# 在回正途中补按，沿原路径引剑到衔接姿势，避免跳回低位或高位。
	# 仅推进攻击动作的局部时钟，输入缓冲、命中停顿、移动均用真实时间。
	if family!="":
		drawn=true
	var motion_dt := dt * (GUARD_RATE if guard else float(RATES.get(family,1.))) if attacking() else dt
	if reconnect and not jump:
		var join_time := float(MOVES[action][2]) / 60.
		age = maxf(join_time, age - 2.5 * motion_dt)
		reconnect = age > join_time + .00001
	else:
		reconnect = false
		age += motion_dt
	crouched = low and grounded and not jump
	crouch_time = minf(crouch_time + dt, .14) if crouched else 0.
	if grounded:
		air_count = 0
		if action in ["air", "dive"]:
			action = ""
	if action in ["sheathe", "brace"] and (jump or moving or crouched or queued > 0.):
		action = ""
		quiet = 0.
	if next_move != "" and frame() >= 6:
		var pending := queued
		var from_dash := action == "turn_dash"
		start(next_move)
		if from_dash:
			age = 5. / 60.
		queued = pending
		next_move = ""
	if attacking() and jump and can_jump():
		action = ""
	# 俯击末姿随人落地，不在半空切回跳跃循环。
	if action == "dive":
		age = minf(age, float(MOVES.dive[1]) / 60.)
	if action != "" and frame() >= int(atlas.clips[action + "_r"].count):
		if action == "sheathe":
			drawn = false
		action = ""
	if queued > 0. and not jump and action in ["draw", "cut", "press", "dash"] and frame() > MOVES[action][2] + 1:
		reconnect = true
	if queued > 0. and not jump and not reconnect and next_move == "" and (not attacking() or frame() >= MOVES[action][2]):
		if not grounded:
			if air_count < 2:
				start("air" if air_count == 0 else "dive")
				air_count += 1
		elif crouched:
			start("low")
		elif action in ["draw", "cut", "press", "dash"]:
			var from_dash := action == "dash"
			var follow := "sweep" if action == "press" else "press"
			if queued_axis * face < 0.:
				reverse_chain = true
				next_move = follow
				start("turn_dash" if from_dash else ("turn_press" if follow == "sweep" else "turn_low"))
			else:
				start(follow)
				# 冲刺末姿已经提剑，直接从最高点压下。
				if from_dash:
					age = 5. / 60.
		elif running:
			start("dash")
		else:
			start("cut" if drawn else "draw")
	if action == "dash" and frame() == 18 and not reconnect:
		dash_run = running and axis * face > 0.
	queued = maxf(0., queued - dt)
	if queued <= 0.:
		queued_axis = 0.
	if action == "" and drawn and family=="" and quiet >= 3. and grounded and not moving and not crouched and not jump:
		start("sheathe")


func can_jump() -> bool:
	return not attacking() or (next_move == "" and frame() > MOVES[action][1])


func dash_speed(run_speed: float, resume: bool) -> float:
	# 前冲由碰撞控制器执行，顿帧时不会额外位移。
	var push := sin(PI * clampf(age / .20, 0., 1.))
	var stop := smoothstep(.15, .36, age)
	return run_speed * (1. + .55 * push) * (1. if resume else 1. - stop)


func step_speed() -> float:
	if action != "sweep":
		return 0.
	# 前脚落地前完成踏步，位移仍交给角色碰撞处理。
	var phase := clampf((age - .098) / .128, 0., 1.)
	return 151. * sin(PI * phase) * (GUARD_RATE if guard else 1.)


func align_pose(key: String, index: int, facing: float, grounded: bool) -> void:
	if not sockets.has(key):
		active = false
		return
	var socket: Array = sockets[key][index]
	var n := int(atlas.clips[key].first) + index
	var cell := Vector2(n % int(atlas.columns), floori(float(n) / atlas.columns))
	shade.set_shader_parameter("cell_offset", cell * float(atlas.cell))
	grip3 = Vector3(socket[0], socket[1], socket[2])
	point3 = Vector3(socket[3], socket[4], socket[5])
	hand = Vector2(grip3.x, grip3.y)
	previous_grip_world = grip_world
	grip_world = global_position + hand
	previous_tip = tip
	tip = Vector2(point3.x, point3.y)
	var was_active := active
	if action == "dash":
		index = frame()
	active = MOVES.has(action) and index >= MOVES[action][0] and index <= MOVES[action][1]
	if active and not was_active:
		cloth_impulse = -facing * (85. if action in ["sweep", "dash"] else 56.)
	# 从引剑末段开始绘制，横斩到正前方才命中，避免定格在缩手姿势。
	var leading: bool = action != "dash" and MOVES.has(action) and index < MOVES[action][0] and index >= MOVES[action][0] - (3 if action == "sweep" else 2)
	var trailing: bool = (action in ["cut", "draw", "press", "dash", "sweep", "air"] and index > MOVES[action][1]
		and index <= MOVES[action][2] and not reconnect)
	if active or trailing or leading:
		var extension := GLOW
		if trailing:
			extension = lerpf(GLOW, 1., float(index - MOVES[action][1]) / (MOVES[action][2] - MOVES[action][1]))
		var edge_a := Vector3(socket[6], socket[7], socket[8])
		var edge_b := Vector3(socket[9], socket[10], socket[11])
		# 横扫用刃口的真实旋转确定亮面。两条刃线沿刀尖收拢。
		var bevel := (edge_a - edge_b) * .5
		var inner_ratio := .71 if action in ["draw", "cut"] else .60
		if action in ["sweep", "dive", "dash"]:
			inner_ratio = .43
		if family in ["spear","tide"]:
			inner_ratio=.89
		elif family=="whip":
			inner_ratio=.83
		var root := grip3.lerp(point3, inner_ratio) + bevel * .48
		var outer := grip3.lerp(point3, extension if family=="" else 1.035)
		if grounded:
			outer.y = minf(outer.y, -1.)
		var origin3 := Vector3(global_position.x, global_position.y, 0.)
		var sample_tip := origin3 + outer
		# 每个姿势只保留最新的世界坐标，避免下落时两次物理采样形成锯齿。
		if not trail.is_empty() and trail.back().id == strike_id and trail.back().frame == index:
			trail.pop_back()
		trail.append({"outer": sample_tip, "inner": origin3 + root, "life": LIFE,
			"id": strike_id, "frame": index})


func strip(a: Vector3, b: Vector3, c: Vector3, d: Vector3, left: Color, right: Color) -> void:
	var points := PackedVector2Array()
	var depths := PackedVector2Array()
	for p: Vector3 in [a, b, c, d]:
		points.append(Vector2(p.x, p.y) - global_position)
		depths.append(Vector2(128. + p.z, 0.))
	draw_primitive(points, PackedColorArray([left, right, right, left]), depths)


func _draw() -> void:
	if not show_light:
		return
	for i in range(1, trail.size()):
		var a := trail[i - 1]
		var b := trail[i]
		if a.id != b.id:
			continue
		var before := trail[i - 2] if i >= 2 and trail[i - 2].id == a.id else a
		var after := trail[i + 1] if i + 1 < trail.size() and trail[i + 1].id == b.id else b
		var edge: Vector3 = a.outer
		var inside: Vector3 = a.inner
		var strength: float = a.life / LIFE
		# 每段首尾共用同一对顶点，避免相邻扇形各自求圆心造成断口。
		for j in range(1, 5):
			var t := j * .25
			var next: Vector3 = a.outer.cubic_interpolate(b.outer, before.outer, after.outer, t)
			var base: Vector3 = a.inner.cubic_interpolate(b.inner, before.inner, after.inner, t)
			var energy := lerpf(a.life, b.life, t) / LIFE
			for layer in range(3):
				var width: float = [1., .50, .16][layer]
				var color: Color = RIBBONS.get(family,BRONZE if guard else SILVER)[layer]
				var bright := color
				color.a = strength * [.45, .82, 1.][layer]
				bright.a = energy * [.45, .82, 1.][layer]
				var left := edge.lerp(inside, width * strength)
				var right := next.lerp(base, width * energy)
				strip(edge, next, right, left, color, bright)
			edge = next
			inside = base
			strength = energy
	if active:
		var center := point3 + Vector3(global_position.x, global_position.y, 0.)
		var glint := Color("fff0ae") if guard else Color("f4fcff")
		for dir in [Vector3.RIGHT, Vector3.DOWN]:
			var v: Vector3 = dir * 2.6
			var u := Vector3(-v.y, v.x, 0.) * .28
			strip(center - v, center - u, center + v, center + u, glint, glint)
