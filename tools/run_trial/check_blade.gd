extends SceneTree
## 直接加载导出包，覆盖联调场景、普通输入、按键缓存、左右轨迹与取消。
const DT := 1./120.
var t
var w
var h
var s
var errors := 0
var checks := 0
var clock := 0.

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		if errors < 12:
			push_error(msg+"  "+str([s.action,s.move,s.pose_key(),s.frame(),h.state,h.position,h.face]))
		errors += 1

func tick(count: int, axis := 0., jump := false) -> void:
	for i in count:
		clock += DT
		h.advance(DT,axis,false,jump and i==0,true,clock,0.)

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	event.physical_keycode = code
	w._input(event)

func clean(face := 1., guard := false) -> void:
	h.reset()
	s.equip(guard)
	h.position = Vector2(235,270)
	h.face = face

func run() -> void:
	t = load("res://trial.tscn").instantiate()
	root.add_child(t)
	await physics_frame
	w = t.world
	w.set_physics_process(false)
	h = w.hero
	s = h.sword
	clean()
	s.queued=.15
	tick(12)
	check(s.fx.events.size()==1 and s.fx.events[0].kind=="cross","挥空只显示剑弧")
	tick(8,1.)
	check(s.fx.events.is_empty(),"取消后剑弧退场")
	clean()
	for id in [0,4,6]:
		t.selector.choose(id)
		for move in ["cross","lift"]:
			s.begin_strike(move,0.,1.,false)
			tick(14)
			s.hit=true
			s.fx.contact()
			var fx_name := "hit-spark" if move=="cross" else ("parry" if id==4 else "crit-hit")
			check(s.fx.events.back().kind == fx_name,"命中反馈")
			var amount = s.fx.events.size()
			s.fx.contact()
			check(s.fx.events.size()==amount,"顿帧不重复闪光")
			clean()
	t.restart()
	t.selector.choose(0)
	check(w.menu == "" and w.route.room==0 and h.blade_trial, "场景初始化")
	key(KEY_J)
	w.play_tick(DT,0.,false,false,false)
	check(s.move=="cross" and s.entry=="pull_cross", "实机首次按键")
	for i in 95:
		w.play_tick(DT,0.,false,false,false)
	check(s.strike_id==1 and s.move=="","长按不连发")
	clean()
	for i in 108:
		if i in [0,7,14]:
			s.queued=.15
		tick(1)
	check(s.strike_id==3 and s.move=="","快速输入三次")
	clean()
	s.drawn=true
	s.start("cut")
	tick(75)
	check(not s.attacking(),"外部反击收势")
	for guard in [false,true]:
		for face in [1.,-1.]:
			for armed in [false,true]:
				clean(face,guard)
				s.drawn = armed
				var moves := []
				var hits := {}
				var prev := ""
				for i in 133:
					if i in [0,13,36]:
						s.queued = .15
					tick(1)
					if s.move != prev and s.move!="":
						moves.append(s.move)
					prev = s.move
					if s.active:
						check(s.tip.x*face>0,"刃尖朝向")
						check(s.tip.y<=0,"地面剑刃未穿地")
						check(absf(s.point3.distance_to(s.grip3)-(43. if guard else 37.))<.01,"握点长度")
						hits[s.move] = true
						check(not s.trail.is_empty(),"活动剑弧")
				check(moves==["cross","diagonal","lift"],"地面连招 "+str(moves))
				check(hits.size()==3 and s.strike_id==3,"三次命中窗口")
				check(h.position.x==235 and h.state=="idle","原地收势")
				tick(360)
				check(not s.drawn,"自动收剑")
				clean(face,guard)
				s.drawn = armed
				tick(60,face)
				s.queued=.15
				tick(16,face)
				check(s.move=="rush" and absf(h.velocity.x*face-179.4)<.01,"跑中挥剑")
				s.queued=.15
				tick(14,face)
				check(s.move=="diagonal" and h.velocity.x*face<179.4,"跑转踏步")
				tick(15,face)
				s.queued=.15
				tick(10,face)
				check(s.move=="lift","跑接上挑")
			clean(face,guard)
			h.low_input=true
			s.queued=.15
			tick(14)
			check(s.move=="duck" and s.active and absf(s.tip.y)<20,"低位横扫")
			tick(40)
			check(h.state=="crouch","低扫回蹲")
			clean(face,guard)
			s.queued=.15
			tick(15)
			s.queued=.15
			tick(14,-face)
			check(h.face==-face and s.move=="diagonal","反向续击")
			clean(face,guard)
			s.queued=.15
			tick(10)
			tick(1,face)
			check(not s.active and s.move=="" and h.velocity.x*face>0,"方向取消")
			clean(face,guard)
			s.queued=.15
			tick(12)
			tick(9,0,true)
			check(not s.active and not h.ground and s.move=="","跳跃取消")
			for speed in [-200.,0.,200.]:
				clean(face,guard)
				h.ground=false
				h.position.y=210.
				h.velocity.y=speed
				s.queued=.15
				tick(1)
				check(s.move==("rise" if speed<0 else ("level" if speed==0 else "fall")),"空中招式")
				tick(13)
				check(s.active,"空中判定")
				if speed>0:
					for i in 40:
						if h.ground: break
						tick(1)
					s.queued=.15
					tick(1)
					check(s.move=="diagonal","落地第二剑")
	clean()
	key(KEY_J)
	for i in 12:
		w.play_tick(DT,0.,false,false,false)
	key(KEY_K)
	w.play_tick(DT,0.,false,false,false)
	check(s.move=="" and not s.active and h.reaction=="retreat","后撤取消")
	t.restart()
	check(w.route.room==0 and w.menu=="" and s.move=="","重置")
	# 用联调版真实敌人的碰撞和受击逻辑验证，不在交付场景添加额外怪物。
	for face in [-1.,1.]:
		clean(face)
		var enemy = load("res://chapter/fauna.gd").new()
		w.world.add_child(enemy)
		enemy.spawn(h.position.x+face*45,false)
		enemy.home.y=229.
		enemy.position=enemy.home
		w.fighters.append(enemy)
		var hp: int = enemy.hp
		key(KEY_J)
		var paused := false
		for i in 30:
			w.play_tick(DT,0.,false,false,false)
			if w.freeze>0:
				paused=true
		check(enemy.hp<hp and enemy.hp>0 and paused,"真实命中与顿帧")
		w.fighters.erase(enemy)
		enemy.queue_free()
		t.restart()
	# 须给混音线程留出释放刚刚停止的命中采样的时间。
	await create_timer(.85).timeout
	print("单手剑验收检查 ",checks," 项，失败 ",errors)
	quit(int(errors>0))
