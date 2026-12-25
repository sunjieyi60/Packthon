extends "res://shoulder.gd"

const ENTRY := [0,6,5]
const TITLES := ["丘比特的第一课","踩在我的肩膀上","悬崖自由练习"]
const TAGS := ["序章","关卡 03","练习场"]
@export var start_in_tutorial := false
const Lan = preload("res://lan.gd")
const LOBBY_RECT = Rect2(930,30,306,62)
var lan := Lan.new()
var lobby := preload("res://lobby.gd").new()
var home := true
var selected := 0
var logo_font := SystemFont.new()

func _ready() -> void:
	super()
	lan.name="Session"
	add_child(lan)
	add_child(lobby)
	lobby.setup(lan,font)
	logo_font.font_names = font.font_names
	logo_font.font_weight = 900
	if start_in_tutorial:
		enter(0)
	else:
		show_home()

func show_home() -> void:
	home = true
	reset_room(6)
	for p in pair: p.freeze = true
	angel = Vector2(155,57)
	queue_redraw()

func enter(index: int) -> void:
	selected = index
	home = false
	reset_room(ENTRY[selected])
	angel = Vector2(54,64)
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func direction(i: int) -> Vector2:
	if local_slot==0 and i==1: return lan.remote_dir
	return super(i)

func attraction_held() -> bool:
	if local_slot==0: return Input.is_key_pressed(KEY_E) or lan.remote_pull
	return super()

func _physics_process(dt: float) -> void:
	if lan.mode==Lan.Mode.GUEST:
		lan.guest_step(dt)
		return
	if lan.mode==Lan.Mode.HOST:
		lan.before_step()
		super(dt)
		lan.send_world()
		return
	if home:
		clock += dt
		queue_redraw()
	else:
		super(dt)

func _unhandled_key_input(event: InputEvent) -> void:
	if event.echo: return
	if lan.active():
		if event.pressed and event.keycode==KEY_ESCAPE:
			lan.close("",true)
		else:
			lan.key(event)
		return
	if lan.mode!=Lan.Mode.OFF:
		if event.pressed and event.keycode==KEY_ESCAPE: lobby.cancel()
		return
	if not home:
		if event.pressed and event.keycode==KEY_ESCAPE:
			show_home()
		else:
			super(event)
		return
	if not event.pressed: return
	match event.keycode:
		KEY_LEFT,KEY_UP,KEY_A,KEY_W: selected=posmod(selected-1,3)
		KEY_RIGHT,KEY_DOWN,KEY_D,KEY_S: selected=(selected+1)%3
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: enter(selected)
		KEY_L: lan.close()
		KEY_T: enter(0)
		KEY_3: enter(1)
		KEY_F: enter(2)

func card(i: int) -> Rect2:
	return Rect2(61+i*398,570,362,94)

func _unhandled_input(event: InputEvent) -> void:
	if lan.mode!=Lan.Mode.OFF or not home or not (event is InputEventMouseMotion or event is InputEventMouseButton): return
	if LOBBY_RECT.has_point(event.position):
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			Input.set_default_cursor_shape(Input.CURSOR_ARROW)
			lan.close()
		return
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	for i in 3:
		if card(i).has_point(event.position):
			selected = i
			Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)
			if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
				enter(i)
			return
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _draw() -> void:
	if not home:
		super()
		return
	draw_set_transform(Vector2.ZERO,0,Vector2(4,4))
	draw_texture(SKY,Vector2.ZERO)
	draw_texture(STATION,Vector2.ZERO)
	atmosphere()
	# Airmail trail and the two waiting couriers.
	for i in 48:
		var t := i/48.0
		var v := Vector2(96+t*103,126-43*sin(t*PI)-t*38)
		if i%3==0: dot(v,IVORY,2,1)
	for i in 2:
		var v := Vector2(97+44*i,129)
		draw_set_transform(v*4,0,Vector2(6 if i==0 else -6,6))
		draw_texture_rect_region(ATLAS[i],Rect2(-12,-12,24,24),Rect2((int(clock*4)+i)%4*24,0,24,24))
	draw_set_transform(Vector2(798,301+round(sin(clock*2.7)*4)*4),0,Vector2(6,6))
	guide_sprite(Vector2.ZERO)
	draw_set_transform(Vector2.ZERO)
	var title := "爱的物理学"
	var sz := 105
	var x := 450-logo_font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x/2
	var pos := Vector2(x,229)
	for offset in [12,6,0]:
		draw_string_outline(logo_font,pos+Vector2(0,offset),title,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,15,DARK)
	draw_string(logo_font,pos+Vector2(0,8),title,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color("d26c53"))
	draw_string(logo_font,pos,title,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,IVORY)
	panel(307,60,286,44)
	label("✦   云 端 邮 局   ✦",450,90,21,GOLD)
	label("两位邮差，一封情书。",450,297,25,DARK)
	draw_rect(Rect2(0,552,1280,168),DARK)
	for i in 3:
		var rect := card(i)
		var active := selected==i
		var c := IVORY if active else Color("514263")
		if active: rect.position.y-=5
		draw_rect(rect.grow(-4),c)
		for edge in [rect.position.x,rect.end.x-8]:
			for j in 6: draw_rect(Rect2(edge,rect.position.y+7+j*14,8,9),c)
		var center := rect.get_center()
		label(TAGS[i],center.x,center.y-10,17,Color("a74641") if active else GOLD)
		label(TITLES[i],center.x,center.y+23,24,DARK if active else IVORY)
		if active:
			draw_set_transform(Vector2.ZERO,0,Vector2(4,4))
			var a := Vector2(rect.position.x/4+10,center.y/4+2)
			for j in 5: dot(a+Vector2(j,j-4),Color("cf4744"),1,9-2*j)
			draw_set_transform(Vector2.ZERO)
	label("←  →   选择      Enter   开始      ·      本地双人",640,700,18,IVORY)

	panel(930,30,306,62)
	label("L    局域网双人   →",1083,70,23,GOLD if LOBBY_RECT.has_point(get_local_mouse_position()) else IVORY)
