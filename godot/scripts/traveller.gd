extends CharacterBody2D

signal step_sound(place: float, weight: float)
const Art = preload("res://scripts/painting.gd")
const Coattail = preload("res://shaders/coat.gdshader")
const Source := "res://assets/traveller/"
const WALK := 264.0
const RUN := 562.0
const GRAVITY := 2240.0
const TAKEOFF := 1010.0
const FLOOR_Y := 829.0
const START_X := 552.0
const LEFT_LIMIT := 40.0
const RIGHT_LIMIT := 1160.0
const HIP_HEIGHT := 214.2
const LEG_UP := 95.0
const LEG_DOWN := 94.5

var figure := Node2D.new()
var torso := Node2D.new()
var face := 1.0
var arms: Array[Sprite2D] = []
var legs: Array[Sprite2D] = []
var folds: Array[MeshInstance2D] = []
var head: Sprite2D
var eyelid: Sprite2D
var belt: Sprite2D
@onready var scarf = $"../Scarf"
var ground_shadow: Sprite2D
var boot_shadows: Array[Sprite2D] = []
var gait := 0.0
var motion := 0.0
var sprint := 0.0
var lean := 0.0
var takeoff := 0.0
var air_blend := 0.0
var impact := 0.0
var impact_speed := 0.0
var ground := true
var jump_buffer := 0.0
var leg_lead := 1.0
var fold_angle := 0.0
var cloth_speed := 0.0
var stopped := true
var t := 0.0

func _part(parent: Node, resource_name: String, center: Vector2, ratio: float) -> Sprite2D:
	return Art.part(parent, load(Source+resource_name+".png"), center, ratio)

func _ready() -> void:
	figure.name = "Figure"
	figure.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(figure)
	torso.name = "Torso"
	ground_shadow = Art.shadow(self, Vector2(0,-1),Vector2(172,20),0.81)
	for i in range(2):
		boot_shadows.append(Art.shadow(self, Vector2.ZERO, Vector2(53,7),0.95))
	scarf.z_index = -1
	for suffix in ["","_far"]:
		var far: bool = not suffix.is_empty()
		var a := _part(figure,"arm"+suffix,Vector2(57,70) if far else Vector2(80,78),0.344)
		var b := _part(figure,"glove"+suffix,Vector2(63,46) if far else Vector2(70,53),0.34)
		a.z_index = 9 if not far else 0
		b.z_index = a.z_index + 1
		arms.append_array([a,b])
		var thigh := _part(figure,"thigh"+suffix,Vector2(90,47) if far else Vector2(108,47),0.36)
		var shin := _part(figure,"boot"+suffix,Vector2(69,49) if far else Vector2(83,49),0.347)
		var foot := _part(figure,"foot"+suffix,Vector2(51,50) if far else Vector2(65,50),0.333)
		thigh.z_index = 4 if not far else 2
		shin.z_index = thigh.z_index
		foot.z_index = thigh.z_index
		legs.append_array([thigh,shin,foot])
	for i in range(2):
		var layer: MeshInstance2D = Art.panel(figure,
			load(Source + ("coat.png" if i==0 else "coat_lining.png")), Coattail, 17, 23)
		layer.material.set_shader_parameter("rear",float(i))
		layer.scale=Vector2(0.346,0.261)
		layer.z_index = 5 if i==0 else 1
		folds.append(layer)
	figure.add_child(torso)
	torso.z_index = 6
	belt = _part(torso,"body",Vector2(143,450),0.343)
	head = _part(torso,"head",Vector2(130,178),0.343)
	head.position = Vector2(-4.46,-145.8)
	eyelid = _part(head,"blink",Vector2.ZERO,1.0)
	eyelid.position = Vector2(29,-72)
	reset_pose()

func reset_pose() -> void:
	position = Vector2(START_X,FLOOR_Y)
	velocity = Vector2.ZERO
	face = 1.0
	gait = 0.0
	motion = 0.0
	sprint = 0.0
	lean = 0.0
	impact = 0.0
	impact_speed = 0.0
	air_blend = 0.0
	jump_buffer = 0.0
	takeoff = 0.0
	ground = true
	stopped = true
	fold_angle = 0.0
	cloth_speed = 0.0
	t = 0.0
	pose(0.0, 0.0)
	if scarf.is_inside_tree():
		scarf.initialise(scarf_pin(),face)

func advance(dt: float, axis: float, fast: bool, jump_down: bool, held: bool, now: float, gust: float) -> void:
	t = now
	jump_buffer = maxf(0.0, jump_buffer - dt)
	if jump_down:
		jump_buffer = 0.145
	if jump_buffer > 0.0 and ground and takeoff <= 0.0:
		takeoff = 0.06
		jump_buffer = 0.0
		leg_lead = 1.0 if sin((gait+0.2)*TAU) >= 0.0 else -1.0
		if motion < 0.1:
			leg_lead = -1.0
	if takeoff > 0.0:
		takeoff = maxf(0.0,takeoff-dt)
		if takeoff <= 0.0:
			velocity.y = -TAKEOFF
			ground = false
			impact = 0.0
			impact_speed = 0.0
			step_sound.emit(position.x,0.42)
	var target := axis * (RUN if fast else WALK)
	var accel := 3200.0 if ground else 1680.0
	if axis==0.0 and ground:
		accel = 4240.0
	if axis*velocity.x<0.0 and ground:
		accel = 5100.0
	velocity.x = move_toward(velocity.x, target, accel*dt)
	if axis != 0.0 and (absf(velocity.x) < 18.0 or velocity.x*axis>0.0):
		face = signf(axis)
	velocity.y += GRAVITY*dt*(1.0 if held or velocity.y>=0.0 else 2.05)
	var old_x := position.x
	var speed_down := velocity.y
	var was_grounded := ground
	move_and_slide()
	position.x = clampf(position.x, LEFT_LIMIT, RIGHT_LIMIT)
	if (position.x==LEFT_LIMIT and velocity.x<0.0) or (position.x==RIGHT_LIMIT and velocity.x>0.0):
		velocity.x = 0.0
	ground = is_on_floor()
	if ground and not was_grounded:
		impact_speed = clampf(speed_down*0.88,500.0,956.0)
		step_sound.emit(position.x,clampf(speed_down/980.0,0.55,1.0))
	var travel := absf(position.x-old_x)
	var speed := travel/dt
	motion = lerpf(motion, smoothstep(1.0, 174.0, speed),1.0-exp(-dt*22.0))
	sprint = lerpf(sprint,smoothstep(265.0,530.0,speed),1.0-exp(-dt*13.5))
	lean = lerpf(lean,(speed/ RUN)*0.315,1.0-exp(-dt*11.0))
	if ground:
		if speed>3.0 and stopped:
			gait = 0.365
			stopped = false
		if speed<1.0 and motion<0.01:
			stopped = true
		var old_gait := gait
		gait = fposmod(gait + travel/lerpf(300.0,385.0,sprint),1.0)
		if (gait<old_gait or (old_gait<0.5 and gait>=0.5)) and motion>0.56:
			step_sound.emit(position.x+face*65.0,0.08+sprint*0.19)
	air_blend = move_toward(air_blend, 0.0 if ground else 1.0,dt*(9.0 if ground else 7.5))
	impact_speed += (-impact*486.0-impact_speed*29.0)*dt
	impact += impact_speed*dt
	var lift_angle := -velocity.y*0.00014 + sprint*0.042
	cloth_speed += (lift_angle-fold_angle)*112.0*dt
	cloth_speed *= exp(-dt*9.5)
	fold_angle += cloth_speed*dt
	pose(gust,dt)
	scarf.step(scarf_pin(),face,velocity,gust,t,dt)

func scarf_pin() -> Vector2:
	var point := torso.transform * Vector2(-28,-122)
	return position + Vector2(point.x*face,point.y)

func pose(gust: float, _dt: float) -> void:
	figure.scale.x=face
	var breath := sin(t*2.41)+0.21*sin(t*4.82-0.1)
	var dip := sin(PI*(1.0-takeoff/0.06))*16.0 if takeoff>0 else 0.0
	var contact_height := 201.5-7.7*cos(2.0*TAU*(gait-0.044))
	var run_height := 187.0-14.0*cos(2.0*TAU*(gait-0.18))
	var h := lerpf(HIP_HEIGHT,lerpf(contact_height,run_height,sprint),motion)
	h = lerpf(h,HIP_HEIGHT-6.0,air_blend) - impact - dip
	var hip := Vector2(0.0,-h)
	torso.position = hip + Vector2(0,-breath*1.3*(1.0-motion))
	torso.rotation = lean + (impact+dip)*0.0043 + 0.014*motion*sin(gait*TAU*2.0) + 0.005*breath
	torso.scale.x = 1.0-0.076*motion
	head.rotation = -0.040 - torso.rotation*0.55 + 0.015*sin(1.74*t) + air_blend*0.048
	eyelid.modulate.a = 1.0 - smoothstep(0.035,0.084,absf(fmod(t,4.33)-2.62))
	var descent := smoothstep(-700.0,770.0,velocity.y)
	var reaching := smoothstep(500.0,1000.0,velocity.y)
	for i in range(2):
		var far := i==1
		var side := -1.0 if far else 1.0
		var phase := fposmod(gait+0.5*i,1.0)
		var lead := side * leg_lead > 0.0
		var target_ankle := _ankle(phase,far)
		var idle := Vector3(-41.0,-28.0,0.0) if not far else Vector3(30.0,-28.6,-0.016)
		var stride := idle.lerp(target_ankle,motion)
		var reach := Vector3(30.0+descent*15.0,-103.0 + descent*22.0,0.28-descent*0.40) if lead else Vector3(-99.0+28.0*descent,-112.0+28*descent,0.96-0.19*descent)
		reach=reach.lerp(Vector3(39,-30,0.0) if lead else Vector3(-50,-43,0.18),reaching)
		stride=stride.lerp(reach,air_blend)
		var origin := hip + Vector2(-side*lerpf(8.0,4.5,motion),0.0)
		_place_leg(i,origin,Vector2(stride.x,stride.y),stride.z)
		var anchor := Vector2(-33.0+motion*16.0,-120.0) if not far else Vector2(26.0-motion*13.0,-118.0)
		var cycle := cos(TAU*(phase-0.035))
		var swing := motion*cycle*lerpf(0.52,1.05,sprint)+0.05+0.26*sprint + (0.04 if not far else -0.18)*(1.0-motion)
		var flex := lerpf(0.10+0.19*motion,1.44,sprint)+0.026*motion*cycle
		swing=lerpf(swing,(1.09 if lead else -0.74) - descent*0.19,air_blend)
		flex=lerpf(flex,(0.32 if lead else 1.14)-0.20*descent,air_blend)
		swing += 0.04*side*breath*(1.0-motion)-impact*0.014
		_place_arm(i,torso.transform * anchor,swing,flex)
		var cloth := folds[i]
		cloth.position=hip+Vector2(-117.5,-42.0)
		var mat: ShaderMaterial = cloth.material
		mat.set_shader_parameter("clock",t)
		mat.set_shader_parameter("gust",gust)
		mat.set_shader_parameter("pace",motion)
		mat.set_shader_parameter("lift",lerpf(0.095,0.80,sprint)*motion)
		mat.set_shader_parameter("angle",fold_angle)
		mat.set_shader_parameter("knee",maxf(0.0,cycle)*motion*0.48 + (0.72 if lead else 0.0)*air_blend)
		mat.set_shader_parameter("fall",maxf(0.0,velocity.y/900.0))
	var dy := maxf(0.0,FLOOR_Y-position.y)
	ground_shadow.position = Vector2(-7.5*face,dy-0.4)
	ground_shadow.scale.x = 2.65+dy*0.0026
	ground_shadow.modulate.a = 0.77/(1.0+dy*0.018)

# 支撑阶段脚底的相对位移和人物前进距离相抵，摆腿阶段使用端点速度连续的三次曲线。
func _ankle(p: float, far: bool) -> Vector3:
	var duration := lerpf(0.592,0.375,sprint)
	var distance := lerpf(300.0,385.0,sprint)
	var half := 0.5*distance*duration
	var x := half-p*distance
	var y := -28.2 if not far else -27.6
	var rotation := 0.0
	if p < duration:
		var push := smoothstep(0.68,1.00,p/duration)
		rotation = push*lerpf(0.29,0.53,sprint)-0.07*(1-smoothstep(0,0.15,p/duration))
		y -= push*lerpf(10.0,17.0,sprint)
	else:
		var s := (p-duration)/(1.0-duration)
		var wave := sin(PI*s)
		x = lerpf(-half,half,s*s*(3.0-2.0*s))-distance*(1.0-duration)*s*(1.0-s)*(1.0-2.0*s)
		x -= sprint*37.0*sin(PI*s)*pow(1.0-s,1.5)
		y -= lerpf(10.0,17.0,sprint)*(1.0-s)+lerpf(30.0,80.0,sprint)*wave*(1.4-0.83*s)
		rotation = lerpf(0.29+0.24*sprint,-0.07,s)+sin(TAU*s)*lerpf(.19,.49,sprint)+wave*(0.20+0.26*sprint)
	return Vector3(x,y,rotation)

func _place_leg(i: int, origin: Vector2, target: Vector2, angle: float) -> void:
	var delta := target-origin
	var d := clampf(delta.length(),26.0,LEG_UP+LEG_DOWN-0.03)
	var unit := delta.normalized()
	var along := (LEG_UP*LEG_UP-LEG_DOWN*LEG_DOWN+d*d)/(2.0*d)
	var radius := sqrt(maxf(0.0,LEG_UP*LEG_UP-along*along))
	var knee := origin+unit*along+Vector2(unit.y,-unit.x)*radius
	var end := origin+unit*d
	var thigh := legs[3*i]
	var boot := legs[3*i+1]
	var foot := legs[3*i+2]
	thigh.position=origin
	thigh.rotation=(knee-origin).angle()-Vector2(-26,247).angle()
	thigh.scale=Vector2(0.349,LEG_UP/248.4)
	boot.position=knee
	boot.rotation=(end-knee).angle()-Vector2(-18,273).angle()
	foot.position=end
	foot.rotation=angle
	var height := maxf(0.0,FLOOR_Y-position.y-end.y-28.0)
	var shadow := boot_shadows[i]
	shadow.position=Vector2((end.x+11.0)*face,FLOOR_Y-position.y-0.2)
	shadow.modulate.a=0.94*exp(-height*0.065)

func _place_arm(i: int, shoulder: Vector2, angle: float, bend: float) -> void:
	var upper := arms[i*2]
	var sleeve := arms[i*2+1]
	upper.position=shoulder
	upper.rotation=angle-0.055
	sleeve.position=shoulder+Vector2(0,58.5).rotated(angle)
	sleeve.rotation=angle-bend+(0.095 if i==0 else 0.0)
