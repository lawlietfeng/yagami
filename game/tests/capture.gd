extends SceneTree
## 用与试玩相同的动作控制器回放 16 秒输入，逐帧保存原尺寸画面。
const FRAME_COUNT := 960
const STEP := 1. / 120.


func _initialize() -> void:
	record.call_deferred()


func record() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or not DirAccess.dir_exists_absolute(args[0]):
		push_error("在 -- 之后指定已有的帧目录绝对路径")
		quit(1)
		return
	var demo = load("res://main.tscn").instantiate()
	demo.testing = true
	root.add_child(demo)
	current_scene = demo
	root.content_scale_size = Vector2i(1920, 1080)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	demo.touch.visible = false
	await physics_frame
	await physics_frame
	for f in range(FRAME_COUNT):
		var right: bool = (f >= 78 and f < 147) or (f >= 178 and f < 373) or (f >= 674 and f < 754)
		var left: bool = f >= 422 and f < 674
		var axis := float(right) - float(left)
		var fast: bool = (f >= 178 and f < 373) or (f >= 482 and f < 702)
		var leap: bool = f == 258 or f == 539 or f == 770
		var held: bool = (f >= 258 and f <= 294) or (f >= 539 and f <= 545) or (f >= 770 and f <= 806)
		if f >= 786:
			# 仿照移动鼠标，把同一束光从左肩下方引至右前方。
			var phase := float(f - 786) / 174.
			var pos: Vector2 = (
				demo.hero.position
				- Vector2(demo.camera + 67. * cos(phase * PI), 45. + 23. * sin(phase * PI))
			)
			demo.effects.point_at(pos)
		for k in range(2):
			demo.step(STEP, axis, fast, leap and k == 0, held)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		if (
			img == null
			or img.get_size() != Vector2i(1920, 1080)
			or img.save_png(args[0].path_join("%04d.png" % f)) != OK
		):
			push_error("保存帧失败 %d" % f)
			quit(1)
			return
		if f % 30 == 0:
			print("%04d " % f, demo.hero.state, " ", demo.hero.position, " cam ", round(demo.camera))
		await process_frame
	quit()
