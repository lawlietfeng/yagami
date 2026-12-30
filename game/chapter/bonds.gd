extends RefCounted
## 羁绊只在实际穿戴后写入。隐藏条目事先不展示。
const PAIRS={
	"最后的尊严":["血誓戒指","破碎的护身符","只剩一点生命时伤害再提高一半，无法靠消耗品回血。"],
	"无名之人":["无名戒指","无名戒指","未主动出手前，多数普通魔物不会察觉你。"],
	"生死之间":["亡者的骨戒","祈愿者的泪滴","靠近残魂可直接安抚并取回遗失的金币。"],
	"昨日与明日":["昨日之影","未竟之愿","影子伤害提高，精准后撤会留下反击。"],
	"王城旧誓":["旧卫长剑","传令胸甲","精准反击同时产生破阵音浪。"],
	"月引潮生":["沉潮长枪","潮汐之印","踏水时向两侧激起水刃。"],
	"赤爪追猎":["赤爪双匕","猎犬扑袭","扑击时追加撕裂伤害。"],
	"风雷相应":["听风耳坠","绝缘指环","命中空中敌人时额外回复魔力。"]}
const FINDS={3:"无名戒指",7:"亡者的骨戒",13:"破碎的护身符",22:"血誓戒指",25:"祈愿者的泪滴",26:"无名戒指"}
var g
var live:=[]
var pacified:=false
var decided:=false
var quarrel:=0.
var feud_timer:=0.
var heard:=false

func init(game) -> void:
	g=game
	quarrel=0.
	feud_timer=.8
	heard=false
	if not g.route.flags.has("羁绊"):
		g.route.flags["羁绊"]=[]
	refresh()
	pacified="无名之人" in live
	decided=false

func refresh() -> void:
	live.clear()
	var kit:Array=g.gear.current()
	for name in PAIRS:
		var pair:Array=PAIRS[name]
		if not pair[0] in kit or not (pair[1] in kit or g.route.flags.has(pair[1])):
			continue
		if pair[0]==pair[1] and kit.count(pair[0])<2:
			continue
		live.append(name)
		if name not in g.route.flags["羁绊"] and g.gear.trial.is_empty():
			g.route.flags["羁绊"].append(name)
			g.story.journal("羁绊   ·   "+name,pair[2])
			g.note("羁绊   ·   "+name)
	pacified="无名之人" in live

func discover() -> void:
	var r=g.route
	if not r.room in FINDS or r.flags.has("拾遗"+str(r.room)):
		return
	if absf(g.hero.position.x-829)<28 and g.hero.position.y>211:
		r.flags["拾遗"+str(r.room)]=true
		g.relics.take(FINDS[r.room])

func soothe() -> bool:
	if "生死之间" not in live or g.mirror_trial:
		return false
	for foe in g.fighters:
		if foe.has_method("add_child_actor") and foe.hp>0 and foe.position.distance_to(g.hero.position)<83:
			foe.take_hit(foe.hp,0.,0.)
			g.victory(foe)
			g.note("灵魂已归于平静")
			return true
	return false

func tick(dt:float) -> void:
	discover()
	if g.hero.sword.active or g.powers.fx.size()>0:
		decided=true
	feud_timer-=dt
	for first in g.fighters:
		if first.hp<=0:
			continue
		if "role" in first and first.role=="herald" and first.wave>0 and not heard:
			heard=true
			for ally in g.fighters:
				if ally!=first and not "kind" in ally:
					ally.aware=true
					ally.cooldown=0.
					g.story.journal("王城旧誓","号声响起，倒下过无数次的士兵还是会回到原来的位置。")
		if not first.has_method("add_child_actor") or g.mirror_trial:
			continue
		for other in g.fighters:
			if other==first or other.hp<=0 or ("boss" in other and other.boss):
				continue
			if absf(other.position.x-first.position.x)<76 and feud_timer<=0:
				feud_timer=1.45
				var participated:bool=other.aware or other.since_hit<8
				other.take_hit(14,1.,signf(other.position.x-first.position.x))
				first.take_hit(9,1.,signf(first.position.x-other.position.x))
				if other.hp<=0 and participated:
					g.victory(other)
				if first.hp<=0:
					g.route.recover()
					g.note("残魂已被击散   ·   遗失的金币回到了手中")
					g.persist()

func ignored(foe) -> bool:
	if decided or not pacified:
		return false
	return not ("boss" in foe and foe.role!="herald") and not foe.has_method("add_child_actor")
