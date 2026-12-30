extends RefCounted
## 将实体按键和手柄按钮翻译成游戏动作，持续输入复用同一份改键表。
const KEYS=[KEY_A,KEY_D,KEY_W,KEY_S,KEY_SPACE,KEY_J,KEY_K,KEY_L,KEY_I,KEY_E,KEY_Q,KEY_U,KEY_TAB,KEY_M,KEY_H,KEY_SHIFT]
const TITLES=["向左","向右","向上","下蹲","跳跃","攻击","后撤","主动魂","附身魂","交互","换装","用药","行装","地图","手记","奔跑"]
const PAD=[JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_A,JOY_BUTTON_B,JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_RIGHT_STICK,JOY_BUTTON_X,JOY_BUTTON_Y,JOY_BUTTON_LEFT_STICK,JOY_BUTTON_BACK,-1,-1,-1]
const ROWS=["画质","环境粒子","镜头震动","动态特写","常驻界面","奔跑方式","触屏布局","触屏尺寸","触屏透明度","触屏位置","操作预设","自定义键位"]
const OPTIONS=[["低","中","高"],["少","中","多"],["关闭","轻微","正常"],["关","开"],["关","开"],["按住","切换","始终奔跑"],["右手","左手"],["80%","100%","115%"],["35%","60%","85%"],["默认","向内","上移"],["标准","备用"],["键盘","手柄"]]
var prefs:=[2,2,2,1,0,0,0,1,1,0,0,0]
var keyboard:=KEYS.duplicate()
var pad:=PAD.duplicate()
var touch_enabled:=false
var run_toggle:=false
var waiting:=false
var pad_active:=false
var quick_time:=0.
var joy_label:=""
var offsets:={}
var moving:=-1
var game

func setup(parent) -> void:
	game=parent
	touch_enabled=DisplayServer.is_touchscreen_available()
	if OS.has_feature("mobile") or OS.has_feature("web"):
		prefs[0]=1
		prefs[1]=1
	var file=ConfigFile.new()
	if file.load("user://tide-controls.cfg")==OK:
		offsets=file.get_value("input","offsets",{})
		for key in ["prefs","keyboard","pad"]:
			var value=file.get_value("input",key,[])
			if value is Array and value.size()==get(key).size():
				set(key,value)
	apply()

func apply() -> void:
	game.effects.illumination=prefs[0]!=0
	game.effects.particle_quality=prefs[1]
	game.screen.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

func save() -> void:
	var file=ConfigFile.new()
	for key in ["prefs","keyboard","pad"]:
		file.set_value("input",key,get(key))
	file.set_value("input","offsets",offsets)
	file.save("user://tide-controls.cfg")
	apply()

func translate(event:InputEvent) -> int:
	var joy:=event is InputEventJoypadButton
	var raw:int=event.button_index if joy else event.keycode
	var list:Array=pad if joy else keyboard
	var index:=list.find(raw)
	pad_active=joy
	touch_enabled=false
	if waiting:
		if not joy and raw==KEY_ESCAPE:
			waiting=false
			return 0
		if joy!=(prefs[11]==1):
			return 0
		if (index!=-1 and index!=game.selected) or (not joy and raw in [KEY_ENTER,KEY_BACKSPACE,KEY_ESCAPE,KEY_R,KEY_T,KEY_F,KEY_P,KEY_B,KEY_1,KEY_2,KEY_3,KEY_4]):
			joy_label="按键冲突，请选择其他按键"
			return 0
		list[game.selected]=raw
		waiting=false
		joy_label=""
		save()
		return 0
	if joy and game.menu=="" and Input.is_joy_button_pressed(0,JOY_BUTTON_BACK):
		var extra:Dictionary={JOY_BUTTON_DPAD_UP:KEY_M,JOY_BUTTON_DPAD_LEFT:KEY_H,JOY_BUTTON_DPAD_RIGHT:KEY_G,JOY_BUTTON_DPAD_DOWN:KEY_C}
		if extra.has(raw):
			return extra[raw]
	if joy and raw==JOY_BUTTON_START:
		return KEY_ESCAPE
	if game.menu!="":
		if joy:
			return {JOY_BUTTON_A:KEY_ENTER,JOY_BUTTON_B:KEY_ESCAPE,JOY_BUTTON_Y:KEY_R,JOY_BUTTON_X:KEY_B,JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN,JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT}.get(raw,0)
		return raw
	if index<0:
		return 0 if joy or raw in KEYS else raw
	if KEYS[index]==KEY_SHIFT:
		run_toggle=not run_toggle
	return KEYS[index]

func held(key:int) -> bool:
	var n:=KEYS.find(key)
	return Input.is_key_pressed(keyboard[n]) or (pad[n]>=0 and Input.is_joy_button_pressed(0,pad[n]))

func change(key:int) -> void:
	var editing:bool=game.menu=="bind"
	var max_count:int=KEYS.size() if editing else ROWS.size()
	var delta:=int(key in [KEY_S,KEY_DOWN])-int(key in [KEY_W,KEY_UP])
	game.selected=posmod(game.selected+delta,max_count)
	var i:int=game.selected
	if key==KEY_ESCAPE:
		game.menu="settings" if editing else "pause"
		game.selected=0
		waiting=false
		return
	if editing:
		if key in [KEY_ENTER,KEY_SPACE,KEY_J]:
			waiting=true
			joy_label="请按新键    Esc 取消"
		return
	var by:=int(key in [KEY_RIGHT,KEY_D,KEY_SPACE])-int(key in [KEY_LEFT,KEY_A])
	if i==9 and key==KEY_ENTER:
		game.menu="layout"
		return
	if i==11 and key==KEY_ENTER:
		game.menu="bind"
		game.selected=0
		joy_label=""
		return
	if by==0:
		return
	prefs[i]=posmod(prefs[i]+by,OPTIONS[i].size())
	if i==10:
		keyboard=KEYS.duplicate()
		pad=PAD.duplicate()
		if prefs[10]==1:
			keyboard[5]=KEY_Z
			keyboard[6]=KEY_X
			keyboard[7]=KEY_C
			keyboard[8]=KEY_V
	if i==0:
		prefs[1]=prefs[0]
	save()

func button_points() -> Dictionary:
	return {KEY_G:[1110,74,"图鉴"],KEY_C:[448,753,"补给"],KEY_E:[1310,633,"交互"],KEY_U:[602,922,"药"],KEY_K:[1225,925,"撤"],KEY_L:[1577,511,"魂"],KEY_I:[1774,546,"附"],KEY_Q:[1374,427,"换"],KEY_TAB:[1430,74,"行装"],KEY_M:[1590,74,"地图"],KEY_ESCAPE:[1778,74,"暂停"],KEY_H:[1270,74,"手记"]}

func radius() -> float:
	return [51.,65.,75.][prefs[7]]

func point(key:int) -> Vector2:
	var v=button_points()[key]
	var x:float=v[0]
	var y:float=v[1]
	if prefs[9]==1:
		x+=(54 if x<960 else -54)
	if prefs[9]==2 and y>300:
		y-=73
	return offsets.get(key,Vector2(1920-x if prefs[6]==1 else x,y))

func tap(p:Vector2) -> int:
	if game.menu=="":
		for code in button_points():
			if point(code).distance_to(p)<radius()+12:
				return code
		if not game.gear.trial.is_empty() and p.y<380:
			return KEY_BACKSPACE if p.x<960 else KEY_ENTER
		if game.relics.preview_time>0 and p.y<380:
			return KEY_R if p.x<960 else KEY_ENTER
		return 0
	if game.menu=="title":
		game.choice=clampi(roundi((p.x-532)/428),0,2)
		return KEY_ENTER
	if game.menu=="cinema":
		return KEY_ESCAPE if p.x>1460 else KEY_ENTER
	if p.x>1720 and p.y<190:
		return KEY_ESCAPE
	if game.menu in ["gear","shop"]:
		if p.x<860 and p.y<913:
			var shop:bool=game.menu=="shop"
			game.selected=clampi(roundi((p.y-209)/(128 if shop else 55)),0,3 if shop else 12)
			game.option=0
			return 0
		if p.y>957:
			return KEY_ESCAPE
		if game.menu=="gear" and p.y>743:
			return KEY_LEFT if p.x<1270 else KEY_RIGHT
		return KEY_ENTER
	if game.menu in ["journal","map","codex"]:
		return KEY_ESCAPE if p.y>917 else (KEY_UP if p.x<960 else KEY_DOWN)
	if game.menu=="choice":
		if p.y<492 or p.y>795:
			return KEY_ESCAPE
		game.quest.pick=0 if p.y<630 else 1
		return KEY_ENTER
	if game.menu=="warp":
		if p.y>915:
			return KEY_ESCAPE
		game.ambience.warp=clampi(roundi((p.y-432)/81),0,game.ambience.sites.size()-1)
		return KEY_ENTER
	if game.menu=="supplies":
		if p.y>800 or p.y<245:
			return KEY_ESCAPE
		game.gear.quick=clampi(roundi((p.y-376)/86),0,3)
		if p.x<825:
			return KEY_LEFT
		if p.x>1080:
			return KEY_RIGHT
		return KEY_ENTER
	if game.menu=="mirror":
		return KEY_B if p.y>590 else KEY_SPACE
	if game.menu=="settings":
		game.selected=clampi(roundi((p.y-216.)/57.),0,11)
		return KEY_ENTER if game.selected==9 else KEY_RIGHT
	if game.menu=="pause" and p.y>721 and p.y<820:
		return KEY_T
	if game.menu=="pause" and p.y>820 and p.y<914:
		return KEY_ENTER
	return KEY_ESCAPE

func layout_input(event:InputEvent) -> void:
	if event is InputEventKey:
		if event.keycode in [KEY_ESCAPE,KEY_ENTER]:
			save()
			game.menu="settings"
		return
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	var p:Vector2=event.position
	if event is InputEventScreenTouch:
		if not event.pressed:
			moving=-1
			return
		if p.y>965 and absf(p.x-960)<220:
			game.menu="settings"
			save()
			return
		if p.y<120 and absf(p.x-960)<120:
			offsets.clear()
			return
		for key in button_points():
			if p.distance_to(point(key))<radius():
				moving=key
				break
	if moving>=0:
		offsets[moving]=p.clamp(Vector2(70,70),Vector2(1850,1000))

func draw(ui) -> void:
	if game.menu=="layout":
		ui.draw_rect(Rect2(0,0,1920,1080),ui.INK)
		ui.label(960,78,"重置",30,ui.GOLD)
		ui.label(960,533,"拖动触屏按钮",36,ui.DIM)
		for k in button_points():
			ui.draw_circle(point(k),radius(),Color("47374e"))
			ui.label(point(k).x,point(k).y+8,button_points()[k][2],26,ui.PAPER)
		ui.label(960,1010,"保存并返回",32,ui.GOLD)
		return
	var editing:bool=game.menu=="bind"
	ui.draw_rect(Rect2(0,0,1920,1080),ui.INK)
	ui.label(960,113,"操作设置" if editing else "旅 途 设 置",45,ui.GOLD)
	var rows:Array=TITLES if editing else ROWS
	for i in rows.size():
		var y:=216+i*(43 if editing else 57)
		var c:Color=ui.GOLD if game.selected==i else ui.DIM
		if game.selected==i:
			ui.draw_rect(Rect2(460,y-32,1000,43),Color("432f41"))
		ui.label(663,y,rows[i],26,c)
		var text:String
		if editing:
			text=OS.get_keycode_string(keyboard[i]) if prefs[11]==0 else ("按键 %d"%pad[i] if pad[i]>=0 else "未绑定")
		else:
			text=OPTIONS[i][prefs[i]]
		ui.label(1230,y,"‹   "+text+"   ›",26,c)
	ui.label(960,987,joy_label if waiting else "↑ ↓ 选择      ← → 调整      Enter 设置键位      Esc 返回",24,ui.DIM)
	if touch_enabled:
		ui.label(1800,94,"返回",25,ui.GOLD)
