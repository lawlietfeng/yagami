extends Node2D

# 在触屏设备上显示少量半透明手势提示，键盘操作时不盖住原画。
const LEFT := Vector2(142,950)
const RIGHT := Vector2(327,950)
const JUMP := Vector2(1750,947)
var fingers := {}
var mobile := false
var just_pressed := false
var axis := 0.0
var sprint := false
var held := false

func _ready() -> void:
	mobile=DisplayServer.is_touchscreen_available()
	z_index = 40
	visible=mobile

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if not event.pressed:
			fingers.erase(event.index)
		else:
			mobile = true
			visible = true
			var jump: bool = event.position.x>960.0
			fingers[event.index] = [event.position,jump]
			if jump:
				just_pressed = true
		_read_fingers()
	elif event is InputEventScreenDrag and fingers.has(event.index):
		fingers[event.index][0] = event.position
		_read_fingers()
	elif event is InputEventKey and event.pressed and not event.echo:
		visible = false
		if event.physical_keycode in [KEY_SPACE, KEY_UP, KEY_W] or event.keycode in [KEY_SPACE,KEY_UP,KEY_W]:
			just_pressed = true

func _read_fingers() -> void:
	held = false
	axis = 0.0
	sprint = false
	for item in fingers.values():
		if item[1]:
			held = true
		else:
			var x: float = item[0].x - (LEFT.x+RIGHT.x)*0.5
			axis = signf(x) if absf(x)>22 else 0.0
			sprint = absf(x)>150.0
	queue_redraw()

func forget() -> void:
	fingers.clear()
	just_pressed = false
	_read_fingers()

func _draw() -> void:
	for i in range(3):
		var point: Vector2 = [LEFT,RIGHT,JUMP][i]
		var on: bool = [axis<0,axis>0,held][i]
		var ink := Color(1,0.84,0.615,0.88 if on else 0.59)
		var size := 85.0 if i==2 else 74.0
		draw_circle(point,size, Color(0.1,0.06,0.09,0.64 if on else 0.41),true,-1.0,true)
		draw_arc(point,size,-PI,PI,80,ink,2.5,true)
		var tilt: float = [PI,0.0,-PI/2.0][i]
		var arrow:=PackedVector2Array()
		for v in [Vector2(-12,-26),Vector2(11,0),Vector2(-12,26)]:
			arrow.append(point+v.rotated(tilt))
		draw_polyline(arrow,ink,7.0,true)
		if i<2:
			var a := 0.95 if on and sprint else 0.32
			draw_polyline(PackedVector2Array([arrow[0]+Vector2(24,0).rotated(tilt),arrow[1]+Vector2(24,0).rotated(tilt),arrow[2]+Vector2(24,0).rotated(tilt)]),Color(1,0.85,0.66,a),4.0,true)
