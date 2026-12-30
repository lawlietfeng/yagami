extends Node2D
## 挥击中的光刃和实体剑共用伤害结算，粒子和余辉仅供显示。
const COLORS = [
	[Color("356aba"),Color("9de6ff"),Color("f7ffff")],
	[Color("a4451a"),Color("ffc762"),Color("fff4bd")],
	[Color("8e174a"),Color("ff658e"),Color("fff4ce")],
	[Color("077664"),Color("57f8c5"),Color("e0ffeb")],
	[Color("c23810"),Color("ffab38"),Color("fffaca")],
	[Color("6034c6"),Color("b391ff"),Color("81faff")],
	[Color("35253c"),Color("ffe3a1"),Color("fffffa")]
]
const DIRECTORY := "res://blade_trial/pixel/"
const SIZE := Vector2(192,160)
const PIVOT := Vector2(66,129)
const MOVES := ["cross","diagonal","lift","duck","rush","rise","fall"]
var slot := 0:
	set(value):
		slot = value
		if is_node_ready():
			load_set()
var enabled := false
var cross_section := Vector3.ZERO
var events: Array[Dictionary] = []
var lit := Node2D.new()
var sheets := {}
var masks: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIRECTORY+"arcs.json"))
var last_contact := -1
@onready var s = get_parent()

var arc_material := ShaderMaterial.new()
var light_material := ShaderMaterial.new()
var blade_power := 0.
var sounds := {}

func _ready() -> void:
	arc_material.shader=load("res://arc.gdshader")
	light_material.shader=arc_material.shader
	light_material.set_shader_parameter("additive",true)
	lit.material=light_material
	for key in ["cut","strike","break","hurt"]:
		var player:=AudioStreamPlayer.new()
		player.stream=load("res://battle/"+key+".wav")
		player.volume_db=-15.
		player.max_polyphony=2
		add_child(player)
		sounds[key]=player
	add_child(lit)
	lit.draw.connect(paint.bind(lit,true))
	process_physics_priority = 90
	load_set()

func load_set() -> void:
	clear()
	material=arc_material if slot<2 else null
	sheets.clear()
	for name in MOVES:
		sheets[name]=load(DIRECTORY+str(slot)+"_"+name+".png")
	for name in ["hit-spark","crit-hit","parry","double-slash","scythe-reap"]:
		sheets[name]=load(DIRECTORY+name+".png")

func refresh() -> void:
	queue_redraw()
	lit.queue_redraw()

func clear() -> void:
	darken()
	for player in sounds.values():
		player.stop()
	enabled=false
	last_contact=-1
	events.clear()
	refresh()

func interrupt() -> void:
	for e in events:
		if e.follow:
			e.follow=false
			e.cut=.045

func advance(dt: float) -> void:
	for i in range(events.size()-1,-1,-1):
		var e: Dictionary=events[i]
		e.t+=dt*e.rate
		if e.cut>0.:
			e.cut=maxf(0.,e.cut-dt)
			e.alpha=e.cut/.045
		if e.t>=.5 or e.alpha<=0.:
			events.remove_at(i)
		elif e.follow:
			if e.id!=s.strike_id or e.t>e.release:
				e.follow=false
			else:
				e.pos=global_position
	refresh()

func track(key: String, index: int) -> void:
	enabled = s.drawn and s.sockets.has(key) and not (key.begins_with("pull_") and index < 2)
	if enabled:
		var row: Array = s.sockets[key][index]
		cross_section = Vector3(row[6]-row[9],row[7]-row[10],row[8]-row[11]).normalized()

func darken() -> void:
	blade_power=0.
	if not is_node_ready():
		return
	s.get_parent().light.set_shader_parameter("blade_power",0.)
	for mat in [arc_material,light_material]:
		mat.set_shader_parameter("samples",0)

func steel_pose(key:String,index:int,cell:Vector2) -> void:
	if slot>1 or not s.show_light or s.family!="":
		if blade_power>0.:
			darken()
		return
	var hero=s.get_parent()
	var row:Array=s.sockets[key][maxi(0,index-1)]
	var speed:float=s.point3.distance_to(Vector3(row[3],row[4],row[5]))
	var window:Array=s.WINDOWS[s.move]
	var release:=1.-smoothstep(float(window[1]),float(window[1]+4),float(index))
	var draw:=smoothstep(float(window[0]-3),float(window[0]),float(index))
	blade_power=draw*release*(.28+.72*smoothstep(2.,22.,speed))
	if key.begins_with("pull_") and index<2:
		blade_power=0.
	var offset:=Vector3(global_position.x,global_position.y,0.)
	hero.light.set_shader_parameter("blade_power",blade_power)
	hero.light.set_shader_parameter("blade_depth",s.Depth)
	hero.light.set_shader_parameter("blade_base",offset+s.grip3)
	hero.light.set_shader_parameter("blade_end",offset+s.point3)
	hero.light.set_shader_parameter("blade_tint",Vector3(.66,.84,1.) if slot==0 else Vector3(1.,.71,.38))
	# 以当前动作的三维刃轨判断遮挡。左右朝向使用各自的采样。
	var points:=PackedVector3Array()
	points.resize(12)
	var count:=0
	for edge in s.trail:
		if edge.id==s.strike_id and count<11:
			points[count]=edge.outer-offset
			count+=1
	points[count]=s.point3
	for mat in [arc_material,light_material]:
		mat.set_shader_parameter("depth_atlas",s.Depth)
		mat.set_shader_parameter("cell",cell)
		mat.set_shader_parameter("origin",Vector2(s.atlas.origin[0],s.atlas.origin[1]))
		mat.set_shader_parameter("cell_size",float(s.atlas.cell))
		mat.set_shader_parameter("path",points)
		mat.set_shader_parameter("samples",count+1)

# 只在刃面掠过光源的短暂几帧提亮实际剑身，深度沿用剑身的遮挡材质。
func bevel() -> void:
	if blade_power<=0. or not s.show_light:
		return
	var origin:=Vector3(global_position.x,global_position.y,-1.5)
	var side:Vector3=cross_section*(1.42 if slot==1 else .69)
	if side.z>0.:
		side=-side
	var a:Vector3=origin+s.grip3.lerp(s.point3,.24)+side
	var b:Vector3=origin+s.grip3.lerp(s.point3,.97)
	var c:=Color("fff0c2") if slot==1 else Color("e6f5ff")
	c.a=blade_power*.92
	var dim:=c
	dim.a*=.27
	s.strip(a-side*.72,b-side*.21,b+side*.19,a+side*.38,dim,c)

func emit_sheet(kind: String, pos: Vector2, face: float, anchor: Vector2, scale_by: Vector2, rate: float, alpha: float, follow:=false) -> void:
	var label := str(slot)+"_"+kind if kind in MOVES else kind
	events.append({"mask":masks.get(label,[]),"kind":kind,"pos":pos,"face":face,"pivot":anchor,"size":scale_by,"rate":rate,
		"alpha":alpha,"t":0.,"follow":follow,"id":s.strike_id,"cut":0.,"release":.16})
	refresh()

func sample(face: float, frame: int, window: Array) -> void:
	if frame!=window[0]-1:
		return
	var key: String="cross" if s.move=="level" else s.move
	var boost := 1.085 if slot==1 else 1.
	emit_sheet(key,global_position,face,PIVOT,Vector2(boost,1.),s.GUARD_RATE if slot==1 else 1.,1.,true)
	var e:Dictionary=events.back()
	e.release=(window[1]-window[0]+3)/60.
	# 横斩与上挑分别对准剑尖经过身体正前方的瞬间。
	e.t=1./60. if key in ["cross","duck","rise","rush"] else 0.
	if key=="lift":
		if slot==5:
			emit_sheet("double-slash",global_position+Vector2(face*8,-13),face,Vector2(52,108),Vector2(1.08,1.1),1.,.90)
		elif slot==6:
			emit_sheet("scythe-reap",global_position+Vector2(face*18,-14),face,Vector2(96,105),Vector2(1.,1.),1.14,.84)

func sheet_frame(e: Dictionary) -> int:
	return clampi(floori(e.t*60.),0,29)

func live_rows(e: Dictionary) -> Array:
	var i:=sheet_frame(e)
	if e.id!=s.strike_id or e.cut>0. or i>=e.mask.size():
		return []
	return e.mask[i]

func has_arc() -> bool:
	for e in events:
		if not live_rows(e).is_empty():
			return true
	return false

# 受击框沿用联调版，按绘制时的原点、朝向和缩放映射到图集。
func hurt_box(foe) -> Rect2:
	var box: Rect2
	if "spider" in foe:
		box=Rect2(foe.global_position-Vector2(21,19),Vector2(42,38))
	elif "width" in foe:
		box=Rect2(foe.global_position-Vector2(foe.width,foe.height),Vector2(foe.width*2,foe.height))
	else:
		box=Rect2(foe.global_position+foe.recoil-Vector2(10,61),Vector2(20,55))
	return box

func arc_contact(foe) -> bool:
	if "width" in foe and foe.role=="ghost" and foe.state=="aim":
		return false
	var box:=hurt_box(foe)
	for e in events:
		var rows:=live_rows(e)
		if rows.is_empty():
			continue
		var origin:Vector2=global_position+(e.pos-global_position).round()
		var scale_by:Vector2=Vector2(e.face,1.)*e.size
		var local_box:=Rect2((box.position-origin)/scale_by+e.pivot,box.size/scale_by).abs()
		if not local_box.intersects(Rect2(Vector2.ZERO,SIZE)):
			continue
		for j in range(0,rows.size(),3):
			var y:float=rows[j]
			if y>=local_box.end.y:
				break
			if y+1.<=local_box.position.y:
				continue
			var left:=maxf(local_box.position.x,rows[j+1])
			var right:=minf(local_box.end.x,rows[j+2])
			if left<right:
				var pixel:=Vector2((left+right)*.5,clampf(y+.5,local_box.position.y,local_box.end.y))
				s.hit=true
				flash_at(origin+(pixel-e.pivot)*scale_by,foe)
				return true
	return false

# 实体剑命中沿用敌人记录的交点，飞行怪和兽类则重取命中的线段。
func blade_contact(foe) -> void:
	if slot>1:
		return
	if not ("spider" in foe or "width" in foe):
		foe.sparks.clear()
		foe.cut_axis=Vector2.ZERO
		flash_at(foe.global_position+foe.contact_point,foe)
		return
	var box:=hurt_box(foe)
	var volume:=AABB(Vector3(box.position.x,box.position.y,-1.),Vector3(box.size.x,box.size.y,2.))
	var base:Vector2=s.get_parent().global_position
	var tip:Vector2=base+s.tip
	for offset:Vector2 in [s.hand,s.previous_tip]:
		var p:Vector2=base+offset
		var hit=volume.intersects_segment(Vector3(p.x,p.y,0.),Vector3(tip.x,tip.y,0.))
		if hit!=null:
			flash_at(Vector2(hit.x,hit.y),foe)
			return
	flash_at(tip.clamp(box.position,box.end),foe)

func surface_for(foe,at:Vector2) -> String:
	if foe==null:
		return "metal"
	if "spider" in foe:
		return "flesh"
	if "actor" in foe:
		return "spirit"
	if "width" in foe:
		match foe.role:
			"ghost": return "spirit"
			"crab": return "shell"
			"slime": return "gel"
			_: return "flesh"
	if "role" in foe or foe.global_position.y-at.y>35.:
		return "metal"
	return "bone"

# 仅根据命中瞬间的动作和目标材质生成碎屑，散落以后不再跟随角色。
const SURFACES={
	"metal":["fff6ce","ffcb71","b76538","strike",6,410.],
	"bone":["f0e3bd","cfc4ab","83746a","break",4,530.],
	"flesh":["e7ad8d","a43b39","622433","hurt",4,360.],
	"spirit":["e3eddf","99b9c3","687691","cut",4,-125.],
	"shell":["e9d6ae","b68465","654448","break",5,540.],
	"gel":["d4ebe9","6facb1","4c6d83","cut",4,275.]
}

func impact_data(e:Dictionary,foe) -> void:
	var surface:=surface_for(foe,e.pos)
	var style:Array=SURFACES[surface]
	var heavy:bool=slot==1 or s.move=="lift"
	var axis:Vector2=Vector2(e.face,0.)
	match s.move:
		"lift","rise": axis=Vector2(e.face*.45,-.9)
		"diagonal","fall": axis=Vector2(e.face*.66,.75)
	e.surface=surface
	e.axis=axis
	e.force=1.22 if heavy else 1.
	e.bits=[]
	var n:int=style[4]+(2 if heavy else 0)
	for i in n:
		var a:float=sin(i*4.35+s.strike_id)*1.35
		var v:Vector2=axis.rotated(a)*(44.+float((i*31+13)%92))*e.force
		v.y-=32.
		if surface=="spirit":
			v*=.46
		e.bits.append(v)
	if last_contact!=s.strike_id:
		var sound=sounds[style[3]]
		sound.pitch_scale=.89 if heavy else 1.08
		sound.play()

func paint_impact(node:Node2D,e:Dictionary) -> void:
	var t:float=e.t
	if t>.21:
		return
	var style:Array=SURFACES[e.surface]
	var axis:Vector2=e.axis
	var core:=Color(style[0])
	var metal:bool=e.surface=="metal"
	if t<.055:
		var span:float=(9. if metal else 6.)*e.force*(1.-t/.055)
		var edge:=axis*span
		var side:=axis.orthogonal()*minf(1.6,span*.32)
		node.draw_colored_polygon(PackedVector2Array([-edge,side,edge,-side]),core)
		if metal:
			node.draw_line(-side*2.,side*2.,Color(style[1]),1.)
	for i in e.bits.size():
		var life:float=.115+.023*(i%5)
		if t>=life:
			continue
		var v:Vector2=e.bits[i]
		var p:Vector2=(v*t+Vector2(0.,style[5]*.5*t*t)).round()
		var color:=Color(style[1] if t<life*.56 else style[2])
		color.a=1.-smoothstep(life*.55,life,t)
		if metal or e.surface=="spirit":
			var length:float=(.04 if metal else .06)*(1.-t/life)
			node.draw_line(p,(p-v*length).round(),color,1.)
		else:
			var size:=Vector2(2.,1.) if i%2==0 and t<life*.65 else Vector2.ONE
			node.draw_rect(Rect2(p,size),color)

func contact() -> void:
	if s.family!="" or not s.hit or s.move=="" or last_contact==s.strike_id:
		return
	flash_at(global_position+s.hand.lerp(s.tip,.68))

func flash_at(at: Vector2,foe=null) -> void:
	var hero=s.get_parent()
	var kind: String="hit-spark"
	if s.move=="lift":
		kind="parry" if slot==4 else "crit-hit"
	var amount := .74 if kind=="hit-spark" else .66
	emit_sheet(kind,at,hero.face,Vector2(88,76),Vector2.ONE*amount,1.16,1.)
	if slot<2:
		impact_data(events.back(),foe)
	last_contact=s.strike_id

func _physics_process(_dt: float) -> void:
	# 章节脚本在角色更新之后确认碰撞，在顿帧前把光点落到命中处。
	contact()

func paint(node: Node2D, glow: bool) -> void:
	if not s.show_light or s.family!="":
		return
	for e in events:
		if e.has("surface"):
			if not glow:
				node.draw_set_transform((e.pos-global_position).round())
				paint_impact(node,e)
			continue
		var i:=sheet_frame(e)
		var uv:=Vector2(i%6,floori(i/6.)+(5 if glow else 0))*SIZE
		var alpha:float=e.alpha*(.74 if glow else 1.)*(1.-smoothstep(.37,.5,e.t))
		if slot<2 and e.kind in MOVES:
			alpha*=.30 if glow else .93
		node.draw_set_transform((e.pos-global_position).round(),0.,Vector2(e.face,1.)*e.size)
		node.draw_texture_rect_region(sheets[e.kind],Rect2(-e.pivot,SIZE),Rect2(uv,SIZE),Color(1.,1.,1.,alpha))
	node.draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	paint(self,false)

# 剑身沿实际双刃截面投影，仍由原始每帧深度图处理人物前后关系。
func paint_weapon() -> void:
	if not enabled or s.get_parent().reaction != "" or s.action=="sheathe":
		return
	if slot<2:
		bevel()
		return
	var grip: Vector3 = s.grip3+Vector3(global_position.x,global_position.y,-1.8)
	var axis: Vector3 = (s.point3-s.grip3).normalized()
	var side := cross_section
	var c: Array = COLORS[slot]
	var profile: Array
	match slot:
		2: profile = [[3.,1.],[6.,1.6],[10.,.86],[33.,.6],[37.,.02]]
		3: profile = [[3.,1.],[7.,3.6],[11.,2.1],[29.,2.],[32.,3.],[37.,.02]]
		4: profile = [[3.,1.],[9.,3.],[13.,1.4],[22.,2.3],[29.,1.3],[33.,1.7],[37.,.02]]
		5: profile = [[3.,1.],[7.,2.4],[11.,1.2],[26.,1.9],[31.,2.6],[37.,.02]]
		_: profile = [[3.,1.],[7.,3.5],[21.,2.6],[23.,1.6],[26.,2.7],[32.,2.3],[37.,.02]]
	for i in range(1,profile.size()):
		var a: Vector3 = grip+axis*profile[i-1][0]
		var b: Vector3 = grip+axis*profile[i][0]
		var va: Vector3 = side*profile[i-1][1]
		var vb: Vector3 = side*profile[i][1]
		s.strip(a-va,b-vb,b,a,c[0],c[1])
		s.strip(a,b,b+vb,a+va,c[1],c[2])
		if slot==6 or slot==5:
			s.strip(a-va*.25,b-vb*.25,b+vb*.25,a+va*.25,Color("17152f"),c[0])
	var base := grip+axis*3.7
	for signum in [-1.,1.]:
		var end: Vector3 = base+side*signum*[0.,0.,4.5,7.,5.,6.,8.][slot]+axis*(5. if slot in [3,6] else -2.)
		s.strip(base-axis*1.3,end-axis*.6,end+axis*.6,base+axis*1.3,c[1],c[2])
