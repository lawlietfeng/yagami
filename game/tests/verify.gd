extends SceneTree
## 在固定的 120 Hz 物理步长下，验证图集、移动、转向、跳跃、挂点和镜头。

const DT := 1.0 / 120.0
var demo
var hero
var problems := PackedStringArray()
var checked := 0
var max_segment := 0.0


func _initialize() -> void:
	start.call_deferred()


func verify(ok: bool, text: String) -> void:
	checked += 1
	if not ok and not problems.has(text):
		problems.append(text)


func play(n: int, axis := 0., run := false, jump := false, held := false) -> void:
	for i in range(n):
		demo.step(DT, axis, run, jump and i == 0, held)
		verify(hero.scarf.pts[0].distance_to(hero.anchor) < .001, "围巾没有跟随挂点")
		verify(hero.position.x >= hero.LO and hero.position.x <= hero.HI, "角色越过桥端")
		verify(hero.position.y <= hero.FLOOR + .01, "穿过桥面")
		verify(demo.camera >= 0.0 and demo.camera <= 896.0, "镜头越界")
		var cloth: PackedVector2Array = hero.scarf.cloth
		verify((cloth[0] + hero.scarf.position).distance_to(hero.anchor) < .001, "布面脱离领巾")
		for j in range(1, hero.scarf.pts.size()):
			var d: float = hero.scarf.pts[j].distance_to(hero.scarf.pts[j - 1])
			if not is_finite(d) or not is_equal_approx(cloth[j].distance_to(cloth[j - 1]), d):
				verify(false, "围巾物理失效")
			max_segment = maxf(max_segment, d)


func jump_height(keep: bool) -> float:
	demo.reset()
	var peak := 270.
	for i in range(160):
		play(1, 1., true, i == 0, keep)
		peak = minf(peak, hero.position.y)
	verify(hero.ground, "跳跃未落地")
	return 270. - peak


func validate_frames() -> void:
	var pixels: Image = hero.Albedo.get_image()
	var normals: Image = hero.NormalAtlas.get_image()
	verify(normals.get_size() == pixels.get_size(), "法线图与颜色图尺寸不同")
	var total := 0
	for name in hero.clips:
		var clip: Dictionary = hero.clips[name]
		verify(clip.pins.size() == int(clip.count), "挂点帧数错误")
		for j in range(int(clip.count)):
			var i := int(clip.first) + j
			var rect := Rect2i(
				(i % hero.figure.hframes) * 96, floori(float(i) / hero.figure.hframes) * 96, 96, 96
			)
			var image: Image = pixels.get_region(rect)
			var used := image.get_used_rect()
			verify(used.size.x > 0 and used.position.x > 0 and used.end.x < 96, "角色横向超出帧格")
			verify(used.position.y > 0 and used.end.y < 96, "角色纵向超出帧格")
			if name.begins_with("idle"):
				verify(used.size.y == 72 and used.end.y == 88, "待机帧像素尺寸或脚底位置错误")
			if name.begins_with("touchdown") or name.begins_with("brake"):
				verify(used.end.y == 88, "承重或制动时脚掌未贴地")
			if name.begins_with("walk"):
				verify(used.end.y == 88, "行走时没有脚掌着地")
			var detailed := 0
			for y in range(used.position.y, used.end.y, 2):
				for x in range(used.position.x, used.end.x, 2):
					if image.get_pixel(x, y).a > .5:
						var c := normals.get_pixel(x + rect.position.x, y + rect.position.y)
						if absf(c.r - .5) + absf(c.g - .5) > .11:
							detailed += 1
			verify(detailed >= 45, "法线信息不足")
			total += 1
	verify(total == 368, "动作帧数与本版样片不符")
	verify(demo.field.size == Vector2i(640, 360) and demo.screen.scale == Vector2(3, 3), "角色层倍率错误")
	verify(demo.distance.scale == Vector2(2, 2), "远景层倍率错误")
	print("核对 %d 帧颜色、法线及挂点，60 个待机帧站高均为 72 × 3 px。" % total)


func start() -> void:
	demo = load("res://main.tscn").instantiate()
	demo.testing = true
	root.add_child(demo)
	current_scene = demo
	hero = demo.hero
	await physics_frame
	await physics_frame
	validate_frames()
	play(260)
	verify(hero.ground and hero.state == "idle", "待机失败")
	verify(hero.scarf.pts[-1].y > hero.anchor.y + 42., "静止时围巾没有垂下")
	verify(absf(hero.scarf.pts[-1].x - hero.anchor.x) < 22., "静止时围巾横向偏移过大")
	play(90, 1.)
	verify(hero.state == "walk" and is_equal_approx(hero.velocity.x, 53.), "行走速度错误")
	play(104, 1., true)
	verify(hero.state == "run" and is_equal_approx(hero.velocity.x, 138.), "跑动速度错误")
	var before: float = hero.velocity.x
	play(1, -1., true)
	verify(hero.velocity.x < before and hero.face < 0. and hero.state == "reverse", "掉头未立即响应")
	play(35, -1., true)
	verify(hero.state == "reverse", "转身动画过短")
	play(1, -1., true)
	verify(hero.state == "run", "急转超过 0.3 秒")
	play(88, -1., true)
	verify(hero.scarf.pts[-1].x > hero.position.x + 15, "左向时围巾没有换向")
	play(1, 1.)
	play(1, 1., false, true, true)
	verify(hero.state == "takeoff" and hero.transition == "", "起跳没有打断转身")
	play(12, 1., false, false, true)
	verify(not hero.ground and hero.state == "jump", "起跳失败")
	var short_height := jump_height(false)
	var long_height := jump_height(true)
	verify(
		short_height > 25. and long_height > 68. and long_height < 80. and short_height < long_height * .65,
		"长短跳不正确"
	)
	print("点按与长按的跳高分别为 %.2f / %.2f 个原始像素。" % [short_height, long_height])
	demo.reset()
	play(95, 0., false, true, true)
	play(1, 0., false, true, false)
	play(22)
	verify(hero.position.y < 260. and not hero.ground, "落地前的跳跃输入没有被缓冲")
	play(1540, 1., true)
	verify(hero.position.x == hero.HI and absf(demo.camera - 896.) < .1, "右边界错误")
	play(1760, -1., true)
	verify(hero.position.x == hero.LO and absf(demo.camera) < .1, "左边界错误")
	demo.reset()
	for direction in [-1., 1.]:
		demo.reset()
		play(48, direction)
		play(1, direction, true)
		verify(hero.state == "launch", "行走加速未接起跑")
		play(45, direction, true)
		play(107, direction, true, true, true)
		verify(hero.state == "touchdown" and hero.velocity.x == direction * hero.FAST, "跑跳未承重或丢速")
		play(20, direction, true)
		verify(hero.state == "run", "承重后未接跑步")
	demo.reset()
	var fixed_sky: Vector2 = demo.sky.position
	play(18, 1., true)
	verify(hero.state == "launch" and is_equal_approx(hero.velocity.x, 138.), "起跑加速错误")
	play(18, 1., true)
	verify(hero.state == "launch", "起跑过短")
	play(230, 1., true)
	verify(demo.sky.position == fixed_sky and demo.cathedral.position.x < -20., "黑日与教堂未分离")
	verify(absf(demo.cathedral.position.x + demo.camera * 1.5 * .085) < 1., "教堂视差错误")
	var start_x: float = hero.position.x
	play(12)
	verify(hero.state == "brake" and absf(hero.velocity.x) < .01, "制动时长错误")
	verify(hero.position.x - start_x > 6. and hero.position.x - start_x < 8., "制动距离错误")
	play(30)
	verify(hero.state == "brake", "急停动画过短")
	play(31)
	verify(hero.state == "idle" and hero.scarf.pts[-1].y > hero.anchor.y + 40., "急停后围巾未回落")
	play(50, 1., true)
	play(7)
	play(1, -1., true)
	verify(hero.state == "pivot" and hero.face < 0., "反向输入没有打断急停")
	demo.reset()
	play(1, -1.)
	play(23)
	verify(hero.state == "turn", "点按转身被截断")
	play(1)
	verify(hero.state == "idle", "原地转身超时")
	play(40, -1.)
	play(21)
	verify(hero.state == "stop", "行走停止过短")
	play(2)
	verify(hero.state == "idle", "行走停止超时")
	play(9, 0., false, true, true)
	verify(hero.state == "jump", "原地跳姿势错误")
	play(98, 0., false, false, true)
	verify(hero.state == "land", "普通落地姿势错误")
	play(1, -1.)
	verify(hero.state == "walk", "移动未打断落地")
	demo.reset()
	hero.position.y -= 115.
	hero.ground = false
	play(65)
	verify(hero.state == "heavy", "高处落地姿势错误")
	play(1, 0., false, true)
	verify(hero.state == "takeoff", "起跳未打断高处落地")
	demo.reset()
	play(60, 1., true)
	play(10, 1., true, true, true)
	verify(hero.state == "leap", "奔跑起跳姿势错误")
	play(100, 1., true, false, true)
	verify(hero.state == "touchdown", "跑跳落地未进入承重步")
	play(1, 1., true, true, true)
	verify(hero.state == "spring", "连续跳跃未打断承重步")
	demo.reset()
	# 取一秒冲刺，检查远看时布面相对首尾连线有明显的双向起伏。
	for direction in [-1., 1.]:
		demo.reset()
		play(100, direction, true)
		var high := 0.
		var low := 0.
		for i in range(60):
			play(2, direction, true)
			var strip: PackedVector2Array = hero.scarf.cloth
			var axis := (strip[-1] - strip[0]).normalized()
			var offset := axis.cross(strip[12] - strip[0])
			high = maxf(high, offset)
			low = minf(low, offset)
		verify(high > 2. and low < -2., "冲刺时围巾缺少双向起伏")
		print("方向 %d，围巾中后段偏移 %.2f 至 %.2f 像素。" % [direction, low, high])
	demo.reset()
	var dice := RandomNumberGenerator.new()
	dice.seed = 667
	for i in range(240):
		var n := dice.randi_range(3, 39)
		play(n, dice.randi_range(-1, 1), dice.randf() > .4, dice.randf() > .84, dice.randf() > .29)
	verify(max_segment < hero.scarf.LENGTH * 1.07, "围巾拉伸过度")
	print("围巾约束段最大长度 %.2f px。" % max_segment)
	demo.reset()
	verify(hero.position == hero.START and hero.state == "idle" and demo.camera == 0., "重置不完整")
	if problems.is_empty():
		print("通过 %d 次检查。" % checked)
	else:
		for msg in problems:
			push_error(msg)
	quit(0 if problems.is_empty() else 1)
