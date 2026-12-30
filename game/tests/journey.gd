extends SceneTree
## 从新存档出发，全程按控制器物理步行走，不传送、不直接修改战斗和通路状态。
var g
var hero
var reached_boss:=false
var steps:=0
var arrival:=0
var rooms:=[]
var direction:=1.
var stopping:=false
var slot_prefix:="user://journey_"+str(Time.get_ticks_usec())+"_"

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	seed(91451)
	g=load("res://chapter/chapter.tscn").instantiate()
	root.add_child(g)
	g.testing=true
	g.route.prefix=slot_prefix
	g.menu=""
	hero=g.hero
	await physics_frame
	var previous:=-1
	while steps<100000:
		if g.menu=="cinema":
			if g.route.room!=29:
				push_error("章节演出触发过早")
				break
			g.story.advance(true)
		var id:int=g.route.room
		var x:float=hero.position.x
		if g.route.stats.hp<44 and g.route.bag.get("小型生命药",0)>0 and not g.in_battle:
			g.gear.consume(false)
		if previous!=id:
			await physics_frame
			rooms.append(id)
			for foe in g.fighters:
				if "rng" in foe:
					foe.rng.seed=100+id
			print("到达 ",id," ",g.route.ROOMS[id]," 生命 ",g.route.stats.hp," 步 ",steps)
			previous=id
			arrival=steps
		if steps-arrival>4200:
			print("停留过久 ",hero.position," ",g.message," ",hero.ground," ")
			break
		var jump:=false
		var low:=false
		var axis:=direction
		var combat:=false
		for foe in g.fighters:
			if foe.hp<=0 or foe.has_method("phase"):
				continue
			var gap:float=foe.position.x-x
			if id==29 and "boss" in foe:
				reached_boss=true
				axis=signf(gap)
				combat=true
			if id==29 and steps%120==0 and direction>0:
				print("首领 ",foe.hp," 生命 ",g.route.stats.hp," 招式 ",foe.state," 帧 ",foe.frame," 距离 ",roundi(gap))
			if id==29 and direction>0 and foe.state in ["slash","stab"] and foe.frame in range(7,26):
				if hero.ground and foe.frame<17:
					jump=true
				axis=signf(gap) if absf(gap)>26 else 0.
				if not hero.ground and foe.frame>17 and steps%16==0:
					hero.sword.queued=.15
				combat=true
				continue
			if absf(gap)<53:
				axis=signf(gap)
				if absf(gap)<38 and hero.face==signf(gap):
					axis=0
				if steps%19==0:
					hero.sword.queued=.15
				combat=true
		if not combat:
			if id==29 and g.route.flags.has("潮汐之印"):
				direction=-1.
			if id==1 and direction<0 and x<500:
				print("全程回访成功")
				stopping=true
				break
			if id==1 and x>500 and x<595 and not g.route.flags.has("吊桥"):
				hero.sword.queued=.15
			if id==24 and absf(x-554)<48 and not g.route.flags.has("月盘"):
				axis=0.
				g.use()
			if id in [8,20] and absf(x-554)<2:
				g.use()
			if id in [4,23,28] and absf(x-380)<1.:
				g.use()
			var pits:Array={0:[[360,422],[725,790]],9:[[510,570]],11:[[460,515],[720,785]],19:[[315,381],[505,567],[725,789]]}.get(id,[])
			for pit in pits:
				var dist:float=pit[0]-x if direction==1 else x-pit[1]
				if hero.ground and dist>=20 and dist<22:
					jump=true
			if id==10 and g.route.flags.has("滑铲") and g.cooldown<=0 and absf(x-(690 if direction==1 else 860))<2:
				jump=true
				low=true
		hero.low_input=low
		g.play_tick(1./120.,axis,true,jump,true)
		steps+=1
		if steps%500==0:
			await physics_frame
	var success:bool=reached_boss and stopping and g.route.flags.has("潮汐之印") and not g.route.flags.has("后撤")
	print("路线实跑 ",steps," 步，成功 ",success)
	for suffix in ["",".bak",".tmp"]:
		DirAccess.remove_absolute(slot_prefix+"1"+suffix)
	g.queue_free()
	await process_frame
	quit(0 if success else 1)
