extends SceneTree
var g
var checks:=0
var errors:=0
var capture:=false
func _initialize() -> void:
	run.call_deferred()

func check(ok:bool,title:String) -> void:
	checks+=1
	if not ok:
		push_error(title)
		errors+=1

func shot(title:String) -> void:
	if capture:
		g.panel.queue_redraw()
		g.ambience.queue_redraw()
		g.terrain.queue_redraw()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/tide/"+title+".png")

func enter(id:int,x:float) -> void:
	g.route.room=id
	if id not in g.route.visited:
		g.route.visited.append(id)
	g.hero.reset()
	g.hero.position=Vector2(x,270)
	g.build_room()
	await physics_frame
	g.ambience.tick(.01)
	g.update_art(0.)

func run() -> void:
	capture="--capture" in OS.get_cmdline_user_args()
	g=load("res://chapter/chapter.tscn").instantiate()
	root.add_child(g)
	g.testing=true
	g.route.prefix="user://world_test_"+str(Time.get_ticks_usec())+"_"
	g.menu=""
	await enter(1,1024)
	g.use()
	check(not g.route.flags.has("门1"),"机关前不能开门")
	g.route.flags["吊桥"]=true
	g.use()
	check(g.route.flags.has("门1") and g.menu=="","潮汐前仅激活")
	await shot("gate")
	await enter(4,509)
	await shot("votives")
	await enter(22,500)
	await shot("glass")
	await enter(17,586)
	for i in 90:
		g.ambience.tick(.016)
	await shot("wheel")
	await enter(29,482)
	var foe=g.fighters[0]
	foe.take_hit(232,2.,1.)
	foe.tick(.01,g.hero,true)
	for i in 140:
		g.ambience.tick(.016)
	check(g.ambience.stage==2 and g.ambience.tide>0,"涨潮")
	await shot("tide")
	foe.take_hit(140,2.,1.)
	foe.tick(.01,g.hero,true)
	for i in 130:
		g.ambience.tick(.016)
	check(g.ambience.stage==3 and g.ambience.collapse==1,"倒塌")
	await shot("ruin")
	foe.take_hit(300,2.,1.)
	g.victory(foe)
	g.story.advance(true)
	check(g.route.flags.has("潮汐之印"),"获得印记")
	g.hero.position=Vector2(1024,270)
	g.in_battle=false
	g.use()
	check(g.menu=="warp","传送入口")
	g.ambience.pick(KEY_ENTER)
	await physics_frame
	check(g.route.room==1 and g.menu=="","抵达吊桥塔")
	g.route.flags["地图残页"]=true
	g.menu="map"
	g.atlas.page=0
	await shot("atlas")
	g.menu="codex"
	g.atlas.page=12
	await shot("codex")
	g.menu=""
	for spell in g.powers.COST:
		g.route.stats.mp=50
		g.gear.current()[8]=spell
		g.powers.cast()
		check(g.route.stats.mp==50-g.powers.COST[spell],"耗魔"+spell)
		for i in 245:
			g.powers.tick(1./120.)
		check(g.powers.fx.is_empty(),"回收"+spell)
	for suffix in ["",".bak",".tmp"]:
		DirAccess.remove_absolute(g.route.prefix+"1"+suffix)
	print("场景与主动魂 ",checks," 项，失败 ",errors)
	g.queue_free()
	await process_frame
	quit(errors)
