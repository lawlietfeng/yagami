extends SceneTree
## 固定输入复查左右实战。与正常试玩共用每秒 120 次物理更新。
var demo
var d
var hero
var foe
var record := false


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	record = DisplayServer.get_name() != "headless"
	demo = load("res://main.tscn").instantiate()
	demo.testing = true
	root.add_child(demo)
	current_scene = demo
	root.content_scale_size = Vector2i(1920,1080)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	demo.start_duel()
	d = demo.duel
	d.sound = record
	hero = demo.hero
	foe = d.foe
	demo.touch.visible = false
	await physics_frame
	await physics_frame
	for side in [1.,-1.]:
		demo.reset()
		d.rng.seed = 36
		for round_id in 2:
			if round_id == 1:
				d.command(KEY_N)
			hero.face = side
			hero.position.x = 460. - side*110.
			foe.spawn(460.,-side)
			foe.rng.seed = 93
			demo.camera = hero.position.x-320.
			var last := ""
			for i in (1020 if round_id == 0 else 570):
				var gap: float = (foe.position.x-hero.position.x)*side
				var axis := 0.
				if i < 140 and gap > 42.:
					axis = side
				if round_id == 0:
					hero.low_input = i >= 102 and i < 205
					if i in [205,247,283,383,425,470]:
						hero.sword.queued = .15
					if i > 241 and i < 500 and gap > 43.:
						axis = side
					if i > 668 and i < 817 and not d.owned:
						axis = side
					if i == 867:
						d.command(KEY_Q)
				else:
					hero.low_input = i >= 110 and i < 284
					if i in [207,304,346,382,478,522]:
						hero.sword.queued = .15
					if i > 264 and gap > 41.:
						axis = side
				demo.step(1./120.,axis,false,false,false)
				var state := str(foe.state," ",foe.hp," ",d.hp," ",d.soul," ",d.owned," ",hero.sword.guard)
				if last != state:
					print(side," ",round_id," ",i," ",state," ",hero.state," ",int(gap))
					last = state
				if record and i%2 == 1:
					await process_frame
	demo.queue_free()
	await process_frame
	quit()
