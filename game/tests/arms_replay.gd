extends SceneTree
## 同一控制器分别采样左右朝向、连击和挥空，无输入模拟之外的打击特效。
const ITEMS=["旅人旧剑","旧卫长剑","悬丝鞭刃","赤爪双匕","梭吻长枪","沉潮长枪"]
var g
var h
var rows:=[]
var num:=0
var fail:=0
func _initialize() -> void:
	run.call_deferred()
func check(ok:bool,what:String) -> void:
	num+=1
	if not ok:
		fail+=1
		push_error(what)
func run() -> void:
	g=preload("res://chapter/chapter.tscn").instantiate()
	root.add_child(g)
	g.testing=true
	g.route.prefix="user://arms_"+str(Time.get_ticks_usec())+"_"
	g.menu=""
	g.route.room=4
	g.route.visited.append(4)
	g.route.flags["滑铲"]=true
	g.route.flags["后撤"]=true
	h=g.hero
	g.build_room()
	await physics_frame
	var render:bool=DisplayServer.get_name()!="headless"
	for weapon in ITEMS:
		g.route.bag[weapon]=1
		g.gear.put(0,weapon)
		for side in [1.,-1.]:
			for hit in [false,true]:
				h.reset()
				h.face=side
				h.position=Vector2(868 if side>0 else 1030,270)
				g.last_entry=h.position
				g.build_room()
				await physics_frame
				g.transition_time=0
				g.note(weapon+("    ·    命中" if hit else "    ·    挥空"))
				var sentinel=preload("res://battle/sentinel.gd").new()
				g.world.add_child(sentinel)
				sentinel.spawn(h.position.x+side*(33 if hit else 324),-side)
				sentinel.hp=500
				sentinel.change("hurt")
				g.fighters.append(sentinel)
				var cuts:=[]
				var must_stop:=false
				for frame in 100:
					if frame in ([2,8,14] if weapon=="赤爪双匕" else [2,11,20]):
						h.sword.queued=.15
					for i in 4:
						if not hit:
							sentinel.position.x=h.position.x+side*324
						sentinel.age=.05
						g.play_tick(1./120.,0.,false,false,false)
						if h.sword.active and h.sword.action not in cuts:
							cuts.append(h.sword.action)
						if g.freeze>0:
							must_stop=true
					if render:
						await process_frame
				check(cuts.size()==3,weapon+"连击"+str(cuts))
				check((sentinel.hp<500)==hit,weapon+" 命中与挥空")
				check(must_stop==hit,weapon+" 震停")
				check(h.face==side,weapon+" 朝向")
				check(not h.sword.attacking(),weapon+" 收势")
				rows.append([weapon,side,hit,500-sentinel.hp,cuts])
	print("左右实机连招 ",num," 项，错误 ",fail)
	if render:
		print(rows)
	for suffix in ["",".bak",".tmp"]:
		DirAccess.remove_absolute(g.route.prefix+"1"+suffix)
	g.queue_free()
	await process_frame
	quit(fail)
