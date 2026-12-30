extends Node2D
## 界面使用屏幕坐标，文字不受三倍战斗网格和震屏影响。
const GOLD := Color("d8ac69")
const IVORY := Color("fff0d1")
const JADE := Color("86efbe")
const DARK := Color(.065,.037,.09,.91)
const GLYPHS := preload("res://battle/letters.png")
var metrics: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://battle/letters.json"))
var duel
var notices: Array = []
var numbers: Array = []
var remaining := 0.
var column := 0


func clear() -> void:
	notices.clear()
	remaining = 0.


func notice(title: String, detail := "") -> void:
	if notices.is_empty():
		remaining = 3. if detail != "" else 1.4
	notices.append([title,detail])


func number(p: Vector2, damage: int, player: bool) -> void:
	if duel.numbers:
		column = (column+1)%3
		p.x += (column-1)*19.
		numbers.append({"p":p,"time":.76,"text":str(damage),"player":player})


func tick(dt: float) -> void:
	for item in numbers:
		item.time -= dt
		item.p.y -= dt*32.*item.time
	if not numbers.is_empty() and numbers[0].time <= 0.:
		numbers.pop_front()
	if not notices.is_empty():
		remaining -= dt
		if remaining <= 0.:
			notices.pop_front()
			if not notices.is_empty():
				remaining = 3. if notices[0][1] != "" else 1.4
	queue_redraw()


func label(text: String, x: float, y: float, size := 26., ink := IVORY, centered := false) -> void:
	var ratio := size/36.
	if centered:
		for c in text:
			x -= metrics[c][1]*ratio*.5
	for c in text:
		var g: Array = metrics[c]
		var rect := Rect2(roundf(x),roundf(y),44.*ratio,48.*ratio)
		var uv := Rect2(int(g[0])%24*44,floori(g[0]/24.)*48,44,48)
		draw_texture_rect_region(GLYPHS,Rect2(rect.position+Vector2(2,2),rect.size),uv,Color(0.,0.,0.,ink.a*.88))
		draw_texture_rect_region(GLYPHS,rect,uv,ink)
		x += g[1]*ratio


func diamond(p: Vector2,r: float,c: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r*.8,p+Vector2.DOWN*r,p+Vector2.LEFT*r*.8]),c)


func panel(x: float,y: float,w: float,h: float) -> void:
	draw_rect(Rect2(x,y,w,h),DARK)
	draw_rect(Rect2(x+4,y+4,w-8,h-8),Color("855d40"),false,2.)
	for side in [x,x+w]:
		diamond(Vector2(side,y+h*.5),8.,GOLD)


func toggle(value: bool) -> String:
	return "开" if value else "关"


func _draw() -> void:
	var foe = duel.foe
	var scene = duel.scene
	var camera := Vector2(scene.camera,0.)
	panel(85,59,367,34)
	var n: float = duel.hp*3.47
	draw_rect(Rect2(95,68,n,16),Color("9e2036"))
	draw_rect(Rect2(95,68,n,5),Color("ed5661"))
	for i in 4:
		draw_line(Vector2(95+69*i,68),Vector2(95+69*i,84),Color("572034"),2.)
	diamond(Vector2(77,76),39.,GOLD)
	diamond(Vector2(77,76),34.,Color("2e1a27"))
	diamond(Vector2(77,76),22.,Color("c43b4b"))
	diamond(Vector2(77,72),11.,Color("ffbd83"))
	label(str(duel.hp)+" / 100",464,59,25.)
	label("旧卫长剑" if duel.hero.sword.guard else "旅人旧剑",102,104,24.,IVORY)
	if duel.soul:
		diamond(Vector2(232,120),10.,JADE)
		label("反击就绪" if duel.counter else "低姿反击",253,104,24.,JADE if duel.counter else Color("9ccaad"))
	label("暮色长桥  ·  桥头岗",1624,48,27.,IVORY)
	if scene.touch.visible:
		label("换剑        再战        暂停",1510,97,29.,GOLD)
	else:
		label(("演练模式" if duel.mode else "常规掉落")+"   P  暂停与设置",1570,92,23.,GOLD)
	if foe.hp > 0 and foe.since_hit < 3.:
		var p: Vector2 = (foe.position-camera)*3.-Vector2(76,294)
		draw_rect(Rect2(p,Vector2(152,14)),DARK)
		draw_rect(Rect2(p+Vector2(3,3),Vector2(146.*foe.hp/80.,8)),Color("d04442"))
		draw_rect(Rect2(p,Vector2(152,14)),GOLD,false,1.)
	for item in numbers:
		var p: Vector2 = (item.p-camera)*3.
		p.x = clampf(p.x,36.,1870.)
		var ink := Color("ff8475") if item.player else IVORY
		ink.a = smoothstep(0.,.23,item.time)
		label(item.text,p.x,p.y-29.,40.,ink,true)
	if duel.hp == 0 and duel.fallen > .75:
		panel(670,384,580,172)
		label("誓火熄灭",960,405,46.,GOLD,true)
		label("点击再战" if scene.touch.visible else "按 N 重新挑战",960,483,26.,IVORY,true)
	elif not notices.is_empty():
		var text: Array = notices[0]
		var big: bool = text[1] != ""
		panel(604,881,712,116 if big else 70)
		label(text[0],960,898,30.,JADE if "被动魂" in text[0] else GOLD,true)
		if big:
			label(text[1],960,948,24.,IVORY,true)
	if duel.hp > 0 and not scene.touch.visible and not scene.paused:
		var keys := "A D  移动     Shift  奔跑     空格  跳跃     S  蹲下     J  攻击     Q  换剑"
		if foe.hp == 0:
			keys = "靠近拾取装备     Q  换剑     S + J  蹲姿攻击     N  再战"
		label(keys,960,1010,24.,IVORY,true)
	if scene.paused:
		draw_rect(Rect2(0,0,1920,1080),Color(0.,0.,.03,.49))
		panel(570,183,780,704)
		label("桥头岗  ·  暂停",960,228,40.,GOLD,true)
		var rows := [["H   伤害数字",toggle(duel.numbers)],["M   音效",toggle(duel.sound)],
			["T   切换模式并重置","演练模式" if duel.mode else "常规掉落"]]
		if duel.mode:
			rows.append_array([["1   必掉被动魂",toggle(duel.force_soul)],["2   必掉旧卫长剑",toggle(duel.force_sword)]])
		for i in rows.size():
			label(rows[i][0],650,330+i*69,28.)
			label(rows[i][1],1164,330+i*69,28.,GOLD)
		label("R  清空进度并重置      P  继续",960,745,26.,IVORY,true)
		label("本次击杀  "+str(duel.kills),960,806,22.,GOLD,true)
