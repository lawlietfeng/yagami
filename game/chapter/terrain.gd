extends Node2D
const Road=preload("res://stage/causeway.png")
const Masonry=preload("res://chapter/floor.png")
const Glow=preload("res://stage/halo.png")
const MAIN=[0,1,2,4,5,8,9,10,11,14,15,19,20,17,18,23,24,26,27,28,29]
const PARENT={3:1,6:5,7:5,12:10,13:10,16:15,21:16,22:19,25:24}
var game
var blocks: Array=[]
var splash:=Vector2.ZERO
var ripple:=0.

func branch() -> int:
	return game.Layout.nearest(game)

func forward() -> int:
	if game.route.room==16:
		return 17
	var i:=MAIN.find(game.route.room)
	return MAIN[i+1] if i>=0 and i+1<MAIN.size() else -1

func back() -> int:
	var i:=MAIN.find(game.route.room)
	return MAIN[i-1] if i>0 else PARENT.get(game.route.room,-1)

func beacon(p:Vector2,c:Color) -> void:
	draw_texture_rect(Glow,Rect2(p-Vector2(45,70),Vector2(90,108)),false,c)
	for i in 8:
		var t:=fmod(game.time*.6+i*.13,1.)
		draw_rect(Rect2((p+Vector2(sin(t*7+i)*11,-t*48)).round(),Vector2(1,2)),Color(c,1.-t))
	draw_line(p,p-Vector2(0,26),c,2)
	draw_circle(p-Vector2(0,27),3,Color("fff2bc"))

func _draw() -> void:
	if not game:
		return
	var r=game.route
	var id:int=r.room
	var tone:Color=[Color.WHITE,Color("ffc6af"),Color("a8c3ff"),Color("89d8dc"),Color("c8caff"),Color("87c7ef")][r.area(id)]
	var strips:=blocks.duplicate()
	if absf(game.pan_shift)>.1:
		strips.append(Rect2(-355,270,355,100))
		strips.append(Rect2(1536,270,355,100))
	if game.pan_y>0:
		strips.append(Rect2(0,360,1536,72))
	for box in strips:
		if id==1 and box.position.x==620:
			continue
		if r.area(id)>0:
			var offset:=0.
			while offset<box.size.x:
				var w:=minf(768,box.size.x-offset)
				var stride:=0.
				while stride<box.size.y:
					var height:=minf(90,box.size.y-stride)
					draw_texture_rect_region(Masonry,Rect2(box.position+Vector2(offset,stride),Vector2(w,height)),Rect2(0,90*(r.area(id)-1),w,height),Color(.76,.78,.87))
					stride+=height
				offset+=w
			draw_line(box.position,box.position+Vector2(box.size.x,0),Color("b7976a"))
		elif box.position.y==270:
			draw_texture_rect_region(Road,Rect2(box.position.x,240,box.size.x,120),Rect2(clampf(box.position.x,0,1536-box.size.x),240,box.size.x,120),tone)
		elif box.position.y==360:
			draw_rect(box,Color("150e1e"))
		else:
			var y:=0.
			while y<box.size.y:
				var strip:=minf(65,box.size.y-y)
				draw_texture_rect_region(Road,Rect2(box.position.x,box.position.y+y,box.size.x,strip),Rect2(325,270,box.size.x,strip),tone)
				y+=strip
			draw_line(box.position,box.position+Vector2(box.size.x,0),Color("c89e70"))
	if id in game.bonds.FINDS and not r.flags.has("拾遗"+str(id)):
		var idx:int=game.gear.CATALOG[game.bonds.FINDS[id]][1]-16
		draw_texture_rect_region(game.panel.Extra,Rect2(815,241+sin(game.time*3)*3,28,28),Rect2(idx%4*96,floori(idx/4.)*96,96,96))
		draw_texture_rect(Glow,Rect2(797,218,60,64),false,Color("ffd18097"))
	if id in [4,12,23]:
		beacon(Vector2(695,269),Color("99eac1"))
	if id in r.ALTARS:
		beacon(Vector2(380,269),Color("ffb654"))
	if id in r.SWITCHES and not r.flags.has(r.SWITCHES[id]):
		if id==1:
			draw_line(Vector2(554,-2),Vector2(554,251),Color("201528"),4)
			draw_line(Vector2(553,-2),Vector2(553,251),Color("c58c51"))
		beacon(Vector2(558,267),Color("ff9f40"))
	for entry in game.Layout.ENTRIES.get(id,[]):
		if entry[2] in [13,22] and not r.visited.has(entry[2]):
			for j in 5:
				var p:=Vector2(entry[0]+sin(j*6.1)*18,entry[1]-fmod(game.time*20+j*11,38))
				draw_arc(p,1+j%3,0,TAU,12,Color("89d9e1"))
		else:
			beacon(Vector2(entry[0],entry[1]-3),Color("9cfaff"))
	if id==3 and not r.flags.has("地图残页"):
		beacon(Vector2(550,267),Color("ffd575"))
	if r.remnant.get("room",-1)==id:
		beacon(r.remnant.position,Color("a1cfff"))
	if ripple>0:
		var w:float=1.-ripple/.42
		draw_set_transform(splash,0.,Vector2(1,.28))
		draw_arc(Vector2.ZERO,8+w*42,0,TAU,42,Color(.38,.92,1,1-w),3.)
		draw_set_transform(Vector2.ZERO)
	for enemy in game.fighters:
		if enemy.hp>0 and enemy.since_hit<2 and id!=29:
			var bar:Vector2=enemy.position-Vector2(30,39 if enemy.has_method("phase") else 90)
			draw_rect(Rect2(bar,Vector2(60,4)),Color("170d20"))
			draw_rect(Rect2(bar+Vector2.ONE,Vector2(58.*enemy.hp/(enemy.maximum if "maximum" in enemy else 80),2)),Color("d75747"))
