extends Node
## 挂载原版联调包，保留场景、地图、相机、战斗与输入脚本。
var world
var runner := GDScript.new()
var blade := GDScript.new()
var testing_blade := false
var selector
var effects := GDScript.new()
var contacts: Array[GDScript] = []

# 在加载章节前继承原包的三种碰撞脚本。伤害、削韧、顿帧、击杀和掉落仍走原包。
func install_contacts() -> bool:
	for path in ["res://stage/practice.gd", "res://chapter/fauna.gd", "res://chapter/creature.gd"]:
		var script := GDScript.new()
		script.source_code = """
extends "%s"
func contact(hero) -> bool:
	var s = hero.sword
	if not s.has_method("blade_window") or s.family != "" or s.move == "":
		return super.contact(hero)
	if not s.active or get_instance_id() in s.struck_targets:
		return false
	# 原包的 hit 会让第一只怪挡住整剑。只在检测当前目标时重置。
	var previous: bool = s.hit
	s.hit = false
	var landed: bool = s.blade_window() and super.contact(hero)
	if landed:
		s.fx.blade_contact(self)
	elif not s.hit:
		landed = s.fx.arc_contact(self)
	if s.hit:
		s.struck_targets[get_instance_id()] = true
	s.hit = previous or s.hit
	return landed
""" % path
		if script.reload() != OK:
			push_error("剑弧碰撞加载失败 " + path)
			return false
		script.take_over_path(path)
		contacts.append(script)
	return true


func _ready() -> void:
	if not ProjectSettings.load_resource_pack("res://base.bin"):
		push_error("联调包加载失败")
		return
	runner.source_code = FileAccess.get_file_as_string("res://runner.txt")
	if runner.reload() != OK:
		push_error("旅人控制器加载失败")
		return
	runner.take_over_path("res://actors/traveller/traveller.gd")
	testing_blade = FileAccess.file_exists("res://quick.txt")
	if testing_blade and not install_contacts():
		return
	world = load("res://chapter/chapter.tscn").instantiate()
	var hero = world.get_node("Playfield/Bridge/Traveller")
	hero.run_trial = true
	if testing_blade:
		blade.source_code = FileAccess.get_file_as_string("res://quick.txt")
		if blade.reload() != OK:
			push_error("单手剑加载失败")
			return
		hero.sword.free()
		hero.sword = blade.new()
		hero.blade_trial = true
		effects.source_code = FileAccess.get_file_as_string("res://edge_fx.txt")
		if effects.reload()!=OK:
			push_error("剑光加载失败")
			return
		hero.sword.fx = effects.new()
		hero.sword.add_child(hero.sword.fx)
	add_child(world)
	if testing_blade:
		selector = load("res://selector.gd").new()
		selector.world = world
		add_child(selector)
	# 使用无存档槽，跳过片头，直接从西岸长桥起点试跑。
	restart()
	print("单手剑验收 " if testing_blade else "跑姿验收 ", world.route.ROOMS[world.route.room], " ", hero.state)

func restart() -> void:
	world.start_slot(0)
	if testing_blade:
		# 后撤为后续解锁能力，仅在临时槽开启以便检查取消。
		world.route.flags["后撤"] = true
		selector.choose(selector.slot)
	if world.menu == "cinema":
		world.story.advance(true)

func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.keycode == KEY_R and world.menu == "":
		restart()
