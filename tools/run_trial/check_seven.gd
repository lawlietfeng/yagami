extends SceneTree
## 在导出包中逐项发送数字键，检查三段特效、实际速度、换剑和重试。
var errors := 0
var checks := 0
var trial
var world
var hero
var sword
const DT := 1./120.
var clock := 0.

func _initialize() -> void:
	verify.call_deferred()

func expect(ok: bool,msg: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		if errors < 14:
			push_error(str([msg,trial.selector.slot,sword.fx.slot,hero.state,hero.velocity,world.menu]))

func input_key(code: int, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	root.push_input(event)

func tap(code: int) -> void:
	# 窗口切换触发原场景自动暂停，先用正常输入恢复测试。
	if world.menu=="pause":
		input_key(KEY_ESCAPE,true)
		input_key(KEY_ESCAPE,false)
	input_key(code,true)
	input_key(code,false)

func tick(axis: float,jump := false) -> void:
	clock += DT
	hero.advance(DT,axis,false,jump,true,clock,0.)

# 同一剑扫过近处和高处两只暮翼蝠。高处目标只与光刃重合，第三只在弧外。
func check_damage(slot: int, face: float) -> void:
	hero.reset()
	hero.position=Vector2(235,270)
	hero.face=face
	world.freeze=0.
	var targets:=[]
	for offset in [Vector2(94 if slot==1 else 81,-72),Vector2(43,-40),Vector2(103,-70)]:
		var foe=load("res://chapter/fauna.gd").new()
		world.world.add_child(foe)
		foe.spawn(hero.position.x+face*offset.x,false)
		foe.position.y=hero.position.y+offset.y
		foe.phase("down")
		world.fighters.append(foe)
		targets.append(foe)
	sword.queued=.15
	var contacts:=0
	for i in 65:
		var before:int=targets[0].hp
		world.play_tick(DT,0.,false,false,false)
		if targets[0].hp!=before:
			contacts+=1
			var flash:Dictionary=sword.fx.events.back()
			var box:=Rect2(targets[0].global_position-Vector2(21,19),Vector2(42,38))
			if slot<2:
				expect(flash.get("surface")=="flesh","暮翼蝠命中材质")
			expect(flash.kind=="hit-spark" and box.has_point(flash.pos) and world.freeze>0.,"剑弧命中位置和顿帧")
	var hp:=19 if slot==1 else 23
	expect(contacts==1 and targets[0].hp==hp,"仅剑弧擦到的目标正常扣血")
	expect(targets[1].hp==hp,"剑身、光刃重合只扣一次")
	expect(targets[2].hp==38,"弧外与散落粒子无伤害")
	for foe in targets:
		world.fighters.erase(foe)
		foe.queue_free()

func check_ground_targets() -> void:
	trial.selector.choose(1)
	hero.reset()
	hero.position=Vector2(235,270)
	hero.face=1.
	var sentinel=load("res://battle/sentinel.gd").new()
	world.world.add_child(sentinel)
	sentinel.spawn(322.)
	var creature=load("res://chapter/creature.gd").new()
	world.world.add_child(creature)
	creature.configure(15,326.)
	creature.state="aim"
	sword.queued=.15
	for i in 16:
		tick(0.)
	expect(sword.tip.x<77. and sentinel.contact(hero),"旧卫长剑外缘命中哨兵")
	expect(sword.fx.events.back().get("surface")=="metal","哨兵上身甲片")
	expect(not sentinel.contact(hero),"哨兵不会重复受击")
	expect(not creature.contact(hero),"溺魂虚化免伤")
	creature.state="idle"
	expect(creature.contact(hero),"解除虚化后剑弧命中")
	expect(sword.fx.events.back().get("surface")=="spirit","溺魂命中材质")
	for role in ["slime","crab","hound"]:
		creature.role=role
		var surface:String={"slime":"gel","crab":"shell","hound":"flesh"}[role]
		expect(sword.fx.surface_for(creature,creature.global_position)==surface,"生物材质 "+role)
	expect(sword.fx.surface_for(sentinel,sentinel.global_position-Vector2(0,18))=="bone","哨兵下肢骨屑")
	hero.reset()
	sword.queued=.15
	for i in 22:
		tick(0.)
	expect(not sword.active and not sword.fx.events.is_empty() and not sentinel.contact(hero),"余光无伤害")
	sentinel.queue_free()
	creature.queue_free()

func verify() -> void:
	trial = load("res://trial.tscn").instantiate()
	root.add_child(trial)
	await physics_frame
	world = trial.world
	world.set_physics_process(false)
	hero = world.hero
	sword = hero.sword
	var expected := ["lift","lift","lift","lift","lift","double-slash","scythe-reap"]
	var normal_height := 0.
	for slot in 7:
		world.menu = ""
		var supply = world.gear.quick
		tap(KEY_1+slot)
		expect(sword.fx.slot==slot and trial.selector.slot==slot,"切换")
		expect(world.gear.quick==supply,"数字键不消耗补给")
		expect(sword.fx.events.is_empty() and sword.trail.is_empty(),"切换清理")
		for face in [1.,-1.]:
			check_damage(slot,face)
			hero.reset()
			hero.position=Vector2(225,270)
			hero.face=face
			var kinds := {}
			var seen := {}
			for i in 130:
				if i in [0,14,38]:
					tap(KEY_J)
				world.play_tick(DT,0.,false,false,false)
				if sword.active:
					seen[sword.move] = true
					expect(is_equal_approx(snappedf(sword.point3.distance_to(sword.grip3),.01),43. if slot==1 else 37.),"判定长度")
				for e in sword.fx.events:
					kinds[e.kind]=true
				if i%4==0:
					await process_frame
			expect(seen.size()==3,"三剑")
			expect(sword.guard==(slot==1),"配装")
			expect(kinds.has("cross") and kinds.has("diagonal") and kinds.has("lift") and kinds.has(expected[slot]),"终结特效 "+str(kinds.keys()))
			for i in 33:
				tick(0.)
			expect(sword.fx.events.is_empty(),"特效消失")
			hero.reset()
			hero.position=Vector2(105 if face>0 else 340,270)
			hero.face=face
			for i in 28:
				tick(face)
			var airborne := false
			var peak := 270.
			for i in 140:
				tick(face,i==0)
				if not hero.ground:
					airborne = true
					peak = minf(peak,hero.position.y)
					expect(absf(hero.velocity.x*face-179.4)<.01,"跑跳速度一致")
				elif airborne:
					break
			expect(airborne and hero.ground,"落地")
			if normal_height==0.:
				normal_height=peak
			expect(is_equal_approx(peak,normal_height) and absf(peak-195.52)<.1,"原跳跃高度")
		print("试剑通过 ",slot+1,"  跳跃高度 ",270.-normal_height)
	hero.reset()
	hero.position=Vector2(120,270)
	for i in 25:
		tick(1.)
	for i in 40:
		if i==13:
			tap(KEY_J)
		tick(1.,i==0)
		expect(absf(hero.velocity.x-179.4)<.01,"空中出剑速度")
	for i in 42:
		tick(-1.)
	expect(hero.velocity.x<0,"空中转向")
	check_ground_targets()
	tap(KEY_3)
	trial.restart()
	expect(sword.fx.slot==2 and world.route.room==0,"重试保留选择")
	print("试剑检查 ",checks," 项，错误 ",errors)
	quit(int(errors>0))
