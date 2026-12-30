extends SceneTree
var g
var h
var errors:=0
var checks:=0
var capture:=false

func _initialize() -> void:
	run.call_deferred()

func check(value:bool,what:String) -> void:
	checks+=1
	if not value:
		errors+=1
		push_error(what)

func tick(frames:int,axis:=0.,jump:=false,low:=false) -> void:
	for i in frames:
		h.low_input=low
		g.play_tick(1./120.,axis,true,jump and i==0,jump)

func shot(title:String) -> void:
	if capture:
		g.panel.queue_redraw()
		await RenderingServer.frame_post_draw
		var image=root.get_texture().get_image()
		image.save_png("/tmp/tide/"+title+".png")

func enter(id:int,x:=130.) -> void:
	g.route.room=id
	h.reset()
	h.position=Vector2(x,270)
	g.build_room()
	await physics_frame
	tick(2)

func run() -> void:
	capture="--capture" in OS.get_cmdline_user_args()
	g=load("res://chapter/chapter.tscn").instantiate()
	root.add_child(g)
	g.testing=true
	g.route.prefix="user://test_play_"+str(Time.get_ticks_usec())+"_"
	h=g.hero
	await physics_frame
	await shot("title")
	g.menu=""
	await enter(0)
	await shot("start")
	g.menu="gear"
	await shot("gear")
	g.menu="shop"
	await shot("shop")
	g.menu=""
	tick(163,1.)
	tick(112,1.,true)
	check(h.position.x>430 and h.ground,"起跑越过第一断桥 "+str(h.position))
	await enter(1,536)
	g.use()
	check(g.route.flags.has("吊桥"),"吊桥")
	await physics_frame
	tick(310,1.)
	check(h.position.x>820 and g.route.room==1,"通过吊桥")
	await enter(2,357)
	await shot("sentinel")
	tick(60)
	check(not g.fighters[0].aware,"警戒外保持待机")
	h.position.x=420
	tick(60)
	check(g.fighters.size()==1 and g.fighters[0].aware,"哨兵警戒")
	await enter(4,380)
	g.use()
	check(g.route.altar==4,"休息")
	await shot("bell")
	await enter(10,670)
	g.route.flags["滑铲"]=true
	tick(58,1.,true,true)
	check(h.position.x>810,"滑铲通过 "+str(h.position))
	await enter(1,395)
	h.position.y=219
	tick(4)
	g.route.flags["潮汐之印"]=true
	tick(45,1.,true)
	tick(65,1.,true)
	check(h.position.x>494 and h.position.y<140,"踏水上屋梁 "+str(h.position))
	for id in 30:
		await enter(id)
		check(g.route.room==id and h.ground,"落地 "+str(id))
		if id in [9,14,23,29]:
			await shot("room%d"%id)
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(g.route.prefix+"1"+suffix)
	print("实机场景检查 ",checks," 项，失败 ",errors)
	g.queue_free()
	await process_frame
	quit(errors)
