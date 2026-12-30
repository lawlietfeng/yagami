extends SceneTree
## 通过验收包本身验证主场景、初始武器、速度、落脚和收势。
var errors := 0

func _initialize() -> void:
	check.call_deferred()

func verify(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		push_error(label)

func check() -> void:
	var trial = load("res://trial.tscn").instantiate()
	root.add_child(trial)
	await physics_frame
	var world = trial.world
	world.set_physics_process(false)
	var hero = world.hero
	verify(world.route.room == 0 and world.menu == "" and hero.run_trial, "西岸长桥")
	const DT := 1.0 / 120.0
	for direction in [1., -1.]:
		for armed in [false, true]:
			hero.reset()
			hero.position = Vector2(130 if direction > 0 else 320,270)
			hero.face = direction
			if armed:
				hero.sword.queued = .15
				for i in 85:
					hero.advance(DT,0,false,false,false,DT*i,0)
				verify(hero.sword.drawn and not hero.sword.attacking(), "拔剑")
			var start: float = hero.position.x
			var frames := {}
			for i in 115:
				hero.advance(DT,direction,false,false,false,DT*i,0)
				verify(hero.state != "walk", "残留步行")
				if i == 0:
					verify(hero.state == "launch" and hero.position.x != start, "起跑响应")
				if i == 17:
					verify(is_equal_approx(hero.velocity.x * direction, 179.4), "0.15 秒达到目标速度")
				if hero.state == "run":
					frames[hero.frame_index] = true
					verify(hero.figure.texture == hero.run_assets["armed" if armed else "rest"].body, "跑步图集")
					if armed:
						verify((hero.sword.tip.x - hero.sword.hand.x) * direction < 0 and hero.sword.tip.y > hero.sword.hand.y, "剑尖方向")
			print(direction, " 持剑 ",armed," 跑步帧 ",frames.size()," 速度 ",hero.velocity.x)
			verify(frames.size() == 20, "完整步态")
			for i in 46:
				hero.advance(DT,0,false,false,false,DT*i,0)
			verify(hero.state == "idle" and is_zero_approx(hero.velocity.x), "停下")
	var event := InputEventKey.new()
	event.keycode = KEY_R
	event.pressed = true
	trial._unhandled_key_input(event)
	verify(world.route.room == 0 and world.menu == "" and hero.state == "idle", "重试")
	for i in 72:
		world.play_tick(DT,1.,false,false,false)
	verify(hero.state == "run" and is_equal_approx(hero.velocity.x,179.4), "场景无 Shift 起跑")
	for i in 65:
		world.play_tick(DT,-1.,false,false,false)
	verify(hero.state == "run" and is_equal_approx(hero.velocity.x,-179.4), "场景反向起跑")
	trial._unhandled_key_input(event)
	verify(world.route.room == 0 and world.menu == "" and hero.position.is_equal_approx(Vector2(130,270)), "返回起点")
	print("错误数 ",errors)
	quit(int(errors > 0))
