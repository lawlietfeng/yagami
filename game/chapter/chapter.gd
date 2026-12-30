extends "res://main.gd"

const Layout=preload("res://chapter/layout.gd")
const Routes = preload("res://chapter/routes.gd")
const Battle = preload("res://battle/duel.gd")
const UI = preload("res://chapter/interface.gd")
const Terrain = preload("res://chapter/terrain.gd")
var save_prefix:="user://tide_"
var stream=preload("res://chapter/stream.gd").new()
var route = Routes.new()
var bonds=preload("res://chapter/bonds.gd").new()
var gear=preload("res://chapter/loadout.gd").new()
var selected:=0
var option:=0
var last_floor:=Vector2(130,270)
var pending_gear:=false
var echo_armed:=false
var whip_echo:=[]
var level_light:=0.
var atlas=preload("res://chapter/atlas.gd").new()
var quest=preload("res://chapter/sidequest.gd").new()
var story=preload("res://chapter/story.gd").new()
var controls=preload("res://chapter/controls.gd").new()
var relics=preload("res://chapter/relics.gd").new()
var slowed:=0.
var panel = UI.new()
var events=preload("res://chapter/events.gd").new()
var ambience=preload("res://chapter/environment.gd").new()
var terrain = Terrain.new()
var layer: Sprite2D
var old_layer:=Sprite2D.new()
var water:=ColorRect.new()
var pan_y:=0.
var look_delay:=0.
var zoom_focus:=0.
var blend_time:=0.
var pan_shift:=0.
var transferred:=false
var terrain_nodes := []
var fighters := []
var safe_time := 0.
var injured := 0.
var reverse := 0.
var slide := 0.
var spent_jump := false
var saving := 0.
var in_battle := false
var elapsed_mp := 0.
var menu := "title"
var choice := 0
var message := ""
var remaining := 0.
var last_entry := Vector2(130,270)
var special := 0.
const Remnant=preload("res://chapter/remnant.gd")
const Creature=preload("res://chapter/creature.gd")
const Knight=preload("res://chapter/knight.gd")
const Fauna=preload("res://chapter/fauna.gd")
var armour=preload("res://chapter/armour.gd").new()
var powers=preload("res://chapter/powers.gd").new()
var backdrops := {}
var pending := {}
var neighbors := []

func _exit_tree() -> void:
	for id in pending.keys():
		ResourceLoader.load_threaded_get(pending[id])
	pending.clear()

func collect_ready() -> void:
	for id in pending.keys():
		var path:String=pending[id]
		var status=ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		if status==ResourceLoader.THREAD_LOAD_LOADED:
			var asset=ResourceLoader.load_threaded_get(path)
			if id in neighbors:
				backdrops[id]=asset
		pending.erase(id)

var cooldown := 0.
var transition_time := 0.
var last_face := 1.
var mirror_trial:=false
var mirror_origin:={}
var trial_clock:=0.
var trial_hits:=0

func reflection(x:float,items:Array,challenge:bool) -> void:
	var echo=Remnant.new()
	world.add_child(echo)
	echo.configure(self,x,items,challenge)
	fighters.append(echo)

func mirror_start(boss:bool) -> void:
	mirror_trial=true
	mirror_origin=route.snapshot().duplicate(true)
	trial_clock=0.
	trial_hits=0
	menu=""
	if boss:
		route.room=29
		route.flags.erase("潮汐之印")
		route.flags.erase("已胜29")
		hero.position=Vector2(230,270)
		build_room()
		route.flags["潮汐之印"]=true
	else:
		reflection(875.,gear.current(),true)
	note("昨日之镜   ·   "+("沉渊守卫" if boss else "残魂"))

func mirror_end(won:bool,boss:bool) -> void:
	gear.cancel_use()
	gear.end_trial(false)
	for key in mirror_origin:
		if key!="version":
			route.set(key,mirror_origin[key])
	mirror_origin={}
	gear.setup(route)
	mirror_trial=false
	hero.reset()
	hero.position=Vector2(594,270)
	build_room()
	if won and boss:
		route.flags["最快重战"]=minf(route.flags.get("最快重战",INF),trial_clock)
		if trial_hits==0:
			route.flags["无伤守卫"]=true
		note("重战完成   %.2f 秒    最快 %.2f 秒"%[trial_clock,route.flags["最快重战"]])
	elif won:
		relics.release("残魂",hero.position-Vector2(0,40))
		route.flags["图鉴"]["残魂"]=route.flags["图鉴"].get("残魂",0)+1
		note("镜中人已消散")
	else:
		note("镜面复原，试炼结束")
	persist()


func _ready() -> void:
	quest.setup(self)
	story.game=self
	atlas.game=self
	gear.setup(route)
	testing = true
	super._ready()
	stream.game=self
	add_child(stream)
	controls.setup(self)
	hero.add_child(armour)
	target_dummy.hide()
	world.get_node("Stone").collision_layer=0
	for node in world.get_children():
		if node is Sprite2D and node.texture in [Road,Vines]:
			node.hide()
	layer = Sprite2D.new()
	layer.centered = false
	distance.add_child(layer)
	old_layer.centered=false
	distance.add_child(old_layer)
	water.mouse_filter=Control.MOUSE_FILTER_IGNORE
	water.size=Vector2(1920,1080)
	water.material=ShaderMaterial.new()
	water.material.shader=preload("res://chapter/water.gdshader")
	water.z_index=1
	add_child(water)
	$Touch.z_index=43
	world.add_child(ambience)
	ambience.setup(self)
	events.g=self
	world.add_child(events)
	events.z_index=1
	world.add_child(terrain)
	world.add_child(relics)
	powers.g=self
	world.add_child(powers)
	hero.impact.connect(powers.jump_impact)
	relics.setup(self)
	terrain.game=self
	panel.game=self
	add_child(panel)
	panel.z_index=50
	panel.refresh_profiles()
	testing=false
	hero.position=last_entry
	build_room()
	get_tree().auto_accept_quit=false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tide-area="):
			preload("res://chapter/preview.gd").start(self,int(arg.get_slice("=",1)))

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		if menu not in ["title","loading"]:
			persist()
		get_tree().quit()
	elif what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and menu=="":
		persist()
		menu="pause"
		panel.queue_redraw()

func note(text: String) -> void:
	message=text
	remaining=2.7

func persist() -> void:
	if mirror_trial:
		return
	route.location=last_entry if in_battle or not hero.ground or slide>0 else hero.position
	if route.room in [11,17,19,29] and route.location.y!=270:
		route.location=last_entry
	var snapshot:Array=gear.current()
	if not gear.trial.is_empty():
		route.flags["配装"][route.flags["当前"]]=gear.trial
	var ok:bool=route.save_game()
	route.flags["配装"][route.flags["当前"]]=snapshot
	if not ok:
		note("存档写入失败")
	saving=4.

func start_slot(index: int) -> void:
	remaining=0
	slowed=0
	elapsed_mp=0
	controls.run_toggle=false
	route=Routes.new()
	route.prefix=save_prefix
	route.slot=index
	route.load_game()
	if (route.room>=4 or route.flags.has("潮汐之印") or route.flags.has("到达城堡") or route.visited.has(4)) and not stream.require_pack(start_slot.bind(index)):
		return
	gear.setup(route)
	menu=""
	last_entry=Vector2(130,270)
	hero.reset()
	hero.position=route.location if route.location!=Vector2.ZERO else last_entry
	build_room()
	if not route.flags.has("开场"):
		story.begin(0)
	elif route.flags.has("潮汐之印") and not route.flags.has("圣堂倒影"):
		story.begin(4)

func stone(x: float, y: float, width: float, depth: float, one_way:=false) -> void:
	var body=StaticBody2D.new()
	var collider=CollisionShape2D.new()
	collider.shape=RectangleShape2D.new()
	collider.shape.size=Vector2(width,depth)
	collider.one_way_collision=one_way
	body.add_child(collider)
	body.position=Vector2(x+width/2,y+depth/2)
	world.add_child(body)
	terrain_nodes.append(body)
	terrain.blocks.append(Rect2(x,y,width,depth))

func art_path(id:int) -> String:
	var path:="res://chapter/room%d.png"%id
	if ResourceLoader.exists(path):
		return path
	return "res://chapter/area%d.png"%route.area(id) if route.area(id)>0 else ""

func build_room() -> void:
	last_floor=last_entry
	pending_gear=false
	whip_echo.clear()
	relics.setup(self)
	story.visit(route.room)
	for obj in terrain_nodes+fighters:
		obj.get_parent().remove_child(obj)
		obj.queue_free()
	terrain_nodes.clear()
	fighters.clear()
	terrain.blocks.clear()
	var id:int=route.room
	var area:int=route.area(id)
	if area>0:
		route.flags["到达城堡"]=true
	var keep=route.exits(id).keys()
	keep.append(id)
	neighbors=keep
	collect_ready()
	for key in backdrops.keys():
		if key not in keep:
			backdrops.erase(key)
	if transferred:
		blend_time=.42
		old_layer.texture=layer.texture if layer.visible else null
		old_layer.position=layer.position
	else:
		blend_time=0.
		old_layer.texture=null
		pan_shift=0.
		pan_y=0.
	var path:=art_path(id)
	layer.visible=path!=""
	if layer.visible:
		if not backdrops.has(id):
			backdrops[id]=ResourceLoader.load_threaded_get(path) if pending.has(id) else load(path)
			pending.erase(id)
		layer.texture=backdrops[id]
	for other in keep:
		var next:=art_path(other)
		if next!="" and not backdrops.has(other) and not pending.has(other):
			if ResourceLoader.load_threaded_request(next)==OK:
				pending[other]=next
	effects.posts_enabled=area==0
	for post in effects.get_children():
		if post is Sprite2D and post.texture==effects.Lamp:
			post.visible=area==0
	for lamp in effects.lanterns:
		lamp.visible=area==0
	for pool in effects.pools:
		pool.visible=area==0
	Layout.build(self,id)
	if id==2:
		stream.fetch()
		var foe=preload("res://battle/sentinel.gd").new()
		world.add_child(foe)
		foe.spawn(520.)
		fighters.append(foe)
	elif id==5 or (id in Routes.REWARDS and not route.flags.has("已胜"+str(id)) and (id!=29 or not route.flags.has("潮汐之印"))):
		var knight=Knight.new()
		world.add_child(knight)
		knight.configure(id)
		fighters.append(knight)
	if id in Creature.BESTIARY:
		var creature=Creature.new()
		world.add_child(creature)
		creature.configure(id,873. if id in [6,10] else 574. if id!=19 else 648.)
		creature.trace="水印留形" in gear.current()
		fighters.append(creature)
	if id==5:
		var guard=preload("res://battle/sentinel.gd").new()
		world.add_child(guard)
		guard.spawn(714.)
		fighters.append(guard)
		if gear.current()[0]=="旧卫长剑":
			fighters[0].frozen=2.4
	bonds.init(self)
	powers.clear()
	if id==0 or id==1:
		var monster=Fauna.new()
		world.add_child(monster)
		monster.spawn(561 if id==0 else 395,id==1)
		fighters.append(monster)
	if not mirror_trial and route.remnant.get("room",-1)==id:
		reflection(route.remnant.position.x,route.remnant.get("kit",gear.current()),false)
	hero.sword.equip_item(gear.current()[0])
	hero.show_pose("idle",0)
	hero.scarf.initialise(hero.anchor,hero.face)
	spent_jump=false
	hero.reaction=""
	hero.modulate=Color.WHITE
	hero.scarf.modulate=Color.WHITE
	hero.light.set_shader_parameter("impact",0.)
	safe_time=0.
	injured=0.
	reverse=0.
	slide=0.
	special=0.
	in_battle=false
	camera=clampf(hero.position.x-320,0,896)
	look=0
	events.room()
	ambience.room()
	terrain.queue_redraw()
	update_art(0.)
	transition_time=2.4
	panel.queue_redraw()

func update_art(dt: float) -> void:
	var old_shake=shake
	if is_node_ready():
		shake*=controls.prefs[2]*.5
	super.update_art(dt)
	if armour.is_node_ready():
		armour.follow(hero,gear.current())
	shake=old_shake
	if layer:
		layer.position.x=-roundf(clampf(camera*.15,0.,140.))
		var id:int=route.room
		if dt>0:
			blend_time=maxf(0,blend_time-dt)
			pan_shift=move_toward(pan_shift,0,dt*maxf(100.,absf(pan_shift)*7.))
			var direction:=int(hero.low_input)-int(controls.held(KEY_W))
			look_delay=look_delay+dt if direction!=0 and hero.ground else 0.
			var goal:=float(direction)*42. if look_delay>.4 else clampf((hero.position.y-221.)*.29,-48.,0.)
			pan_y=lerpf(pan_y,goal,1.-exp(-dt*5.))
			var zoomed:bool=controls.prefs[3]==1 and (powers.window_left>.27 or (id==29 and ambience.wave_delay>1.3))
			zoom_focus=lerpf(zoom_focus,.055 if zoomed else 0.,1.-exp(-dt*11.))
		old_layer.modulate.a=clampf(blend_time/.42,0.,1.)
		if blend_time<=0.:
			old_layer.texture=null
		if not old_layer.texture:
			layer.modulate.a=1.-clampf(blend_time/.42,0.,1.)
		else:
			layer.modulate.a=1.
		var zoom:=1.+zoom_focus
		var shift:=Vector2(roundf(pan_shift),-roundf(pan_y))
		var xf:Transform2D=field.canvas_transform
		xf.origin+=shift
		xf.origin=(Vector2(320,180)+(xf.origin-Vector2(320,180))*zoom).round()
		xf.x*=zoom
		xf.y*=zoom
		field.canvas_transform=xf
		water.visible=(id in [11,14,15,16,17,19,23,24,26] or (id==29 and ambience.tide>0)) and controls.prefs[0]>0
		if water.visible:
			var y:float=270.-ambience.tide if id==29 else 265.
			water.material.set_shader_parameter("horizon",(xf*Vector2(0,y)).y/360.)
			water.material.set_shader_parameter("seconds",time)
			water.material.set_shader_parameter("strength",.95 if controls.prefs[0]==2 else .48)
	for enemy in fighters:
		if not enemy is Fauna:
			enemy.illuminate(effects,Vector2(320+camera,110))

func go(to: int, landing: float) -> void:
	if to>=4 and not stream.require_pack(go.bind(to,landing)):
		return
	var previous:int=route.room
	var old_pos:float=hero.position.x-camera+pan_shift
	if not route.travel(to):
		return
	transferred=route.area(previous)==route.area(to) and (landing==52 or landing==1134)
	last_entry=Vector2(landing,270)
	var velocity:Vector2=hero.velocity
	var airborne:bool=not hero.ground
	var old_height:float=hero.position.y
	var jumped:bool=spent_jump
	hero.position=last_entry
	if not transferred:
		hero.velocity.y=0
		hero.ground=true
		hero.sword.reset()
		hero.buffer=0
	remaining=0
	build_room()
	if transferred:
		pan_shift=old_pos-(landing-camera)
		hero.velocity=velocity
		hero.ground=not airborne
		hero.position.y=old_height
		spent_jump=jumped
		update_art(0.)
	transferred=false
	persist()

func use() -> void:
	if bonds.soothe():
		return
	if mirror_trial:
		return
	var id:int=route.room
	var x:float=hero.position.x
	if quest.offer():
		return
	if events.read():
		return
	if id in ambience.GATES and absf(x-1024)<68 and not in_battle:
		ambience.open_gate()
		return
	if id in [4,12,23] and absf(x-695)<82:
		story.talk(id!=4)
		return
	if id in Routes.ALTARS and absf(x-380)<85:
		route.rest()
		for elite in [6,10]:
			route.flags.erase("已胜"+str(elite))
		note("祭坛已点燃   ·   生命与魔力恢复")
		persist()
		return
	if id in Routes.SWITCHES and absf(x-558)<72 and hero.position.y>175:
		var key=Routes.SWITCHES[id]
		if not route.flags.has(key):
			if id==24:
				events.align_disc()
				return
			route.flags[key]=true
			note(key+"已开启")
			if id==1:
				ambience.opening=0.
			persist()
			return
	if id==22 and absf(x-550)<104:
		menu="mirror"
		return
	if id==3 and absf(x-550)<90:
		route.flags["地图残页"]=true
		note("获得   ·   旧城地图残页")
		persist()
		return
	if id==13 and not route.flags.has("井底遗物") and absf(x-550)<90:
		route.flags["井底遗物"]=true
		route.stats.mp+=5
		note("井底遗物   魔力上限 +5")
		persist()
		return
	var branch=terrain.branch()
	if branch>=0:
		if route.exits(id)[branch]!="":
			note("尚不能通过")
		else:
			go(branch,110)
		return
func _input(event: InputEvent) -> void:
	if not is_node_ready():
		return
	if menu=="layout":
		controls.layout_input(event)
		panel.queue_redraw()
		return
	var key=0
	if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventJoypadButton and event.pressed):
		key=controls.translate(event)
		touch.visible=false
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		controls.touch_enabled=true
		touch.visible=menu==""
		if event is InputEventScreenTouch and event.pressed:
			key=controls.tap(event.position)
		if key==0 and menu=="":
			var local=event.duplicate()
			if controls.prefs[6]==1:
				local.position.x=1920-local.position.x
			touch.read_event(local)
			return
	else:
		return
	if menu=="supplies":
		if key in [KEY_ESCAPE,KEY_C]:
			menu=""
		elif key in [KEY_J,KEY_ENTER,KEY_SPACE]:
			if gear.consume(in_battle):
				menu=""
				quick_note()
				persist()
			else:
				note("无法使用")
		elif key in [KEY_UP,KEY_W,KEY_DOWN,KEY_S]:
			gear.quick=posmod(gear.quick+(1 if key in [KEY_DOWN,KEY_S] else -1),4)
			route.flags["快捷"]=gear.quick
		elif key in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:
			var items=gear.ALL_ITEMS
			var index:int=items.find(gear.quick_slots[gear.quick])
			gear.quick_slots[gear.quick]=items[posmod(index+(1 if key in [KEY_D,KEY_RIGHT] else -1),items.size())]
		panel.queue_redraw()
		return
	if menu=="" and key==KEY_C:
		menu="supplies"
		touch.clear()
		panel.queue_redraw()
		return
	if menu=="choice":
		quest.input(key)
		panel.queue_redraw()
		return
	if menu=="loading":
		if stream.failed:
			stream.fetch()
		return
	if menu=="warp":
		ambience.pick(key)
		panel.queue_redraw()
		return
	if menu in ["map","codex"]:
		atlas.input(key)
		panel.queue_redraw()
		return
	if menu=="" and key in [KEY_M,KEY_G]:
		menu="map" if key==KEY_M else "codex"
		atlas.page=route.area(route.room) if key==KEY_M else (atlas.known()[0] if atlas.known().size() else 0)
		touch.clear()
		panel.queue_redraw()
		return
	if menu in ["settings","bind"]:
		controls.change(key)
		panel.queue_redraw()
		return
	if menu=="pause" and key in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
		menu={KEY_UP:"map",KEY_LEFT:"journal",KEY_RIGHT:"codex",KEY_DOWN:"supplies"}[key]
		selected=0
		atlas.page=route.area(route.room) if menu=="map" else (atlas.known()[0] if atlas.known().size() else 0)
		panel.queue_redraw()
		return
	if menu=="pause" and key==KEY_N:
		route.flags["显示伤害"]=not route.flags.get("显示伤害",true)
		panel.queue_redraw()
		return
	if menu=="pause" and key==KEY_ENTER:
		menu="settings"
		selected=0
		panel.queue_redraw()
		return
	if menu in ["cinema","dialogue"]:
		if key in [KEY_J,KEY_E,KEY_ESCAPE,KEY_SPACE,KEY_ENTER]:
			story.advance(key==KEY_ESCAPE)
	elif menu=="mirror":
		if key==KEY_ESCAPE:
			menu=""
		elif key in [KEY_SPACE,KEY_J,KEY_ENTER]:
			mirror_start(false)
		elif key==KEY_B and route.flags.has("潮汐之印"):
			mirror_start(true)
	elif menu=="journal":
		if key in [KEY_ESCAPE,KEY_H]:
			menu=""
		elif key in [KEY_W,KEY_UP,KEY_S,KEY_DOWN]:
			selected=clampi(selected+(1 if key in [KEY_S,KEY_DOWN] else -1),0,maxi(0,route.flags["手记"].size()-5))
	elif menu=="" and key==KEY_H:
		selected=0
		menu="journal"
	elif menu=="title":
		if key in [KEY_UP,KEY_LEFT,KEY_W]:
			choice=posmod(choice-1,3)
		elif key in [KEY_DOWN,KEY_RIGHT,KEY_S]:
			choice=(choice+1)%3
		elif key in [KEY_SPACE,KEY_ENTER,KEY_J]:
			start_slot(choice+1)
	elif menu in ["gear","shop"]:
		gear_input(key)
	elif menu=="" and key==KEY_TAB:
		menu="gear"
		selected=0
		option=0
		touch.clear()
	elif key in [KEY_M,KEY_ESCAPE,KEY_TAB,KEY_P]:
		menu=("" if menu!="" else ("map" if key==KEY_M else "pause"))
		touch.clear()
		persist()
	elif menu=="pause" and key==KEY_T:
		if mirror_trial:
			mirror_end(false,false)
		persist()
		menu="title"
		panel.refresh_profiles()
	elif menu=="" and injured<=0:
		match key:
			KEY_SPACE:
				pressed=true
			KEY_J:
				if not powers.strike():
					hero.sword.queued=.15
			KEY_E,KEY_W:
				use()
			KEY_Q:
				if hero.sword.can_jump() and slide<=0 and reverse<=0:
					gear.switch()
					apply_gear()
					note("配装 %d   ·   %s"%[route.flags["当前"]+1,gear.current()[0]])
				else:
					pending_gear=not pending_gear
			KEY_1,KEY_2,KEY_3,KEY_4:
				gear.quick=key-KEY_1
				route.flags["快捷"]=gear.quick
				quick_note()
			KEY_U:
				if gear.consume(in_battle):
					quick_note()
				else:
					note("当前无法使用")
			KEY_R:
				relics.shortcut(true)
			KEY_ENTER:
				if relics.preview_time>0:
					relics.shortcut(false)
				gear.end_trial(true)
				apply_gear()
			KEY_BACKSPACE:
				gear.end_trial(false)
				apply_gear()
			KEY_L:
				powers.cast()
			KEY_I:
				powers.form()
			KEY_K:
				if route.flags.has("后撤") and cooldown<=0 and hero.ground and hero.sword.can_jump():
					powers.evade()
					reverse=.32
					cooldown=.6
					last_face=hero.face
			KEY_F:
				get_window().mode=Window.MODE_WINDOWED if get_window().mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	panel.queue_redraw()

func quick_note() -> void:
	var item:String=gear.quick_slots[gear.quick]
	note(item+"    × "+str(route.bag.get(item,0))+"     U 使用")

func apply_gear() -> void:
	bonds.refresh()
	armour.follow(hero,gear.current())
	if hero.sword.can_jump():
		var next:String=hero.sword.FAMILIES.get(gear.current()[0],"")
		var guard:bool=gear.current()[0]=="旧卫长剑"
		if next!=hero.sword.family or guard!=hero.sword.guard:
			var queued:float=hero.sword.queued
			var airborne:int=hero.sword.air_count
			hero.sword.equip_item(gear.current()[0])
			hero.sword.queued=queued
			hero.sword.air_count=airborne
			hero.show_pose("idle",0)
			relics.pulse=.33
	persist()

func gear_input(key:int) -> void:
	if key in [KEY_ESCAPE,KEY_TAB]:
		menu=""
		apply_gear()
		return
	var vertical:=int(key in [KEY_S,KEY_DOWN])-int(key in [KEY_W,KEY_UP])
	var horizontal:=int(key in [KEY_D,KEY_RIGHT])-int(key in [KEY_A,KEY_LEFT])
	if menu=="shop":
		selected=posmod(selected+vertical,4)
		if key in [KEY_J,KEY_ENTER,KEY_SPACE]:
			var purchased:bool=gear.purchase_rare(selected) if story.visitor else gear.buy(selected)
			note("已收入行囊" if purchased else "金币不足或已售罄")
			persist()
		return
	if vertical!=0:
		selected=posmod(selected+vertical,gear.SLOTS.size())
		option=0
	var items:Array=gear.options(selected)
	option=posmod(option+horizontal,items.size())
	if key in [KEY_J,KEY_ENTER,KEY_SPACE,KEY_R]:
		if gear.put(selected,items[option],key==KEY_R):
			menu=""
			apply_gear()
			note("试用中    Enter 保留    Backspace 恢复" if key==KEY_R else "配装已更新")
		else:
			note("持有数量不足")

func _physics_process(dt: float) -> void:
	touch.visible=controls.touch_enabled and menu==""
	touch.position.x=1920 if controls.prefs[6]==1 else 0
	touch.scale.x=-1 if controls.prefs[6]==1 else 1
	touch.modulate.a=[.5,.8,1.][controls.prefs[8]]
	if menu=="loading":
		panel.queue_redraw()
		return
	if menu=="cinema":
		story.tick(dt)
		return
	if menu=="supplies" and not testing:
		play_tick(dt*.2,0.,false,false,false)
		return
	if testing or menu!="":
		return
	var axis:=Input.get_axis("ui_left","ui_right")+float(controls.held(KEY_D))-float(controls.held(KEY_A))
	var joy:=Input.get_joy_axis(0,JOY_AXIS_LEFT_X)
	if absf(joy)>.22:
		axis=signf(joy)
	if touch.axis!=0:
		axis=touch.axis
	var fast:bool=(controls.held(KEY_SHIFT) if controls.prefs[5]==0 else controls.run_toggle or controls.prefs[5]==2) or touch.fast or absf(joy)>.78
	var held:bool=controls.held(KEY_SPACE) or touch.held
	hero.low_input=controls.held(KEY_S) or Input.is_action_pressed("ui_down") or touch.low
	if touch.attack:
		if not powers.strike():
			hero.sword.queued=.15
		touch.attack=false
	play_tick(dt,signf(axis),fast,pressed or touch.pressed,held)
	touch.pressed=false
	pressed=false

func lose() -> void:
	if mirror_trial:
		mirror_end(false,false)
		return
	gear.cancel_use()
	gear.end_trial(false)
	for name in ["力量","幸运","破甲","铁壁"]:
		route.flags[name]=0.
	menu=""
	route.location=Vector2(clampf(last_floor.x,80,1084),270)
	route.die()
	route.remnant["kit"]=gear.current().duplicate()
	for name in ["力量","幸运","破甲","铁壁"]:
		route.flags[name]=0.
	menu=""
	if route.remnant.room==28:
		route.remnant.position=Vector2(835,270)
	hero.reset()
	last_entry=Vector2(130 if route.room==0 else 380,270)
	hero.position=last_entry
	build_room()
	note("残愿留在了昨日")
	persist()

func victory(foe) -> void:
	if mirror_trial:
		mirror_end(true,route.room==29)
		return
	if foe is Remnant:
		route.recover()
		relics.release("残魂",foe.position-Vector2(0,36))
		route.flags["图鉴"]["残魂"]=route.flags["图鉴"].get("残魂",0)+1
		note("残愿已归还")
		persist()
		return
	var id:int=route.room
	route.stats.gold+=12
	route.stats.xp+=25
	route.stats.mp=mini(route.stats.mp+1,gear.max_mp())
	var enemy:String=foe.kind if foe is Creature or foe is Fauna or foe is Knight else "枯骨哨兵"
	route.flags["图鉴"][enemy]=route.flags["图鉴"].get(enemy,0)+1
	var origin:Vector2=foe.position-Vector2(0,8 if foe is Fauna else 39)
	note(enemy+"   +25 经验   +12 金币")
	if foe is Knight and id in Routes.REWARDS:
		route.flags["已胜"+str(id)]=true
		var ability=Routes.REWARDS[id]
		if not route.flags.has(ability):
			relics.spirit(ability,origin)
			note("能力   ·   "+ability+"     "+{6:"K 后撤",10:"S + 空格  滑铲",29:"空中再按空格  踏水"}[id])
			if id==6:
				relics.spirit("背水之誓",origin)
			if id==29:
				route.acquire("沉潮长枪",0)
				if foe.mask_broken:
					route.bag["力量药水"]=route.bag.get("力量药水",0)+1
					story.journal("裂盔","头盔滑落时，守卫向水面俯下了身。盔甲里传出一声叹息。")
				story.begin(4)
		else:
			relics.materialize("力量药水" if id==6 else "小型魔力药",origin.x)
	else:
		var alternate:=false
		if foe is Fauna:
			alternate=foe.was_cut if foe.spider else foe.grounded_kill
		if enemy=="枯骨哨兵" and "王城旧誓" in bonds.live and powers.counter>0:
			alternate=true
		if foe is Creature and foe.role=="crab":
			alternate=foe.cracked
		relics.release(enemy,origin,alternate)
	if route.stats.xp>=100 and route.stats.level<99:
		route.stats.level+=1
		route.stats.xp-=100
		slowed=2.4
		level_light=1.
		note("旅人等级提升    %d"%route.stats.level)
	in_battle=false
	persist()

func play_tick(dt: float, axis: float, fast: bool, jump: bool, held: bool) -> void:
	if freeze>0:
		freeze-=dt
		if jump:
			hero.buffer=.13
		return
	route.flags["游玩秒数"]=route.flags.get("游玩秒数",0.)+dt
	level_light=maxf(0.,level_light-dt/2.4)
	if mirror_trial:
		trial_clock+=dt
	if slowed>0:
		slowed-=dt
		dt*=lerpf(.3,1.,smoothstep(.8,0.,slowed))
	if pending_gear and hero.sword.can_jump() and slide<=0 and reverse<=0 and injured<=0:
		pending_gear=false
		gear.switch()
		apply_gear()
	if hero.sword.can_jump() and (hero.sword.family!=hero.sword.FAMILIES.get(gear.current()[0],"") or hero.sword.guard!=(gear.current()[0]=="旧卫长剑")):
		apply_gear()
	gear.tick(dt)
	ambience.tick(dt)
	events.tick(dt)
	relics.tick(dt)
	bonds.tick(dt)
	if gear.using!="":
		fast=false
		jump=false
		hero.sword.queued=0.
	safe_time-=dt
	injured-=dt
	cooldown-=dt
	special-=dt
	saving-=dt
	remaining-=dt
	transition_time-=dt
	if not powers.shadow and not powers.shell:
		elapsed_mp+=dt
	if elapsed_mp>=5:
		elapsed_mp-=5
		route.stats.mp=mini(gear.max_mp(),route.stats.mp+1)
	if hero.ground:
		spent_jump=false
	if injured>0:
		axis=0
		jump=false
		hero.sword.queued=0.
	hero.reaction="wound" if injured>0 else ""
	hero.reaction_time=.26-injured
	if jump and hero.low_input and hero.ground and route.flags.has("滑铲") and hero.sword.can_jump() and cooldown<=0:
		slide=.4
		if gear.current()[9]=="猎犬扑袭" and route.stats.mp>=4:
			route.stats.mp-=4
			powers.pounce=true
			powers.hit_target.clear()
		last_face=hero.face
		cooldown=.57
		jump=false
	elif jump and not hero.ground and route.flags.has("潮汐之印") and not spent_jump and hero.sword.can_jump() and hero.sword.action!="dive":
		spent_jump=true
		if "月引潮生" in bonds.live:
			for side in [-1,1]:
				powers.spawn("水刃",hero.position,hero.position+Vector2(140*side,-32),.45,18)
		hero.sword.reset()
		hero.velocity.y=-hero.LEAP
		hero.fall_from=hero.position.y
		terrain.splash=hero.position
		terrain.ripple=.42
		jump=false
	if (slide>0 or reverse>0) and injured<=0:
		hero.reaction_set=("guard" if hero.sword.guard else "old") if hero.sword.drawn else ("case" if hero.sword.guard else "rest")
		hero.reaction="slide" if slide>0 else "retreat"
		hero.reaction_time=.4-slide if slide>0 else .32-reverse
		jump=false
		hero.low_input=true
		axis=0
		hero.sword.queued=0
		hero.face=last_face
		if slide>0:
			hero.get_node("Body").shape.size.y=36.
			hero.get_node("Body").position.y=-18.
		var speed:=360. if slide>0 else -337.5
		hero.move_and_collide(Vector2(last_face*speed*minf(dt,maxf(slide,reverse)),0))
		slide-=dt
		reverse-=dt
	if Layout.blocked(self):
		hero.low_input=true
		hero.move_and_collide(Vector2(last_face*dt*160 if slide<=0 else 0.,0))
		hero.get_node("Body").shape.size.y=36.
		hero.get_node("Body").position.y=-18.
	super.step(dt,axis,fast,jump,held)
	if hero.ground and absf(hero.position.y-270)<1 and not Layout.blocked(self):
		last_floor=hero.position
	if route.room==1 and ambience.opening>=0 and hero.position.x>595 and hero.position.x<810:
		hero.position.x=595
	if route.room==10 and not route.flags.has("滑铲") and hero.position.x>720:
		hero.position.x=720
	if hero.ground and axis==0 and "凝胶软靴" in gear.current():
		hero.velocity.x=0
	if hero.position.y>360:
		lose()
		return
	in_battle=false
	var blade=hero.sword
	if blade.active and not echo_armed:
		powers.hit_target.clear()
		whip_echo.clear()
	echo_armed=blade.active
	for foe in fighters:
		if bonds.ignored(foe):
			continue
		foe.tick(dt,hero,true)
		if foe.hp<=0:
			continue
		in_battle=in_battle or foe.aware
		if foe.aware:
			var encountered:String=foe.kind if "kind" in foe else "枯骨哨兵"
			if not route.flags["图鉴"].has(encountered):
				route.flags["图鉴"][encountered]=0
		if not foe is Remnant and not foe is Creature and not foe is Fauna and slide<=0 and hero.position.y>210 and absf(hero.position.x-foe.position.x)<19:
			hero.position.x=foe.position.x+19*signf(hero.position.x-foe.position.x)
		if blade.active:
			blade.hit=foe in powers.hit_target
			if blade.family=="whip" and blade.hit and foe not in whip_echo and blade.frame()>=blade.MOVES[blade.action][1]:
				whip_echo.append(foe)
				if absf(foe.position.x-hero.position.x)<84 and (foe.position.x-hero.position.x)*hero.face>0:
					powers.harm(foe,gear.damage(5),.48,hero.face)
					if foe.hp<=0:
						continue
		if foe.contact(hero):
			powers.hit_target.append(foe)
			var s=hero.sword
			var damage:int=Battle.GUARD_COMBO.get(s.action,Battle.DAMAGE[s.action]) if s.guard else Battle.DAMAGE[s.action]
			var weight:=1.25 if s.guard else 1.
			if route.flags["破甲"]>0:
				weight+=1.
			match s.family:
				"daggers":
					damage=roundi(damage*(1.7 if foe.face==hero.face else .72))
					weight=.65
				"whip":
					damage=roundi(damage*.93)
					if foe is Fauna:
						foe.phase("cut")
				"spear","tide":
					damage=roundi(damage*(1.65 if s.action=="dive" else 1.22))
					if s.family=="tide" and absf(foe.position.x-hero.position.x)>50:
						weight+=1.5
			if foe is Fauna and foe.position.y<223 and powers.hit_target.size()==1:
				route.stats.mp=mini(gear.max_mp(),route.stats.mp+gear.current().count("听风耳坠")+int("风雷相应" in bonds.live))
			if special>0:
				damage=roundi(damage*1.3)
				if powers.counter>0:
					route.stats.mp=mini(gear.max_mp(),route.stats.mp+2)
			if foe is Knight and foe.boss and hero.position.y<225:
				foe.hit_helm(damage)
			var old_hp:int=foe.hp
			foe.take_hit(gear.damage(damage),weight+(2. if special>0 else 0.),hero.face)
			powers.show_number(powers.center(foe)-Vector2(0,32),old_hp-foe.hp)
			freeze=s.MOVES[s.action][3]
			shake=freeze*1.7
			special=0
			if foe.hp==0:
				var was_trial:=mirror_trial
				victory(foe)
				if was_trial:
					return
				continue
		var hurt:int=foe.incoming(hero)
		if foe is Creature and foe.role=="eel" and "绝缘指环" in gear.current():
			hurt=roundi(hurt*.4)
		if powers.shell and hero.low_input and (foe.position.x-hero.position.x)*hero.face>=0 and not (foe is Knight and foe.boss):
			hurt=0
		if hurt>0 and safe_time<=0:
			if reverse>.2:
				if reverse>.24:
					powers.precise()
			else:
				if hero.low_input and "陶纹护腕" in gear.current():
					hurt=roundi(hurt*.75)
				if route.flags["铁壁"]>0:
					hurt=roundi(hurt*.75)
				hurt=maxi(1,hurt-(4 if "传令胸甲" in gear.current() else 0))
				route.stats.hp=maxi(0,route.stats.hp-hurt)
				powers.show_number(hero.position-Vector2(0,72),hurt,true)
				trial_hits+=1
				gear.cancel_use()
				injured=.16 if "湿发披肩" in gear.current() and (foe.position.x-hero.position.x)*hero.face<0 else .26
				slide=0.
				reverse=0.
				safe_time=.68
				hero.reaction_set=("guard" if hero.sword.guard else "old") if hero.sword.drawn else ("case" if hero.sword.guard else "rest")
				hero.sword.reset()
				hero.velocity.x=foe.face*98
				if route.stats.hp==0:
					lose()
					return
		if "低姿反击" in gear.current() and foe.avoided and not foe.struck and foe.frame>=25:
			special=1.4
	powers.tick(dt)
	if route.room==1 and not route.flags.has("吊桥") and hero.sword.active and absf(hero.position.x-554)<72:
		use()
	if menu!="":
		panel.queue_redraw()
		return
	if hero.position.x>1150 and axis>0:
		edge(true)
	elif hero.position.x<37 and axis<0:
		edge(false)
	collect_ready()
	if saving<=0:
		persist()
	terrain.ripple-=dt
	terrain.queue_redraw()
	panel.queue_redraw()

func edge(right: bool) -> void:
	if mirror_trial:
		hero.position.x=1150 if right else 37
		return
	var target:int=terrain.forward() if right else terrain.back()
	if target<0:
		if right and route.room==25 and not route.flags.has("中庭之风"):
			route.flags["中庭之风"]=true
			story.journal("未开的花","一枚白羽从中庭落了下来。城堡更高的地方，有什么醒了。")
			note("第一章   ·   潮汐之印     终")
			persist()
		hero.position.x=1150 if right else 37
		return
	var lock:String=route.exits(route.room).get(target,"")
	if lock!="":
		note("尚不能通过   ·   "+lock)
		hero.position.x=1150 if right else 37
		return
	var landing:=52. if right else 1134.
	if not right and route.room in terrain.PARENT:
		for entry in Layout.ENTRIES.get(target,[]):
			if entry[2]==route.room:
				landing=entry[0]-72.
	go(target,landing)
