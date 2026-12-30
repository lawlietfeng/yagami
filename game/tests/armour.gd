extends SceneTree
var g
var n:=0
var error:=0
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	g=load("res://chapter/chapter.tscn").instantiate()
	root.add_child(g)
	g.testing=true
	await physics_frame
	var capture:bool="--capture" in OS.get_cmdline_user_args()
	var result=Image.create(1120,600,false,Image.FORMAT_RGB8)
	var h=g.hero
	g.menu=""
	g.route.room=4
	h.position=Vector2(480,270)
	g.build_room()
	g.transition_time=0
	await physics_frame
	for row in 2:
		h.face=1. if row==0 else -1.
		for col in 4:
			var kit=g.gear.current()
			kit[2]="传令胸甲" if col>0 else ""
			kit[3]="陶纹护腕" if col>1 else ""
			kit[4]="凝胶软靴" if col>1 else ""
			kit[5]="未竟之愿" if col>2 else ""
			h.sword.drawn=col==3
			h.show_pose("idle",0)
			g.update_art(0.)
			g.panel.queue_redraw()
			if g.armour.visible!=(col>0) or g.armour.visible and g.armour.frame!=h.figure.frame:
				error+=1
			n+=1
			if capture:
				await RenderingServer.frame_post_draw
				var image=root.get_texture().get_image()
				image.convert(Image.FORMAT_RGB8)
				result.blit_rect(image,Rect2i(820,560,280,300),Vector2i(col*280,row*300))
	if capture:
		result.save_png("/tmp/tide/armour.png")
	print("护具检查 ",n," 项，错误 ",error)
	g.queue_free()
	await process_frame
	quit(error)
