extends SceneTree
var game
var checks:=0
var failed:=0
var capture:=false
var sample:=Image.create(5*360,12*240,false,Image.FORMAT_RGB8)
func _initialize() -> void:
	run.call_deferred()

func verify(ok:bool,what:String) -> void:
	checks+=1
	if not ok:
		failed+=1
		push_error(what)

func run() -> void:
	game=load("res://chapter/chapter.tscn").instantiate()
	root.add_child(game)
	game.testing=true
	game.route.prefix="user://weapon_test_"+str(Time.get_ticks_usec())+"_"
	game.menu=""
	var h=game.hero
	var s=h.sword
	capture="--capture" in OS.get_cmdline_user_args()
	await physics_frame
	var row:=0
	for item in ["旅人旧剑","旧卫长剑","悬丝鞭刃","赤爪双匕","梭吻长枪","沉潮长枪"]:
		s.equip_item(item)
		for side in [-1.,1.]:
			h.face=side
			h.position=Vector2(220,270)
			var col:=0
			for move in ["armed_idle","cut","press","sweep","low"]:
				var key:String=move+("_r" if side>0 else "_l")
				verify(s.atlas.clips.has(key) and s.sockets.has(key),item+key)
				var clip=s.atlas.clips[key]
				verify(s.sockets[key].size()==clip.count,item+" 采样数量")
				var frame:=0
				if move!="armed_idle":
					s.start(move)
					frame=int((s.MOVES[move][0]+s.MOVES[move][1])*.5)
					s.age=frame/float(clip.fps)
				else:
					s.reset()
					s.drawn=true
				h.show_pose(move,frame)
				verify(is_finite(s.tip.x) and s.tip.length()<120.,item+" 剑尖")
				if capture:
					game.update_art(0.)
					await RenderingServer.frame_post_draw
					var pic=root.get_texture().get_image()
					var cropped=pic.get_region(Rect2i(300,367,720,480))
					cropped.resize(360,240)
					cropped.convert(Image.FORMAT_RGB8)
					sample.blit_rect(cropped,Rect2i(0,0,360,240),Vector2i(col*360,row*240))
				col+=1
			row+=1
	if capture:
		sample.save_png("/tmp/tide/weapons.png")
	print("武器采样 ",checks," 项，错误 ",failed)
	game.queue_free()
	await process_frame
	quit(failed)
