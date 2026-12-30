extends SceneTree
var g
var checks:=0
var failures:=0
var capture:=false
var prefix:="user://session_test_"+str(Time.get_ticks_usec())+"_"

func _initialize() -> void:
	run.call_deferred()

func check(ok:bool,title:String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(title)

func key(code:int) -> void:
	var k=InputEventKey.new()
	k.keycode=code
	k.pressed=true
	g._input(k)

func tap(x:float,y:float) -> void:
	var t=InputEventScreenTouch.new()
	t.position=Vector2(x,y)
	t.pressed=true
	g._input(t)
	t.pressed=false
	g._input(t)

func shot(label:String) -> void:
	if capture:
		g.panel.queue_redraw()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/tide/"+label+".png")

func run() -> void:
	capture="--capture" in OS.get_cmdline_user_args()
	g=preload("res://chapter/chapter.tscn").instantiate()
	root.add_child(g)
	await physics_frame
	g.testing=true
	g.save_prefix=prefix
	tap(980,840)
	check(g.route.slot==2 and g.menu=="cinema","触屏选档")
	g.story.tick(2.)
	await shot("cinema")
	key(KEY_ESCAPE)
	check(g.menu=="" and g.route.flags.has("开场"),"跳过")
	key(KEY_ESCAPE)
	key(KEY_ENTER)
	check(g.menu=="settings","设置入口")
	await shot("settings")
	g.selected=11
	key(KEY_ENTER)
	key(KEY_ENTER)
	key(KEY_D)
	check(g.controls.waiting and g.controls.keyboard[0]==KEY_A,"冲突提示")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	check(g.menu=="","退出设置")
	g.route.stats.gold=220
	g.route.room=4
	g.route.visited.append(4)
	g.hero.position=Vector2(695,270)
	g.build_room()
	await physics_frame
	key(KEY_E)
	check(g.menu=="dialogue","交谈")
	await shot("merchant")
	tap(800,810)
	check(g.menu=="shop","进入商店")
	tap(521,477)
	tap(1240,551)
	check(g.route.bag.get("绝命毒药",0)==1,"触屏购买")
	tap(1800,100)
	key(KEY_3)
	key(KEY_U)
	check(g.route.stats.hp==1,"使用毒药")
	key(KEY_ESCAPE)
	key(KEY_T)
	check(g.menu=="title","安全退出")
	key(KEY_SPACE)
	check(g.route.stats.hp==1 and g.route.room==4 and g.menu=="","原位续玩")
	key(KEY_H)
	await shot("journal")
	check(g.menu=="journal" and g.route.flags["手记"].size()>=5,"手记")
	key(KEY_H)
	tap(1430,74)
	check(g.menu=="gear","触屏装备")
	tap(1790,100)
	check(g.menu=="","触屏退出")
	g.route.room=29
	g.hero.position=Vector2(480,270)
	g.build_room()
	await physics_frame
	for i in 15:
		g.play_tick(1./120.,0.,false,false,false)
	await shot("guardian")
	g.route.room=1
	g.hero.position=Vector2(280,270)
	g.build_room()
	await physics_frame
	g.play_tick(1./120.,0.,false,false,false)
	await shot("tower")
	for suffix in ["",".tmp",".bak"]:
		DirAccess.remove_absolute(prefix+"2"+suffix)
	print("交互检查 ",checks," 项，失败 ",failures)
	g.queue_free()
	await process_frame
	quit(failures)
