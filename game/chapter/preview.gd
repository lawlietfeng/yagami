extends RefCounted
## 区域归档使用独立进度。测试配装不写入三个普通存档。
static func start(game,area:int) -> void:
	if area<0 or area>=6:
		return
	var r=game.route
	r.prefix="user://preview_%d_"%area
	game.save_prefix=r.prefix
	game.menu=""
	r.flags["开场"]=true
	r.room=r.STARTS[area]
	r.visited=[r.room]
	r.altar=[0,4,12,12,23,28][area]
	if r.altar not in r.visited:
		r.visited.append(r.altar)
	r.stats.gold=180
	for key in ["吊桥","格栅","滑铲","绞盘","月盘"].slice(0,area):
		r.flags[key]=true
	if area>=2:
		r.flags["后撤"]=true
	for name in game.gear.CATALOG:
		if name in ["沉潮长枪","昨日之影","未竟之愿"]:
			continue
		r.bag[name]=3 if game.gear.CATALOG[name][0]=="消耗品" else 1
	r.bag["无名戒指"]=2
	r.flags["配装"][1][0]=["悬丝鞭刃","赤爪双匕","旧卫长剑","梭吻长枪","悬丝鞭刃","梭吻长枪"][area]
	game.gear.current()[8]="暮翼突袭"
	game.gear.current()[10]="低姿反击"
	game.hero.reset()
	game.hero.position=Vector2(130,270)
	game.build_room()
	game.note("独立试玩   ·   "+r.AREAS[area]+"     Tab 试装     Q 切换")
