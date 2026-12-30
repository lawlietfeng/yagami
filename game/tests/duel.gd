extends SceneTree
## 桥头岗实机控制器回归。以 120 Hz 推进，固定种子便于复查。
var demo
var d
var h
var e
var errors := 0
var checks := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error(detail)


func step(n: int, axis := 0., low := false, jump := false, attack := false) -> void:
	for i in n:
		h.low_input = low
		if attack and i == 0:
			h.sword.queued = .15
		demo.step(1./120.,axis,true,jump and i == 0,jump)


func setup(side: float, gap: float) -> void:
	demo.reset()
	h.position.x = 460.-side*gap
	h.face = side
	e.spawn(460.,-side)
	e.rng.seed = 93
	d.rng.seed = 36
	d.sound = false


func run() -> void:
	demo = load("res://main.tscn").instantiate()
	demo.testing = true
	root.add_child(demo)
	current_scene = demo
	demo.start_duel()
	d = demo.duel
	h = demo.hero
	e = d.foe
	d.sound = false
	await physics_frame
	await physics_frame
	step(2400)
	check(d.hp == 100 and not e.aware,"出生等待应安全")
	for side in [-1.,1.]:
		setup(side,48.)
		step(100,side)
		check((e.position.x-h.position.x)*side >= 18.99,"水平阻挡")
		setup(side,46.)
		step(110,side,false,true)
		check((h.position.x-e.position.x)*side>19.,"单跳绕背")
		step(420)
		check(e.face == side and d.hp < 100,"绕背后应转身追击")
		setup(side,38.)
		e.face = side
		e.aware = true
		step(40)
		check(e.face == -side and e.state == "slash","背向玩家时应只转身一次再攻击")
		step(120)
		check(d.hp == 82,"转身后的横扫应命中")
		setup(side,43.)
		e.change("slash")
		step(130,0.,true)
		check(d.hp == 100 and e.avoided,"蹲避横扫")
		check(not d.counter,"未获取魂时禁止增益")
		setup(side,43.)
		d.soul = true
		e.change("slash")
		step(130,0.,true)
		check(d.counter,"低姿反击未激活")
		step(35,0.,false,false,true)
		check(not d.counter and e.state == "hurt" and e.hp == 65,"低姿反击应打断并消耗")
		setup(side,43.)
		e.change("stab")
		step(120,0.,true)
		check(d.hp == 75,"低刺应命中蹲姿且只结算一次")
		setup(side,43.)
		e.change("stab")
		step(45)
		step(91,0.,false,true)
		check(d.hp == 100,"单跳躲避低刺")
		setup(side,43.)
		e.change("slash")
		step(125)
		check(d.hp == 82,"横扫伤害")
		setup(side,37.)
		e.change("alert")
		step(42,0.,false,false,true)
		step(36,0.,false,false,true)
		step(63,0.,false,false,true)
		print("三连 ",side," ",e.hp," ",e.state," ",d.hp)
		check(e.hp == 22 and e.state == "hurt","三连应破韧")
		for i in 10:
			if e.hp == 0:
				break
			step(38,side if (e.position.x-h.position.x)*side > 47. else 0.,false,false,true)
		check(e.hp == 0 and d.kills == 1,"击杀")
		step(200)
		check(d.soul and not d.owned and d.loot,"自动吸魂，装备留在地面")
		step(89,side)
		check(d.owned and not d.loot,"靠近自动拾取")
		d.command(KEY_Q)
		check(h.sword.guard,"换装旧卫长剑")
		d.command(KEY_N)
		check(d.soul and d.owned and h.sword.guard and e.hp == 80,"再战保留奖励")
		h.face = side
		h.position.x = 460.-side*72.
		e.spawn(460.,-side)
		step(41,0.,true,false,true)
		check(e.hp == 66,"低刺延伸距离")
		check(is_equal_approx(e.poise,1.75),"低刺削韧应为 1.25")
		setup(side,37.)
		d.command(KEY_Q)
		e.change("alert")
		step(17,0.,false,false,true)
		check(h.sword.frame() == 7 and e.hp == 61 and is_equal_approx(e.poise,1.75),"旧卫首击速度与伤害")
		step(28)
		step(41,0.,false,false,true)
		check(e.hp == 39 and is_equal_approx(e.poise,.5),"旧卫下压斩")
		step(68,0.,false,false,true)
		check(e.hp == 9 and e.state == "hurt","旧卫横斩与破韧")
		d.command(KEY_Q)
		step(90)
		check(not h.sword.guard,"切回旅人旧剑")
		setup(side,72.)
		step(41,0.,true,false,true)
		check(e.hp == 80,"旅人旧剑不能命中远处")
		setup(side,34.)
		step(2400)
		check(d.hp == 0 and d.fallen > 0.,"死亡")
		d.command(KEY_N)
		check(d.hp == 100 and h.rotation == 0. and e.hp == 80,"复活")
	setup(1.,37.)
	e.take_hit(80,3,1.)
	d.command(KEY_N)
	check(d.soul and not d.owned and d.loot,"快速再战仍结算奖励")
	step(102,1.)
	step(98,1.,false,true)
	step(24,-1.)
	check(d.owned,"再战后可捡回留在桥面的剑")
	d.command(KEY_T)
	check(not d.mode and not d.owned and not h.sword.guard,"模式切换重置")
	d.command(KEY_Q)
	check(not h.sword.guard,"常规模式未获得时不能换剑")
	d.soul_misses = 11
	d.sword_misses = 19
	e.take_hit(80,3,1.)
	step(200)
	check(d.soul and d.loot,"保底")
	d.command(KEY_H)
	check(not d.numbers,"关闭数字")
	demo.reset()
	check(not d.soul and not d.loot and not d.owned and d.kills == 0,"重置")
	print("桥头岗检查 ",checks," 项，错误 ",errors)
	demo.queue_free()
	await process_frame
	quit(1 if errors else 0)
