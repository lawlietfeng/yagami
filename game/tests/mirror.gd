extends SceneTree
var g
var total:=0
var errors:=0
func _initialize() -> void:
	run.call_deferred()

func check(ok:bool,text:String) -> void:
	total+=1
	if not ok:
		errors+=1
		push_error(text)

func simulate(n:int) -> void:
	for i in n:
		g.play_tick(1./120.,0,false,false,false)

func run() -> void:
	g=preload("res://chapter/chapter.tscn").instantiate()
	root.add_child(g)
	await physics_frame
	g.testing=true
	g.menu=""
	g.route.prefix="user://mirror_test_"+str(Time.get_ticks_usec())+"_"
	g.route.stats.gold=100
	g.route.room=22
	g.route.visited.append(22)
	g.route.flags["潮汐之印"]=true
	g.hero.position=Vector2(536,270)
	g.build_room()
	g.use()
	check(g.menu=="mirror","镜面入口")
	for i in 15:
		g.mirror_start(false)
		await physics_frame
		simulate(10)
		check(g.fighters.size()==1 and g.fighters[0].hp==40,"残魂状态")
		var foe=g.fighters[0]
		foe.take_hit(50,1,1)
		g.victory(foe)
		await physics_frame
		simulate(150)
	check(g.route.bag.has("昨日之影") and g.route.bag.has("未竟之愿"),"镜像重复挑战保底")
	var baseline=g.route.stats.duplicate()
	g.mirror_start(true)
	await physics_frame
	simulate(15)
	check(g.route.room==29 and g.fighters[0].boss,"首领重战")
	g.route.stats.hp=5
	g.victory(g.fighters[0])
	check(g.route.flags.has("最快重战") and g.route.room==22 and g.route.stats==baseline,"重战恢复")
	g.route.stats.gold=100
	g.lose()
	check(g.route.stats.gold==80 and g.route.room==0,"回到起点")
	g.route.room=22
	g.build_room()
	await physics_frame
	simulate(2)
	check(g.fighters.size()==1,"残魂出现")
	g.victory(g.fighters[0])
	check(g.route.stats.gold==100 and g.route.remnant.is_empty(),"找回金币")
	for suffix in ["",".bak",".tmp"]:
		DirAccess.remove_absolute(g.route.prefix+"1"+suffix)
	print("昨日之镜与残魂检查 ",total," 项，失败 ",errors)
	g.queue_free()
	await process_frame
	await process_frame
	quit(errors)
