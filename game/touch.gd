extends Node2D

var fingers: Dictionary = {}
var axis := 0.
var fast := false
var held := false
var pressed := false
var attack := false
var low := false


func _ready() -> void:
	visible = DisplayServer.is_touchscreen_available()


func clear() -> void:
	fingers.clear()
	axis = 0.
	fast = false
	held = false
	pressed = false
	attack = false
	low = false
	queue_redraw()


func read_event(e: InputEvent) -> void:
	visible = true
	if e is InputEventScreenTouch:
		if e.pressed:
			var strike: bool = e.position.x > 960. and e.position.x < 1640.
			var jump: bool = e.position.x >= 1640.
			if strike:
				attack = true
			fingers[e.index] = [e.position, jump, strike]
			if jump:
				pressed = true
		else:
			fingers.erase(e.index)
	elif fingers.has(e.index):
		fingers[e.index][0] = e.position
	axis = 0.
	held = false
	fast = false
	low = false
	for f in fingers.values():
		if f[2]:
			continue
		if f[1]:
			held = true
		else:
			low = f[0].y > 1005.
			var dx: float = f[0].x - 243.
			axis = signf(dx) if absf(dx) > 24 else 0.
			fast = absf(dx) > 153.
	queue_redraw()


func _draw() -> void:
	var sword := Vector2(1520, 950)
	draw_circle(sword, 82., Color(.105, .06, .12, .48))
	draw_arc(sword, 82., -PI, PI, 64, Color("deb989"), 3., true)
	draw_line(sword + Vector2(-29, 29), sword + Vector2(30, -30), Color("ffe4bb"), 10.)
	draw_line(sword + Vector2(-32, -4), sword + Vector2(4, 32), Color("deb989"), 7.)
	for i in range(3):
		var center: Vector2 = [Vector2(144, 950), Vector2(342, 950), Vector2(1752, 950)][i]
		var dir: float = [PI, 0., -PI * .5][i]
		var on: bool = [axis < 0., axis > 0., held][i]
		var ink := Color(1., .86, .65, .94 if on else .59)
		var r := 83. if i == 2 else 76.
		draw_circle(center, r, Color(.105, .06, .12, .48))
		draw_arc(center, r, -PI, PI, 64, ink, 3., true)
		draw_polyline(
			PackedVector2Array(
				[
					center + Vector2(-13, -24).rotated(dir),
					center + Vector2(13, 0).rotated(dir),
					center + Vector2(-13, 24).rotated(dir)
				]
			),
			ink,
			8.,
			true
		)
