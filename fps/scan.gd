extends Control

# A local overlay. Only the host decides what a runner can actually use.
const Item = preload("res://loadout.gd").Item
const ICE := Color("71ffea")
const AMBER := Color("ffc06e")
const VIOLET := Color("e1abff")
var tags := []
var mode := 0

func mark(m,where: Vector3,title: String,color: Color,limit: float,clear := true):
	var cam: Camera3D = m.game.cam
	var distance := cam.position.distance_to(where)
	if distance>limit or cam.is_position_behind(where):
		return
	if clear and not m.visible_between(cam.position,where.lerp(cam.position,0.04)):
		return
	var screen := cam.unproject_position(where)
	if get_viewport_rect().has_point(screen):
		tags.append([screen,title+"   %.1f m"%distance,color])

func display(m,id: int):
	var w: Dictionary = m.state
	mode = w.people[id].view
	visible = mode!=0
	if not visible:
		return
	tags.clear()
	var g = m.gear
	match mode:
		Item.DECK:
			for key in g.targets:
				if g.visible(m,m.game.cam.position,key):
					mark(m,g.targets[key],g.DEVICES[key][0],ICE if g.unavailable(m,key)=="" else AMBER,8,false)
		Item.SCOUT,Item.SENSE:
			mark(m,m.GUARD,"Ausgabe",AMBER,13)
			mark(m,w.kade.at+Vector3.UP*1.6,"Kade",AMBER,13)
			if w.loop<=0:
				mark(m,m.sensor,"Kamera",AMBER,13)
			if not w.destroyed and w.stun<=0:
				mark(m,m.venue.bot,"Wächter",AMBER,13)
			if m.response.on_site(w):
				for i in 2:
					if m.response.able(w,i):
						mark(m,m.response.position(w,i)+Vector3.UP*1.5,"Eingreifteam",AMBER,13)
			if w.sensor_time<=0:
				for x in m.scene.plan.run.beams:
					mark(m,Vector3(x,-2.62,8.5),"Laser",AMBER,12)
			if mode==Item.SCOUT:
				mark(m,m.gala.venn_at(w),"Venn",ICE,13)
				if w.owner==0 and not w.shipping:
					mark(m,w.card+Vector3.UP*0.15,"Keycard",ICE,10)
		Item.ASTRAL:
			mark(m,m.GUARD,"Wache · "+("abgelenkt" if w.talk>0 else "wach"),VIOLET,14,false)
			mark(m,m.gala.venn_at(w),"Venn",VIOLET,14,false)
			mark(m,w.kade.at+Vector3.UP*1.56,"Kade · "+("abgelenkt" if w.kade.distracted>0 else "wach"),VIOLET,14,false)
			for i in m.wardrobe.attendants.size():
				mark(m,m.wardrobe.attendants[i].position+Vector3.UP*1.5,"Personal",VIOLET,14,false)
			for peer in m.game.runners:
				if id!=peer and w.people.has(peer):
					mark(m,m.game.runners[peer].body.position+Vector3.UP*1.5,"Crew · "+("am Boden" if w.people[peer].down>0 else ("verletzt" if w.people[peer].injury>0 else "stabil")),ICE,14,false)
			mark(m,g.watcher(w),"Watcher",AMBER,14,false)
			if not w.unlocked:
				mark(m,m.venue.gate.position,"Manabarriere",VIOLET,14,false)
	queue_redraw()

func _draw():
	if mode==Item.ASTRAL:
		draw_rect(Rect2(Vector2.ZERO,size),Color("481f724f"))
	elif mode in [Item.SCOUT,Item.DECK]:
		draw_rect(Rect2(Vector2.ZERO,size),Color("056c871f"))
		for x in [42,size.x-42]:
			for y in [42,size.y-42]:
				var pos := Vector2(x,y)
				draw_line(pos,pos+Vector2.RIGHT*signf(size.x/2-x)*46,ICE,2)
				draw_line(pos,pos+Vector2.DOWN*signf(size.y/2-y)*46,ICE,2)
	var font := ThemeDB.fallback_font
	var used := []
	for tag in tags:
		var point: Vector2 = tag[0]
		var tint: Color = tag[2]
		draw_arc(point,13,0,TAU,32,tint,2,true)
		if mode==Item.ASTRAL:
			for j in 4:
				draw_circle(point,24+j*9,Color(tint,0.08))
		var width := font.get_string_size(tag[1],HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+20
		var pos := Vector2(clampf(point.x+22,8,size.x-width-8),clampf(point.y-51,10,size.y-124))
		var rect := Rect2(pos,Vector2(width,30))
		for other in used:
			if rect.intersects(other):
				rect.position.y = other.end.y+4
		if rect.end.y>size.y-48:
			continue
		used.append(rect)
		draw_line(point,rect.get_center(),Color(tint,0.67),1.5)
		draw_rect(rect,Color("071523ee"))
		draw_string(font,rect.position+Vector2(10,20),tag[1],HORIZONTAL_ALIGNMENT_LEFT,-1,15,tint)
