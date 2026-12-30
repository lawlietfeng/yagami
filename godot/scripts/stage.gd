extends Node2D

const SKY := preload("res://assets/stage/sky.png")
const CLOUDS := preload("res://assets/stage/clouds.png")
const BRIDGE := preload("res://assets/stage/bridge.png")
const LIGHT := preload("res://shaders/twilight.gdshader")
const Art = preload("res://scripts/painting.gd")
const WIDTH := 1920.0
const HEIGHT := 1080.0
const RATIO := WIDTH/1672.0
const SKY_RATIO := RATIO*1.021

@onready var hero = $World/Traveller
@onready var king = $World/King
@onready var input = $Touch
@onready var motes = $Atmosphere
@onready var world = $World
@onready var sky = $Sky
var clouds: Sprite2D
var horizon: Sprite2D
var bridge: Sprite2D
var t := 0.0
var camera := 0.0
var suspended := false
var was_jumping := false

func _ready() -> void:
	sky.z_index = -12
	horizon = Art.part(sky,SKY,Vector2(836,267),SKY_RATIO)
	horizon.material = ShaderMaterial.new()
	horizon.material.shader = LIGHT
	clouds = Art.part(sky,CLOUDS,Vector2(836,267),SKY_RATIO)
	bridge = Art.part(world,BRIDGE,Vector2(240,0),RATIO)
	bridge.position.y = 472.0 * RATIO
	bridge.z_index = -5
	hero.step_sound.connect(motes.touch_ground)
	_set_scene(0.0, 0.0)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_R:
				hero.reset_pose()
				t = 0
				camera = 0
				motes.flakes.clear()
				motes.wind = 0.0
				suspended = false
				input.forget()
			KEY_F11, KEY_F:
				var window := get_window()
				window.mode = Window.MODE_WINDOWED if window.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
			KEY_ESCAPE:
				if get_window().mode==Window.MODE_FULLSCREEN:
					get_window().mode=Window.MODE_WINDOWED
				else:
					suspended = not suspended
					input.forget()
			KEY_P:
				suspended = not suspended
				input.forget()

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		input.forget()

func _physics_process(dt: float) -> void:
	if suspended:
		return
	t += dt
	var x := Input.get_axis("ui_left","ui_right")
	x += float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	x = clampf(x+input.axis,-1.0,1.0)
	var fast: bool = Input.is_key_pressed(KEY_SHIFT) or input.sprint
	var held: bool = Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_W) or Input.is_action_pressed("ui_up") or input.held or Input.is_joy_button_pressed(0,JOY_BUTTON_A)
	var down: bool = input.just_pressed or (held and not was_jumping)
	was_jumping=held
	input.just_pressed=false
	var wind := 0.43*sin(t*1.29+0.62)+0.25*sin(t*2.13)+0.18*cos(t*0.52)
	hero.advance(dt,x,fast,down,held,t,wind)
	king.act(t,wind,smoothstep(784,1146,hero.position.x),dt)
	_set_scene(dt,wind)
	motes.tick(t,camera,wind,dt)

func _set_scene(dt: float, wind: float) -> void:
	var horizontal: float = hero.position.x - hero.START_X
	var goal := horizontal*0.176 + minf(0.0,horizontal+306.0)*0.22
	camera = lerpf(camera, goal, 1.0-exp(-dt*5.2))
	world.position.x = -camera
	horizon.position = Vector2(960.0-camera*0.102,267*RATIO)
	horizon.material.set_shader_parameter("clock",t)
	horizon.material.set_shader_parameter("wind",wind)
	clouds.position = horizon.position + Vector2(-10.0*sin(t*0.225)-3.1*sin(t*0.424)-0.019*camera,1.1*sin(t*0.34))
