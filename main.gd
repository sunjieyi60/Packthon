extends "res://mechanisms.gd"

const ENTRY := [7,0]
const TITLES := ["同屏双人","丘比特教学","双人成就","局域网联机"]
const SHORTCUTS := ["","Q","C","F"]
var focus_y := 0.0
var focus_velocity := 0.0
var pressed_card := -1
var hover_card := -1
@export var start_in_tutorial := false
const Lan = preload("res://lan.gd")
var talk := preload("res://conversation.gd").new()
var lan := Lan.new()
var lobby := preload("res://lobby.gd").new()
var album := false
var home := true
var selected := 0
var logo_font := SystemFont.new()

func _ready() -> void:
	super()
	lan.name="Session"
	add_child(lan)
	add_child(talk)
	talk.setup(self)
	var overlay:=CanvasLayer.new()
	overlay.layer=talk.layer+1
	add_child(overlay)
	overlay.add_child(badge_view)
	badge_view.draw.connect(draw_badge)
	add_child(lobby)
	lobby.setup(lan,font)
	logo_font.font_names = font.font_names
	logo_font.font_weight = 900
	if start_in_tutorial:
		enter(1)
	else:
		show_home()

func reset_room(index:int,retry:=false) -> void:
	talk.reset()
	super(index,retry)

func show_home() -> void:
	pressed_card = -1
	hover_card = -1
	home = true
	album = false
	reset_room(7)
	for p in pair: p.freeze = true
	angel = Vector2(155,57)
	queue_redraw()

func enter(index: int) -> void:
	pressed_card = -1
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	if index==3:
		lan.close()
		return
	selected = index
	album = index==2
	if album: return
	home = false
	reset_room(ENTRY[selected])
	angel = Vector2(54,64)
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func play_room(index:int) -> void:
	if local_slot==0: lan.new_round(index)
	elif local_slot<0: reset_room(index)

func direction(i: int) -> Vector2:
	if local_slot==0 and i==1: return lan.remote_dir
	return super(i)

func attraction_held() -> bool:
	if first_step() or (stage==7 and in_heart_gap()): return false
	if local_slot==0: return lan.remote_pull if rock==0 else Input.is_key_pressed(KEY_Q)
	return super()

func _physics_process(dt: float) -> void:
	badge_view.visible=not home and campaign()
	if badge_view.visible: tick_badges(dt)
	if lan.mode==Lan.Mode.GUEST:
		lan.guest_step(dt)
		return
	if lan.mode==Lan.Mode.HOST:
		lan.before_step()
		super(dt)
		talk.refresh()
		lan.send_world()
		return
	if home:
		clock += dt
		# Critically damped focus, preserving velocity on direction changes.
		var delta_y := focus_y-selected*78.0
		var c := focus_velocity+26.0*delta_y
		var decay := exp(-26.0*dt)
		focus_y = selected*78.0+(delta_y+c*dt)*decay
		focus_velocity = (focus_velocity-26.0*c*dt)*decay
		queue_redraw()
	else:
		super(dt)
		talk.refresh()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.echo: return
	if finished and campaign() and event.keycode!=KEY_ESCAPE:
		if event.pressed and talk.step==talk.Step.DONE and local_slot!=1:
			if event.keycode==KEY_SPACE: talk.submit()
			elif event.keycode==KEY_R: play_room(stage)
		return
	if lan.active():
		if toggle_skills(event): return
		if event.pressed and event.keycode==KEY_ESCAPE:
			lan.close("",true)
		else:
			lan.key(event)
		return
	if lan.mode!=Lan.Mode.OFF:
		if event.pressed and event.keycode==KEY_ESCAPE: lobby.cancel()
		return
	if album:
		if event.pressed: album=false
		return
	if not home:
		if event.keycode==KEY_3: return
		if event.pressed and event.keycode==KEY_ENTER and (stage<5 or rope_lesson()):
			enter(0)
			return
		if event.pressed and event.keycode==KEY_ESCAPE:
			show_home()
		else:
			super(event)
		return
	if not event.pressed: return
	match event.keycode:
		KEY_1,KEY_2,KEY_3:
			choose_room(event.keycode-KEY_1)
		KEY_LEFT,KEY_UP,KEY_A,KEY_W: selected=posmod(selected-1,TITLES.size())
		KEY_RIGHT,KEY_DOWN,KEY_D,KEY_S: selected=(selected+1)%TITLES.size()
		KEY_E,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: enter(selected)
		KEY_L,KEY_F: enter(3)
		KEY_T,KEY_Q: enter(1)
		KEY_C: enter(2)

func choose_room(i:int) -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	pressed_card=-1
	hover_card=-1
	selected=0
	home=false
	reset_room(ROOMS[i])

func shortcut(i:int) -> Rect2:
	return Rect2(590+i*215,575,202,72)

func card(i: int) -> Rect2:
	return Rect2(94,260+i*78,410,68)

func _unhandled_input(event: InputEvent) -> void:
	if lan.mode!=Lan.Mode.OFF or not home: return
	if album:
		if event is InputEventMouseButton and event.pressed: album=false
		return
	if not (event is InputEventMouseMotion or event is InputEventMouseButton): return
	hover_card=-1
	for i in TITLES.size():
		if card(i).grow(4).has_point(event.position):
			hover_card=i
			selected=i
			break
	for i in ROOMS.size():
		if shortcut(i).has_point(event.position): hover_card=TITLES.size()+i
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hover_card>=0 else Input.CURSOR_ARROW)
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			pressed_card=hover_card
		else:
			var target:=pressed_card
			pressed_card=-1
			if target>=0 and target==hover_card:
				if target>=TITLES.size(): choose_room(target-TITLES.size())
				else: enter(target)
	queue_redraw()

func rounded(rect: Rect2, color: Color, radius: int) -> void:
	var style:=StyleBoxFlat.new()
	style.bg_color=color
	style.set_corner_radius_all(radius)
	draw_style_box(style,rect)

func _draw() -> void:
	if album:
		draw_album()
		return
	if not home:
		super()
		return
	draw_set_transform(Vector2.ZERO,0,Vector2(4,4))
	draw_texture(SKY,Vector2.ZERO)
	for j in 32:
		var point:=Vector2(147+(j*59+j*j*7)%172,14+(j*19+j*j*5)%92)
		if j%5==0: star(point,IVORY)
		else: dot(point,IVORY)
	for x in 320:
		dot(Vector2(x,0),Color(Color("241f3e"),0.92*(1.0-smoothstep(66,200,x))),1,180)
	# The playable pair share one rope across the gap.
	for i in 2:
		var x:=168+96*i
		var y:=125-20*i
		draw_set_transform(Vector2(x,y)*4,0,Vector2(4,4))
		garden(0,0,56)
	draw_set_transform(Vector2.ZERO,0,Vector2(4,4))
	for j in 94:
		var t:=j/93.0
		var q:=Vector2(197+j,107-20*t+sin(t*PI)*(22+sin(clock*1.6)*1.5))
		dot(q,DARK,2,3)
		dot(q+Vector2.DOWN,COLORS[(j/6)%2],2)
	jewel(Vector2(244,119+round(sin(clock*1.6))))
	for i in 2:
		var pos:=Vector2(197+93*i,107-20*i)
		draw_set_transform(pos*4,0,Vector2(12 if i==0 else -12,12))
		draw_texture_rect_region(ATLAS[i],Rect2(-12,-12,24,24),Rect2((int(clock*4)+i)%4*24,0,24,24))
	draw_set_transform(Vector2.ZERO)
	var title:="爱的物理学"
	draw_string(logo_font,Vector2(91,165),title,HORIZONTAL_ALIGNMENT_LEFT,-1,84,IVORY)
	draw_string(font,Vector2(98,211),"你先过去，我拉着你。",HORIZONTAL_ALIGNMENT_LEFT,-1,23,Color("eed5ce"))
	rounded(Rect2(86,252,426,318),Color("241c38b0"),26)
	var focus:=card(0)
	focus.position.y+=focus_y
	var down:=pressed_card==selected and hover_card==selected
	rounded(focus.grow(-3 if down else 0),GOLD if down else IVORY,19)
	for i in TITLES.size():
		var rect:=card(i)
		var active:=absf(rect.position.y-focus.position.y)<34
		var ink:=DARK if active else IVORY
		var y:=rect.get_center().y
		draw_string(font,Vector2(124,y+9),TITLES[i],HORIZONTAL_ALIGNMENT_LEFT,-1,25,ink)
		var key:String=SHORTCUTS[i] if i!=0 else ("E" if selected==0 else "")
		if key!="":
			rounded(Rect2(443,y-17,36,34),Color(ink,0.14),9)
			label(key,461,y+7,19,ink)
		if i==2: label("%d / %d" % [badges.size(),AWARDS.size()],359,y+7,18,ink)
	draw_string(font,Vector2(99,629),"W S   选择      E   确认      1 / 2 / 3   选关",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("ede4fa"))
	for i in ROOMS.size():
		var rect:=shortcut(i)
		var active:=hover_card==TITLES.size()+i
		rounded(rect,GOLD if active else Color("29233eef"),14)
		stamps.paint(self,ROOM_ICONS[ROOMS[i]],rect.position+Vector2(10,12),3)
		var room_title:String=ROOM_NAMES[ROOMS[i]].substr(2).replace(" ","")
		draw_string(font,rect.position+Vector2(69,26),"0%d" % (i+1),0,-1,16,DARK if active else GOLD)
		draw_string(font,rect.position+Vector2(69,53),room_title,0,-1,20,DARK if active else IVORY)
