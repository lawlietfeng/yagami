extends CharacterBody2D

signal impact(where: Vector2, power: float)
const Cloth = preload("res://actors/traveller/silk.gd")
const Albedo = preload("res://actors/traveller/sword/holstered/traveller.png")
const NormalAtlas = preload("res://actors/traveller/sword/holstered/normals.png")
const ActorLight = preload("res://actors/traveller/traveller.gdshader")
const FLOOR := 270.0
const START := Vector2(302, FLOOR)
const SPEED := 53.0
const FAST := 138.0
const LO := 25.0
const HI := 1511.0
const LEAP := 360.0
const GRAVITY := 870.0
# 视觉过渡不锁定输入，速度始终由当前操作决定。
const DURATIONS := {
	"turn": 0.20, "pivot": 0.25, "reverse": 0.30, "launch": 0.30,
	"stop": 0.18, "brake": 0.35, "land": 0.20, "heavy": 0.40,
	"touchdown": 5. / 30., "coast": 8. / 30.,
}
const PREP := 0.05
var sword := preload("res://actors/traveller/sword/sword.gd").new()
# 验收场景按需启用，其他场景保持原有操作。
var run_trial := false
var blade_trial := false
var run_assets := {}
const TRIAL_SPEED := FAST * 1.3
var low_input := false
var clips: Dictionary
var figure := Sprite2D.new()
var light := ShaderMaterial.new()
var scarf := Cloth.new()
var face := 1.0
var ground := true
var transition := ""
var elapsed := 0.0
var running_jump := false
var previous_input := 0.0
var fall_from := FLOOR
var prep_time := 0.0
var buffer := 0.0
var gait := 0.0
var idle_time := 0.0
var walking := false
var sprint := false
var state := ""
var frame_index := 0
var anchor := Vector2.ZERO
var reaction := ""
var reaction_time := 0.
var reactions := {}
var reaction_set := ""


func _ready() -> void:
	if run_trial:
		for mode in ["rest", "armed"]:
			var path := "res://run_trial/" + str(mode) + "/"
			run_assets[mode] = {
				"atlas": JSON.parse_string(FileAccess.get_file_as_string(path + "clips.json")),
				"body": load(path + "traveller.png"),
				"normals": load(path + "normals.png")
			}
		run_assets.sockets = JSON.parse_string(FileAccess.get_file_as_string("res://run_trial/armed/sockets.json"))
	var data: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://actors/traveller/clips.json")
	)
	clips = data.clips
	figure.name = "Sprite"
	figure.texture = Albedo
	figure.hframes = int(data.columns)
	figure.vframes = int(data.rows)
	figure.centered = false
	figure.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	figure.offset = -Vector2(data.origin[0], data.origin[1])
	light.shader = ActorLight
	light.set_shader_parameter("normal_atlas", NormalAtlas)
	figure.material = light
	add_child(figure)
	add_child(sword)
	scarf.name = "PrayerRibbon"
	get_parent().add_child.call_deferred(scarf)
	scarf.z_index = 3
	z_index = 4
	reset()


func reset() -> void:
	reaction = ""
	sword.reset()
	$Body.shape.size.y = 66.
	$Body.position.y = -33.
	low_input = false
	position = START
	velocity = Vector2.ZERO
	face = 1.0
	ground = true
	prep_time = 0.
	transition = ""
	elapsed = 0.
	running_jump = false
	previous_input = 0.
	fall_from = FLOOR
	buffer = 0.
	gait = 0.
	idle_time = 0.
	walking = false
	sprint = false
	show_pose("idle", 0)
	scarf.initialise(anchor, face)


func show_pose(clip_name: String, index: int) -> void:
	state = clip_name
	var key := clip_name + ("_r" if face > 0 else "_l")
	if not sword.drawn and clip_name == "crouch":
		key = "rest_" + key
	if sword.drawn and sword.atlas.clips.has("armed_" + key):
		key = "armed_" + key
	var combat: bool = sword.atlas.clips.has(key)
	if run_trial and clip_name in ["launch", "run"] and not sword.guard and sword.family == "":
		var data: Dictionary = run_assets.armed if combat else run_assets.rest
		var info: Dictionary = data.atlas
		var movement: Dictionary = info.clips[key]
		if figure.texture != data.body:
			figure.frame = 0
			figure.texture = data.body
			figure.hframes = int(info.columns)
			figure.vframes = int(info.rows)
			figure.offset = -Vector2(info.origin[0], info.origin[1])
			light.set_shader_parameter("normal_atlas", data.normals)
		frame_index = clampi(index, 0, int(movement.count) - 1)
		figure.frame = int(movement.first) + frame_index
		figure.position = position.round() - position
		sword.position = figure.position
		var original := sword.sockets
		sword.sockets = run_assets.sockets
		sword.align_pose(key, frame_index, face, ground)
		sword.sockets = original
		var pin: Array = movement.pins[frame_index]
		anchor = position.round() + Vector2(pin[0], pin[1])
		return
	var atlas: Texture2D = sword.Bodies if combat else (preload("res://battle/guard/holstered/traveller.png") if sword.guard else Albedo)
	if figure.texture != atlas:
		figure.frame = 0
		figure.texture = atlas
		figure.hframes = int(sword.atlas.columns) if combat else Albedo.get_width() / 96
		figure.vframes = int(sword.atlas.rows) if combat else Albedo.get_height() / 96
		var pivot: Array = sword.atlas.origin if combat else [48, 88]
		figure.offset = -Vector2(pivot[0], pivot[1])
		light.set_shader_parameter("normal_atlas", sword.Normals if combat else (preload("res://battle/guard/holstered/normals.png") if sword.guard else NormalAtlas))
	var clip: Dictionary = sword.atlas.clips[key] if combat else clips[key]
	frame_index = clampi(index, 0, int(clip.count) - 1)
	figure.frame = int(clip.first) + frame_index
	figure.position = position.round() - position
	sword.position = figure.position
	sword.align_pose(key, frame_index, face, ground)
	var xy: Array = clip.pins[frame_index]
	anchor = position.round() + Vector2(xy[0], xy[1])


func show_reaction() -> void:
	var folder := ("res://chapter/movement/" if reaction in ["slide","retreat"] else "res://battle/reaction/") + reaction_set + "/"
	if not reactions.has(folder):
		reactions[folder] = {
			"atlas": JSON.parse_string(FileAccess.get_file_as_string(folder+"clips.json")),
			"texture": load(folder+"traveller.png"),
			"normal": load(folder+"normals.png")
		}
	var data: Dictionary = reactions[folder]
	var atlas: Dictionary = data.atlas
	var clip: Dictionary = atlas.clips[reaction+("_r" if face>0 else "_l")]
	state = reaction
	frame_index = mini(floori(reaction_time*clip.fps),int(clip.count)-1)
	if figure.texture != data.texture:
		figure.frame = 0
		figure.texture = data.texture
		figure.hframes = int(atlas.columns)
		figure.vframes = int(atlas.rows)
		figure.offset = -Vector2(atlas.origin[0],atlas.origin[1])
		light.set_shader_parameter("normal_atlas",data.normal)
	figure.position = position.round()-position
	figure.frame = int(clip.first)+frame_index
	var pin: Array = clip.pins[frame_index]
	anchor = position.round()+Vector2(pin[0],pin[1])


func begin(clip: String) -> void:
	transition = clip
	elapsed = 0.


func advance(
	dt: float, input: float, fast: bool, pressed: bool, held: bool, clock: float, wind: float
) -> void:
	if run_trial:
		fast = input != 0.
	elapsed += dt
	if transition != "" and elapsed + .00001 >= DURATIONS[transition]:
		begin("")
	buffer = .132 if pressed else maxf(0., buffer - dt)
	var jump := buffer > 0. and sword.can_jump() and ground
	var locked := sword.attacking()
	var keep_running := fast and input * face > 0.
	# 同一物理步松开方向键和按剑，仍保留上一帧的奔跑惯性。
	var running := velocity.x * face >= 90. and (keep_running or (state == "run" and input * face >= 0.))
	sword.advance(dt, ground, jump or prep_time > 0., low_input, input, face, running)
	if not blade_trial and state in ["dash", "dash_run"] and sword.action == "" and keep_running:
		gait = .48 if face > 0. else .98
		walking = true
	if sword.reverse_chain:
		face = -face
	if sword.attacking() or sword.crouched:
		begin("")
		fast = false
	var speed := absf(velocity.x)
	var reversed := input != 0. and signf(input) != face and not (locked and sword.attacking())
	if reversed:
		face = signf(input)
	if ground and prep_time <= 0.:
		if jump:
			buffer = 0.
			begin("")
			prep_time = PREP
		elif sword.attacking() or sword.crouched:
			pass
		elif reversed:
			begin("reverse" if speed > 81. else ("pivot" if speed > 5. else "turn"))
		elif transition == "turn" and input != 0. and elapsed >= .10:
			# 持续按住方向就接第一步，轻点时原地转完。
			begin("launch" if fast else "")
		elif input == 0. and previous_input != 0. and transition != "turn":
			begin("brake" if speed > 81. else "stop")
		elif input != 0. and previous_input == 0.:
			begin("launch" if fast and speed < 60. else "")
		elif sword.drawn and not fast and input != 0. and (state == "run" or (state == "launch" and frame_index >= 5)):
			begin("coast")
		elif transition == "coast" and fast:
			begin("launch")
			elapsed = maxf(0., .27 - frame_index / 30.)
		elif fast and input != 0. and state == "walk" and transition == "":
			begin("launch")
		elif transition in ["launch", "touchdown"] and not fast:
			begin("")
	previous_input = input
	if prep_time > 0.:
		prep_time = maxf(0., prep_time - dt)
		if prep_time < .0001:
			prep_time = 0.
			ground = false
			running_jump = speed > 81. or (fast and input != 0.)
			velocity.y = -LEAP
			impact.emit(position, 0.54)
	# 跳起后保留跑速，空中挥剑也不重置水平速度。竖直轨迹和空中转向加速度沿用原值。
	if run_trial and not ground:
		fast = input != 0.
	var pace := TRIAL_SPEED if run_trial and fast else FAST
	var target := input * (pace if fast else SPEED)
	if sword.action == "dash" and ground:
		target = face * sword.dash_speed(FAST, keep_running)
	elif sword.attacking() and ground:
		target = sword.step_speed() * face if blade_trial and sword.family == "" else input * 24. + sword.step_speed() * face
	elif sword.crouched:
		target = 0.
	var acceleration := pace / .15 if ground else 591.0
	if ground and input == 0.:
		acceleration = (TRIAL_SPEED if run_trial else FAST) / .1
	if input * velocity.x < 0.:
		acceleration = 1910. if ground else 864.
	if sword.action == "dash":
		acceleration = 1450.
	elif blade_trial and sword.family == "" and ground and sword.attacking():
		acceleration = 2200.
	velocity.x = move_toward(velocity.x, target, acceleration * dt)
	var old_x := position.x
	var g := GRAVITY * (2.22 if velocity.y < 0.0 and not held else 1.0)
	if sword.action == "air" and sword.age < .13 and velocity.y > 0.:
		g *= .33
	elif sword.action == "dive" and sword.age >= .09:
		# 引剑后才加速，保留空中横向输入。
		g *= 1.65
	var motion := velocity * dt
	motion.y += .5 * g * dt * dt
	velocity.y += g * dt
	move_and_collide(Vector2(motion.x, 0.), false, .001)
	position.x = clampf(position.x, LO, HI)
	if position.x == LO or position.x == HI:
		velocity.x = 0.
	var dx := absf(position.x - old_x)
	fall_from = minf(fall_from, position.y)
	var contact := move_and_collide(Vector2(0., motion.y), false, .001)
	if contact != null and contact.get_normal().y < -.7:
		if not ground:
			var bracing := sword.action == "dive" and sword.frame() >= 7
			if blade_trial and sword.family == "" and sword.action == "air":
				sword.call("landed")
			elif sword.action in ["air", "dive"]:
				sword.action = "brace" if bracing else ""
				sword.age = 0.
				sword.active = false
			impact.emit(position, clampf(velocity.y / LEAP, .56, 1.0))
			# 奔跑落地保留水平速度，支撑腿先承重再接回跑步。
			if bracing:
				begin("")
			elif input == 0.:
				begin("heavy" if position.y - fall_from > 80. else "land")
			elif fast and velocity.x * face > 90.:
				begin("touchdown")
			else:
				gait = .06 if face > 0 else .56
				walking = true
		fall_from = position.y
		ground = true
		velocity.y = 0.
	elif motion.y < 0. or velocity.y > GRAVITY * dt * 2.:
		ground = false
	if reaction != "":
		show_reaction()
	elif sword.action != "":
		var clip := sword.pose_key()
		show_pose(clip, sword.frame() - 18 if clip == "dash_run" else sword.frame())
	elif sword.crouched:
		show_pose("crouch", int(sword.crouch_time * 30.))
	elif prep_time > 0.:
		var prep := "spring" if fast and velocity.x * face > 81. else "takeoff"
		show_pose(prep, int((PREP - prep_time) * float(clips[prep + "_r"].fps) - .001))
	elif not ground:
		var t := (1. + velocity.y / LEAP) * .5
		if velocity.y >= 0.:
			var h := maxf(0., FLOOR - position.y)
			t = .50 + .5 * velocity.y / maxf(.01, sqrt(velocity.y * velocity.y + 2. * GRAVITY * h))
		show_pose("leap" if running_jump else "jump", roundi(15. * t))
	elif transition != "":
		var fps := 30. if transition == "coast" else float(clips[transition + "_r"].fps)
		show_pose(transition, int(elapsed * fps + .00001))
		# 最后姿势与烘焙时的落脚相位一致，切入循环时不重新起步。
		if transition == "touchdown":
			gait = (.5 if face > 0 else 0.) + elapsed * pace / float(clips.run_r.stride)
			walking = true
		elif transition == "coast":
			gait = .63 + (.5 if face < 0 else 0.)
			walking = true
		elif transition in ["launch", "reverse", "pivot"]:
			gait = ((.81875 if run_trial else .7175) if transition == "launch" else .64) + (.5 if face < 0 else 0.)
			gait = fposmod(gait, 1.)
			walking = true
		else:
			walking = false
	elif dx > .007:
		sprint = run_trial or absf(velocity.x) > (81. if sprint else 90.)
		var key := "run" if sprint else "walk"
		var clip: Dictionary = clips[key + "_r"]
		if not walking:
			gait = .41 if face > 0 else .91
			walking = true
		# 用实际位移推进步态，步长与烘焙骨骼的支撑期一致。
		var old_phase := gait
		gait = fposmod(gait + dx / float(clip.stride), 1.)
		if gait < old_phase or (old_phase < .5 and gait >= .5):
			impact.emit(position + Vector2(10. * face, 0.), .34 if sprint else .13)
		show_pose(key, roundi(gait * int(clip.count)) % int(clip.count))
		idle_time = 0.
	else:
		walking = false
		sprint = false
		idle_time += dt
		show_pose("idle", int(idle_time * float(clips.idle_r.fps)) % int(clips.idle_r.count))
	var crouching := state in ["low", "crouch", "slide"]
	$Body.shape.size.y = 36. if state=="slide" else (44. if crouching else 66.)
	$Body.position.y = -$Body.shape.size.y * .5
	var flow := velocity - Vector2(sword.cloth_impulse, 0.)
	scarf.advance(anchor, face, flow, wind, clock, dt, position.y - 3. if crouching or reaction != "" else INF)


func illuminate(
	lamp: Vector2, intensity: float, orb: Vector2, power: float, sun: Vector2, enabled: bool
) -> void:
	light.set_shader_parameter("lantern", lamp)
	light.set_shader_parameter("lantern_strength", intensity)
	light.set_shader_parameter("wisp", orb)
	light.set_shader_parameter("wisp_strength", power)
	light.set_shader_parameter("backlight", .8 + .2 * maxf(0., 1.0 - absf(position.x - sun.x) / 280.))
	light.set_shader_parameter("eclipse_side", clampf((sun.x - position.x) / 147., -1., 1.))
	light.set_shader_parameter("powered", 1.0 if enabled else 0.0)
	scarf.glow = (
		clampf((100. - lamp.distance_to(position - Vector2(0, 52))) / 100., 0., 1.) if enabled else 0.
	)
