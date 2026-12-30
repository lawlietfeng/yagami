extends SceneTree
const Route = preload("res://chapter/routes.gd")
var count := 0
var failed := 0

func check(condition: bool, what: String) -> void:
	count += 1
	if not condition:
		failed += 1
		push_error(what)

func reachable(r) -> Array:
	var reached := [0]
	var i := 0
	while i < reached.size():
		var links = r.exits(reached[i])
		for k in links:
			if links[k] == "" and not reached.has(k):
				reached.append(k)
		i += 1
	return reached

func _initialize() -> void:
	var r = Route.new()
	r.prefix = "user://test_tide_"+str(Time.get_ticks_usec())+"_"
	check(reachable(r)==[0,1],"吊桥未开")
	for key in ["吊桥","格栅","绞盘","月盘","沉箱"]:
		r.flags[key]=true
	check(11 not in reachable(r),"低洞不可跳过")
	r.flags["滑铲"]=true
	check(29 in reachable(r) and 3 not in reachable(r),"单跳到圣堂")
	r.flags["潮汐之印"]=true
	check(reachable(r).size()==29 and 21 not in reachable(r),"回访与里世界")
	r.flags["里世界落闸"]=true
	check(reachable(r).size()==30,"完整拓扑")
	for id in 30:
		for other in r.exits(id):
			check(r.exits(other).has(id),"反向通路")
	for to in [1,2,4,5,8,9,10,12]:
		check(r.travel(to),"合法通行")
	check(r.rest() and not r.travel(29),"祭坛与越界")
	r.stats.gold = 103
	r.travel(10)
	r.die()
	check(r.stats.gold==83 and r.room==12 and not r.recover(),"残魂遗失")
	r.travel(10)
	check(r.recover() and r.stats.gold==103 and not r.recover(),"回收一次")
	for enemy in ["残魂","哨兵"]:
		for soul in [true,false]:
			var cap := (8 if soul else 15) if enemy=="残魂" else (12 if soul else 20)
			for i in cap:
				check(r.drop(enemy,soul,.99)==(i==cap-1),"独立保底")
	for i in 8:
		r.acquire(str(i),2)
		r.equip("剑",str(i))
	check(r.recent["剑"]==["7","6","5","4","3","2"],"最近六件")
	check(r.acquire("戒",8,true) and r.acquire("戒",8,true) and not r.acquire("戒",8,true) and r.stats.gold==111,"双饰品")
	for slot in [1,2,3]:
		r.slot=slot
		r.stats.hp=slot
		check(r.save_game(),"写入")
		r.stats.hp=50
		check(r.save_game(),"轮换")
		var f=FileAccess.open(r.prefix+str(slot),FileAccess.WRITE)
		f.close()
	for slot in [1,2,3]:
		r.slot=slot
		check(r.load_game() and r.stats.hp==slot,"备份恢复")
		for suffix in ["",".bak"]:
			DirAccess.remove_absolute(r.prefix+str(slot)+suffix)
	print("路线与存档检查 ",count," 项，失败 ",failed)
	quit(failed)
