extends Node2D

const Backplate = preload("res://stage/eclipse.png")
const Clouds = preload("res://stage/clouds.png")
const Mist = preload("res://stage/city0.png")
const City = preload("res://stage/city1.png")
const Road = preload("res://stage/causeway.png")
const Vines = preload("res://stage/thorns.png")
const SkyShader = preload("res://stage/twilight.gdshader")
const FieldShader = preload("res://stage/world.gdshader")
const TouchScript = preload("res://touch.gd")
@onready var distance: Node2D = $Distance
@onready var field: SubViewport = $Playfield
@onready var world: Node2D = $Playfield/Bridge
@onready var hero = $Playfield/Bridge/Traveller
@onready var effects = $Playfield/Bridge/Effects
@onready var screen: Sprite2D = $View
var target_dummy := preload("res://stage/practice.gd").new()
var freeze := 0.
var shake := 0.
var touch
var sky: Sprite2D
var clouds: Sprite2D
var mist: Sprite2D
var cathedral: Sprite2D
var boughs: Sprite2D
var city: Sprite2D
var time := 0.0
var camera := 0.0
var look := 0.0
var pressed := false
var was_held := false
var paused := false
var testing := false
var duel


func art(parent_node: Node2D, file: Texture2D, layer: int = 0) -> Sprite2D:
	var piece := Sprite2D.new()
	piece.texture = file
	piece.centered = false
	piece.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	piece.z_index = layer
	parent_node.add_child(piece)
	return piece


func _ready() -> void:
	sky = art(distance, Backplate)
	sky.material = ShaderMaterial.new()
	sky.material.shader = SkyShader
	clouds = art(distance, Clouds)
	mist = art(distance, Mist)
	cathedral = art(distance, preload("res://stage/cathedral.png"))
	city = art(distance, City)
	boughs = art(distance, preload("res://stage/boughs.png"))
	art(world, Road, 0)
	art(world, Vines, 6)
	screen.texture = field.get_texture()
	screen.material = ShaderMaterial.new()
	screen.material.shader = FieldShader
	touch = TouchScript.new()
	$Touch.add_child(touch)
	world.add_child(target_dummy)
	target_dummy.reset()
	hero.impact.connect(effects.footfall)
	if not testing:
		start_duel()
	update_art(0.)


func start_duel() -> void:
	target_dummy.hide()
	duel = preload("res://battle/duel.gd").new()
	duel.setup(self)


func reset() -> void:
	paused = false
	time = 0.
	camera = 0.
	look = 0.
	pressed = false
	was_held = false
	freeze = 0.
	shake = 0.
	target_dummy.reset()
	if duel:
		duel.restart(true)
	else:
		hero.reset()
		effects.reset()
	touch.clear()
	update_art(0.)


func _input(event: InputEvent) -> void:
	if testing or not is_node_ready():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		touch.visible = false
		if duel:
			duel.command(event.keycode)
			duel.hud.queue_redraw()
		match event.keycode:
			KEY_R:
				reset()
			KEY_L:
				effects.illumination = not effects.illumination
				update_art(0.)
			KEY_F11, KEY_F:
				var win := get_window()
				win.mode = (
					Window.MODE_WINDOWED if win.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
				)
			KEY_P:
				paused = not paused
			KEY_ESCAPE:
				if get_window().mode == Window.MODE_FULLSCREEN:
					get_window().mode = Window.MODE_WINDOWED
				else:
					paused = not paused
			KEY_J:
				if not paused:
					hero.sword.queued = .15
			KEY_W, KEY_UP, KEY_SPACE:
				if not paused:
					pressed = true
	elif event is InputEventMouseMotion or (event is InputEventMouseButton and event.pressed):
		if event.device != InputEvent.DEVICE_ID_EMULATION and not touch.visible and not paused:
			effects.point_at(event.position / 3.)
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		if duel and event is InputEventScreenTouch and event.pressed:
			touch.visible = true
			if paused:
				var row := floori((event.position.y-316.)/69.)
				if row >= 0 and row < (5 if duel.mode else 3) and event.position.x > 570. and event.position.x < 1350.:
					duel.command([KEY_H,KEY_M,KEY_T,KEY_1,KEY_2][row])
				else:
					paused = false
				duel.hud.queue_redraw()
				return
			if event.position.y < 185. and event.position.x >= 1440.:
				if event.position.x > 1745.:
					paused = true
					touch.clear()
					duel.hud.queue_redraw()
				else:
					duel.command(KEY_Q if event.position.x < 1600. else KEY_N)
				return
			if duel.hp == 0:
				duel.command(KEY_N)
				return
		if not paused:
			touch.read_event(event)
	elif event is InputEventJoypadButton and event.pressed and not paused:
		if duel and event.button_index == JOY_BUTTON_Y:
			duel.command(KEY_Q)
		elif duel and event.button_index == JOY_BUTTON_BACK:
			duel.command(KEY_N)
		elif event.button_index == JOY_BUTTON_A:
			pressed = true
		elif event.button_index == JOY_BUTTON_B:
			hero.sword.queued = .15


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and not testing:
		touch.clear()
		hero.sword.queued = 0.
		pressed = false
		was_held = false


func _physics_process(dt: float) -> void:
	if testing or paused:
		return
	var joy := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	var axis := (
		Input.get_axis("ui_left", "ui_right")
		+ float(Input.is_physical_key_pressed(KEY_D))
		- float(Input.is_physical_key_pressed(KEY_A))
	)
	if absf(joy) > .22:
		axis = signf(joy)
	if touch.axis != 0.:
		axis = touch.axis
	var fast: bool = (
		Input.is_key_pressed(KEY_SHIFT)
		or touch.fast
		or absf(joy) > .78
		or Input.is_joy_button_pressed(0, JOY_BUTTON_X)
	)
	var held: bool = (
		Input.is_physical_key_pressed(KEY_SPACE)
		or Input.is_physical_key_pressed(KEY_W)
		or Input.is_action_pressed("ui_up")
		or Input.is_joy_button_pressed(0, JOY_BUTTON_A)
		or touch.held
	)
	hero.low_input = (Input.is_physical_key_pressed(KEY_S) or Input.is_action_pressed("ui_down")
		or Input.get_joy_axis(0, JOY_AXIS_LEFT_Y) > .55 or touch.low)
	if touch.attack:
		hero.sword.queued = .15
		touch.attack = false
	step(dt, signf(axis), fast, pressed or touch.pressed or (held and not was_held), held)
	was_held = held
	pressed = false
	touch.pressed = false


func wind() -> float:
	return .46 * sin(1.77 * time + .66) + .37 * sin(time * .91) + .19 * cos(3.13 * time)


func step(dt: float, axis: float, fast: bool, down: bool, held: bool) -> void:
	if freeze > .00001:
		freeze = maxf(0., freeze - dt)
		if down:
			hero.buffer = .132
		return
	time += dt
	shake = maxf(0., shake - dt)
	if duel:
		duel.before(dt)
		if duel.stun > 0. or duel.hp == 0:
			axis = 0.
			down = false
			held = false
			fast = false
	else:
		target_dummy.advance(dt)
	var before_strike: bool = hero.sword.active
	var was_dashing: bool = hero.sword.action == "dash"
	hero.advance(dt, axis, fast, down, held, time, wind())
	if hero.sword.action == "dash" and not was_dashing:
		effects.footfall(hero.position - Vector2(10. * hero.face, 0.), .74, -61. * hero.face)
	if hero.ground and hero.sword.active and not before_strike:
		var power := .46 if hero.sword.action == "sweep" else .12
		effects.footfall(hero.position + Vector2(9. * hero.face, 0.), power)
	if duel:
		duel.after(dt)
	elif target_dummy.contact(hero):
		freeze = hero.sword.MOVES[hero.sword.action][3]
		shake = freeze * 1.7
	update_art(dt)


func update_art(dt: float) -> void:
	look = lerpf(look, hero.velocity.x * .37, 1. - exp(-dt * 4.8))
	var target := clampf(hero.position.x - 320. + look, 0., 896.)
	camera = lerpf(camera, target, 1. - exp(-dt * 6.65))
	var offset := roundf(camera)
	# 视差只改相机；灯与人物一直共用世界坐标。
	var tremor := Vector2(sin(shake * 180.), cos(shake * 132.)) * shake * 14.
	field.canvas_transform = Transform2D(0., Vector2(-offset, 0.) + tremor.round())
	# 远景每像素放大两倍，桥面三倍。先换算尺度再按景深取整。
	var travel := offset * 1.5
	sky.position.x = -30.
	sky.material.set_shader_parameter("clock", time)
	clouds.position.x = -roundf(24. + travel * .009 + 12. * sin(.12 * time) + wind())
	mist.position.x = -roundf(40. + travel * .045)
	cathedral.position.x = -roundf(travel * .085)
	city.position.x = -roundf(49. + travel * .19)
	boughs.position = Vector2(804. + roundf((1344. - travel) * .36), 120.)
	var sun := Vector2((510. + sky.position.x) / 1.5 + offset, 106.)
	effects.advance(hero, time, offset, wind(), dt, sun)
	if duel:
		duel.foe.illuminate(effects,sun)
