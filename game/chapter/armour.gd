extends Sprite2D
## 盔甲遮挡按 Blender 逐帧深度裁切。绘制锚点始终是旅人脚底。
const CASE=preload("res://chapter/armour/rest.png")
const ARMED=preload("res://chapter/armour/armed.png")
const MOVE=preload("res://chapter/armour/move.png")
var shader=ShaderMaterial.new()
var cache:=Vector4.ZERO

func _ready() -> void:
	shader.shader=preload("res://chapter/armour.gdshader")
	material=shader
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	offset=Vector2(-48,-88)
	centered=false
	hide()

func follow(hero,kit:Array) -> void:
	var mode:=Vector4(float(kit[2]!=""),float(kit[3]!=""),float(kit[4]!=""),float(kit[5]!=""))
	visible=mode!=Vector4.ZERO and hero.reaction not in ["down","wound"]
	hero.scarf.modulate=Color(.4,.7,1.,.93) if kit[5]=="未竟之愿" else (Color(.38,.47,.75) if kit[5]=="湿发披肩" else Color.WHITE)
	if not visible:
		return
	if mode!=cache:
		cache=mode
		shader.set_shader_parameter("slots",cache)
	shader.set_shader_parameter("spectral",kit[5]=="未竟之愿")
	shader.set_shader_parameter("light",clampf(hero.scarf.glow,0.,1.))
	var source:Texture2D=MOVE if hero.reaction in ["retreat","slide"] else (ARMED if hero.figure.texture==hero.sword.Bodies else CASE)
	if source!=texture:
		frame=0
		texture=source
		hframes=30
		vframes=source.get_height()/96
	position=hero.figure.position
	frame=mini(hero.figure.frame,hframes*vframes-1)
