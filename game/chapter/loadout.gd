extends RefCounted
## 两套配装共享收藏和消耗品。槽位只存物品名，试用快照不进装备记录。
const SLOTS=["武器","头部","身体","手部","脚部","背部","饰品","饰品","主动魂","附身魂","被动魂","被动魂","被动魂"]
const CATALOG={
	"幸运药水":["消耗品",11,"60 秒内，魂和装备的掉率分别增加 5 个百分点。"],
	"铁壁药水":["消耗品",11,"60 秒内受到的伤害降低四分之一。"],
	"破甲药水":["消耗品",11,"60 秒内每次命中额外削韧。"],
	"魔力遗物":["永久",15,"魔力上限增加 5，只出售一件。"],
	"血誓戒指":["饰品",17,"残血时刃锋更为锐利。"],
	"破碎的护身符":["饰品",18,"只剩一角的古老护身符。"],
	"无名戒指":["饰品",16,"没有留下铭文的普通戒指。"],
	"亡者的骨戒":["饰品",19,"苍白的骨环。"],
	"祈愿者的泪滴":["饰品",20,"一颗不会干涸的泪珠。"],
	"风干肉":["消耗品",8,"补充 20 生命。"],
	"面包":["消耗品",27,"补充 15 生命。"],
	"盐渍鱼干":["消耗品",8,"补充 15 生命。"],
	"解毒草":["消耗品",26,"解除中毒。"],
	"软泥震落":["被动魂",14,"从高处落地时震开身边的敌人。"],
	"沿流电弧":["主动魂",29,"电弧沿地面奔走，在水中向两侧分叉。"],
	"瓮甲":["附身魂",13,"下蹲时挡住正面的普通飞弹。"],
	"飞梭":["主动魂",28,"抛出骨梭，落地后短暂形成地刺。"],
	"水印留形":["被动魂",14,"穿墙的敌人会留下淡影。"],
	"破阵号音":["主动魂",12,"向前吹出扇形音浪，打断敌人蓄力。"],
	"旅人旧剑":["武器",0,"轻快的三连斩，蹲下可低位横扫。"],
	"旧卫长剑":["武器",1,"削韧提高 25%，攻速降低 10%。蹲下直刺。"],
	"赤爪双匕":["武器",2,"背后命中时暴击。"],
	"悬丝鞭刃":["武器",3,"挥出长弧，将小型飞行敌人拉低。"],
	"梭吻长枪":["武器",4,"空中可向下突刺。"],
	"沉潮长枪":["武器",5,"枪尖命中时额外削韧。"],
	"听风耳坠":["饰品",6,"每次出招击中空中敌人恢复魔力。"],
	"传令胸甲":["身体",7,"王城的旧甲，能减轻来袭的伤害。"],
	"凝胶软靴":["脚部",22,"湿滑地面也能站稳。"],
	"陶纹护腕":["手部",23,"收紧防线，降低受到的伤害。"],
	"湿发披肩":["背部",24,"来自水道的幽冷披肩。"],
	"绝缘指环":["饰品",21,"减轻雷电伤害。"],
	"未竟之愿":["背部",25,"精准后撤留下的残影会吸引敌人。"],
	"暮翼突袭":["主动魂",12,"召出三只蝙蝠，俯冲同一落点。消耗 10 魔力。"],
	"悬丝摆锤":["主动魂",13,"蛛锤沿弧线扫荡。消耗 14 魔力。"],
	"低姿反击":["被动魂",14,"蹲避横扫后，下一次近战额外削韧。"],
	"背水之誓":["被动魂",14,"生命越低，攻击越强。仅剩一点时伤害翻倍。"],
	"猎犬扑袭":["附身魂",31,"消耗魔力将滑铲化为猎犬扑击。"],
	"昨日之影":["附身魂",30,"召出延迟重复斩击的自己。"],
	"小型生命药":["消耗品",8,"恢复 30 生命。"],
	"小型魔力药":["消耗品",9,"恢复 15 魔力。"],
	"绝命毒药":["消耗品",10,"生命降至 1 点，不会持续中毒。"],
	"力量药水":["消耗品",11,"60 秒内近战攻击提高 20%。"],
}
const SUPPLIES=["小型生命药","小型魔力药","绝命毒药","力量药水"]
const PRICE=[12,18,30,40]
var r
var trial:=[]
var use_time:=0.
var using:=""
var quick:=0
var quick_slots:=SUPPLIES.duplicate()
const ALL_ITEMS=["小型生命药","小型魔力药","绝命毒药","力量药水","面包","风干肉","盐渍鱼干","解毒草","幸运药水","铁壁药水","破甲药水"]
const RARE=["幸运药水","铁壁药水","破甲药水","魔力遗物"]
const RARE_PRICE=[53,42,52,150]


func setup(route) -> void:
	r=route
	if not r.flags.has("配装"):
		var base=["旅人旧剑","","","","","","","","","","","",""]
		r.flags["配装"]=[base.duplicate(),base.duplicate()]
		r.flags["当前"]=0
		r.flags["力量"]=0.
		r.flags["图鉴"]={}
		r.flags["手记"]=[]
		r.bag["旅人旧剑"]=1
		r.bag["小型生命药"]=2
		r.bag["小型魔力药"]=1
		for item in CATALOG:
			if r.flags.has(item) and CATALOG[item][0].ends_with("魂"):
				r.bag[item]=1
				auto_soul(item)
		if r.bag.has("旧卫长剑"):
			r.flags["配装"][1][0]="旧卫长剑"
	quick=r.flags.get("快捷",0)
	quick_slots=r.flags.get("快捷栏",SUPPLIES.duplicate())
	r.flags["快捷栏"]=quick_slots
	for name in ["幸运","铁壁","破甲"]:
		if not r.flags.has(name):
			r.flags[name]=0.
	trial=[]
	cancel_use()

func current() -> Array:
	return r.flags["配装"][r.flags["当前"]]

func switch() -> void:
	end_trial(false)
	r.flags["当前"]=1-r.flags["当前"]

func options(slot:int) -> Array:
	var key:String=SLOTS[slot]
	var items:Array=r.recent.get(key,[]).duplicate()
	for item in r.bag:
		if CATALOG.has(item) and CATALOG[item][0]==key and item not in items:
			items.append(item)
	if slot!=0:
		items.append("")
	return items

func put(slot:int,item:String,preview:=false) -> bool:
	if slot<0 or slot>=SLOTS.size() or item not in options(slot):
		return false
	if item!="" and current()[slot]!=item and current().count(item)>=r.bag[item]:
		return false
	if preview:
		if trial.is_empty():
			trial=current().duplicate()
	else:
		end_trial(false)
		if item!="":
			r.equip(SLOTS[slot],item)
	current()[slot]=item
	return true

func end_trial(accept:bool) -> void:
	if trial.is_empty():
		return
	if accept:
		for i in SLOTS.size():
			if current()[i]!=trial[i] and current()[i]!="":
				r.equip(SLOTS[i],current()[i])
	else:
		r.flags["配装"][r.flags["当前"]]=trial
	trial=[]

func auto_soul(item:String) -> void:
	for i in SLOTS.size():
		if SLOTS[i]==CATALOG[item][0] and current()[i]=="":
			put(i,item)
			return

func max_hp() -> int:
	return 100+5*(r.stats.level-1)

func max_mp() -> int:
	return 50+2*(r.stats.level-1)+(5 if r.flags.has("井底遗物") else 0)+(5 if r.flags.has("商人遗物") else 0)

func damage(base:int) -> int:
	var scale:=1.
	if "背水之誓" in current():
		scale+=pow(1.-(r.stats.hp-1.)/(max_hp()-1.),2)
	if "血誓戒指" in current() and r.stats.hp<=max_hp()*.1:
		scale*=1.15
		if r.stats.hp==1 and "破碎的护身符" in current():
			scale*=1.5
	if r.flags["力量"]>0:
		scale*=1.2
	return roundi(base*scale)

func purchase_rare(index:int) -> bool:
	var item:String=RARE[index]
	if r.stats.gold<RARE_PRICE[index] or (index==3 and r.flags.has("商人遗物")):
		return false
	r.stats.gold-=RARE_PRICE[index]
	if index==3:
		r.flags["商人遗物"]=true
	else:
		r.bag[item]=r.bag.get(item,0)+1
	return true

func buy(index:int) -> bool:
	if index<0 or index>=4 or r.stats.gold<PRICE[index]:
		return false
	r.stats.gold-=PRICE[index]
	var item:String=SUPPLIES[index]
	r.bag[item]=r.bag.get(item,0)+1
	return true

func consume(combat:bool) -> bool:
	var item:String=quick_slots[quick]
	if using!="" or r.bag.get(item,0)<=0:
		return false
	var food:bool=item in ["小型生命药","风干肉","面包","盐渍鱼干"]
	if food and r.stats.hp==1 and "血誓戒指" in current() and "破碎的护身符" in current():
		return false
	if (food and r.stats.hp==max_hp()) or (item=="小型魔力药" and r.stats.mp==max_mp()):
		return false
	using=item
	use_time=.5 if combat else 0.
	tick(0)
	return true

func cancel_use() -> void:
	using=""
	use_time=0.

func tick(dt:float) -> void:
	for name in ["力量","铁壁","破甲","幸运"]:
		r.flags[name]=maxf(0,r.flags[name]-dt)
	if using=="":
		return
	use_time-=dt
	if use_time>.00001:
		return
	match using:
		"风干肉","面包","盐渍鱼干":
			r.stats.hp=mini(max_hp(),r.stats.hp+(20 if using=="风干肉" else 15))
		"解毒草":
			r.flags.erase("中毒")
		"幸运药水","铁壁药水","破甲药水":
			r.flags[using.left(2)]=60.
		"小型生命药":
			r.stats.hp=mini(max_hp(),r.stats.hp+30)
		"小型魔力药":
			r.stats.mp=mini(max_mp(),r.stats.mp+15)
		"绝命毒药":
			r.stats.hp=1
		"力量药水":
			r.flags["力量"]=60.
	r.bag[using]-=1
	cancel_use()
