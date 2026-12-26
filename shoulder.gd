extends "res://lesson.gd"

const SKY = preload("res://art/sky.png")
func ledge(x:int,y:float,w:int) -> void:
	draw_rect(Rect2(x,y,w,180-y),DARK)
	draw_rect(Rect2(x,y,w,2),IVORY)
	draw_rect(Rect2(x,y+2,w,3),Color("83618c"))
	for j in range(x,x+w,8):
		dot(Vector2(j,y+5),Color("604d72"),4,2)

const CUPID = preload("res://art/cupid.png")
const ATLAS = [preload("res://art/ember.png"),preload("res://art/mist.png")]
const DARK := Color("332947")
const IVORY := Color("fff1c5")
const GOLD := Color("ffbf59")
const COLORS := [Color("ff80aa"),Color("80dffe")]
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
	face = [1,1]
	was_linked = false
	sever = 0
	previous_cd = 0
	for p in pair:
		p.visible = false

var skills_visible:=true

func toggle_skills(event:InputEventKey) -> bool:
	if finished or event.keycode!=KEY_H: return false
	if event.pressed and not event.echo:
		skills_visible=not skills_visible
		queue_redraw()
	return true

func _unhandled_key_input(event: InputEvent) -> void:
	if toggle_skills(event): return
	if event.pressed and not event.echo and event.keycode == KEY_3:
		reset_room(6)
	elif not finished or event.keycode in [KEY_T,KEY_F,KEY_R]:
		super(event)

func at_exit(_p: RigidBody2D) -> bool:
	return false

func _physics_process(dt: float) -> void:
	if finished:
		clock += dt
		guide_time += dt
		queue_redraw()
		return
	super(dt)
	for i in 2:
		var p = pair[i]
		if p.axis and not p.anchored:
			face[i] = signi(int(p.axis))
		if cooldown > previous_cd:
			burst_origin[i] = (p.position/4).round()
		reached[i] = at_exit(p) if campaign() else stage == 6 and p.position.x >= 768 and absf(p.position.y-384)<2 and absf(p.linear_velocity.y)<5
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
			var q := a.lerp(b,t)+Vector2(0,sin(PI*t)*clampf((rope_length()-gap)/21,0,9))
			dot(q+Vector2.DOWN,DARK)
			dot(q,GOLD if gap>rope_length() else COLORS[(j/6)%2])
	for i in 2:
		var p = pair[i]
		var q := a if i==0 else b
		var other := b if i==0 else a
		var n := q.direction_to(other)
		var c: Color = COLORS[i]
		if sucking:
			for j in 4:
				var t := fmod(clock*1.6+j*0.25,1.0)
				var v := q.lerp(other,t*0.5)
				for k in [-1,1]:
					segment(v,v-n*2+n.orthogonal()*k*2,DARK)
				dot(v,c)
		if sever>0:
			segment(q,q.lerp(other,sever*3),c)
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
		var marker:=role_color(i)
		for line in 4:
			dot(q-Vector2(3-line,16-line),DARK,7-2*line,1)
			if line<3: dot(q-Vector2(2-line,16-line),marker,5-2*line,1)


func atmosphere() -> void:
	for i in 19:
		var x := fmod(i*53+clock*(2+i%3),320)
		var y := 40+i*23%82+sin(clock+i)*3
		if sin(clock*2+i)>0.68: star(Vector2(x,y),IVORY)
		else: dot(Vector2(x,y),IVORY)
	if stage != 6:
		return
	var at := Vector2(210,75)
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
	if reached[0] and reached[1]: return "一起站稳了！"
	if reached.has(true):
		var i := reached.find(true)
		if i!=rock: return "按 Tab 交换能力，让高处的人固定。"
		if pair[i].position.x>844: return "先上来的人请回到高台左边缘。"
		if not pair[i].anchored: return "在台边固定自己，准备接住同伴。"
		return role_hint("{swing}往右跳，同时按住吸引。")
	if not linked and gap > tuning.REPEL_RANGE: return "离得太远啦，先靠近到互斥范围内。"
	if pair[0].anchored and pair[1].anchored: return "留一人固定，另一人先解除。"
	if pair[0].anchored or pair[1].anchored:
		return "跳到同伴上方，点按互斥向右飞！"
	return role_hint("{anchor}靠近台阶固定，{swing}跳到搭档上方。")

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
		1: focus = mid
		2: focus = mid
		3: focus = a + Vector2(0,-23)
		4: focus = b if turn==0 else a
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
	if stage==4 and turn==1 and done>0: text = "两位都会了！去收集爱心吧。"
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
	if stage==6:
		ledge(0,138,192)
		ledge(192,102,128)
	elif rope_lesson():
		ledge(0,102.5,135)
		ledge(205,134.5,115)
		dot(Vector2(205,134),GOLD,115,2)
		for x in [219,227,235]: star(Vector2(x,127),GOLD)
	elif stage==5:
		ledge(0,102.5,135)
		ledge(205,102.5,115)
	else:
		ledge(0,127.5,320)
	atmosphere()
	if not finished and stage!=5 and not rope_lesson(): draw_guidance()
	draw_pair()
	draw_set_transform(Vector2.ZERO)
	var lesson_number:=stage-2 if rope_lesson() else stage+1
	panel(24,16,334,56)
	label("03" if stage==6 else ("自由" if stage==5 else "%d / 6" % lesson_number),77,52,22,GOLD)
	label("荡绳过峡谷" if stage==SWING_LESSON else "踩在我的肩膀上" if stage==6 else ("悬崖练习" if stage==5 else NAMES[stage]),225,52,24,IVORY)
	panel(768,12,486,44)
	if local_slot<0:
		label("Esc  首页    R  重试    T  教学    Enter  新房间",1011,40,17,IVORY)
	else:
		label("局域网    %d ms      R  重试      Esc  离开" % lan_ping,1011,40,18,IVORY)
		var me := pair[local_slot].position
		label("我",int(me.x),int(me.y)-67,17,DARK)
	if not finished:
		if stage==5 or rope_lesson():
			if minf(pair[0].position.y,pair[1].position.y)>165:
				panel(270,82,740,46)
				label(notice if notice_time>0 and not rope_lesson() else message(),640,113,20,IVORY)
		else:
			speech()
		draw_skill_panels()
		if stage<5 or rope_lesson():
			for i in 6:
				draw_rect(Rect2(64+44*i,72,36,4),GOLD if i<lesson_number-1 or (i==lesson_number-1 and done>0) else (IVORY if i==lesson_number-1 else Color("766783")))
	else:
		panel(370,130,540,164)
		label("✦   托举   ✦",640,185,32,GOLD)
		label("两个人都到了。",640,235,22,IVORY)
		label("R   再玩一次      Esc   首页",640,272,18,IVORY)
		draw_set_transform(Vector2.ZERO,0,Vector2(4,4))
		guide_sprite(Vector2(160,21+sin(clock*3)*2))
		draw_set_transform(Vector2.ZERO)
	if debug: label(str(pair[0].position)+"   "+str(pair[1].position),640,570,19)

func role_color(i:int) -> Color:
	return COLORS[1 if i==rock else 0]

func draw_skill_panels(holder:=-1,show_status:=true) -> void:
	var teaching:=not campaign()
	var x:=372 if teaching else 288
	var y:=16 if teaching else 20
	var swap:=skills_visible and stage>=4
	panel(x,y,268 if swap else 128,44)
	label("H  隐藏技能" if skills_visible else "H  显示技能",x+64,y+29,18,IVORY)
	if swap: label("Tab  交换能力",x+196,y+29,18,GOLD)
	if holder>=0 and show_status:
		panel(764,20,184,44)
		var can_gift:=skills_visible and (local_slot<0 or local_slot==holder)
		label(PLAYER_NAMES[holder]+"持心",816 if can_gift else 856,49,18,COLORS[holder])
		if can_gift: label("G  赠心",902,49,18,GOLD)
	if not skills_visible: return
	for i in 2:
		var warm:=i==0 or local_slot>=0
		var remote:=local_slot>=0 and i!=local_slot
		var rows:=[]
		if remote:
			rows.append(["", "已固定" if pair[i].anchored else "行动中"])
		else:
			rows.append(["A D" if warm else "← →","移动"])
			rows.append(["W" if warm else "↑","跳跃"])
			if stage>=1:
				var rope:="挂绳"
				if linked: rope="按住收绳" if i==rock else "松绳"
				rows.append(["E" if warm else "K",rope])
			if i==rock and stage>=4:
				rows.append(["S" if warm else "↓","解除固定" if pair[i].anchored else "固定"])
			if i!=rock and stage>=2: rows.append(["Q" if warm else "J","吸引"])
			if i!=rock and stage>=3: rows.append(["C" if warm else "L","互斥"])
		var left:=12 if i==0 else 1104
		var top:=256
		var height:=46+28*rows.size()
		# Clear the edge while either player passes behind the controls.
		var area:=Rect2(left,top,164,height).grow_individual(40,36,40,68)
		if area.has_point(pair[0].position) or area.has_point(pair[1].position): continue
		panel(left,top,164,height)
		var who:String=PLAYER_NAMES[i]
		if local_slot>=0: who+=" · 搭档" if remote else " · 我"
		label(who,left+82,top+30,19,COLORS[i])
		draw_rect(Rect2(left+12,top+40,140,2),Color("665878"))
		for row in rows:
			top+=28
			if row[0]!="":
				draw_rect(Rect2(left+12,top+16,52,24),Color("554967"))
				label(row[0],left+38,top+35,17,IVORY)
			label(row[1],left+(82 if remote else 112),top+35,18,IVORY)
			if row[1]=="互斥" and cooldown>0:
				draw_rect(Rect2(left+12,top+40,52*(1-cooldown/tuning.REPEL_COOLDOWN),3),GOLD)
	if stage>=1 and holder<0 and show_status:
		var state:="可挂绳" if gap<=tuning.LINK_RANGE else "距离过远"
		if linked: state="收绳" if reeling and length_px>tuning.LINK_MIN_LENGTH else ("绷紧" if gap>length_px else "松弛")
		if teaching:
			panel(648,16,112,44)
			label(state+"  %d" % (length_px if linked else gap),704,45,16,IVORY)
		else:
			panel(764,20,184,44)
			label(("绳长 %d" % length_px if linked else "相距 %d" % gap)+"  "+state,856,49,17,IVORY)
