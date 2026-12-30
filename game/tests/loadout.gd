extends SceneTree
var n:=0
var errors:=0
func check(ok:bool,what:String) -> void:
	n+=1
	if not ok:
		push_error(what)
		errors+=1

func _initialize() -> void:
	var r=preload("res://chapter/routes.gd").new()
	var gear=preload("res://chapter/loadout.gd").new()
	gear.setup(r)
	r.acquire("旧卫长剑",12)
	check(gear.put(0,"旧卫长剑",true),"临时换剑")
	check(r.recent.is_empty(),"预览不改顺序")
	gear.end_trial(false)
	check(gear.current()[0]=="旅人旧剑","恢复")
	gear.switch()
	gear.put(0,"旧卫长剑")
	check(r.recent["武器"]==["旧卫长剑"],"记录实际装备")
	gear.switch()
	check(gear.current()[0]=="旅人旧剑","两套独立")
	r.acquire("听风耳坠",24,true)
	check(gear.put(6,"听风耳坠") and not gear.put(7,"听风耳坠"),"单件不可复用")
	r.acquire("听风耳坠",24,true)
	check(gear.put(7,"听风耳坠"),"双饰品")
	check(not r.acquire("听风耳坠",24,true) and r.stats.gold==24,"自动折现")
	r.stats.gold=70
	check(gear.buy(2) and gear.buy(3) and not gear.buy(1),"商店")
	r.bag["背水之誓"]=1
	gear.auto_soul("背水之誓")
	gear.quick=2
	gear.consume(true)
	gear.tick(.49)
	gear.cancel_use()
	check(r.stats.hp==100 and r.bag["绝命毒药"]==1,"受击中断")
	gear.consume(true)
	gear.tick(.51)
	check(r.stats.hp==1 and gear.damage(100)==200,"一血")
	gear.quick=3
	gear.consume(false)
	check(gear.damage(100)==240,"力量叠加")
	gear.tick(61)
	check(gear.damage(100)==200,"增益过期")
	gear.quick=0
	gear.consume(false)
	check(r.stats.hp==31 and gear.damage(100)<200,"回血")
	r.flags["井底遗物"]=true
	r.room=4
	r.rest()
	check(gear.max_mp()==55 and r.stats.mp==55,"永久魔力")
	print("配装与消耗品检查 ",n," 项，错误 ",errors)
	quit(errors)
