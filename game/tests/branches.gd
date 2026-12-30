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
func enter(id:int,x:float) -> void:
	g.route.room=id
	if id not in g.route.visited:
		g.route.visited.append(id)
	g.hero.reset()
	g.hero.position=Vector2(x,270)
	g.build_room()
	await physics_frame
func tick(count:int,axis:=0.,jump:=false,low:=false) -> void:
	for i in count:
		g.hero.low_input=low
		g.play_tick(1./120.,axis,true,jump and i==0,jump)
func run() -> void:
	seed(12345)
	g=preload("res://chapter/chapter.tscn").instantiate()
	root.add_child(g)
	g.testing=true
	g.menu=""
	g.route.prefix="user://branch_test_"+str(Time.get_ticks_usec())+"_"
	for id in [1,5,24]:
		g.route.flags["潮汐之印"]=true
		await enter(id,357)
		if id==1:
			g.route.flags["吊桥"]=true
			tick(235)
		tick(107,0.,true)
		check(g.hero.ground and g.hero.position.y<225,"单跳落脚"+str(id))
		tick(48,1.,true)
		tick(105,1.,true)
		tick(18)
		check(g.hero.ground and absf(g.hero.position.y-118)<2,"二段跳实机"+str(id)+str(g.hero.position))
		g.use()
		check(g.route.room=={1:3,5:7,24:25}[id],"上层入口 "+str(id))
		await physics_frame
		if id==1:
			tick(390,1.)
			g.use()
			check(g.route.flags.has("地图残页"),"拾取残页")
		g.edge(false)
		await physics_frame
		check(g.route.room==id,"回到原房间")
	g.route.flags["滑铲"]=true
	g.route.flags["绞盘"]=true
	g.route.flags["沉箱"]=true
	for pair in [[5,872,6],[10,306,12],[10,936,13],[15,555,16],[19,556,22],[17,422,16]]:
		await enter(pair[0],pair[1])
		g.use()
		check(g.route.room==pair[2],"支路"+str(pair))
		await physics_frame
	await enter(13,351)
	tick(57,1.,true,true)
	check(g.hero.position.x>465,"通过废暗沟")
	await enter(4,695)
	g.use()
	g.story.advance(false)
	check(g.route.flags.has("寻灯"),"接受委托")
	g.menu=""
	await enter(12,695)
	g.use()
	check(g.route.flags.has("归灯"),"得到燕纹灯")
	g.menu=""
	await enter(4,695)
	g.use()
	check(g.menu=="choice","选择灯的去处")
	g.quest.input(KEY_DOWN)
	g.quest.input(KEY_ENTER)
	check(g.route.flags.get("灯的归处")==1,"不可逆的选择")
	g.use()
	check(g.route.flags.has("灯火终章"),"结尾")
	for suffix in ["",".bak",".tmp"]:
		DirAccess.remove_absolute(g.route.prefix+"1"+suffix)
	print("支路和人物事件 ",n," 项，失败 ",errors)
	g.queue_free()
	await process_frame
	quit(errors)
