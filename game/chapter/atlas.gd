extends RefCounted
## 区域坐标以分区设计图每格一屏为单位。只对已经踏入过的房间绘制实心轮廓。
const SHAPES=["1431","4322","6411","4112","0421","2224","4231","2012","3612","3013","2323","4331","0521","2611","0321","2213","3321","5213","6311","2531","5511","3013","1621","0321","2322","3013","4431","0421","2322","4223"]
const SECRET=[3,7,13,21,22]
const NAMES=["暮翼蝠","吊索蛛","枯骨哨兵","残号传令兵","铁颚猎犬","逐影卫士","泡沫软泥","潜井猎卫","蓝脊电鳗","披发溺魂","瓮壳寄蟹","梭吻跃鱼","沉渊守卫","残魂"]
const TIPS=["收拢双翼时已锁定落点，避开俯冲，等它撞地。","悬丝绷直时沿弧线扫落。剑锋可切断蛛丝。","红缨压低时下蹲，身体压低时跃起。","贴地音浪会向前扩散，吹号后可近身。","前爪刨地后低扑，再折返高扑。","向后让出一步，随后迅速扑回。","鼓起气泡后跃起，落地摊开时最脆弱。","贴地伸腿的瞬间，跳起让过刀锋。","脊背逐节亮起，放电时跳过水面。","留意水印。长发隐入石壁后会从背后出现。","瓮壳能卸去力道，翻倒后再出手。","气泡标记跃起的位置，落地后难以拔出尖吻。","横枪时跃起，退到石柱前诱它冲锋。","它记得你倒下时的武器。"]
var page:=0
var game
func box(id:int) -> Rect2:
	var s:String=SHAPES[id]
	return Rect2(232+int(s[0])*101,169+int(s[1])*90,int(s[2])*101,int(s[3])*90)

func input(key:int) -> void:
	var r=game.route
	if key in [KEY_ESCAPE,KEY_M,KEY_TAB,KEY_G]:
		game.menu=""
		return
	var delta:=int(key in [KEY_RIGHT,KEY_D,KEY_S,KEY_DOWN])-int(key in [KEY_LEFT,KEY_A,KEY_W,KEY_UP])
	var list=known() if game.menu=="codex" else explored()
	if list.size():
		page=list[posmod(list.find(page)+delta,list.size())]

func known() -> Array:
	var result:=[]
	for i in NAMES.size():
		if game.route.flags["图鉴"].has(NAMES[i]):
			result.append(i)
	return result

func explored() -> Array:
	var result:=[]
	for id in game.route.visited:
		var zone=game.route.area(id)
		if zone not in result:
			result.append(zone)
	result.sort()
	return result

func draw(ui) -> void:
	var r=game.route
	ui.draw_rect(Rect2(0,0,1920,1080),Color("0c0c18f4"))
	if game.menu=="codex":
		bestiary(ui)
		return
	var a:int=r.STARTS[page]
	var b:int=r.STARTS[page+1]
	var count:=0
	var outlines:=[]
	for id in range(a,b):
		if id in r.visited:
			count+=1
			outlines.append(id)
		elif r.flags.has("地图残页") and id not in SECRET:
			outlines.append(id)
	for id in outlines:
		var rect:=box(id).grow(-4)
		if id in r.visited:
			ui.draw_rect(rect,Color("644735") if r.room==id else Color("2d2933"))
		ui.draw_rect(rect,ui.GOLD if id in r.visited else Color("61514c"),false,2)
		if id==r.room:
			var p:=rect.get_center()
			ui.draw_colored_polygon(PackedVector2Array([p-Vector2(0,14),p+Vector2(9,0),p+Vector2(0,14),p-Vector2(9,0)]),Color("ffdf83"))
		if id in r.visited:
			ui.label(rect.get_center().x,rect.end.y-19,str(id-a+1).pad_zeros(2),20,ui.DIM)
	ui.label(552,112,"探 索 记 录",42,ui.GOLD)
	ui.label(1380,152,r.AREAS[page],48)
	ui.divider(1380,214,280)
	ui.label(1380,305,"探索率    %.1f%%"%(100.*count/(b-a)),28,ui.GOLD)
	for id in range(a,b):
		if id not in r.visited:
			continue
		var y:=390+53*(id-a)
		ui.label(1156,y,str(id-a+1).pad_zeros(2),24,ui.DIM,false)
		ui.label(1248,y,r.ROOMS[id],29,ui.GOLD if id==r.room else ui.PAPER,false)
	ui.label(960,999,"← →   切换区域         ◆   当前位置         M   返回",25,ui.DIM)

func bestiary(ui) -> void:
	var r=game.route
	var ids:=known()
	ui.label(960,115,"魔 物 图 鉴",46,ui.GOLD)
	ui.divider(960,167,380)
	if not ids.size():
		ui.label(960,515,"旅途中遇见的魔物将记录于此",31)
	else:
		var name:String=NAMES[page]
		var amount:int=r.flags["图鉴"][name]
		for i in ids.size():
			ui.label(351,260+46*i,NAMES[ids[i]],25,ui.GOLD if ids[i]==page else ui.DIM,false)
		ui.label(1210,340,name,45)
		ui.label(1210,425,"击败   %d"%amount,25,ui.GOLD)
		if amount>0:
			ui.label(1210,540,TIPS[page],27,ui.PAPER)
			var drops:Array=game.relics.DROPS.get(name,[])
			if name=="沉渊守卫":
				drops=["潮汐之印","沉潮长枪"]
			if name=="逐影卫士":
				drops=["后撤","背水之誓"]
			if name=="潜井猎卫":
				drops=["滑铲","力量药水"]
			for j in mini(2,drops.size()):
				var found:bool=r.bag.has(drops[j]) or r.flags.has(drops[j])
				ui.label(1210,667+66*j,drops[j] if found else "？ ？ ？",28,ui.GOLD)
	ui.label(960,996,"↑ ↓    翻阅       G    返回",24,ui.DIM)
