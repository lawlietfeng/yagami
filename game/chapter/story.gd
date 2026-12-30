extends RefCounted
const LINES=[
	"最后一声钟响，停在了黄昏。",
	"「再等一等……我还想看一眼明天。」",
	"桥上无人。只有风将无数微光拢在一起。",
	"「往前走。」",
	"盔甲里，只有一捧退去的潮水。",
	"潮汐之印   ·   离地后再按一次跳跃，踏水而起。",
	"水中映出的圣堂还未坍塌。钟绳的另一端，握在谁的手里？",
	"去喷泉井吧。井口上方，有风从中庭吹来。"
]
const RECORDS={
	0:["西岸长桥","围巾上的结，像是许多人一起打的。"],
	1:["吊桥塔","高处的鸦巢里露出一角旧纸。单凭双脚，还跳不到那里。"],
	4:["烛火厅","商人始终留着一盏灯，说有人还会回来。"],
	5:["沉钟大厅","钟已断裂，水里的倒影却完好无损。"],
	9:["悬梯","井壁有一道道划痕，越往下，痕迹离地面越近。"],
	14:["引水渠","隔着铁栅可以望见东岸。水车的链条一直垂到下游。"],
	23:["候潮室","蓝灯下有人写道，潮水退尽的时候，别看水面。"],
	26:["水下回廊","枪尖的倒影指向石道。水里，有人还在列队。"],
	29:["沉渊殿","沉重的脚步声从门后传来。每走三步，便停一下。"]
}
var game
var elapsed:=0.
var index:=0
var first:=0
var art:Texture2D
var dialogue:=""
var visitor:=false
var shop_after:=false

func journal(title:String,line:String) -> void:
	var entries:Array=game.route.flags["手记"]
	if [title,line] not in entries:
		entries.push_front([title,line])

func visit(id:int) -> void:
	if id in RECORDS:
		journal(RECORDS[id][0],RECORDS[id][1])

func begin(start:int) -> void:
	first=start
	game.menu="cinema"
	frame(start)

func frame(id:int) -> void:
	elapsed=0
	index=id
	art=load("res://chapter/cinema/%d.png"%index)
	game.panel.queue_redraw()

func tick(dt:float) -> void:
	elapsed+=dt
	if elapsed>8.:
		advance(false)
	game.panel.queue_redraw()

func advance(skip:bool) -> void:
	if game.menu=="dialogue":
		game.menu="shop" if shop_after else ""
		game.selected=0
		return
	if not skip and index<first+3:
		frame(index+1)
		return
	for i in range(first,first+4):
		journal("断钟" if first==0 else "潮汐之印",LINES[i])
	game.route.flags["开场" if first==0 else "圣堂倒影"]=true
	game.menu=""
	game.touch.clear()
	game.persist()
	art=null

func talk(roaming:bool) -> void:
	visitor=roaming
	shop_after=true
	var r=game.route
	var late:bool=r.flags.has("潮汐之印")
	var variant:=10 if roaming else 8
	if roaming:
		dialogue="你已经听见水底的钟了？拿着这页纸。它能让你看见镜子背后的路。" if late else "井底的猎卫贴地而行。等他从脚下掠过，再出手。"
		if late:
			r.flags["镜之页"]=true
	else:
		dialogue="那盏灯终于可以熄了。你从水里带回来的光，比它暖。" if late else "想下井的话，先去大厅看看。断钟下面，有一道锈死的格栅。"
		if r.bag.has("旧卫长剑") and not late:
			dialogue="我认得这把剑。吹号的人已经等了太久，带它去见他吧。"
	art=load("res://chapter/cinema/%d.png"%(variant+int(late)))
	journal("流浪商人" if roaming else "守灯人",dialogue)
	game.menu="dialogue"
	game.persist()

func draw(ui) -> void:
	if game.menu=="cinema":
		ui.draw_rect(Rect2(0,0,1920,1080),Color.BLACK)
		var f:=minf(1.,minf(elapsed/.75,(8.-elapsed)/.65))
		ui.draw_texture_rect(art,Rect2(0,0,1920,1080),false,Color(1,1,1,clampf(f,0.,1.)))
		for i in 36:
			var p:=Vector2(fmod(123*i+elapsed*(9+i%5),1920),1000.-fmod(i*241+elapsed*32,870))
			ui.draw_circle(p,2+i%3,Color(1,.75,.34,.48+.27*sin(i+elapsed)))
		ui.draw_rect(Rect2(0,0,1920,82),Color("080611"))
		ui.draw_rect(Rect2(0,916,1920,164),Color("080611"))
		ui.label(960,996,LINES[index],33,ui.PAPER)
		ui.label(1715,1048,"空格 继续    Esc 跳过",21,ui.DIM)
	else:
		ui.draw_rect(Rect2(0,0,1920,1080),Color("09071462"))
		ui.draw_rect(Rect2(100,628,1720,364),ui.INK)
		ui.draw_texture_rect(art,Rect2(131,518,460,472),false)
		ui.label(659,721,"流浪商人" if visitor else "守灯人",36,ui.GOLD,false)
		ui.draw_line(Vector2(654,762),Vector2(1700,762),ui.GOLD)
		ui.label(659,832,dialogue,27,ui.PAPER,false)
		ui.label(1583,950,"E    继续",24,ui.DIM)
