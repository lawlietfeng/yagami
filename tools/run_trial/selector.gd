extends CanvasLayer
## 仅接管验收场景的数字键，不改联调包内的图鉴、背包和正式存档。
const NAMES = ["旅人旧剑","旧卫长剑","烛芯细剑","列阵剑","引灯剑","交轨剑","断誓长剑"]
const SIGNS = ["冷银薄刃","旧铜重刃","绯红细刃","青锋叠弧","熔金辉光","双轨交汇","暗月残雾"]
var world
var slot := 0
var hud := Node2D.new()
var font := FontVariation.new()

func _ready() -> void:
	layer = 12
	font.base_font = load("res://chapter/latin.otf")
	font.fallbacks = [load("res://chapter/chinese-simplified.otf")]
	add_child(hud)
	hud.draw.connect(paint)

func _process(_dt: float) -> void:
	hud.visible = world.menu == ""

func _input(event: InputEvent) -> void:
	if world.menu != "" or not event is InputEventKey or not event.pressed:
		return
	var code: int = event.keycode
	if code >= KEY_1 and code <= KEY_7:
		get_viewport().set_input_as_handled()
		if not event.echo:
			choose(code-KEY_1)

func choose(index: int) -> void:
	slot = index
	var hero = world.hero
	var s = hero.sword
	# 后期五把共用旅人旧剑的基础伤害和判定，便于对比特效。
	var item: String = NAMES[1 if slot == 1 else 0]
	world.gear.current()[0] = item
	s.equip_item(item)
	s.reset()
	s.fx.slot = slot
	if hero.ground and hero.reaction == "":
		hero.show_pose("idle",0)
	hud.queue_redraw()
	print("试剑 ",slot+1," ",NAMES[slot])

func text_at(x: float,y: float,value: String,size: int,color: Color) -> void:
	hud.draw_string(font,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func paint() -> void:
	var fx = world.hero.sword.fx
	var accent: Color = fx.COLORS[slot][1]
	hud.draw_rect(Rect2(1452,45,420,119),Color("090917dd"))
	hud.draw_rect(Rect2(1452,45,4,119),accent)
	text_at(1476,89,NAMES[slot],31,Color("fff4e0"))
	text_at(1638,87,SIGNS[slot],23,accent)
	for i in 7:
		var x := 1475 + 55*i
		var c: Color = fx.COLORS[i][1]
		hud.draw_rect(Rect2(x,106,46,39),c if i==slot else Color("272339"))
		hud.draw_rect(Rect2(x,143,46,2),c)
		text_at(x+16,134,str(i+1),23,Color("161223") if i==slot else Color("eee4dc"))
