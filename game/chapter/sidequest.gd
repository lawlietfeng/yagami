extends RefCounted
## 两位商人的旧事。选择决定灯的去处，不独占魂、装备或商店库存。
var g
var pick:=0
var entry:=""
var prompt:=""
var answers:=[]

func setup(game) -> void:
	g=game

func offer() -> bool:
	var r=g.route
	var f=r.flags
	var x:float=g.hero.position.x
	if r.room==4 and absf(x-695)<82:
		if f.has("归灯") and not f.has("灯的归处"):
			ask("归灯","井底那盏灯，是我弟弟带走的。它还能照亮两个人的路吗？",["把灯留在烛火厅，等他回来。","把灯放进水里，让它顺流而下。"])
			return true
		if f.has("灯的归处") and f.has("潮汐之印") and not f.has("灯火终章"):
			f["灯火终章"]=true
			var last:bool=f["灯的归处"]==1
			var line:="灯漂到祭坛的那晚，井里最后一名守夜人终于走到了岸上。" if last else "天快亮时，门口多了一双沾泥的靴子。守灯人把第二只杯子放上了桌。"
			g.story.journal("归灯   ·   终章",line)
			g.story.talk(false)
			g.story.dialogue=line
			g.persist()
			return true
		if not f.has("寻灯"):
			f["寻灯"]=true
			g.story.talk(false)
			g.story.dialogue="他下井时提着一盏刻有燕子的灯。如果你路过井工棚，替我看一眼。"
			g.story.journal("寻灯",g.story.dialogue)
			g.persist()
			return true
	if r.room==12 and absf(x-695)<82 and f.has("寻灯") and not f.has("归灯"):
		f["归灯"]=true
		g.story.talk(true)
		g.story.dialogue="灯底刻了一双燕子。拿去吧。提灯的人还在东水门，他不愿让姐姐看到现在的模样。"
		g.story.journal("燕纹铜灯",g.story.dialogue)
		g.persist()
		return true
	return false

func ask(title:String,line:String,options:Array) -> void:
	entry=title
	prompt=line
	answers=options
	pick=0
	g.menu="choice"
	g.touch.clear()

func input(key:int) -> void:
	if key==KEY_ESCAPE:
		g.menu=""
	elif key in [KEY_UP,KEY_DOWN,KEY_W,KEY_S]:
		pick=1-pick
	elif key in [KEY_ENTER,KEY_E,KEY_J,KEY_SPACE]:
		g.route.flags["灯的归处"]=pick
		g.story.journal(entry,answers[pick])
		g.menu=""
		g.note("旅人手记   ·   归灯")
		g.persist()

func draw(ui) -> void:
	ui.draw_rect(Rect2(0,0,1920,1080),ui.INK)
	ui.label(960,250,entry,55,ui.GOLD)
	ui.divider(960,324,378)
	ui.label(960,436,prompt,32)
	for i in 2:
		var y:=584+103*i
		if i==pick:
			ui.draw_rect(Rect2(524,y-54,872,81),Color("433140"))
			ui.draw_rect(Rect2(524,y-54,872,81),ui.GOLD,false,2.)
		ui.label(960,y,answers[i],29,ui.GOLD if i==pick else ui.DIM)
	ui.label(960,902,"选择将被永久记录    ·    Enter 确认     Esc 稍后决定",24,ui.DIM)
