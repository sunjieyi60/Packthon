extends "res://lesson.gd"

const SKY = preload("res://art/sky.png")
const STATION = preload("res://art/station.png")
const CUPID = preload("res://art/cupid.png")
const ATLAS = [preload("res://art/ember.png"),preload("res://art/mist.png")]
const DARK := Color("332947")
const IVORY := Color("fff1c5")
const GOLD := Color("ffbf59")
const COLORS := [Color("ff7654"),Color("80dffe")]
const SCHOOL = preload("res://art/school.png")
const RAVINE = preload("res://art/ravine.png")
var local_slot := -1
var lan_ping := 0
var angel := Vector2(24,58)
var focus := Vector2.ZERO
var face := [1,1]
var reached := [false,false]
var finished := false
var together := 0.0
var burst_origin := [Vector2.ZERO,Vector2.ZERO]
var previous_cd := 0.0
var sever := 0.0
var was_linked := false
var guide_time := 0.0
var assist := [false,false]

func _ready() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	reset_room(6)

func reset_room(index: int, retry := false) -> void:
	super(index,retry)
	reached = [false,false]
	finished = false
	together = 0
	guide_time = 0
	assist = [false,false]
	face = [1,1]
	was_linked = false
	sever = 0
	previous_cd = 0
	for p in pair:
		p.visible = false

func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.keycode == KEY_3:
		reset_room(6)
	elif not finished or event.keycode in [KEY_T,KEY_F,KEY_R]:
		super(event)

# Give an airborne courier clearance over the lip while the partner braces.
func support_force(i: int) -> Vector2:
	if stage != 6 or not sucking:
		return Vector2.ZERO
	var high = pair[1-i]
	var low = pair[i]
	if not high.anchored or not reached[1-i] or high.position.x>844:
		return Vector2.ZERO
	if low.position.x < 555 or low.position.x>768 or low.position.y>524:
		return Vector2.ZERO
	if low.position.y <= 357:
		assist[i] = false
	elif low.linear_velocity.y < -100 and low.position.y > 438:
		assist[i] = true
	if assist[i] and low.linear_velocity.y < 55:
		return Vector2.UP * clampf(1800+3*(low.linear_velocity.y+300),0,2600)
	return Vector2.ZERO

func _physics_process(dt: float) -> void:
	if finished:
		clock += dt
		guide_time += dt
		queue_redraw()
		return
	super(dt)
	for i in 2:
		var p = pair[i]
		if p.grounded or not sucking or p.anchored:
			assist[i] = false
		if p.axis and not p.anchored:
			face[i] = signi(int(p.axis))
		if cooldown > previous_cd:
			burst_origin[i] = (p.position/4).round()
		reached[i] = stage == 6 and p.position.x >= 768 and absf(p.position.y-384)<2 and absf(p.linear_velocity.y)<5
	if was_linked and not linked:
		sever = 0.14
	sever = maxf(0,sever-dt)
	was_linked = linked
	previous_cd = cooldown
	update_guide(dt)
	together = together+dt if reached[0] and reached[1] else 0.0
	if together > 0.45:
		finished = true
		for p in pair:
			p.freeze = true

func dot(at: Vector2,c: Color,w := 1,h := 1) -> void:
	draw_rect(Rect2(at.round(),Vector2(w,h)),c)

func segment(a: Vector2,b: Vector2,c: Color) -> void:
	var count := maxi(1,ceili(maxf(absf(b.x-a.x),absf(b.y-a.y))))
	for j in count+1:
		dot(a.lerp(b,float(j)/count),c)

func star(at: Vector2,c: Color) -> void:
	dot(at-Vector2(1,0),c,3,1)
	dot(at-Vector2(0,1),c,1,3)

func frame(at: Vector2,r: int,c: Color) -> void:
	for x in [-1,1]:
		for y in [-1,1]:
			var corner := at+Vector2(x,y)*r
			segment(corner,corner-Vector2(x*3,0),c)
			segment(corner,corner-Vector2(0,y*3),c)

func draw_pair() -> void:
	var a := (pair[0].position/4).round()
	var b := (pair[1].position/4).round()
	if linked:
		for j in ceili(gap/2)+1:
			var t := minf(j*2.0/maxf(gap,1),1)
			var q := a.lerp(b,t)+Vector2(0,sin(PI*t)*clampf((350-gap)/21,0,9))
			dot(q+Vector2.DOWN,DARK)
			dot(q,GOLD if gap>350 else COLORS[(j/6)%2])
	for i in 2:
		var p = pair[i]
		var q := a if i==0 else b
		var other := b if i==0 else a
		var n := q.direction_to(other)
		var c: Color = COLORS[i]
		if assist[i]:
			for j in 3:
				var u := q+Vector2(0,10+int(clock*32+j*6)%18)
				segment(u-Vector2(3,-2),u,GOLD)
				segment(u+Vector2(3,2),u,GOLD)
		if sucking:
			for j in 4:
				var t := fmod(clock*1.6+j*0.25,1.0)
				var v := q.lerp(other,t*0.5)
				for k in [-1,1]:
					segment(v,v-n*2+n.orthogonal()*k*2,DARK)
				dot(v,c)
		if sever>0:
			segment(q,q.lerp(other,sever*3),c)
		if aiming[i]:
			for j in range(10,88,4):
				dot(q+aim[i]*j,DARK,2,1)
			star(q+aim[i]*87.5,IVORY)
			if aligned(i):
				frame(other,11,Color("238569"))
		if cooldown>0.47:
			var t := (0.7-cooldown)/0.23
			for j in 12:
				var v: Vector2 = burst_origin[i]+Vector2.from_angle(j*TAU/12)*(9+t*20)
				if j%2: dot(v,c,2,2)
				else: star(v,IVORY)
		if p.anchored:
			frame(q,9,DARK)
			frame(q,8,GOLD)
		var row := 0
		var col := int(clock*4)%4
		if p.anchored:
			row=3
			col=1
		elif aiming[i]:
			row=4
			col=int(clock*4)%2
		elif cooldown>0.5:
			row=5
			col=clampi(int((0.7-cooldown)*15),0,2)
		elif not p.grounded:
			row=2
			col=1 if p.linear_velocity.y<0 else 2
		elif absf(p.linear_velocity.x)>15:
			row=1
			col=int(clock*10)%6
		draw_set_transform(q*4,0,Vector2(4*face[i],4))
		draw_texture_rect_region(ATLAS[i],Rect2(-12,-12,24,24),Rect2(col*24,row*24,24,24))
		draw_set_transform(Vector2.ZERO,0,Vector2(4,4))
		dot(q-Vector2(2,14),DARK,5,1)
		dot(q-Vector2(1,13),DARK,3,1)
		dot(q-Vector2(0,12),DARK)
		dot(q-Vector2(1,14),c,3,1)

func atmosphere() -> void:
	for i in 19:
		var x := fmod(i*53+clock*(2+i%3),320)
		var y := 40+i*23%82+sin(clock+i)*3
		if sin(clock*2+i)>0.68: star(Vector2(x,y),IVORY)
		else: dot(Vector2(x,y),IVORY)
	if stage != 6:
		return
	for i in 2:
		var at := Vector2(256,17) if i==0 else Vector2(210,75)
		if i:
			dot(at,DARK,1,27)
			star(at,GOLD)
		for j in range(1,14):
			var f := at+Vector2(j,round(sin(j*0.48-clock*4)))
			dot(f,DARK,1,8-j/3)
			dot(f+Vector2.DOWN,GOLD if finished else Color("e94749"),1,6-j/3)
			if j<6: dot(f+Vector2(0,2),IVORY)
	for i in 2:
		var v := Vector2(203+i*12,98)
		dot(v,DARK,8,3)
		dot(v+Vector2.ONE,GOLD if reached[i] else Color("977084"),6,1)
	if finished:
		for j in 55:
			var t := fmod(guide_time*0.58+j*0.273,1.0)
			dot(Vector2(8+(j*79)%304+sin(t*6)*7,t*151),[GOLD,IVORY,COLORS[j%2]][j%3],2,2)

func prompt() -> String:
	if notice_time > 0: return notice
	if reached[0] and reached[1]: return "站稳了，邮戳马上就好！"
	if reached.has(true):
		var i := reached.find(true)
		if pair[1-i].anchored: return "下方解除固定，上方回到台边。"
		if pair[i].position.x>844: return "先上来的邮差，请回到高台左边缘。"
		if not pair[i].anchored: return "在台边固定自己，准备接住同伴。"
		return "下方往右跳，上方按住吸引接应。"
	if gap > BURST: return "离得太远啦，先靠近到互斥范围内。"
	if pair[0].anchored and pair[1].anchored: return "留一人固定，另一人先解除。"
	if pair[0].anchored or pair[1].anchored:
		return "跳到同伴上方，点按互斥向右飞！"
	return "一人靠近台阶固定，另一人跳到他上方。"

func panel(x: int,y: int,w: int,h: int) -> void:
	draw_rect(Rect2(x+4,y,w-8,h),DARK)
	draw_rect(Rect2(x,y+4,w,h-8),DARK)

func next_room() -> int:
	return 6 if stage == 4 else stage+1

func update_guide(dt: float) -> void:
	var a := pair[0].position/4
	var b := pair[1].position/4
	var mid := (a+b)/2
	match stage:
		0: focus = b + Vector2(18,-3)
		1: focus = a if aiming[1] else b
		2: focus = mid
		3: focus = b + Vector2(0,-23)
		4: focus = a if turn==0 else b
		5: focus = Vector2(211,98) if maxf(a.x,b.x)<205 else Vector2(133,98)
		6: focus = Vector2(201,99) if reached.has(true) else Vector2(168,132)
	var target := Vector2(clampf(focus.x-38,27,289),clampf(focus.y-54,63,78))
	if done>0: target = Vector2(clampf(mid.x,27,289),63)
	if stage==6 and reached.has(true): target = Vector2(229,64)
	for q in [a,b]:
		if target.distance_to(q)<40 or (absf(q.x-target.x)<34 and q.y<107):
			target.x = clampf(q.x+(-52 if q.x>150 else 52),26,293)
	angel = angel.lerp(target,1-exp(-dt*5.8))

func guide_sprite(at: Vector2) -> void:
	draw_texture_rect_region(CUPID,Rect2(at.round()-Vector2(24,24),Vector2(48,48)),Rect2(int(clock*10)%8*48,0,48,48))

func draw_guidance() -> void:
	var at := (angel+Vector2(0,round(sin(clock*3)*2))).round()
	guide_sprite(at)
	if done>0:
		for j in 7:
			star(at+Vector2.from_angle(clock+j*TAU/7)*22,GOLD)
		return
	if stage==0:
		var start := pair[1].position/4-Vector2(21,0)
		for i in 13:
			var t := i/12.0
			var q := start+Vector2(42*t,-24*4*t*(1-t))
			dot(q,DARK)
			if i==int(clock*12)%13: star(q,IVORY)
	elif stage==2 and gap>180:
		for s in [-1,1]:
			var q := focus+Vector2(s*(8+int(clock*20)%15),0)
			for k in [-1,1]: segment(q,q+Vector2(s*3,k*3),DARK)
	elif stage==3:
		for j in 3:
			var q := focus+Vector2(0,-j*5+int(clock*12)%5)
			for k in [-1,1]: segment(q,q+Vector2(k*3,2),Color("ac3950"))
	elif stage==1 or stage==4:
		frame(focus.round(),12+int(sin(clock*5)*1.5),GOLD if phase else DARK)
	else:
		star(focus+Vector2(0,-6+round(sin(clock*4)*2)),GOLD)

func speech() -> void:
	var text := prompt() if stage==6 else message()
	if stage==4 and turn==1 and done>0: text = "两位都会了！跟我去邮局高台吧。"
	if notice_time>0 and done<=0: text = notice
	var size := 20
	var w := int(font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x)+48
	var x := clampi(int(angel.x*4),w/2+20,1260-w/2)
	var y := maxi(78,int(angel.y*4)-156)
	# Keep text away from airborne couriers.
	for p in pair:
		if absf(p.position.x-x)<w/2+35 and absf(p.position.y-y-24)<62:
			y=82
	var tip := clampi(int(angel.x*4),x-w/2+24,x+w/2-24)
	panel(x-w/2,y,w,52)
	draw_rect(Rect2(x-w/2+5,y+5,w-10,42),IVORY)
	for i in 4:
		draw_rect(Rect2(tip-12+i*3,y+48+i*3,24-i*6,4),DARK)
		if i<3: draw_rect(Rect2(tip-8+i*3,y+46+i*3,16-i*6,4),IVORY)
	label(text,x,y+33,size,DARK)

func _draw() -> void:
	draw_set_transform(Vector2.ZERO,0,Vector2(4,4))
	draw_texture(SKY,Vector2.ZERO)
	var ground := STATION if stage==6 else (RAVINE if stage==5 else SCHOOL)
	draw_texture(ground,Vector2(0,0.5 if stage<6 else 0.0))
	atmosphere()
	if not finished: draw_guidance()
	draw_pair()
	draw_set_transform(Vector2.ZERO)
	panel(24,16,334,56)
	label("03" if stage==6 else ("自由" if stage==5 else "%d / 5" % (stage+1)),77,52,22,GOLD)
	label("踩在我的肩膀上" if stage==6 else ("悬崖练习" if stage==5 else NAMES[stage]),225,52,24,IVORY)
	panel(768,12,486,44)
	if local_slot<0:
		label("Esc  首页    R  重试    3  高台    T  教学    F  练习",1011,40,17,IVORY)
	else:
		label("局域网    %d ms      R  重试      Esc  离开" % lan_ping,1011,40,18,IVORY)
		var me := pair[local_slot].position
		label("我",int(me.x),int(me.y)-67,17,DARK)
	if not finished:
		speech()
		for i in 2:
			var x := 213+854*i
			panel(x-190,591,380,106)
			if local_slot>=0 and i!=local_slot:
				label("搭档  ·  蓝色" if i else "搭档  ·  暖色",x,631,19,COLORS[i])
				label("已固定" if pair[i].anchored else "行动中",x,672,19,IVORY)
				continue
			var warm_keys := i==0 or local_slot>=0
			var move := "A D  移动     W  跳跃" if warm_keys else "← →  移动     ↑  跳跃"
			if stage>=4:
				move += ("     S  " if warm_keys else "     ↓  ")+("解除" if pair[i].anchored else "固定")
			label(move,x,631,19,COLORS[i])
			var skill := ("Q" if warm_keys else "J")+("  断开" if linked else "  瞄准")
			if stage>=2: skill += "     E  吸引" if warm_keys else "     K  吸引"
			if stage>=3: skill += "     C  互斥" if warm_keys else "     L  互斥"
			label(skill if stage else "跳过同伴，交换位置",x,672,19,IVORY)
			if cooldown>0: draw_rect(Rect2(x+59,679,67*(1-cooldown/0.7),4),GOLD)
		panel(468,610,344,67)
		if stage<5:
			for i in 5:
				draw_rect(Rect2(517+51*i,626,42,6),GOLD if i<stage or (i==stage and done>0) else (IVORY if i==stage else Color("766783")))
		label(("已连接" if linked else "未连接")+"   ·   %d px" % gap if stage else "丘比特的第一课",640,661 if stage<5 else 651,18,IVORY)
	else:
		panel(370,130,540,164)
		label("✦   托举   ✦",640,185,32,GOLD)
		label("两位邮差都到了。谢谢你，接住了我。",640,235,22,IVORY)
		label("R   再玩一次      Esc   首页",640,272,18,IVORY)
		draw_set_transform(Vector2.ZERO,0,Vector2(4,4))
		guide_sprite(Vector2(160,21+sin(clock*3)*2))
		draw_set_transform(Vector2.ZERO)
	if debug: label(str(pair[0].position)+"   "+str(pair[1].position),640,570,19)
