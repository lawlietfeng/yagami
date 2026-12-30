extends Node2D

const GOLD=Color("e1b978")
const PAPER=Color("fff2d9")
const DIM=Color("b1afc8")
const INK=Color("0b0b1af0")
const FONT=preload("res://chapter/latin.otf")
const ZH=preload("res://chapter/chinese-simplified.otf")
var game
var profiles:=[]
var font=FontVariation.new()

func _ready() -> void:
	font.base_font=FONT
	font.fallbacks=[ZH]

func label(x:float,y:float,text:String,size:int,c:Color=PAPER,center:=true) -> void:
	var p:=Vector2(x,y)
	if center:
		p.x-=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5
	draw_string(font,p+Vector2(1,3),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("060512ca"))
	draw_string(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func refresh_profiles() -> void:
	profiles.clear()
	for i in 3:
		var record=preload("res://chapter/routes.gd").new()
		record.slot=i+1
		record.prefix=game.save_prefix
		if record.load_game():
			var secs:int=int(record.flags.get("游玩秒数",0))
			var weapon:String=record.flags.get("配装",[["旅人旧剑"]])[record.flags.get("当前",0)][0]
			var kit:int=game.gear.CATALOG[weapon][1] if weapon in game.gear.CATALOG else 0
			profiles.append([record.ROOMS[record.room],"Lv.%d   ·   %d%%   ·   %02d:%02d"%[record.stats.level,int(100.*record.visited.size()/30.),secs/3600,secs%3600/60],kit])
		else:
			profiles.append([])

func divider(x:float,y:float,w:float) -> void:
	for side in [-1,1]:
		draw_line(Vector2(x+16*side,y),Vector2(x+w*side,y),Color("aa814f"),2)
	draw_colored_polygon(PackedVector2Array([Vector2(x,y-10),Vector2(x+6,y),Vector2(x,y+10),Vector2(x-6,y)]),GOLD)

func _draw() -> void:
	var r=game.route
	var id:int=r.room
	if game.menu=="choice":
		game.quest.draw(self)
		return
	if game.menu=="loading":
		draw_rect(Rect2(0,0,1920,1080),INK)
		label(960,486,"沉 钟 门 庭",52,GOLD)
		divider(960,552,330)
		var mb:float=game.stream.get_downloaded_bytes()/1048576.
		label(960,648,"下载中断，按任意键重试" if game.stream.failed else "载入城堡    %.1f MB"%mb,29,DIM)
		return
	if game.menu=="supplies":
		draw_rect(Rect2(520,170,880,740),INK)
		label(960,274,"随 身 补 给",40,GOLD)
		for j in 4:
			var food:String=game.gear.quick_slots[j]
			var y:=381+86*j
			icon(game.gear.CATALOG[food][1],Vector2(699,y-46),62)
			label(940,y,("‹  "+food+"  ›") if j==game.gear.quick else food,30,GOLD if j==game.gear.quick else DIM)
			label(1200,y,"× %d"%r.bag.get(food,0),28)
		label(960,772,game.gear.CATALOG[game.gear.quick_slots[game.gear.quick]][2],25)
		label(960,851,"上下选栏    左右配置    Enter 使用    C 返回",23,DIM)
		return
	if game.menu=="warp":
		draw_rect(Rect2(0,0,1920,1080),INK)
		label(960,241,"潮 汐 之 门",54,GOLD)
		divider(960,333,364)
		for i in game.ambience.sites.size():
			var site:int=game.ambience.sites[i]
			label(960,445+i*81,r.AREAS[r.area(site)]+"    ·    "+r.ROOMS[site],34,GOLD if i==game.ambience.warp else DIM)
		label(960,963,"↑ ↓ 选择    Enter 传送    Esc 退出",26,DIM)
		return
	if game.menu in ["map","codex"]:
		game.atlas.draw(self)
		return
	if game.menu in ["settings","bind","layout"]:
		game.controls.draw(self)
		return
	if game.menu in ["cinema","dialogue"]:
		game.story.draw(self)
		return
	if game.menu=="mirror":
		draw_rect(Rect2(0,0,1920,1080),INK)
		label(960,330,"昨 日 之 镜",62,GOLD)
		divider(960,422,274)
		label(960,533,"空格    挑战镜中残魂",34)
		if r.flags.has("潮汐之印"):
			label(960,640,"B    重战沉渊守卫",34)
			if r.flags.has("最快重战"):
				label(960,738,"最快 %.2f 秒    %s"%[r.flags["最快重战"],"无伤" if r.flags.has("无伤守卫") else ""],28,GOLD)
		label(960,900,"Esc    离开",23,DIM)
		return
	if game.menu=="journal":
		draw_rect(Rect2(0,0,1920,1080),INK)
		label(960,110,"旅 人 手 记",46,GOLD)
		divider(960,169,375)
		var entries:Array=r.flags["手记"]
		for j in mini(5,entries.size()-game.selected):
			var record:Array=entries[game.selected+j]
			label(282,266+j*134,record[0],29,GOLD,false)
			label(282,322+j*134,record[1],25,PAPER,false)
		label(960,996,"↑ ↓ 翻阅     H 返回",25,DIM)
		return
	if game.menu=="title":
		draw_rect(Rect2(0,0,1920,1080),Color("0c091951"))
		draw_rect(Rect2(0,0,1920,120),Color("0b0915bc"))
		draw_rect(Rect2(0,730,1920,350),Color("0b0915e1"))
		label(960,78,"T H E    V O W    O F    D U S K",23,GOLD)
		label(960,365,"暮 钟 之 誓",106)
		divider(960,419,290)
		label(960,489,"第一章    潮 汐 之 印",34,GOLD)
		for i in 3:
			var x:=532+i*428
			var active:bool=i==game.choice
			var existing:bool=i<profiles.size() and not profiles[i].is_empty()
			draw_rect(Rect2(x-188,785,376,117),Color("302338") if active else Color("13121d"))
			draw_rect(Rect2(x-188,785,376,117),GOLD if active else Color("594654"),false,2)
			if existing:
				icon(profiles[i][2],Vector2(x-157,817),60)
				label(x+34,834,profiles[i][0],29,GOLD if active else PAPER)
				label(x+34,874,profiles[i][1],20,DIM)
			else:
				label(x,829,"0%d   /   存 档"%(i+1),21,GOLD if active else DIM)
				label(x,877,"启程",29)
		label(960,989,"方向键选择      空格确认      ·      第一章试玩",24,DIM)
		return
	if game.menu in ["gear","shop"]:
		inventory()
		return
	if game.menu!="":
		draw_rect(Rect2(0,0,1920,1080),INK)
		label(960,145,"旅 途 暂 停",54)
		divider(960,195,407)
		label(960,313,r.AREAS[r.area(id)]+"    /    "+r.ROOMS[id],35,GOLD)
		label(960,391,"等级 %d       生命 %d       魔力 %d       金币 %d"%[r.stats.level,r.stats.hp,r.stats.mp,r.stats.gold],30)
		label(960,530,"A / D   移动       Shift   奔跑       空格   跳跃       J   出剑",28)
		label(960,609,"E   交互       M   探索记录       H   手记       G   图鉴       Tab   配装",28)
		label(960,687,"C   补给       K   后撤       S + 空格   滑铲       空中空格   踏水",28)
		label(960,778,"T   保存并返回标题       N   伤害数字 "+("开" if r.flags.get("显示伤害",true) else "关"),28,GOLD)
		label(960,868,"Enter   画质与操作设置",28,GOLD)
		label(960,966,"手柄方向键     ↑ 地图   ↓ 补给   ← 手记   → 图鉴" if game.controls.pad_active else "Esc   返回",26,DIM)
		return
	if game.controls.touch_enabled:
		var controls=game.controls
		var buttons=controls.button_points()
		for key in buttons:
			var p:Vector2=controls.point(key)
			var a:float=[.35,.60,.85][controls.prefs[8]]
			draw_circle(p,controls.radius(),Color(.08,.05,.13,a))
			draw_arc(p,controls.radius(),0,TAU,56,Color(GOLD,a),2.)
			label(p.x,p.y+10,buttons[key][2],27,PAPER)
	if game.in_battle or r.stats.hp<game.gear.max_hp() or r.stats.mp<game.gear.max_mp() or game.transition_time>0 or game.controls.prefs[4]==1:
		for i in 2:
			var maximum:int=game.gear.max_hp() if i==0 else game.gear.max_mp()
			var amount:int=r.stats.hp if i==0 else r.stats.mp
			var w:=345 if i==0 else 248
			var y:=55+i*32
			draw_rect(Rect2(68,y,w,21),INK)
			draw_rect(Rect2(68,y,w,21),GOLD,false,2)
			draw_rect(Rect2(72,y+4,(w-8)*amount/float(maximum),13),Color("a53041") if i==0 else Color("305898"))
	if game.in_battle or game.controls.prefs[4]==1:
		for slot in [8,9]:
			var equipped:String=game.gear.current()[slot]
			if equipped!="":
				icon(game.gear.CATALOG[equipped][1],Vector2(68+(slot-8)*60,122),49)
		var selected:String=game.gear.quick_slots[game.gear.quick]
		var y:float=750. if game.controls.touch_enabled else 920.
		icon(game.gear.CATALOG[selected][1],Vector2(68,y),65)
		label(157,y+47,"× %d"%r.bag.get(selected,0),25,GOLD,false)
	if game.transition_time>0:
		draw_rect(Rect2(680,58,560,106),Color("09071598"))
		label(960,116,r.AREAS[r.area(id)]+"    ·    "+r.ROOMS[id],34,GOLD)
		divider(960,144,185)
	for entry in game.powers.numbers:
		var at:Vector2=(game.field.canvas_transform*entry[0])*3
		label(at.x,maxf(45.,at.y),str(entry[1]),33,Color("ff967b") if entry[3] else PAPER)
	var bottom:=211
	for key in ["力量","铁壁","破甲","幸运"]:
		if r.flags[key]>0:
			label(145,bottom,key+"  %d 秒"%ceili(r.flags[key]),24,GOLD)
			bottom+=38
	if game.gear.using!="":
		draw_rect(Rect2(861,810,198,10),INK)
		draw_rect(Rect2(862,811,196*(1-game.gear.use_time*2),8),GOLD)
	if id==29 and game.fighters.size() and "boss" in game.fighters[0]:
		var boss=game.fighters[0]
		if boss.hp>0:
			label(960,835 if game.controls.touch_enabled else 894,"沉 渊 守 卫",34,GOLD)
			var bx:=784 if game.controls.touch_enabled else 392
			var by:=857 if game.controls.touch_enabled else 923
			var bw:=352 if game.controls.touch_enabled else 1136
			draw_rect(Rect2(bx,by,bw,30),INK)
			draw_rect(Rect2(bx+4,by+4,(bw-8.)*boss.hp/boss.maximum,22),Color("a6323c"))
			draw_rect(Rect2(bx,by,bw,30),GOLD,false,2)
			return
	var x:float=game.hero.position.x
	var hint:String=game.message if game.remaining>0 else ""
	if hint=="":
		if id==13 and absf(x-550)<90 and not r.flags.has("井底遗物"):
			hint="E    取走遗物"
		elif game.events.close_to():
			hint="E   阅读遗迹"
		elif id in game.ambience.GATES and absf(x-1024)<68 and not game.in_battle:
			hint="E   潮汐之门"
		elif id==22 and absf(x-550)<104 and not game.mirror_trial:
			hint="E   昨日之镜"
		elif id in [4,12,23] and absf(x-695)<82:
			hint="E   交谈与补给"
		elif id in r.ALTARS and absf(x-380)<85:
			hint="E   在祭坛休息"
		elif id in r.SWITCHES and not r.flags.has(r.SWITCHES[id]) and absf(x-558)<72:
			hint="J   斩断缆绳" if id==1 else "E   "+r.SWITCHES[id]
		elif game.terrain.branch()>=0:
			hint="E   探索支路"
		elif id==0 and x<315:
			hint="左侧推远奔跑，按住右侧跳跃" if game.controls.touch_enabled else ("左摇杆奔跑    A 跳跃    B 攻击" if game.controls.pad_active else "A / D   移动      Shift   奔跑      按住空格跃过断桥")
		elif id==29 and r.flags.has("潮汐之印"):
			hint="潮汐之印已苏醒   ·   返回喷泉井"
	if game.events.glint>0.:
		draw_rect(Rect2(265,219,1390,76),Color("0b0a1ace"))
		label(960,269,game.events.text,27,GOLD)
	if hint!="":
		draw_rect(Rect2(534,923,852,75),Color("0c091bbf"))
		label(960,973,hint,mini(28,int(820./maxi(1,hint.length()))))

const Extra=preload("res://chapter/items.png")
const Icons=preload("res://chapter/icons.png")

func icon(index:int,at:Vector2,size:int) -> void:
	draw_texture_rect_region(Extra if index>=16 else Icons,Rect2(at,Vector2(size,size)),Rect2(index%4*96,floori((index%16)/4.)*96,96,96))

func inventory() -> void:
	var r=game.route
	var gear=game.gear
	var shop:bool=game.menu=="shop"
	var products:Array=gear.RARE if game.story.visitor else gear.SUPPLIES
	var prices:Array=gear.RARE_PRICE if game.story.visitor else gear.PRICE
	draw_rect(Rect2(0,0,1920,1080),Color("090917e9"))
	label(164,130,("流浪商人" if game.story.visitor else "烛火厅   /   旅途补给") if shop else "行 装    /    配装  0%d"%(r.flags["当前"]+1),45,GOLD,false)
	label(1710,126,"%d   金币"%r.stats.gold,30)
	draw_line(Vector2(160,168),Vector2(1760,168),Color("957048"))
	for i in (4 if shop else gear.SLOTS.size()):
		var y:int=220+i*(128 if shop else 55)
		var item:String=products[i] if shop else gear.current()[i]
		var active:bool=i==game.selected
		if active:
			draw_rect(Rect2(152,y-37,652,53),Color("493548"))
			draw_rect(Rect2(152,y-37,5,53),GOLD)
		if item!="":
			icon(gear.CATALOG[item][1],Vector2(370,y-32),43)
		label(182,y,("%d 金币"%prices[i]) if shop else gear.SLOTS[i],25,GOLD if active else DIM,false)
		label(436,y,item if item!="" else "—",26,PAPER if active else DIM,false)
	var items:Array=products if shop else gear.options(game.selected)
	var choice:String=items[game.selected if shop else game.option]
	if choice!="":
		var info:Array=gear.CATALOG[choice]
		icon(info[1],Vector2(1170,290),196)
		label(1268,564,choice,45)
		divider(1268,611,247)
		label(1268,685,info[2],25,DIM)
		label(1268,757,"持有   × "+str(r.bag.get(choice,0)),26,GOLD)
	else:
		label(1268,526,"卸 下",38,DIM)
	if not shop:
		if game.bonds.live.size():
			label(1268,805,"  ·  ".join(game.bonds.live),22,GOLD)
		label(1268,851,"‹     %d   /   %d     ›"%[game.option+1,items.size()],29,GOLD)
	if not shop and game.selected==0:
		var current:String=gear.current()[0]
		var values={"旅人旧剑":[15,100],"旧卫长剑":[19,90],"梭吻长枪":[18,87],"沉潮长枪":[18,82],"赤爪双匕":[11,145],"悬丝鞭刃":[14,85]}
		if current in values and choice in values:
			label(1268,938,"首击 %d → %d      攻速 %d%% → %d%%"%[values[current][0],values[choice][0],values[current][1],values[choice][1]],23,DIM)
	elif game.remaining>0:
		label(1268,924,game.message,25,PAPER)
	label(960,1006,"↑ ↓ 选择     Enter 购买     Esc 离开" if shop else "↑ ↓ 栏位     ← → 物品     Enter 装备     R 试用     Esc 返回",25,GOLD)
