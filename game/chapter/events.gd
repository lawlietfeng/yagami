extends Node2D
## 可交互的场景线索。入口、路线与手记共用永久事件状态。
const Halo=preload("res://stage/halo.png")
var g
var clock:=0.
var rock_time:=0.
var rocks:=[]
var glow:=0.
var turning:=0.
var focus:=0.
var rain:=0.
var page:=0.
var glint:=0.
var text:=""
const TABLE={
	0:[826,"断壁上的水痕","桥下的水沿着城墙流进了黑暗。万籁俱寂，只有井底传出铁链拖行的声音。"],
	2:[929,"守桥人的名册","岗哨交班，以号声为准。若钟声停止，留最后一盏灯给归城的人。"],
	3:[394,"空巢","乌鸦把祈愿布织进巢里。纸上的城门完好无损，水道却被涂成了黑色。"],
	5:[287,"钟下铭文","不许往水里看。那里的钟声，从未停过。"],
	6:[772,"缺页的军令","归城者若没有铜号的应答，后退一步，让他自己露出破绽。"],
	7:[522,"断钟绳","水里的绳子仍在摇动，另一端似乎有人。此刻还无法回应。"],
	8:[275,"格栅上的爪痕","抓痕从下面伸了出来。上一次有人关上它时，井里还有人。"],
	11:[908,"引水工的笔记","上层的闸桥锁着。从水车下方绕过去，绞盘还在东侧。"],
	12:[262,"井工棚的遗信","把那枚戒指藏进暗沟。愿她永远不知道，最后那晚我守的是哪一扇门。"],
	13:[535,"碎裂的铜牌","‘给愿意活到最后一刻的人。’ 铜牌下方还藏着一小团微光。"],
	15:[751,"水印","这条路曾通往牢狱。幽蓝的水漫过门楣，它已经关闭了数百年。"],
	16:[398,"旧闸桥","潮水下方有一道栅门。想让这里的水退去，还得回到城堡被淹没之前。"],
	18:[634,"守潮灯","灯芯尚暖，灯座上的月牙正指着水中的月亮。"],
	20:[828,"绞盘刻痕","顺着旧闸桥向西走，就能从上层回到西竖井。"],
	23:[515,"候潮室的地刻","月相轮转，缺月朝向水底。池上与池下，两半合一。"],
	25:[519,"第一缕风","上方传来了蔷薇的气息。那片被遗忘的庭院，正等着第一个见证黎明的人。"],
	27:[478,"无声门","门上有一行几乎磨平的字。守卫的枪尖从未指向来者，它只指向回头的人。"],
	28:[782,"洗礼堂","石柱上密布深浅相似的孔洞。有什么东西曾在这里反复冲锋。"]}
func room() -> void:
	rocks.clear()
	rock_time=1.35
	text=""
	glint=0
	turning=0.
	focus=0.
	clock=0.
	queue_redraw()

func close_to() -> bool:
	var id:int=g.route.room
	return id in TABLE and absf(g.hero.position.x-TABLE[id][0])<44 and g.hero.position.y>184

func read() -> bool:
	if not close_to():
		return false
	var id:int=g.route.room
	var data:Array=TABLE[id]
	if id==13 and not g.route.flags.has("井底遗物"):
		return false
	g.story.journal(data[1],data[2])
	g.route.flags["阅读"+str(id)]=true
	g.note(data[1]+"   ·   已抄入手记")
	text=data[2]
	glint=5.
	g.persist()
	return true

func align_disc() -> void:
	if turning>0:
		return
	var r=g.route
	r.flags["月相"]=(int(r.flags.get("月相",0))+1)%6
	turning=.38
	if r.flags["月相"]==3:
		r.flags["月盘"]=true
		g.note("上下弦合为一轮   ·   水下回廊开启")
		g.story.journal("倒影池","月轮合拢时，倒影中的教堂敞开了门。")
	else:
		g.note("E    转动月盘，令缺口朝下")
	g.persist()

func tick(dt:float) -> void:
	clock+=dt
	glint=maxf(0,glint-dt)
	turning=maxf(0,turning-dt)
	var h=g.hero
	var id:int=g.route.room
	if id==10:
		rock_time-=dt
		if rock_time<=0:
			rock_time=3.7
			rocks.append([Vector2(clampf(h.position.x+40*h.face,225,683),-6),.81,0.])
		for stone in rocks.duplicate():
			stone[1]-=dt
			if stone[1]>0:
				continue
			stone[2]+=dt*793
			stone[0].y+=dt*stone[2]
			if stone[0].y>=262:
				g.effects.footfall(stone[0],.5)
				rocks.erase(stone)
			elif absf(stone[0].x-h.position.x)<14 and stone[0].y>h.position.y-62 and stone[0].y<h.position.y and g.safe_time<=0:
				g.route.stats.hp=maxi(0,g.route.stats.hp-9)
				g.safe_time=.7
				g.powers.show_number(h.position-Vector2(0,74),9,true)
				rocks.erase(stone)
				if g.route.stats.hp==0:
					g.lose()
					return
	queue_redraw()

func _draw() -> void:
	if not g:
		return
	var r=g.route
	var id:int=r.room
	if id in TABLE:
		var p:=Vector2(TABLE[id][0],256)
		var c:=Color("af8662") if r.flags.has("阅读"+str(id)) else Color("f1be78")
		draw_texture_rect(Halo,Rect2(p-Vector2(25,25),Vector2(50,50)),false,Color(c,.48+.26*sin(clock*3)))
		for j in 4:
			draw_line(p+Vector2(-5+j%2,-3*j),p+Vector2(6-j,-3*j),c)
	if id==24:
		var p:=Vector2(558,198)
		var a:float=(int(r.flags.get("月相",0))-smoothstep(0.,.38,turning))*TAU/6.-PI*.5
		var c:=Color("f8d394") if r.flags.has("月盘") else Color("b1dbff")
		draw_texture_rect(Halo,Rect2(p-Vector2(68,68),Vector2(136,136)),false,Color(c,.45))
		draw_circle(p,35,Color("150f28c7"))
		draw_arc(p,32,a+.37,a+TAU-.37,60,c,3)
		draw_arc(p,27,a+.56,a+TAU-.56,48,Color("ac8b69"))
		for j in 6:
			var v:=Vector2.from_angle(a+TAU*j/6.)
			draw_circle(p+v*39,2,c)
		draw_line(p+Vector2(0,39),p+Vector2(0,55),Color("ffcd7a"),2)
		draw_circle(p+Vector2.from_angle(a)*15,6,c)
	for stone in rocks:
		var p:Vector2=stone[0]
		if stone[1]>0:
			draw_line(Vector2(p.x-13,267),Vector2(p.x+13,267),Color("ff9e63"),2)
			for j in 4:
				draw_circle(Vector2(p.x+sin(j*5)*9,fmod(40*j+clock*130,216)),1.,Color("cea283"))
		else:
			draw_colored_polygon(PackedVector2Array([p+Vector2(-9,-2),p+Vector2(-3,-10),p+Vector2(7,-6),p+Vector2(10,5),p+Vector2(0,11),p+Vector2(-8,7)]),Color("736477"))
			draw_line(p+Vector2(-7,-1),p+Vector2(-3,-8),Color("b1acb5"),2)
