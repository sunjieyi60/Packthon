extends Node2D

const Heart = preload("res://heart.gd")
const INK := Color("413956")
const PAPER := Color("fffaf4")
const NAMES := ["跳跃换位","连接","吸引","互斥","坚定不移","自由练习"]
var pair: Array[RigidBody2D] = []
var stage := 0
var clock := 0.0
var elapsed := 0.0
var done := 0.0
var phase := 0
var turn := 0
var gap := 0.0
const LINK_RANGE := 350.0
const REACH := 540.0
const BURST := 190.0
const KEYS := [[KEY_A,KEY_D,KEY_W,KEY_S,KEY_Q,KEY_E,KEY_C],
	[KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_J,KEY_K,KEY_L]]
var linked := false
var aiming := [false,false]
var aim := [Vector2.RIGHT,Vector2.LEFT]
var sucking := false
var cooldown := 0.0
var notice := ""
var notice_time := 0.0
var floor_root: Node2D
var font: SystemFont
var debug := false

func _ready() -> void:
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Heiti SC","PingFang SC","Microsoft YaHei","Noto Sans CJK SC"])
	for i in 2:
		var p = Heart.new()
		p.setup(i)
		add_child(p)
		pair.append(p)
	reset_room(0)

func block(rect: Rect2, floor_tile := true) -> void:
	var body := StaticBody2D.new()
	if floor_tile:
		body.add_to_group("floor")
	var hit := CollisionShape2D.new()
	hit.shape = RectangleShape2D.new()
	hit.shape.size = rect.size
	body.position = rect.get_center()
	body.add_child(hit)
	floor_root.add_child(body)

func reset_room(index: int, retry := false) -> void:
	if not retry:
		turn = 0
	stage = index
	phase = 0
	elapsed = 0
	done = 0
	linked = false
	aiming = [false,false]
	aim = [Vector2.RIGHT,Vector2.LEFT]
	sucking = false
	cooldown = 0
	notice_time = 0
	if floor_root:
		remove_child(floor_root)
		floor_root.queue_free()
	floor_root = Node2D.new()
	add_child(floor_root)
	block(Rect2(-40,0,64,820),false)
	block(Rect2(1256,0,64,820),false)
	if stage == 6:
		block(Rect2(0,552,1280,300))
		block(Rect2(768,408,512,400))
	elif stage == 5:
		block(Rect2(0,410,540,420))
		block(Rect2(820,410,460,420))
	else:
		block(Rect2(0,510,1280,320))
	var start: Vector2 = [Vector2(540,740),Vector2(515,765),Vector2(420,860),Vector2(580,700),Vector2(568,712),Vector2(380,490),Vector2(576,672)][stage]
	for i in 2:
		var p = pair[i]
		p.pin(false)
		p.visible = stage != 6
		p.position = Vector2(start[i],528 if stage == 6 else (386 if stage == 5 else 486))
		PhysicsServer2D.body_set_state(p.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, p.global_transform)
		PhysicsServer2D.body_set_state(p.get_rid(), PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY, Vector2.ZERO)
		p.reset_physics_interpolation()
	gap = start.y-start.x

func hint(text: String) -> void:
	notice = text
	notice_time = 1.1

func direction(i: int) -> Vector2:
	var k = KEYS[i]
	return Vector2(int(Input.is_key_pressed(k[1]))-int(Input.is_key_pressed(k[0])),
		int(Input.is_key_pressed(k[3]))-int(Input.is_key_pressed(k[2]))).normalized()

func aligned(i: int) -> bool:
	var diff: Vector2 = pair[1-i].position-pair[i].position
	return diff.length() <= LINK_RANGE and aim[i].dot(diff.normalized()) >= 0.92

func _unhandled_key_input(event: InputEvent) -> void:
	if event.echo:
		return
	if event.pressed:
		match event.keycode:
			KEY_R: reset_room(stage,true)
			KEY_T: reset_room(0)
			KEY_F: reset_room(5)
			KEY_F3: debug = not debug
	if done > 0:
		return
	for i in 2:
		apply_action(i, KEYS[i].find(event.keycode), event.pressed)

func apply_action(i: int, button: int, pressed: bool) -> void:
	var p = pair[i]
	if button == 4 and stage >= 1:
		if pressed:
			if linked:
				linked = false
				aiming = [false,false]
				hint("已松开连接")
			else:
				aiming[i] = true
		elif aiming[i]:
			aiming[i] = false
			if aligned(i):
				linked = true
				aiming = [false,false]
			else:
				hint("距离太远，先靠近" if gap > LINK_RANGE else "瞄准同伴再松手")
	elif pressed and not aiming[i]:
		if button == 2 and not p.anchored:
			p.jump_buffer = 0.13
		if button == 3 and stage >= 4:
			p.pin(not p.anchored)
		if button == 6 and stage >= 3 and cooldown <= 0:
			if gap > BURST:
				hint("靠近到 190 px 内再互斥")
			else:
				var n := pair[0].position.direction_to(pair[1].position)
				for j in 2:
					if not pair[j].anchored:
						pair[j].linear_velocity += n * (475 if j else -475)
				cooldown = 0.7
				if stage == 3:
					phase = 1

func attraction_held() -> bool:
	return Input.is_key_pressed(KEY_E) or Input.is_key_pressed(KEY_K)

func support_force(_i: int) -> Vector2:
	return Vector2.ZERO

func _physics_process(dt: float) -> void:
	clock += dt
	elapsed += dt
	cooldown = maxf(0,cooldown-dt)
	notice_time -= dt
	var a = pair[0]
	var b = pair[1]
	for i in 2:
		var d := direction(i)
		if aiming[i] and d != Vector2.ZERO:
			aim[i] = d
		pair[i].axis = 0 if aiming[i] else signf(d.x)
	var delta_pos: Vector2 = b.position-a.position
	gap = delta_pos.length()
	var n := delta_pos.normalized()
	var speed: float = (b.linear_velocity-a.linear_velocity).dot(n)
	var pull := 0.0
	# A slack tether only catches the pair at its limit.
	if linked and gap > LINK_RANGE:
		pull = maxf(0, 95*(gap-LINK_RANGE)+12*speed)
	sucking = stage >= 2 and attraction_held() and (linked or gap <= REACH)
	if sucking:
		pull += clampf(24*(gap-65)+7*speed,0,2800)
	var force := n * minf(pull,7500)
	for i in 2:
		var p = pair[i]
		p.pressure = maxf(0,(cooldown-0.35)*3)
		p.drive((force if i == 0 else -force) + support_force(i),dt)
		p.queue_redraw()
	if maxf(a.position.y,b.position.y)>795:
		reset_room.call_deferred(stage,true)
		return
	if done > 0:
		done -= dt
		if done <= 0:
			if stage == 4 and turn == 0:
				turn = 1
				reset_room.call_deferred(4,true)
			else:
				reset_room.call_deferred(next_room())
	elif elapsed > 0.2:
		teach()
	queue_redraw()

func next_room() -> int:
	return stage+1

func teach() -> void:
	match stage:
		0:
			if pair[0].position.x > pair[1].position.x+45:
				done = 1.4
		1:
			if linked:
				done = 1.4
		2:
			if sucking:
				phase = 1
			if phase and gap < 155:
				done = 1.5
		3:
			if phase and minf(pair[0].position.y,pair[1].position.y)<385:
				done = 1.5
			elif phase and cooldown <= 0:
				phase = 0
		4:
			if pair[turn].anchored and not pair[1-turn].anchored:
				phase = 1
			if phase and not pair[turn].anchored:
				done = 1.4

func message() -> String:
	if done > 0:
		return ["换位成功！","连上了！再点一次连接键就能松开。","按住靠近，松手停拉。","飞起来了！有高度差时，互斥能把人送得更高。","换一位来当支点吧。" if turn == 0 else "现在去试试跨过悬崖吧！"][stage]
	match stage:
		0: return "我是丘比特。暖色按 D 助跑，再按 W 跳过蓝色，交换位置。"
		1: return "按住 Q 或 J，用方向键瞄准对方。准线变绿后松开连接键。"
		2: return "太远了！按住 E 或 K 吸引，试着把彼此拉近。"
		3:
			if gap > BURST:
				return "离得太远啦！按住 K 吸引，靠近后松手再试。"
			return "蓝色按 ↑ 跳起，刚离地时点一下 L 互斥，借力冲高！"
		4:
			var key := "S" if turn == 0 else "↓"
			if pair[1-turn].anchored:
				return "另一位先按 %s 解除固定吧。" % ("↓" if turn == 0 else "S")
			return "再按一次 %s，解除固定。" % key if phase else "%s按 %s 固定自己，另一位可以试着吸引。" % ["暖色" if turn == 0 else "蓝色",key]
	if pair[0].position.x > 820 and pair[1].position.x > 820:
		return "两个人都过来了！按 R 重试，也可以交换分工。"
	if maxf(pair[0].position.x,pair[1].position.x)>820:
		return "在对岸靠近崖边固定。另一人解除固定，向右跳，按住吸引。"
	if linked:
		return "绳子能接住同伴。想冲得更远，再按 Q 或 J 松开连接。"
	return "暖色按 S 固定。蓝色向右跳，起跳后点 L 借力越过悬崖。"

func label(s: String,x: float,y: float,size: int,color := INK) -> void:
	var width := font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	draw_string(font,Vector2(x-width/2,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func pill(r: Rect2,c: Color,radius := 20) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = c
	box.set_corner_radius_all(radius)
	draw_style_box(box,r)

func cupid(at: Vector2) -> void:
	draw_set_transform(at)
	for sign_x in [-1,1]:
		for j in 3:
			draw_set_transform(at+Vector2(sign_x*28,7+j*7),sign_x*(0.52+j*0.17))
			draw_ellipse_local(Vector2(24-j*4,8),PAPER)
	draw_set_transform(at)
	draw_circle(Vector2(0,15),15,Color("ee8a86"))
	draw_circle(Vector2.ZERO,25,Color("ffca73"))
	draw_circle(Vector2(0,3),21,Color("ffdfbd"))
	for i in 5:
		draw_circle(Vector2(-18+i*9,-13+abs(i-2)*2),8,Color("ffbd63"))
	for s in [-1,1]:
		draw_circle(Vector2(s*7,3),2.4,INK)
		draw_circle(Vector2(s*13,9),3.6,Color("f4a793"))
	draw_arc(Vector2(0,7),4,0.2,PI-0.2,10,INK,1.6,true)
	draw_set_transform(at+Vector2(0,-33),-0.13,Vector2(1,0.29))
	draw_arc(Vector2.ZERO,19,0,TAU,40,Color("ed984b"),4,true)
	draw_set_transform(Vector2.ZERO)

func draw_ellipse_local(radii: Vector2,c: Color) -> void:
	var points := PackedVector2Array()
	for i in 36:
		points.append(Vector2.from_angle(i*TAU/36)*radii)
	draw_colored_polygon(points,c)

func _draw() -> void:
	for i in 90:
		draw_rect(Rect2(0,i*8,1280,8),Color("d6d7fb").lerp(Color("ffdfc5"),minf(i/65.0,1)))
	for i in 24:
		var star := Vector2(40+(i*193)%1210,107+(i*71)%263)
		var r := 3+sin(clock*2+i)*1.5
		draw_line(star-Vector2(r,0),star+Vector2(r,0),PAPER,1.6)
		draw_line(star-Vector2(0,r),star+Vector2(0,r),PAPER,1.6)
	for i in 11:
		draw_circle(Vector2(i*139-65,534+sin(i*4)*47),136,Color("fbe4df"))
	for i in 9:
		draw_circle(Vector2(i*172-34,565+sin(i*3)*42),123,Color("fff1df"))
	for r in ([Rect2(0,410,540,310),Rect2(820,410,460,310)] if stage==5 else [Rect2(0,510,1280,210)]):
		draw_rect(r,Color("83769e"))
		draw_rect(Rect2(r.position,r.size*Vector2(1,0.09)),Color("ada0bd"))
		draw_line(r.position,r.position+Vector2(r.size.x,0),PAPER,8)
	label("爱的物理学",112,55,24)
	label("00    /    你好，搭档" if stage<5 else "自由练习    /    悬崖",1125,53,18)
	for i in 6:
		pill(Rect2(534+i*36,40,28,6),INK if i<=stage else Color(PAPER,0.7),3)
	pill(Rect2(225,104,830,126),Color("fffaf1"),35)
	cupid(Vector2(258,157+sin(clock*3)*4))
	label(NAMES[stage],660,149,25,Color("b45657"))
	label(message(),660,194,21)
	if linked or sucking:
		var line := PackedVector2Array()
		for i in 41:
			var t := i/40.0
			line.append(pair[0].position.lerp(pair[1].position,t)+Vector2(0,sin(t*PI)*clampf((LINK_RANGE-gap)*0.18,0,20)))
		draw_polyline(line,Color("ee855d") if sucking else INK,3,true)
	for i in 2:
		var pos := pair[i].position
		if aiming[i]:
			var c := Color("26846e") if aligned(i) else INK
			draw_arc(pos,LINK_RANGE,0,TAU,96,Color(c,0.28),2,true)
			draw_dashed_line(pos,pos+aim[i]*LINK_RANGE,c,3,8)
			draw_circle(pos+aim[i]*LINK_RANGE,6,c)
			if aligned(i):
				draw_arc(pair[1-i].position,36,0,TAU,48,c,4,true)
		if cooldown > 0.4:
			draw_arc(pos,30+(0.7-cooldown)*330,0,TAU,48,Color(pair[i].tint,(cooldown-0.4)*3),4,true)
	var state := "已连接" if linked else "未连接"
	if sucking:
		state += "  ·  吸引"
	if stage >= 1:
		if aiming.has(true):
			state = "瞄准中  ·  射程 350"
		elif stage >= 2 and not linked and gap > REACH:
			state = "超出吸引范围 540"
		label(notice if notice_time>0 else state+"   /   %d px" % gap,640,265,17)
	if debug:
		label("d %.0f   vx %.0f / %.0f   phase %d" % [gap,pair[0].linear_velocity.x,pair[1].linear_velocity.x,phase],640,278,18)
	for i in 2:
		var x := 326+628*i
		pill(Rect2(x-288,575,576,83),PAPER,28)
		draw_circle(Vector2(x-248,616),12,pair[i].tint)
		var move := "A D  移动     W  跳跃" if i==0 else "← →  移动     ↑  跳跃"
		if stage>=4:
			move += ("     S  " if i==0 else "     ↓  ")+("解除" if pair[i].anchored else "固定")
		label(move,x+12,607,18)
		var skills := "Q" if i==0 else "J"
		skills += "  断开" if linked else "  按住瞄准"
		if stage>=2:
			skills += ("     E" if i==0 else "     K")+"  按住吸引"
		if stage>=3:
			skills += ("     C" if i==0 else "     L")+("  冷却" if cooldown>0 else "  点按互斥")
		label(skills if stage else "跳过同伴，交换位置",x+12,639,17)
	label("R  重试      T  从头教学      F  自由练习",640,692,17,PAPER)
