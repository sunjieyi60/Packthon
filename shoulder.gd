extends "res://lesson.gd"

const SKY = preload("res://art/sky.png")
const STATION = preload("res://art/station.png")
const CUPID = preload("res://art/cupid.png")
const ATLAS = [preload("res://art/ember.png"),preload("res://art/mist.png")]
const DARK := Color("332947")
const IVORY := Color("fff1c5")
const GOLD := Color("ffbf59")
const COLORS := [Color("ff7654"),Color("80dffe")]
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
	if stage != 6:
		return
	for i in 2:
		var p = pair[i]
		if p.grounded or not sucking or p.anchored:
			assist[i] = false
		if p.axis and not p.anchored:
			face[i] = signi(int(p.axis))
		if cooldown > previous_cd:
			burst_origin[i] = (p.position/4).round()
		reached[i] = p.position.x >= 768 and absf(p.position.y-384)<2 and absf(p.linear_velocity.y)<5
	if was_linked and not linked:
		sever = 0.14
	sever = maxf(0,sever-dt)
	was_linked = linked
	previous_cd = cooldown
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

func _draw() -> void:
	if stage!=6:
		super()
		label("3  返回邮局",640,550,17,IVORY)
		return
	draw_set_transform(Vector2.ZERO,0,Vector2(4,4))
	draw_texture(SKY,Vector2.ZERO)
	draw_texture(STATION,Vector2.ZERO)
	atmosphere()
	draw_pair()
	draw_set_transform(Vector2.ZERO)
	panel(28,24,328,60)
	label("03",70,65,28,GOLD)
	label("踩在我的肩膀上",222,64,25,IVORY)
	panel(842,12,410,44)
	label("R   重试     3   本关     T   教学     F   练习",1047,40,17,IVORY)
	if not finished:
		panel(338,602,604,60)
		var cy := 563+roundi(sin(clock*3))*4
		draw_texture_rect_region(CUPID,Rect2(299,cy,120,120),Rect2((int(clock*5)%2)*32,0,32,32))
		label(prompt(),671,640,21,IVORY)
		for i in 2:
			var x := 171+938*i
			panel(x-151,594,302,100)
			label("A D 移动   W 跳跃   S 固定" if i==0 else "← → 移动   ↑ 跳跃   ↓ 固定",x,631,19,COLORS[i])
			label("Q 连接   E 吸引   C 互斥" if i==0 else "J 连接   K 吸引   L 互斥",x,672,19,IVORY)
			if cooldown>0: draw_rect(Rect2(x+59,679,67*(1-cooldown/0.7),4),GOLD)
		panel(497,664,286,42)
		label(("已连接" if linked else "未连接")+"   ·   %d px" % gap,640,693,17,IVORY)
	else:
		panel(370,130,540,164)
		label("✦   托举   ✦",640,185,32,GOLD)
		label("两位邮差都到了。谢谢你，接住了我。",640,235,22,IVORY)
		label("R   再玩一次",640,272,18,IVORY)
	if debug: label(str(pair[0].position)+"   "+str(pair[1].position),640,115,19)
