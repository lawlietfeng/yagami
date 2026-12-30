extends "res://actors/traveller/sword/sword.gd"
## 联调版用旧动作名查伤害、音效和顿帧。实际姿势、判定、连击单独控制。
const WINDOWS := {
	"cross": [4,8,11], "diagonal": [5,9,11], "lift": [4,10,13],
	"duck": [4,8,11], "rush": [5,9,11],
	"rise": [4,9,12], "level": [4,8,11], "fall": [4,9,12]
}
var fx
var bank := {}
var original := {}
var move := ""
var pose := ""
var entry := ""
var beat := 0
var follow_time := 0.
var buffered := false
var extra_press := false
var last_axis := 0.
var last_sample := -1
var motes: Array[Dictionary] = []
var last_hit := false
var struck_targets := {}
var rush_phase := 0.

func library() -> Dictionary:
	var label := "guard" if guard else "old"
	if not bank.has(label):
		var dir := "res://blade_trial/" + label + "/"
		bank[label] = {
			"body":load(dir+"traveller.png"), "normal":load(dir+"normals.png"),
			"depth":load(dir+"depth.png"),
			"atlas":JSON.parse_string(FileAccess.get_file_as_string(dir+"clips.json")),
			"points":JSON.parse_string(FileAccess.get_file_as_string(dir+"sockets.json"))
		}
	return bank[label]

func _ready() -> void:
	super._ready()
	library()

func apply_bank(data: Dictionary) -> void:
	Bodies = data.body
	Normals = data.normal
	Depth = data.depth
	atlas = data.atlas
	sockets = data.points
	update_material()

func leave() -> void:
	if fx != null:
		fx.darken()
	struck_targets.clear()
	if not original.is_empty():
		apply_bank(original)
		original = {}
	move = ""
	entry = ""
	pose = ""
	active = false
	action = ""
	age = 0.

func reset() -> void:
	leave()
	super.reset()
	beat = 0
	follow_time = 0.
	buffered = false
	extra_press = false
	last_axis = 0.
	motes.clear()
	if fx != null:
		fx.clear()

func cancel() -> void:
	if fx != null:
		fx.interrupt()
	leave()
	beat = 0
	follow_time = 0.
	buffered = false
	extra_press = false
	queued = 0.
	trail.clear()
	hit = false

func landed() -> void:
	# 着地只结束空中姿势。已按下的下一剑在地面继续，不自动攻击。
	leave()
	beat = 1
	follow_time = .28

func begin_strike(which: String, axis: float, facing: float, turned: bool) -> void:
	var prior := move
	var pulling := not drawn
	if original.is_empty():
		original = {"body":Bodies,"normal":Normals,"depth":Depth,"atlas":atlas,"points":sockets}
		apply_bank(library())
	move = which
	pose = which
	entry = ""
	var label := "air"
	match move:
		"cross", "diagonal", "lift":
			label = {"cross":"draw" if pulling else "cut","diagonal":"press","lift":"sweep"}[move]
			beat = int({"cross":1,"diagonal":2,"lift":3}[move])
			if axis*facing > 0.:
				pose += "_step"
			if turned and beat > 1:
				entry = "turn" + str(beat)
			elif prior == "rush" and beat == 2:
				entry = "link"
		"rush":
			label = "dash"
			beat = 1
			var slot := posmod(roundi(float(get_parent().gait)*4.),4)
			rush_phase = slot * .25
			pose = "rush" + str(slot)
		"duck":
			label = "low"
			beat = 0
		_:
			beat = 1
			air_count += 1
	if pulling and atlas.clips.has("pull_"+pose+"_r"):
		entry = "pull_"+pose
	super.start(label)
	follow_time = 0.
	buffered = extra_press
	extra_press = false
	last_sample = -1
	last_hit = false
	struck_targets.clear()

func pose_key() -> String:
	if move == "":
		return super.pose_key()
	return entry if entry != "" and frame() < 5 else pose

func frame() -> int:
	if move == "":
		return super.frame()
	return floori(age * 60. + .00001)

func can_jump() -> bool:
	return family == "" or super.can_jump()

func dash_speed(run_speed: float, resume: bool) -> float:
	if move == "rush":
		return get_parent().TRIAL_SPEED if resume else 0.
	return super.dash_speed(run_speed,resume)

func step_speed() -> float:
	if move == "":
		return super.step_speed()
	if not pose.ends_with("_step"):
		return 0.
	var span := 11./60.
	var phase := clampf(age/span,0.,1.)
	return 9. * 6. * phase * (1. - phase) / span * (GUARD_RATE if guard else 1.)

func advance(dt: float, grounded: bool, jump: bool, low: bool, axis: float, face: float, running: bool) -> void:
	# 精准后撤等由章节脚本发起的特殊反击仍由原控制器结束。
	if fx != null:
		fx.advance(dt)
	if family != "" or (move == "" and action != "" and action != "sheathe"):
		super.advance(dt,grounded,jump,low,axis,face,running)
		return
	var hero = get_parent()
	var changed := axis != 0. and axis != last_axis
	last_axis = axis
	reverse_chain = false
	quiet += dt
	follow_time = maxf(0.,follow_time-dt)
	cloth_impulse = move_toward(cloth_impulse,0.,dt*600.)
	for edge in trail:
		edge.life -= dt
	while not trail.is_empty() and trail.front().life <= 0.:
		trail.pop_front()
	for dot in motes:
		dot.life -= dt
		dot.pos += dot.vel*dt
		dot.vel.y += 156.*dt
	while not motes.is_empty() and motes.front().life <= 0.:
		motes.pop_front()
	queue_redraw()
	crouched = grounded and low and not jump
	crouch_time = minf(.14,crouch_time+dt) if crouched else 0.
	if grounded:
		air_count = 0
	if jump or hero.reaction != "":
		cancel()
		return
	if action == "sheathe":
		age += dt
		if axis != 0. or low or queued > 0.:
			action = ""
			quiet = 0.
		elif frame() >= int(atlas.clips.sheathe_r.count):
			drawn = false
			action = ""
		else:
			return
	if queued > 0.:
		if buffered and beat == 1 and grounded and not crouched:
			extra_press = true
		buffered = true
		queued = 0.
	# 先按方向再出剑保留踏步。先换向再补按时保留短暂的续击机会。
	if changed and move != "" and not (axis*face < 0. and buffered):
		var saved := beat if axis*face < 0. else 0
		cancel()
		beat = saved
		follow_time = .115 if saved > 0 else 0.
		return
	if move != "":
		age += dt * (GUARD_RATE if guard else 1.)
		if hit and not last_hit:
			if fx != null:
				fx.contact()
			else:
				emit_sparks(tip.lerp(hand,.28),face,7)
			last_hit = true
		if move == "rush":
			hero.gait = fposmod(rush_phase+age*1.95,1.)
			hero.walking = true
		if frame() >= int(atlas.clips[pose+"_r"].count):
			leave()
			follow_time = .14
	if move == "" and follow_time <= 0.:
		beat = 0
	if buffered and (move == "" or frame() >= WINDOWS[move][2]):
		var turn := axis*face < 0.
		var facing := -face if turn else face
		if not grounded:
			if air_count >= 2:
				buffered = false
				extra_press = false
				return
			var vy: float = hero.velocity.y
			begin_strike("rise" if vy < -80 else ("fall" if vy > 80 else "level"),axis,facing,false)
		elif crouched:
			begin_strike("duck",axis,facing,false)
		elif beat == 1 or beat == 2:
			begin_strike("diagonal" if beat == 1 else "lift",axis,facing,turn)
		else:
			begin_strike("rush" if running and not turn else "cross",axis,facing,false)
		reverse_chain = turn
	if move == "" and action == "" and drawn and quiet >= 3. and grounded and axis == 0. and not low:
		super.start("sheathe")

func emit_sparks(at: Vector2, facing: float, amount: int) -> void:
	for i in amount:
		var a := (strike_id*11+frame()*7+i*13)*2.4
		var v := Vector2(cos(a)*58.-facing*23.,sin(a)*45.-21.)
		motes.append({"pos":global_position+at,"vel":v,"life":.15})

func blade_window() -> bool:
	return move != "" and frame() >= WINDOWS[move][0] and frame() <= WINDOWS[move][1]

func align_pose(key: String, index: int, facing: float, grounded: bool) -> void:
	if fx != null:
		fx.track(key,index)
	if move == "":
		super.align_pose(key,index,facing,grounded)
		return
	var row: Array = sockets[key][index]
	var n := int(atlas.clips[key].first)+index
	var cols := int(atlas.columns)
	var cell:=Vector2(n%cols,floori(float(n)/cols))*float(atlas.cell)
	shade.set_shader_parameter("cell_offset",cell)
	grip3 = Vector3(row[0],row[1],row[2])
	point3 = Vector3(row[3],row[4],row[5])
	previous_grip_world = grip_world
	hand = Vector2(grip3.x,grip3.y)
	grip_world = global_position+hand
	previous_tip = tip
	tip = Vector2(point3.x,point3.y)
	var window: Array = WINDOWS[move]
	if fx != null:
		fx.steel_pose(key,index,cell)
		if index != last_sample:
			fx.sample(facing,index,window)
	# 斜斩及上挑的光刃比实体剑稍晚扫完，共用一次命中记录。
	active = blade_window() or (fx != null and fx.has_arc())
	if index == window[0] and last_sample != index:
		cloth_impulse = -facing*(88. if move=="lift" else 55.)
	if index == last_sample:
		return
	last_sample = index
	# 扇面取自三维刃轨；横斩侧视投影很薄，沿刃宽偏移内缘。
	if index < window[0]-1 or index > window[1]+1:
		return
	var outer := grip3.lerp(point3,1.08)
	var inner := grip3.lerp(point3,.45 if move=="lift" else .64)
	if move in ["cross","level","duck","rush"]:
		inner.y += 5. if move != "duck" else 3.
	if grounded:
		outer.y = minf(-1.,outer.y)
	var origin := Vector3(global_position.x,global_position.y,0)
	trail.append({"outer":origin+outer,"inner":origin+inner,"life":LIFE,"id":strike_id,"frame":index})
	if fx == null and active and (index%2 == 0 or move=="lift"):
		emit_sparks(tip,facing,1)

func _draw() -> void:
	if fx != null and family=="":
		fx.paint_weapon()
		return
	super._draw()
	if not show_light:
		return
	for dot in motes:
		var p: Vector2 = dot.pos-global_position
		var tail: Vector2 = p-dot.vel*.032
		var color := Color("ffdb8b") if guard else Color("b1ebff")
		color.a = clampf(dot.life/.12,0.,1.)
		draw_line(p,tail,color,1.)
