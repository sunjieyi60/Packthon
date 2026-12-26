extends Node2D

const Heart = preload("res://heart.gd")
const INK := Color("413956")
const PAPER := Color("fffaf4")
const SWING_LESSON := 8
const SLING_LESSON := 9

func rope_lesson() -> bool:
	return stage in [SWING_LESSON,SLING_LESSON]

const NAMES := ["跳跃换位","连接","吸引","互斥","坚定不移","自由练习"]
var pair: Array[RigidBody2D] = []
var stage := 0
var clock := 0.0
var elapsed := 0.0
var done := 0.0
var phase := 0
var turn := 0
var gap := 0.0
var tuning:Dictionary=preload("res://tuning.gd").load_values()
const KEYS := [[KEY_A,KEY_D,KEY_W,KEY_S,KEY_E,KEY_Q,KEY_C],
	[KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_K,KEY_J,KEY_L]]
const SWAP := 7
var rock := 1
var swap_delay := 0.0
var linked := false
var length_px:float = tuning.LINK_RANGE
var reeling := false
# A pinned burst loads one low-loss spring cycle. Normal swings retain their damping.
enum Sling { IDLE, STRETCH, RETURNING }
var sling := Sling.IDLE
var link_push := 0.0
var aim_offset := 0.0
var return_velocity := Vector2.ZERO
var sling_time := 0.0
var sling_armed := false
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

func build_demo() -> void:
	pass

func reset_room(index: int, retry := false) -> void:
	if not retry:
		turn = 0
	tuning=preload("res://tuning.gd").load_values()
	stage = index
	rock = 1
	swap_delay = 0
	sling = Sling.IDLE
	phase = 0
	elapsed = 0
	done = 0
	linked = false
	sling_armed = false
	length_px = tuning.LINK_RANGE
	reeling = false
	sucking = false
	cooldown = 0
	link_push = 0
	notice_time = 0
	if floor_root:
		remove_child(floor_root)
		floor_root.queue_free()
	floor_root = Node2D.new()
	add_child(floor_root)
	block(Rect2(-40,-2048,64,2868),false)
	block(Rect2(1256,-2048,64,2868),false)
	if stage == 7:
		build_demo()
	elif rope_lesson():
		block(Rect2(0,410,540,420))
		block(Rect2(820,538,460,320))
	elif stage == 6:
		block(Rect2(0,552,1280,300))
		block(Rect2(768,408,512,400))
	elif stage == 5:
		block(Rect2(0,410,540,420))
		block(Rect2(820,410,460,420))
	else:
		block(Rect2(0,510,1280,320))
	var start: Vector2 = [Vector2(540,740),Vector2(515,765),Vector2(420,860),Vector2(580,700),Vector2(568,712),Vector2(380,490),Vector2(576,672),Vector2(76,152),Vector2(520,680),Vector2(680,680)][stage]
	for i in 2:
		var p = pair[i]
		p.tuning=tuning
		p.pin(false)
		p.visible = stage != 6
		p.position = Vector2(start[i],532 if stage==7 else (528 if stage==6 else (386 if stage == 5 else 486)))
		if rope_lesson():
			p.position.y=(210 if stage==SWING_LESSON else 270) if i==rock else (386 if stage==SWING_LESSON else 470)
			if i==rock: p.pin(true)
		PhysicsServer2D.body_set_state(p.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, p.global_transform)
		PhysicsServer2D.body_set_state(p.get_rid(), PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY, Vector2.ZERO)
		p.reset_physics_interpolation()
	gap = pair[0].position.distance_to(pair[1].position)
	if stage==SLING_LESSON:
		linked=true
		length_px=maxf(gap,tuning.LINK_MIN_LENGTH)

func hint(text: String) -> void:
	notice = text
	notice_time = 1.1

func direction(i: int) -> Vector2:
	var k = KEYS[i]
	return Vector2(int(Input.is_key_pressed(k[1]))-int(Input.is_key_pressed(k[0])),
		int(Input.is_key_pressed(k[3]))-int(Input.is_key_pressed(k[2]))).normalized()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.echo:
		return
	if event.pressed:
		match event.keycode:
			KEY_TAB: apply_action(0,SWAP,true)
			KEY_R: reset_room(stage,true)
			KEY_T: reset_room(0)
			KEY_F3: debug = not debug
	if done > 0:
		return
	for i in 2:
		apply_action(i, KEYS[i].find(event.keycode), event.pressed)

func apply_action(i: int, button: int, pressed: bool) -> void:
	var p = pair[i]
	if button == SWAP:
		if pressed and stage >= 4 and swap_delay <= 0 and done <= 0:
			if pair[rock].anchored:
				pair[rock].pin(false)
			reeling = false
			sling = Sling.IDLE
			link_push=0
			sling_armed = false
			rock = 1-rock
			swap_delay = 0.25
		return
	if button == 4 and stage >= 1:
		if not pressed:
			if i == rock: reeling = false
		elif not linked:
			gap = pair[0].position.distance_to(pair[1].position)
			if gap <= tuning.LINK_RANGE:
				linked = true
				length_px = clampf(gap,tuning.LINK_MIN_LENGTH,tuning.LINK_RANGE)
			else:
				hint("靠近到 %d px 内再挂绳" % tuning.LINK_RANGE)
		elif i == rock:
			reeling = sling == Sling.IDLE
		else:
			release_rope()
			hint("已松绳")
	elif pressed:
		if button == 2 and not p.anchored and sling==Sling.IDLE:
			p.jump_buffer = 0.13
		if button == 3 and i == rock and stage >= 4:
			sling = Sling.IDLE
			link_push=0
			sling_armed = false
			p.pin(not p.anchored)
		if button == 6 and i != rock and stage >= 3 and cooldown <= 0:
			if not linked and gap > tuning.REPEL_RANGE:
				hint("靠近到 %d px 内再互斥" % tuning.REPEL_RANGE)
			else:
				var n := pair[0].position.direction_to(pair[1].position)
				if n.is_zero_approx(): return
				var impulse:float = tuning.REPEL_IMPULSE
				if linked:
					link_push=0.18
					# Set separation speed without changing the free pair's midpoint velocity.
					var radial:float=(pair[1].linear_velocity-pair[0].linear_velocity).dot(n)
					impulse=(tuning.LINK_REPEL_SPEED-radial)*0.5
				if linked and pair[rock].anchored:
					reeling = false
					aim_offset=0
					return_velocity=Vector2.ZERO
					sling = Sling.STRETCH
					sling_time = 1.5*PI/sqrt(tuning.SLING_STIFFNESS*1.15)
					# Replace radial velocity instead of stacking it on the incoming swing.
					var outward:=n if i==1 else -n
					var v:Vector2=p.linear_velocity
					p.linear_velocity=v.slide(outward)*tuning.SLING_TANGENT
					impulse=tuning.SLING_SPEED if sling_armed else tuning.LINK_REPEL_SPEED
				for j in 2:
					if not pair[j].anchored:
						pair[j].linear_velocity += n * (impulse if j else -impulse)
				cooldown = tuning.REPEL_COOLDOWN
				if stage == 3:
					phase = 1

func release_rope(automatic:=false) -> void:
	if sling==Sling.RETURNING and not return_velocity.is_zero_approx():
		# The solver may already have reflected the body on this frame.
		pair[1-rock].linear_velocity=return_velocity.rotated(aim_offset)
	sling = Sling.IDLE
	link_push=0
	sling_armed = false
	linked = false
	reeling = false

func rope_length() -> float:
	return length_px

func attraction_held() -> bool:
	return Input.is_key_pressed(KEYS[1-rock][5])

func skills_for(i: int, warm: bool) -> String:
	if sling!=Sling.IDLE: return "保持固定" if i==rock else "方向键瞄准 · 自动松绳"
	var key := "E" if warm else "K"
	if i == rock:
		return key + ("  按住收绳" if linked else "  挂绳")
	var text := key + ("  松绳" if linked else "  挂绳")
	if stage>=2: text += "    Q  吸引" if warm else "    J  吸引"
	if stage>=3: text += "    C  互斥" if warm else "    L  互斥"
	return text

func _physics_process(dt: float) -> void:
	swap_delay = maxf(0,swap_delay-dt)
	clock += dt
	elapsed += dt
	cooldown = maxf(0,cooldown-dt)
	notice_time -= dt
	var a = pair[0]
	var b = pair[1]
	for i in 2:
		pair[i].axis = 0.0 if sling!=Sling.IDLE else signf(direction(i).x)
	if linked and reeling:
		length_px = maxf(tuning.LINK_MIN_LENGTH,length_px-tuning.REEL_SPEED*dt)
		if pair[rock].anchored and length_px<=tuning.LINK_MIN_LENGTH: sling_armed=true
	var delta_pos: Vector2 = b.position-a.position
	gap = delta_pos.length()
	var n := delta_pos.normalized()
	var speed: float = (b.linear_velocity-a.linear_velocity).dot(n)
	var tension := 0.0
	# A slack tether only catches the pair at its limit.
	var stretch := gap - rope_length()
	if sling != Sling.IDLE:
		sling_time -= dt
		if sling == Sling.RETURNING and stretch <= 0:
			release_rope(true)
		elif sling_time <= 0 or (sling == Sling.RETURNING and speed >= 0):
			sling = Sling.IDLE
		elif sling == Sling.STRETCH and stretch > 0 and speed < 0:
			sling = Sling.RETURNING
	if linked and stretch > 0:
		tension = maxf(0, tuning.LINK_STIFFNESS*stretch+tuning.LINK_DAMPING*speed) if sling == Sling.IDLE else maxf(0,tuning.SLING_STIFFNESS*stretch+tuning.SLING_DAMPING*speed)
	var pull := 0.0
	var pushing:=linked and (link_push>0 or sling!=Sling.IDLE)
	link_push=maxf(0,link_push-dt)
	sucking = not pushing and sling==Sling.IDLE and stage >= 2 and attraction_held() and (linked or gap <= tuning.ATTRACT_RANGE)
	if sucking:
		# Each free end targets its half of the separation around the midpoint.
		var free_pair:bool=not a.anchored and not b.anchored
		var distance:float=(gap-tuning.ATTRACT_DISTANCE)*(0.5 if free_pair else 1.0)
		pull=clampf(tuning.ATTRACT_STRENGTH*distance+tuning.ATTRACT_DAMPING*speed,-tuning.ATTRACT_MAX_ACCEL if free_pair else 0.0,tuning.ATTRACT_MAX_ACCEL)
	for i in 2:
		# Only the passive spring uses the role multiplier.
		var response := 1.0 if sucking or stage < 5 else (0.55 if i == rock else 1.15)
		var force := n * minf(pull + tension * response,tuning.MAX_PULL_ACCEL if sling == Sling.IDLE else tuning.SLING_MAX_ACCEL)
		var p = pair[i]
		p.pressure = maxf(0,(cooldown-0.35)*3)
		p.drive(force if i == 0 else -force,dt,cooldown>0 or sling!=Sling.IDLE,linked,sucking and not pair[rock].anchored,pushing)
		if i != rock and sling == Sling.RETURNING:
			# Aim separately so steering cannot turn the return into an orbit.
			var target := direction(i)
			var v: Vector2 = p.linear_velocity
			if v.dot(pair[rock].position-p.position)>0:
				return_velocity=v
			if target != Vector2.ZERO and v.length() > 80:
				var angle := v.rotated(aim_offset).angle_to(target)
				aim_offset += clampf(angle,-tuning.SLING_STEER_RATE*dt,tuning.SLING_STEER_RATE*dt)
		p.queue_redraw()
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
			if pair[1-turn].anchored and not pair[turn].anchored:
				phase = 1
			if phase and not pair[1-turn].anchored:
				done = 1.4

func message() -> String:
	if done > 0:
		return ["换位成功！","连上了！蒲苇再按一次就能松绳。","按住靠近，松手停拉。","飞起来了！有高度差时，互斥能把人送得更高。","换一位来当支点吧。" if turn == 0 else "现在去试试跨过悬崖吧！"][stage]
	match stage:
		0: return "按 D 助跑，W 跳过搭档。踩到头顶还能再跳。"
		1: return "相距 %d px 内，按 E 或 K 自动挂绳。" % tuning.LINK_RANGE
		2: return "蒲苇按住 Q 吸引，试着把彼此拉近。"
		3:
			if not linked and gap > tuning.REPEL_RANGE:
				return "离得太远啦！按住 Q 吸引，靠近后松手再试。"
			return "蒲苇按 W 跳起，刚离地时点一下 C 互斥，借力冲高！"
		4:
			if rock != 1-turn: return "按 Tab 交换能力，让另一位成为磐石。"
			var key := "S" if rock == 0 else "↓"
			return "再按 %s 解除固定。" % key if phase else "磐石按 %s 固定自己。" % key
	if linked:
		if not pair[rock].anchored: return "磐石在斜上方固定，蒲苇从下方摆过。"
		if sling == Sling.STRETCH: return "拉伸中，按住想飞去的方向。"
		if sling == Sling.RETURNING: return "回弹！方向键瞄准，回到原长自动松绳。"
		return "蒲苇点互斥拉伸，回弹时按方向，回到原长自动松绳。"
	if maxf(pair[0].position.x,pair[1].position.x)>820:
		return "让先到的人当磐石，在岸边固定。蒲苇向右跳并吸引。"
	return "按 E 或 K 自动挂绳。磐石跳到斜上方固定。"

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
			line.append(pair[0].position.lerp(pair[1].position,t)+Vector2(0,sin(t*PI)*clampf((rope_length()-gap)*0.18,0,20)))
		draw_polyline(line,Color("ee855d") if sucking else INK,3,true)
	for i in 2:
		var pos := pair[i].position
		if cooldown > 0.4:
			draw_arc(pos,30+(0.7-cooldown)*330,0,TAU,48,Color(pair[i].tint,(cooldown-0.4)*3),4,true)
	var state := "已连接" if linked else "未连接"
	if sucking:
		state += "  ·  吸引"
	if stage >= 1:
		if stage >= 2 and not linked and gap > tuning.ATTRACT_RANGE:
			state = "超出吸引范围 %d" % tuning.ATTRACT_RANGE
		label(notice if notice_time>0 else state+"   /   %d px" % gap,640,265,17)
	if debug:
		label("d %.0f   vx %.0f / %.0f   phase %d" % [gap,pair[0].linear_velocity.x,pair[1].linear_velocity.x,phase],640,278,18)
	for i in 2:
		var x := 326+628*i
		pill(Rect2(x-288,575,576,83),PAPER,28)
		draw_circle(Vector2(x-248,616),12,pair[i].tint)
		var move := "A D  移动     W  跳跃" if i==0 else "← →  移动     ↑  跳跃"
		if stage>=4 and i==rock:
			move += ("     S  " if i==0 else "     ↓  ")+("解除" if pair[i].anchored else "固定")
		label(move,x+12,607,18)
		var skills := skills_for(i,i==0)
		label(skills if stage else "跳过同伴，交换位置",x+12,639,17)
	label("R  重试      T  从头教学      F  自由练习",640,692,17,PAPER)
