extends SceneTree
## 按区域采样，剔除换房与首轮着色器编译的预热时间。
var game
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	game=preload("res://chapter/chapter.tscn").instantiate()
	root.add_child(game)
	game.testing=true
	game.menu=""
	game.route.prefix="user://frame_test_"+str(Time.get_ticks_usec())+"_"
	await physics_frame
	var samples:=[]
	for room in [0,5,10,17,24,29]:
		game.route.room=room
		game.hero.reset()
		game.hero.position=Vector2(425,270)
		game.build_room()
		await physics_frame
		var frames:=[]
		for i in 155:
			var t:=Time.get_ticks_usec()
			if i%33==0:
				game.hero.sword.queued=.15
			game.play_tick(1./120.,0.,false,false,false)
			game.play_tick(1./120.,0.,false,false,false)
			await process_frame
			if i>=35:
				frames.append(.001*(Time.get_ticks_usec()-t))
		frames.sort()
		var total:=0.
		for f in frames:
			total+=f
		var rate:=frames.size()*1000./total
		samples.append(rate)
		print("场景 %s   采样帧率 %.1f   中位 %.2f ms   P95 %.2f ms"%[game.route.ROOMS[room],rate,frames[60],frames[113]])
	for suffix in ["",".bak",".tmp"]:
		DirAccess.remove_absolute(game.route.prefix+"1"+suffix)
	game.queue_free()
	await process_frame
	quit()
