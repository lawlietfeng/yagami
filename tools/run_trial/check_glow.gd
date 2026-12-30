extends SceneTree
## 只切换光晕层，比较同一帧透明视口的颜色和遮挡，不保存画面。
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var trial = load("res://trial.tscn").instantiate()
	root.add_child(trial)
	await physics_frame
	var world = trial.world
	world.set_physics_process(false)
	world.set_process(false)
	var hero=world.hero
	var fx=hero.sword.fx
	var field=world.field
	field.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	var errors:=0
	for i in 7:
		trial.selector.choose(i)
		for kind in ["cross","lift","hit-spark"]:
			fx.clear()
			var flash:bool=kind=="hit-spark"
			var pivot:Vector2=Vector2(88,76) if flash else fx.PIVOT
			fx.emit_sheet(kind,fx.global_position+Vector2(35,-45) if flash else fx.global_position,1.,pivot,Vector2.ONE,1.,1.)
			fx.events[0].t=.025 if flash else .104
			fx.lit.visible=false
			await RenderingServer.frame_post_draw
			var before=field.get_texture().get_image()
			fx.lit.visible=true
			await RenderingServer.frame_post_draw
			var after=field.get_texture().get_image()
			var occluded:=0
			var brighter:=0
			var darker:=0
			var center:Vector2i=Vector2i(fx.get_global_transform_with_canvas().origin)
			for y in range(maxi(0,center.y-132),mini(after.get_height(),center.y+22)):
				for x in range(maxi(0,center.x-50),mini(after.get_width(),center.x+126)):
					var a:Color=before.get_pixel(x,y)
					var b:Color=after.get_pixel(x,y)
					if b.a8>a.a8+1: occluded+=1
					if b.r8>a.r8+2 or b.g8>a.g8+2 or b.b8>a.b8+2: brighter+=1
					if b.r8<a.r8-1 or b.g8<a.g8-1 or b.b8<a.b8-1: darker+=1
			print(i+1," ",kind," 遮挡 ",occluded," 增亮 ",brighter," 变暗 ",darker)
			if occluded>0 or brighter<5 or darker>0: errors+=1
	# 单独开关角色局部反光，排除剑弧和光晕对像素计数的影响。
	for slot in [0,1]:
		trial.selector.choose(slot)
		for face in [-1.,1.]:
			hero.reset()
			hero.face=face
			hero.position=Vector2(235,270)
			hero.sword.drawn=true
			hero.sword.begin_strike("diagonal",0.,face,false)
			for j in (15 if slot==1 else 14):
				hero.advance(1./120.,0.,false,false,true,j/120.,0.)
			var power:float=fx.blade_power
			hero.light.set_shader_parameter("blade_power",0.)
			await RenderingServer.frame_post_draw
			var before=field.get_texture().get_image()
			hero.light.set_shader_parameter("blade_power",power)
			await RenderingServer.frame_post_draw
			var after=field.get_texture().get_image()
			var center:=Vector2i(fx.get_global_transform_with_canvas().origin)
			var changed:=0
			for y in range(maxi(center.y-82,0),mini(center.y,after.get_height())):
				for x in range(maxi(center.x-32,0),mini(center.x+32,after.get_width())):
					var a:Color=before.get_pixel(x,y)
					var b:Color=after.get_pixel(x,y)
					if b.r8>a.r8+2 or b.g8>a.g8+2 or b.b8>a.b8+2:
						changed+=1
			print("旅人受光 ",slot+1," 朝向 ",face," 增亮 ",changed)
			if changed<5 or power<=0.:
				errors+=1
			hero.sword.cancel()
			if hero.light.get_shader_parameter("blade_power")!=0.:
				errors+=1
	print("光层检查失败 ",errors)
	quit(int(errors>0))
