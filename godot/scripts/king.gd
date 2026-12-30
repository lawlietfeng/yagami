extends Node2D

const Art = preload("res://scripts/painting.gd")
var robe: MeshInstance2D
var regard := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	Art.shadow(self, Vector2(15, -1), Vector2(205, 25), 0.65)
	Art.shadow(self, Vector2(-41, -3), Vector2(73, 9), 0.96)
	Art.shadow(self, Vector2(27, -1), Vector2(53, 9), 0.96)
	Art.shadow(self, Vector2(-94, -3), Vector2(17, 6), 0.72)
	robe = Art.panel(self, preload("res://assets/king/regent.png"),
		preload("res://shaders/king.gdshader"), 37, 53)
	robe.scale = Vector2.ONE * 0.337
	robe.position = Vector2(-166.0, -496.5)
	robe.material.set_shader_parameter("lid", preload("res://assets/king/blink.png"))

func act(t: float, wind: float, proximity: float, dt: float) -> void:
	regard = lerpf(regard, proximity, 1.0 - exp(-dt * 3.0))
	var blink := 1.0 - smoothstep(0.039, 0.089, absf(fmod(t + 2.52, 5.7) - 4.4))
	robe.material.set_shader_parameter("clock", t)
	robe.material.set_shader_parameter("gust", wind)
	robe.material.set_shader_parameter("regard", regard)
	robe.material.set_shader_parameter("closed", blink)
