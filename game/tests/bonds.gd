extends SceneTree
var g
var n:=0
var errors:=0
func _initialize() -> void:
	run.call_deferred()
func check(ok:bool,text:String) -> void:
	n+=1
	if not ok:
		errors+=1
		push_error(text)
func run() -> void:
	g=load("res://chapter/chapter.tscn").instantiate()
	root.add_child(g)
	g.testing=true
	g.menu=""
	g.route.prefix="user://bondtest_"+str(Time.get_ticks_usec())+"_"
	g.route.room=5
	g.route.visited.append(5)
	g.build_room()
	await physics_frame
	check(g.fighters.size()==2,"沉钟聚集")
	var trumpet=g.fighters[0]
	var guard=g.fighters[1]
	trumpet.wave=.9
	g.bonds.tick(.01)
	check(guard.aware,"号音唤醒")
	guard.take_hit(10,1.,1.)
	g.terrain.queue_redraw()
	await process_frame
	g.route.bag["无名戒指"]=2
	g.gear.put(6,"无名戒指")
	g.gear.put(7,"无名戒指")
	g.bonds.refresh()
	check(g.bonds.ignored(guard) and g.bonds.ignored(trumpet),"无名")
	g.hero.sword.active=true
	g.bonds.tick(.01)
	check(not g.bonds.ignored(guard),"主动攻击解除")
	g.hero.sword.active=false
	g.route.bag["血誓戒指"]=1
	g.route.bag["破碎的护身符"]=1
	g.route.bag["背水之誓"]=1
	g.gear.put(6,"血誓戒指")
	g.gear.put(7,"破碎的护身符")
	g.gear.put(10,"背水之誓")
	g.route.stats.hp=1
	g.bonds.refresh()
	check("最后的尊严" in g.bonds.live and g.gear.damage(100)==345,"残血组")
	check(not g.gear.consume(false),"回血封锁")
	g.route.bag["亡者的骨戒"]=1
	g.route.bag["祈愿者的泪滴"]=1
	g.gear.put(6,"亡者的骨戒")
	g.gear.put(7,"祈愿者的泪滴")
	g.bonds.refresh()
	g.route.stats.gold=150
	g.lose()
	g.route.room=5
	g.build_room()
	await physics_frame
	g.hero.position=g.route.remnant.position
	check(g.bonds.soothe() and g.route.stats.gold==150,"和平回收")
	check(g.route.flags["羁绊"].size()==3,"隐藏发现")
	for suffix in ["",".bak",".tmp"]:
		DirAccess.remove_absolute(g.route.prefix+"1"+suffix)
	print("羁绊检查 ",n," 项，失败 ",errors)
	g.queue_free()
	await process_frame
	quit(errors)
