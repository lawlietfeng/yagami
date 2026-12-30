extends Node2D

const DUST := preload("res://assets/stage/mote.png")
var grains: Array[Vector4] = []
var t := 0.0
var camera := 0.0
var wind := 0.0
var flakes: Array[Vector4] = []

func _ready() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 9126
	for i in range(96):
		grains.append(Vector4(random.randf_range(0,2070), random.randf_range(0,850),
			random.randf_range(.18,1.12),random.randf_range(0,TAU)))
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat

func tick(seconds: float, offset: float, breeze: float, dt: float) -> void:
	t = seconds
	camera = offset
	wind += dt * breeze * 8.0
	for i in range(flakes.size()-1, -1, -1):
		var p := flakes[i]
		p.x += p.z * dt
		p.z *= exp(-dt*3.5)
		p.y -= dt * (18.0 + absf(p.z) * 0.3)
		p.w -= dt*1.75
		flakes[i] = p
		if p.w < 0:
			flakes.remove_at(i)
	queue_redraw()

func touch_ground(x: float, intensity: float) -> void:
	for i in range(ceili(intensity*11.0)):
		flakes.append(Vector4(x+randf_range(-18,18), 827.0,randf_range(-195,195)*intensity,randf_range(0.53,1.0)))

func _draw() -> void:
	for p in grains:
		var b := p.z
		var u := fposmod(p.x-(30.0*t+camera+wind)*b + sin(p.w+t*0.72)*14.0,2070.0)-75.0
		var v := fposmod(p.y-t*14.0*b+8.0*cos(t*0.9+p.w),850.0)
		var f := (0.68+0.32*sin(2.9*t+p.w)) * smoothstep(0,72,v) * (1.0-smoothstep(794,846,v))
		var size := 2.5+8.0*b*b
		var rect := Rect2(u-size,v-size,2*size,2*size)
		draw_texture_rect(DUST,rect,false,Color(1,0.62,0.26,f*b*0.87))
	for p in flakes:
		var side := (1.5-p.w)*11.0
		draw_texture_rect(DUST,Rect2(p.x-camera-side,p.y-side,side*2.0,side*2.0),
			false,Color(0.97,0.57,0.21,p.w*0.7))
