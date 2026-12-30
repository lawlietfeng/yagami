extends RefCounted
## 编号沿用分区图顺序。每条边仅记一次，反向通行使用同一把锁。
const AREAS = ["暮色长桥","沉钟门庭","潮痕井底","幽蓝水道","溺月祭坛","渊底圣堂"]
const STARTS = [0,4,9,14,23,27,30]
const ROOMS = [
	"西岸长桥","吊桥塔","桥头岗","鸦巢",
	"烛火厅","沉钟大厅","列柱廊","断钟绳","落水井",
	"悬梯","沉井","引水隧道","井工棚","废暗沟",
	"引水渠","西竖井","旧闸桥","水车井","东水门","水车栈道","绞盘室","牢狱遗址","沉箱暗窟",
	"候潮室","倒影池","喷泉井","水下回廊","无声门","洗礼堂","沉渊殿"]
const ALTARS = [4,12,23,28]
const EDGES = [
	[0,1],[1,2,"吊桥"],[1,3,"潮汐之印"],[2,4],
	[4,5],[5,6],[5,7,"潮汐之印"],[5,8],[8,9,"格栅"],
	[9,10],[10,11,"滑铲"],[10,12],[10,13,"滑铲"],[11,14],
	[14,15],[15,16,"绞盘"],[16,17,"绞盘"],[17,18],[15,19],[19,20],
	[20,17,"绞盘"],[16,21,"里世界落闸"],[19,22,"沉箱"],[18,23],
	[23,24],[24,25,"潮汐之印"],[24,26,"月盘"],[26,27],[27,28],[28,29]]
const SWITCHES = {1:"吊桥",8:"格栅",19:"沉箱",20:"绞盘",24:"月盘"}
const REWARDS = {6:"后撤",10:"滑铲",29:"潮汐之印"}
const FILE_VERSION = 1
var room := 0
var altar := 0
var visited := [0]
var flags := {}
var stats := {"hp":100,"mp":50,"gold":0,"level":1,"xp":0}
var bag := {}
var recent := {}
var misses := {}
var remnant := {}
var location := Vector2.ZERO
var slot := 1
var prefix := "user://tide_"

func area(id: int) -> int:
	for i in AREAS.size():
		if id < STARTS[i+1]:
			return i
	return -1

func exits(id: int) -> Dictionary:
	var result := {}
	for edge in EDGES:
		if id == edge[0] or id == edge[1]:
			var other: int = edge[0]+edge[1]-id
			result[other] = edge[2] if edge.size()>2 and not flags.has(edge[2]) else ""
	return result

func travel(to: int) -> bool:
	if exits(room).get(to,"禁止") != "":
		return false
	room = to
	if not visited.has(room):
		visited.append(room)
	location = Vector2.ZERO
	return true

func rest() -> bool:
	if not ALTARS.has(room):
		return false
	altar = room
	stats.hp = 100 + 5*(stats.level-1)
	stats.mp = 50 + 2*(stats.level-1) + (5 if flags.has("井底遗物") else 0) + (5 if flags.has("商人遗物") else 0)
	return true

func die() -> void:
	var lost := floori(stats.gold*.2)
	remnant = {"room":28 if room == 29 else room,"gold":lost,"position":location}
	stats.gold -= lost
	room = altar
	location = Vector2.ZERO
	stats.hp = 100 + 5*(stats.level-1)
	stats.mp = 50 + 2*(stats.level-1) + (5 if flags.has("井底遗物") else 0) + (5 if flags.has("商人遗物") else 0)

func recover() -> bool:
	if remnant.get("room",-1) != room:
		return false
	stats.gold += remnant.gold
	remnant.clear()
	return true

func acquire(item: String, price: int, accessory := false) -> bool:
	var count: int = bag.get(item,0)
	if count >= (2 if accessory else 1):
		stats.gold += price
		return false
	bag[item] = count+1
	return true

func equip(category: String, item: String) -> bool:
	if not bag.has(item):
		return false
	var items: Array = recent.get(category,[])
	items.erase(item)
	items.push_front(item)
	if items.size()>6:
		items.pop_back()
	recent[category] = items
	return true

func drop(enemy: String, soul: bool, roll: float, luck := 0.) -> bool:
	var key := enemy+("/魂" if soul else "/装备")
	var mirror := enemy == "残魂"
	var chance := (.1 if soul else .05)*(2 if mirror else 1)
	var limit := (8 if soul else 15) if mirror else (12 if soul else 20)
	var hit: bool = roll < chance+luck or misses.get(key,0)+1 >= limit
	misses[key] = 0 if hit else misses.get(key,0)+1
	return hit

func snapshot() -> Dictionary:
	return {"version":FILE_VERSION,"room":room,"visited":visited,"altar":altar,"location":location,
		"flags":flags,"stats":stats,"bag":bag,"recent":recent,"misses":misses,"remnant":remnant}

func save_game() -> bool:
	if slot not in [1,2,3]:
		return false
	var path := prefix+str(slot)
	var file := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file:
		return false
	file.store_var(snapshot())
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	if not ok:
		return false
	if FileAccess.file_exists(path) and DirAccess.rename_absolute(path,path+".bak") != OK:
		return false
	return DirAccess.rename_absolute(path+".tmp",path) == OK

func load_game() -> bool:
	if slot not in [1,2,3]:
		return false
	for suffix in ["",".bak"]:
		var file := FileAccess.open(prefix+str(slot)+suffix,FileAccess.READ)
		if not file or file.get_length()<4:
			continue
		var state = file.get_var(false)
		if not state is Dictionary or state.get("version") != FILE_VERSION:
			continue
		var valid := true
		for key in snapshot():
			if typeof(state.get(key)) != typeof(snapshot()[key]):
				valid = false
		if not valid or state.room < 0 or state.room >= ROOMS.size() or not state.visited.has(state.room):
			continue
		if not state.stats.has_all(stats.keys()) or state.altar not in ALTARS+[0]:
			continue
		for key in snapshot():
			if key != "version":
				set(key,state[key])
		return true
	return false
