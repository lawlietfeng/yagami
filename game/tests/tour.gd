extends SceneTree
## 以真实物理步采样各区可玩状态，导出时不接触用户的普通存档。
var g
var frame:=0
var segment:=-1
var recording:=false
const STOPS=[0,1,2,4,5,9,10,14,17,19,22,24,26,29,29,29]
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	g=preload("res://chapter/chapter.tscn").instantiate()
	root.add_child(g)
	g.testing=true
	g.menu=""
	g.route.prefix="user://tour_"+str(Time.get_ticks_usec())+"_"
	seed(38)
	await physics_frame
	for i in STOPS.size():
		var id:int=STOPS[i]
		var area:int=g.route.area(id)
		preload("res://chapter/preview.gd").start(g,area)
		g.route.prefix="user://tour_"+str(Time.get_ticks_usec())+"_"
		g.route.room=id
		g.route.flags.erase("已胜29")
		g.route.flags.erase("潮汐之印")
		g.route.stats.hp=100
		g.hero.position=Vector2([160,211,320,334,330,137,296,335,260,120,309,129,150,353,450,493][i],270)
		g.gear.current()[0]=["旅人旧剑","悬丝鞭刃","旧卫长剑","旅人旧剑","赤爪双匕","旅人旧剑","旧卫长剑","梭吻长枪","旅人旧剑","旅人旧剑","赤爪双匕","悬丝鞭刃","旅人旧剑","旅人旧剑","旅人旧剑","旅人旧剑"][i]
		g.gear.current()[2]="传令胸甲" if i>4 else ""
		g.build_room()
		g.remaining=0
		await physics_frame
		if i>=14:
			g.fighters[0].take_hit(210 if i==14 else 358,1.,1.)
		for j in 114:
			for k in 4:
				var axis:=1. if j<72 else 0.
				if id in [2,5,10,14,29] and j>=21:
					axis=0.
				if j in [24,34,47,64,81,93] and k==0 and id in [1,2,5,10,14,29]:
					g.hero.sword.queued=.15
				if j==37 and k==0 and id in [5,14]:
					g.powers.cast()
				var jump:bool=(id==0 and j==36) or (id==19 and j in [35,76]) or (id==17 and j==28) or (id==29 and j==49)
				g.play_tick(1./120.,axis,true,jump and k==0,true)
			if j==47 and OS.get_cmdline_user_args().has("--shots"):
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("/tmp/tide/tour-%02d.png"%i)
			await process_frame
		for suffix in ["",".bak",".tmp"]:
			DirAccess.remove_absolute(g.route.prefix+"1"+suffix)
	g.queue_free()
	await process_frame
	quit()
