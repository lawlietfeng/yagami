extends SceneTree
## 不传参数时跑逻辑回归。传入帧目录时额外录制试剑过程。
const DT := 1. / 120.
var demo
var hero
var sword
var errors := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, msg: String) -> void:
	if not ok:
		errors += 1
		push_error(msg)


func play(n: int, attack := false, axis := 0., jump := false, held := false) -> void:
	if attack:
		sword.queued = .15
	for i in range(n):
		demo.step(DT, axis, false, jump and i == 0, held)


func run() -> void:
	demo = load("res://main.tscn").instantiate()
	demo.testing = true
	root.add_child(demo)
	current_scene = demo
	hero = demo.hero
	sword = hero.sword
	await physics_frame
	await physics_frame
	var args := OS.get_cmdline_user_args()
	if args.size():
		await record(args[0], args.has("dash"))
		quit(int(errors > 0))
		return
	check_geometry()
	for side in [1., -1.]:
		demo.reset()
		hero.face = side
		demo.target_dummy.position.x = hero.position.x + side * 45.
		play(1, true)
		check(hero.state == "draw", "拔剑首帧没有响应")
		play(21)
		play(13, true)
		check(hero.state == "press" and demo.target_dummy.hits == 1, "第一击或下压斩缓存失败")
		play(19)
		play(13, true)
		check(hero.state == "sweep" and demo.target_dummy.hits == 2, "第二击或踏步缓存失败")
		play(100)
		check(demo.target_dummy.hits == 3, "第三击未命中或重复命中")
		check((hero.position.x - hero.START.x) * side > 9., "未踏步")
		play(285)
		check(hero.state == "sheathe", "没有自动收剑")
		play(1, true)
		check(hero.state == "cut", "不能打断收剑")
		play(470)
		check(not sword.drawn and hero.state == "idle", "未回到探索")
		demo.reset()
		hero.face = side
		demo.target_dummy.position.x = hero.position.x + side * 21.
		sword.start("sweep")
		play(86)
		check(demo.target_dummy.hits == 1, "贴身横斩漏判")
		away(side)
		demo.target_dummy.position.x = hero.position.x + side * 14.
		play(26, true)
		play(32, true)
		play(100, true)
		check(demo.target_dummy.hits == 3, "贴身连续下压漏判")
		check_chain(side)
		check_turn(side)
		check_opening(side)
		check_recovery(side)
		check_carry(side)
		check_jump_slash(side)
		check_dash(side)
	demo.reset()
	hero.low_input = true
	play(22)
	check(hero.state == "crouch" and not sword.drawn, "下蹲失败")
	check(hero.figure.frame == int(sword.atlas.clips.rest_crouch_r.first) + 4, "未拔剑蹲姿错误")
	play(72, true)
	check(demo.target_dummy.hits == 1 and hero.state == "crouch", "低位横斩失败")
	demo.reset()
	play(18, false, 0., true, true)
	play(27, true, 0., false, true)
	check(hero.state == "air", "空中首击失败")
	play(10, true, 0., false, true)
	check(hero.state == "dive", "空中连击失败")
	play(38, false, 0., false, true)
	play(8, true, 0., false, true)
	check(sword.air_count == 2 and sword.action != "air", "空中出剑超过两次")
	play(120)
	check(hero.ground and sword.air_count == 0, "落地未重置")
	demo.reset()
	hero.face = -1.
	play(24, true)
	check(demo.target_dummy.hits == 0 and demo.freeze == 0. and demo.shake == 0., "挥空触发命中")
	play(6, false, 0., true, true)
	check(not sword.attacking(), "跳跃未打断后摇")
	demo.reset()
	play(1, true)
	play(100)
	check(demo.target_dummy.hits == 1 and not sword.attacking(), "单次按键重复连击")
	print("单手剑检查错误数 ", errors)
	quit(int(errors > 0))


func check_dash(side: float) -> void:
	var suffix := "_r" if side > 0. else "_l"
	var dash: Array = sword.sockets["dash" + suffix]
	for spec in [["dash", 15, "press", 5], ["turn_dash", 6, "press", 5], ["dash", 18, "dash_run", 0]]:
		var a: Array = sword.sockets[spec[0] + suffix][spec[1]]
		var b: Array = sword.sockets[spec[2] + suffix][spec[3]]
		for offset in [0, 3, 6, 9]:
			check(vector(a, offset).distance_to(vector(b, offset)) < .01, "冲刺接招跳帧")
	check(dash[5][5] * side < -10. and dash[13][5] * side > 10., "冲刺上斩纵深方向错误")
	for i in range(7, 14):
		check(dash[i][4] < dash[i - 1][4], "上斩未向上切入")
	for segment in range(6):
		var start_x := 0.
		var peak := 0.
		for i in range(120):
			dash_step(segment * 120 + i, side)
			if i == 35:
				start_x = hero.position.x
			if i == 36:
				check(sword.action == "dash" and hero.velocity.x * side >= hero.FAST, "奔跑攻击切入减速")
			if i >= 36 and i < 52:
				peak = maxf(peak, hero.velocity.x * side)
			if i == 66:
				if segment == 0:
					check(hero.state == "run" and hero.velocity.x * side >= hero.FAST, "未恢复奔跑")
				elif segment == 1:
					var distance: float = (hero.position.x - start_x) * side
					check(hero.state == "idle" and distance > 40. and distance < 50., "收步位移异常")
		check(peak > 200., "冲刺上斩未加速")
		check(sword.strike_id == (3 if segment in [2, 3, 4] else 1), "冲刺连击计数异常")
	for distance in [14., 36., 56., 80., 125.]:
		away(side)
		for i in range(72):
			demo.step(DT, side, true, false, false)
		demo.target_dummy.position.x = hero.position.x + distance * side
		play(1, true)
		check(sword.action == "dash", "松方向同时挥剑未保留惯性")
		play(90)
		check(demo.target_dummy.hits == int(distance < 100.), "冲刺距离判定错误 " + str(distance))
	away(side)
	play(70, false, side)
	play(1, true, side)
	check(sword.action == "draw", "普通行走触发了冲刺")
	away(side)
	for i in range(72):
		demo.step(DT, side, true, false, false)
	play(20, true)
	play(11, true, -side)
	check(hero.face == -side and sword.action == "turn_dash", "冲刺后未换向")
	play(12)
	check(sword.action == "press" and sword.frame() == 5, "换向未直接接入下压")


func check_jump_slash(side: float) -> void:
	away(side)
	demo.target_dummy.position.x = hero.position.x + 43. * side
	play(22, false, 0., true, true)
	play(26, true, 0., false, true)
	play(12, true, 0., false, true)
	check(hero.state == "dive", "横斩未接俯击")
	for i in range(90):
		play(1, false, 0., false, true)
		if hero.ground:
			break
	check(demo.target_dummy.hits == 1, "下落期间漏判或重复命中")
	check(hero.state == "brace" and not sword.active, "俯击落地未承重")
	play(6)
	check(hero.state == "brace", "承重姿势过早消失")
	play(1, true)
	check(hero.state == "cut", "落地未响应地面出剑")


func vector(row: Array, at: int) -> Vector3:
	return Vector3(row[at], row[at + 1], row[at + 2])


func check_carry(side: float) -> void:
	var suffix := "_r" if side > 0 else "_l"
	for key in ["armed_idle", "armed_walk", "armed_launch", "armed_run", "armed_brake", "armed_coast"]:
		for row in sword.sockets[key + suffix]:
			var direction := vector(row, 3) - vector(row, 0)
			var angle := rad_to_deg(atan2(direction.y, direction.x * side))
			check(row[4] < -2., "剑尖触地")
			if key == "armed_idle":
				check(absf(angle - 35.) < .02, "待机持剑角度偏差")
			if key == "armed_walk":
				check(absf(angle - 35.) < 2., "行走剑尖未朝前")
			if key == "armed_run":
				check(angle > 130. and angle < 175., "跑步未向后拖剑")
	for spec in [["draw", 4, 14, 85.7], ["cut", 4, 14, 85.7], ["press", 0, 12, 97.18]]:
		var heights := PackedFloat32Array()
		for i in range(spec[1], spec[2] + 1):
			heights.append(-sword.sockets[spec[0] + suffix][i][4])
		# 起手要有引剑角度，峰值速度落在发力段内，横向距离对齐第四版。
		var rows: Array = sword.sockets[spec[0] + suffix]
		var reach := 0.
		var peak := 0.
		for i in range(spec[1] + 1, spec[2] + 1):
			reach = maxf(reach, rows[i][3] * side)
			var delta := vector(rows[i], 3) - vector(rows[i - 1], 3)
			peak = maxf(peak, Vector2(delta.x, delta.y).length())
		var second: bool = spec[0] == "press"
		var expected := (61.4 if side > 0 else 63.) if second else (62.8 if side > 0 else 64.1)
		check(absf(reach - expected) < 1., "前两击横向距离变化超出一格")
		check(peak >= (15. if second else 18.), "前两击缺少加速")
		if second:
			# 角色的左侧随朝向交换远近。提剑在左，落刃也不能越过身体中线。
			for i in range(13):
				check(rows[i][5] * side > 10., "第二击剑尖离开左侧")
				if i > 0 and i <= 5:
					check(rows[i][4] < rows[i - 1][4], "第二击引剑未向上")
				if i > 5 and i <= 10:
					check(rows[i][4] > rows[i - 1][4], "第二击未连续向下斩")
			away(side)
			demo.target_dummy.position.x = hero.position.x + side * 45.
			sword.start("press")
			# 动画第 7 帧从第 14 个物理步开始，前 13 步仅引剑。
			for tick in range(13):
				play(1)
				check(not sword.active and demo.target_dummy.hits == 0, "提剑期间提前命中")
			play(1)
			check(sword.frame() == 7 and sword.active, "下压斩切入时间不符")
			play(40)
			check(demo.target_dummy.hits == 1, "下压斩命中次数异常")
		else:
			var blade := vector(rows[4], 3) - vector(rows[4], 0)
			check(rad_to_deg(atan2(-blade.y, absf(blade.x))) > 45., "下劈起手过平")
		heights.sort()
		check(absf((heights[-1] - heights[0]) / spec[3] - .60) < .003, "挥砍上下幅度偏差")
	for walking in [true, false]:
		away(side)
		sword.drawn = true
		for i in range(54):
			demo.step(DT, side, true, false, false)
		check(hero.state == "run", "持剑奔跑未启动")
		play(4, false, side if walking else 0.)
		check(hero.state == ("coast" if walking else "brake"), "拖剑未接减速动作")
		play(48, false, side if walking else 0.)
		check((sword.tip.x - sword.hand.x) * side > 25., "减速后剑尖未回前方")


func check_geometry() -> void:
	check(sword.Bodies.get_size() == sword.Normals.get_size(), "角色与法线尺寸不同")
	check(sword.Depth.get_size() == sword.Bodies.get_size(), "遮挡深度图与动作帧不匹配")
	for key in sword.sockets:
		var clip: Dictionary = sword.atlas.clips[key]
		check(sword.sockets[key].size() == int(clip.count), "实体剑采样缺帧")
		for row in sword.sockets[key]:
			var h := vector(row, 0)
			var axis := vector(row, 3) - h
			var edge := vector(row, 6) - vector(row, 9)
			check(absf(axis.length() - 37.) < .001, "剑柄至剑尖长度发生变化")
			check(absf(edge.length() - 3.) < .001 and absf(axis.dot(edge)) < .01, "刃口截面发生变形")
	for suffix in ["_r", "_l"]:
		var side := 1. if suffix == "_r" else -1.
		for spec in [["draw", 4, 14, 1.], ["sweep", 7, 17, 1.]]:
			var rows: Array = sword.sockets[spec[0] + suffix]
			check(rows[spec[1]][5] * side * spec[3] < -10., "挥剑起点深度错误")
			check(rows[spec[2]][5] * side * spec[3] > 10., "挥剑末端没有越过身体中线")
		for spec in [["draw", 14, "press"], ["cut", 14, "press"], ["press", 12, "sweep"],
				["air", 16, "dive"], ["dive", 18, "brace"],
				["turn_low", 6, "press"], ["turn_press", 6, "sweep"]]:
			var a: Array = sword.sockets[spec[0] + suffix][spec[1]]
			var b: Array = sword.sockets[spec[2] + suffix][0]
			for offset in [0, 3, 6, 9]:
				check(vector(a, offset).distance_to(vector(b, offset)) < .01, "接招时握点或剑刃跳动")


func away(side: float) -> void:
	demo.reset()
	hero.face = side
	demo.target_dummy.position.x = 540.


func check_opening(side: float) -> void:
	var tips := PackedVector2Array()
	for armed in [false, true]:
		away(side)
		sword.drawn = armed
		for tick in range(28):
			play(1, tick == 0)
			if not armed:
				check(side * (sword.tip.x - sword.hand.x) > 0., "拔剑剑尖反向")
				tips.append(sword.tip)
			elif tick >= 8:
				check(sword.tip.is_equal_approx(tips[tick]), "两种起手发力轨迹不同")
			if sword.active:
				check(sword.trail.size() >= 2, "生效帧缺少剑光来路")
				check(sword.trail.back().id == sword.strike_id, "剑光串招")
		play(28)
		check(hero.state == "idle" and sword.drawn, "单击未回正")


func check_chain(side: float) -> void:
	away(side)
	for tick in range(91):
		play(1, tick in [0, 18, 42])
		var expected := "draw" if tick < 28 else ("press" if tick < 52 else "sweep")
		check(hero.state == expected, "三击节奏异常")
		if tick in [28, 52]:
			check(sword.frame() == 0, "衔接未从末姿开始")
	check(sword.frame() == 19, "三击未在 0.75 秒内完成发力")
	check(demo.target_dummy.hits == 0 and demo.shake == 0., "挥空触发打击反馈")
	play(40)
	check(hero.state == "idle", "横斩未回正")
	away(side)
	play(18, true)
	play(65, true)
	check(hero.state == "idle" and sword.strike_id == 2, "两击停手未回正")


func check_recovery(side: float) -> void:
	# 分别在每一帧回正期间补按。接招必须成功，且不能再打出前一击。
	for move in ["draw", "cut", "press"]:
		var join := int(sword.MOVES[move][2])
		var count := int(sword.atlas.clips[move + "_r"].count)
		for i in range(join, count - 1):
			away(side)
			sword.start(move)
			play(i * 2)
			var expected := "sweep" if move == "press" else "press"
			for tick in range(16):
				play(1, tick == 0)
				if hero.state == expected:
					break
				check(not sword.active, "回正补按重复触发命中")
			check(hero.state == expected, "回正中补按未接招")
	away(side)
	play(1, true)
	play(54, true)
	check(sword.strike_id == 1, "超出 0.15 秒的提前输入未过期")


func check_turn(side: float) -> void:
	away(side)
	play(19, true)
	play(9, true, -side)
	check(hero.face == side, "挥剑中途错误转向")
	play(1)
	check(hero.face == -side and hero.state == "turn_low", "反向下压斩未换脚")
	play(12)
	check(hero.state == "press" and hero.face == -side, "换向后下压斩失败")
	play(15)
	play(9, true, side)
	check(hero.state == "turn_press" and hero.face == side, "反向横斩未转体")
	play(12)
	check(hero.state == "sweep" and hero.face == side, "换向后横斩失败")


# 从相同位置跑入攻击距离，检查拔剑、持剑、收势、连击和无剑光动作。
func dash_step(i: int, side: float) -> void:
	var t := i % 120
	var segment := floori(i / 120.)
	if t == 0:
		away(side)
		hero.position.x = 720.
		demo.camera = 400.
		sword.drawn = segment in [1, 3, 4]
		sword.show_light = segment != 3
		demo.target_dummy.position.x = hero.position.x + ([154., 154., 154., 365., 365., 88.][segment]) * side
	var running := t <= (82 if segment == 0 else 36)
	if t == 36 or (segment in [2, 3, 4] and t in [48, 59]):
		sword.queued = .15
	var axis := side if running else 0.
	if segment == 4 and t >= 48 and t < 65:
		axis = -side
	for tick in range(2):
		demo.step(DT, axis, running, false, false)
	if t == 115:
		check(demo.target_dummy.hits == [1, 1, 3, 0, 0, 1][segment], "实机冲刺命中次数异常")
		if segment == 4:
			check(hero.face == -side and sword.strike_id == 3, "冲刺反向连击失败")


func record(path: String, dash_only: bool) -> void:
	root.content_scale_size = Vector2i(1920, 1080)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	demo.touch.visible = false
	var length := 720
	for f in range(2 * length):
		var i := f % length
		var side := 1. if f < length else -1.
		if dash_only:
			dash_step(i, side)
		else:
			if i in [0, 216, 313, 396, 490, 584, 670]:
				away(side)
				if i == 0:
					demo.target_dummy.position.x = hero.position.x + 45. * side
				if i == 490:
					demo.target_dummy.position.x = hero.position.x + 43. * side
				if i == 584:
					demo.target_dummy.position.x = hero.position.x + 14. * side
			hero.low_input = i >= 672
			sword.show_light = i < 313 or i >= 490
			var axis := -side if i >= 239 and i < 248 else (side if i >= 256 and i < 265 else 0.)
			var strike := i in [20, 74, 87, 137, 150, 166, 228, 239, 256, 325, 336, 347]
			# 无光效空中两击、带光效跳斩、贴身三连。
			if i >= 396 and i < 584:
				var t := (i - 396) % 94
				play(2, t in [19, 32], 0., t == 8, true)
			else:
				play(2, strike or i in [594, 607, 623], axis)
			if i == 210:
				check(demo.target_dummy.hits == 6, "录像中地面连击缺失")
			if i == 558:
				check(hero.state == "brace" and demo.target_dummy.hits == 1, "录像中俯击未落地命中")
			if i == 665:
				check(demo.target_dummy.hits == 3, "录像中贴身连击缺失")
		# 让这一帧的剑光、围巾和受击绘制命令先提交，再读取同一帧的精灵。
		await process_frame
		RenderingServer.force_draw(false, 1. / 60.)
		var img := root.get_texture().get_image()
		if img.save_png(path.path_join("%04d.png" % f)) != OK:
			quit(1)
			return
		print(f, " ", hero.state, " ", hero.frame_index, " ", demo.target_dummy.hits, " ", hero.position.x, " ", hero.velocity.x)
