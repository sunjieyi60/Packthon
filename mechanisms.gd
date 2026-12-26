extends "res://heart_room.gd"

# Coordinates in art pixels. The lift position is the top of the deck.
const ISLANDS := [[0,139,320],[56,114,52],[108,89,32]]
const PADS := {PULLEY:[104,205], HAMMER:[208,282]}
const GOALS := {PULLEY:Vector2(287,139), HAMMER:Vector2(292,51)}
const HAMMER_HEART := Vector2(166,113)
const HEART_LOCK := Vector2(196,97)
const SPIKE_TIP_Y := 126
const SPIKE_START := 140
const SPIKE_WIDTH := 9
const LIFT_TOP := 60.0
const LIFT_BOTTOM := 130.0
const LEFT_DOCK := Vector2(23,43)
const RIGHT_DOCK := Vector2(297,43)
const HUB := Vector2(160,35)
const LIFT_X := {PULLEY:[68,242], HAMMER:[245]}
const BRIDGE := Rect2(100,69,120,6)
const SHELVES := [Rect2(0,54,40,6),Rect2(280,54,40,6)]
const FINISH := Rect2(272,51,48,6)
const GATE_X := 194
const PERCH := Vector2(165,67)
const HIT_CHANCE := 0.15
const WARNING := 0.38
const IMPACT := WARNING+0.20
const RECOVER := IMPACT+0.16
const CYCLE := RECOVER+0.36
var lifts: Array[AnimatableBody2D] = []
var height := 0.0
var pads := [false,false]
var strike := -1.0
var real_hit := false
var hit_pivot := false
var target_slot := -1
var target_at := Vector2.ZERO
var swing_gate:StaticBody2D
var gate_open := false
var pivot_slot := -1
var swing_start := 0.0
var rolled := false
var spike_flash := 0.0
var reached_right_dock:=false
var pricked:=[false,false]

func deck_width() -> int:
	return 44 if stage==PULLEY else 52

func deck_y(i:int) -> float:
	return height if i==0 else LIFT_TOP+LIFT_BOTTOM-height

func terrain(rect:Rect2) -> void:
	block(Rect2(rect.position*4,rect.size*4))

func build_demo() -> void:
	lifts.clear()
	if stage==7:
		super()
		return
	reset_progress()
	pads=[false,false]
	strike=-1
	gate_open=false
	pivot_slot=-1
	target_slot=-1
	rolled=false
	real_hit=false
	hit_pivot=false
	spike_flash=0
	reached_right_dock=false
	pricked.fill(false)
	height=LIFT_TOP if stage==PULLEY else 51
	terrain(Rect2(0,139,320,50))
	if stage==PULLEY:
		for shelf in SHELVES: terrain(shelf)
		terrain(BRIDGE)
		terrain(Rect2(154,75,12,64))
	else:
		for i in [1,2]:
			var step:Array=ISLANDS[i]
			terrain(Rect2(step[0],step[1],step[2],139-step[1]))
		terrain(FINISH)
		block(Rect2(GATE_X*4,-2048,16,2604),false)
		swing_gate=floor_root.get_child(-1)
	for i in LIFT_X[stage].size():
		var body:=AnimatableBody2D.new()
		var hit:=CollisionShape2D.new()
		hit.shape=RectangleShape2D.new()
		hit.shape.size=Vector2(deck_width()*4,20)
		hit.one_way_collision=true
		body.add_child(hit)
		body.add_to_group("floor")
		body.position=Vector2(LIFT_X[stage][i]*4,deck_y(i)*4+10)
		floor_root.add_child(body)
		lifts.append(body)

func at_exit(p:RigidBody2D) -> bool:
	if stage==7: return super(p)
	if stage==HAMMER and not gate_open: return false
	var goal:Vector2=GOALS[stage]*4
	return absf(p.position.x-goal.x)<=88 and absf(p.position.y+24-goal.y)<3 and absf(p.linear_velocity.y)<5

func mechanism_state() -> Array:
	if stage==PULLEY: return [height,pads]
	if stage!=HAMMER: return []
	return [height,pads,gate_open,strike,target_slot,target_at,real_hit,hit_pivot,spike_flash]

func receive_mechanisms(state:Array) -> void:
	if state.is_empty(): return
	height=state[0]
	pads=state[1]
	if stage!=HAMMER: return
	if state[2] and not gate_open: open_gate()
	strike=state[3]
	target_slot=state[4]
	target_at=state[5]
	real_hit=state[6]
	hit_pivot=state[7]
	spike_flash=state[8]

func update_lifts(dt:float) -> void:
	if stage==HAMMER and not gate_open: return
	for i in 2:
		pads[i]=false
		for p in pair:
			if absf(p.position.y-532)<3 and absf(p.position.x-PADS[stage][i]*4)<=44 and absf(p.linear_velocity.y)<5:
				pads[i]=true
	if stage==PULLEY:
		height=clampf(height+dt*29*(int(pads[0])-int(pads[1])),LIFT_TOP,LIFT_BOTTOM)
		if heart_holder<0:
			if height==LIFT_BOTTOM: reached_right_dock=true
			elif height==LIFT_TOP and reached_right_dock:
				reached_right_dock=false
				award("偏心")
	else:
		height=move_toward(height,135 if pads[0] and pads[1] else 51,dt*26)
	for i in lifts.size():
		lifts[i].position.y=deck_y(i)*4+10

# The shared lift height also drives the heart, including on the LAN guest.
func rail_point(t:float) -> Vector2:
	if t<0.5: return LEFT_DOCK.lerp(HUB,t*2)
	return HUB.lerp(RIGHT_DOCK,t*2-1)

func heart_position() -> Vector2:
	if stage==HAMMER: return HAMMER_HEART
	return rail_point(inverse_lerp(LIFT_TOP,LIFT_BOTTOM,height))

func heart_docked() -> bool:
	return stage==PULLEY and (height==LIFT_TOP or height==LIFT_BOTTOM)

func open_gate() -> void:
	gate_open=true
	swing_gate.get_child(0).disabled=true

func watch_swing() -> void:
	var pivot:=pair[rock]
	var rider:=pair[1-rock]
	var a:=pivot.position/4
	var b:=rider.position/4
	if not linked or not pivot.anchored or a.x<133 or a.x>190 or a.y>90:
		pivot_slot=-1
		return
	if pivot_slot!=rock:
		pivot_slot=rock
		swing_start=b.x
		rolled=false
	if rider.grounded or b.x<140 or b.x>194 or b.y<a.y+12: return
	# Require lateral travel and a loaded rope. Walking, falling and pinning alone don't count.
	if absf(b.x-swing_start)<9 or pivot.position.distance_to(rider.position)<length_px-4: return
	if not rolled and strike<0:
		rolled=true
		target_slot=rock
		target_at=a
		strike=0
		real_hit=randf()<HIT_CHANCE
		hit_pivot=false
	# The rider must swing through the heart on a loaded rope, not drop onto it.
	if heart_holder<0 and b.distance_to(HAMMER_HEART)<=10 and absf(rider.linear_velocity.x)>45:
		heart_holder=1-rock
		hint("接到了！带着心向右上方荡，碰到心锁才能开门。")

func touches_spikes(pos:Vector2) -> bool:
	if pos.y<SPIKE_TIP_Y-6 or pos.x<SPIKE_START-6: return false
	for x in range(SPIKE_START,GATE_X,SPIKE_WIDTH):
		var tip:=Vector2(x+4,SPIKE_TIP_Y)
		var foot:=Vector2(x if pos.x<tip.x else x+8,139)
		if pos.distance_to(Geometry2D.get_closest_point_to_segment(pos,tip,foot))<=6: return true
	return false

func retry_crossing() -> void:
	release_rope()
	heart_holder=-1
	pivot_slot=-1
	strike=-1
	target_slot=-1
	rolled=false
	hit_pivot=false
	spike_flash=0.4
	for i in 2:
		var p:=pair[i]
		p.pin(false)
		p.position=Vector2(536 if i==rock else 480,332)
		PhysicsServer2D.body_set_state(p.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,p.global_transform)
		PhysicsServer2D.body_set_state(p.get_rid(),PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY,Vector2.ZERO)
	hint("扎到啦！从高台再试。绳子太长时，支点按住挂绳键收短。")

func update_hammer(dt:float) -> void:
	spike_flash=maxf(0,spike_flash-dt)
	if not gate_open:
		var hit:=false
		for i in 2:
			if touches_spikes(pair[i].position/4):
				pricked[i]=true
				hit=true
		if hit:
			if pricked[0] and pricked[1]: award("双人刺身")
			retry_crossing()
			return
		watch_swing()
		if heart_holder>=0 and (pair[heart_holder].position/4).distance_to(HEART_LOCK)<=11:
			open_gate()
			hint("心锁打开，地刺收起！松绳去右边踩按钮吧。")
	if strike<0: return
	var before:=strike
	strike+=dt
	if before<IMPACT and strike>=IMPACT:
		# Lock the original pivot. Changing roles never redirects a strike to the rider.
		var victim:=pair[target_slot]
		hit_pivot=real_hit and victim.position.distance_to(target_at*4)<52
		if hit_pivot:
			if victim.anchored: victim.pin(false)
			reeling=false
			victim.linear_velocity=Vector2(135,-415)
			award("坚‘钉’不移")
			hint("咚！支点被敲飞了，绳子还在就能接住。")
		elif not real_hit:
			if not gate_open and victim.anchored and victim.position.distance_to(target_at*4)<52: award("淡定，演的")
			hint("差一点点。它装的！")
		else:
			hint("这一锤是真的，好在你溜得快！")
	if strike>=CYCLE: strike=-1

func _physics_process(dt:float) -> void:
	if stage in [PULLEY,HAMMER] and not finished:
		update_lifts(dt)
		if stage==HAMMER: update_hammer(dt)
		elif heart_holder<0 and heart_docked():
			for i in 2:
				if pair[i].position.distance_to(heart_position()*4)<=40:
					heart_holder=i
					break
	super(dt)

func plank(rect:Rect2,moving:=false) -> void:
	var q:=rect.position
	var w:=int(rect.size.x)
	dot(q,DARK,w,int(rect.size.y))
	dot(q+Vector2(1,1),Color("9f5860") if moving else SHADE,w-2,3)
	dot(q,IVORY,w)
	dot(q+Vector2.DOWN,GOLD if moving else LEAF,w)
	for x in range(3,w-2,6):
		dot(q+Vector2(x,2),DARK,2,2)
		dot(q+Vector2(x,2),IVORY)
	if not moving:
		for x in range(4,w-2,17): vine(int(q.x)+x,int(q.y)+5,5+x%9)

func gear(center:Vector2,r:int,angle:float) -> void:
	for j in 12:
		var axis:=Vector2.from_angle(angle+j*TAU/12)
		for k in range(r-2,r+2):
			dot(center+axis*k-Vector2(2,2),DARK,5,5)
			dot(center+axis*k-Vector2.ONE,GOLD,3,3)
	draw_circle(center,r,DARK)
	draw_circle(center,r-1,GOLD)
	draw_circle(center,r-3,SHADE)
	for j in 6:
		var end:=center+Vector2.from_angle(angle+j*TAU/6)*(r-2)
		segment(center,end,GOLD)
		segment(center+Vector2.RIGHT,end+Vector2.RIGHT,GOLD)
	draw_circle(center,4,DARK)
	draw_circle(center,3,GOLD)
	star(center,IVORY)

func draw_pulley() -> void:
	for x in LIFT_X[PULLEY]:
		segment(Vector2(x,25),Vector2(160,21),DARK)
		segment(Vector2(x,26),Vector2(160,22),GOLD)
		gear(Vector2(x,29),6,-height/6)
	if heart_holder<0:
		for j in range(1,46):
			var q:=rail_point(j/46.0)
			dot(q,DARK,2,1)
			dot(q+Vector2.UP,IVORY)
	gear(HUB,14,-height/14)
	garden(154,75,12)
	plank(BRIDGE)
	for shelf in SHELVES: plank(shelf)
	if heart_holder<0:
		for dock in [LEFT_DOCK,RIGHT_DOCK]:
			var foot:Vector2=dock+Vector2(0,8)
			dot(foot-Vector2(6,0),DARK,13,3)
			dot(foot-Vector2(5,0),GOLD,11,2)
			dot(foot-Vector2(3,0),IVORY,7,1)
			frame(dock,7,IVORY if heart_position()==dock else SHADE)

func draw_crossing() -> void:
	if gate_open:
		for y in [22,136]: star(Vector2(GATE_X+2,y),LIME)
		return
	frame(PERCH,10,DARK)
	frame(PERCH,9,GOLD)
	star(PERCH,IVORY)
	for j in 19:
		var t:=j/18.0
		var q:=Vector2(143+46*t,113-16*pow(2*t-1,2))
		dot(q,DARK,2,2)
		dot(q,GOLD if heart_holder>=0 else IVORY)
	for y in range(0,139,7):
		dot(Vector2(GATE_X,y),DARK,4,7)
		dot(Vector2(GATE_X+1,y),ROSE,2,5)
		dot(Vector2(GATE_X+1,y),IVORY,1,2)
	var lock:=HEART_LOCK
	var rim:=GOLD if heart_holder<0 else LIME
	if heart_holder>=0: frame(lock,11+int(sin(clock*6)*2),rim)
	dot(lock-Vector2(5,11),DARK,11,9)
	dot(lock-Vector2(4,10),rim,9,7)
	dot(lock-Vector2(2,8),DARK,5,6)
	dot(lock-Vector2(9,5),DARK,19,15)
	dot(lock-Vector2(8,4),rim,17,13)
	dot(lock-Vector2(7,3),DARK,15,11)
	for j in 5:
		dot(lock+Vector2(-4+j,j+1),ROSE,9-2*j)
	for dx in [-4,1]: dot(lock+Vector2(dx,0),ROSE,4)
	for x in range(SPIKE_START,GATE_X,SPIKE_WIDTH):
		var tip:=Vector2(x+4,SPIKE_TIP_Y)
		for y in 13:
			var w:=int(y/3)
			dot(tip+Vector2(-w,y),DARK,2*w+1)
			if w>0:
				dot(tip+Vector2(1-w,y),IVORY if spike_flash>0 else ROSE,2*w-1)
				dot(tip+Vector2(1-w,y),IVORY)
		dot(tip+Vector2(0,1),IVORY,1,3)
	dot(Vector2(SPIKE_START,138),DARK,GATE_X-SPIKE_START,2)

func draw_hammer() -> void:
	# A rubber squeaky duck winds up and swings down from above the screen.
	var idle:=strike<0
	var pivot:=PERCH if idle else target_at
	var down:=smoothstep(WARNING,IMPACT,strike)*(1-smoothstep(RECOVER,CYCLE,strike))
	var hinge:=pivot+Vector2(23,-pivot.y-5)
	var stop:=28.0-10.0*smoothstep(IMPACT-0.055,IMPACT,strike) if real_hit else 28.0
	var reach:=Vector2(-23,pivot.y+5-stop)
	var start_angle:=1.78+0.14*sin(clock*2.5) if idle else lerpf(1.78,0.64,smoothstep(0,WARNING,strike))
	var sweep:=lerpf(start_angle,reach.angle(),down)
	var radius:=lerpf(25,reach.length(),smoothstep(0.0,WARNING,strike)*(1-smoothstep(RECOVER,CYCLE,strike)))
	var q:=hinge+Vector2.from_angle(sweep)*radius
	if not idle and strike<IMPACT:
		frame(pivot,12,ROSE if int(strike*15)%2 else IVORY)
		for side in [-1,1]:
			for y in range(4,int(pivot.y)-14,5): dot(Vector2(pivot.x+side*13,y),ROSE,1,2)
		dot(pivot-Vector2(1,21),DARK,3,7)
		dot(pivot-Vector2(0,20),GOLD,1,4)
		dot(pivot-Vector2(0,15),GOLD)
	for j in range(-3,4):
		var offset:=Vector2(j,0)
		segment(hinge+offset,q+offset,DARK if abs(j)==3 else GOLD if j==-2 else Color("b66a54"))
	# Brass head, rubber caps, duck bill and a very suspicious eyebrow.
	dot(q-Vector2(14,8),DARK,29,17)
	dot(q-Vector2(13,7),GOLD,27,14)
	dot(q-Vector2(12,6),IVORY,24,2)
	for x in [-16,10]:
		dot(q+Vector2(x,-10),DARK,7,21)
		dot(q+Vector2(x+1,-9),ROSE,5,18)
		dot(q+Vector2(x+2,-8),IVORY,2,4)
	for x in [-6,4]:
		dot(q+Vector2(x,-2),DARK,3,4)
		dot(q+Vector2(x,-2),IVORY)
		segment(q+Vector2(x-1,-4),q+Vector2(x+3,-3),DARK)
	dot(q+Vector2(-5,2),DARK,11,4)
	dot(q+Vector2(-4,2),Color("f47a41"),9,3)
	if strike>=IMPACT and strike<RECOVER:
		for side in [-1,1]:
			for j in 3:
				var ray:=Vector2(side*19,6+j*4)
				segment(q+ray,q+ray*1.35,IVORY if hit_pivot else GOLD)
	if strike>=IMPACT and hit_pivot:
		var h:=pair[target_slot].position/4
		for i in 3:
			var angle:=clock*10+i*TAU/3
			star(h+Vector2(cos(angle)*10,-14+sin(angle)*3),GOLD if i%2 else IVORY)

func draw_goal() -> void:
	var goal:Vector2=GOALS[stage]
	for i in 2:
		var sign_x:=1-2*i
		var foot:=goal-Vector2(22*sign_x,0)
		dot(foot-Vector2(1,25),DARK,3,25)
		dot(foot-Vector2(0,25),IVORY,1,24)
		star(foot-Vector2(0,26),GOLD)
		for j in range(1,14):
			var q:=foot+Vector2(j*sign_x,(-24 if reached[i] else -19)+round(sin(j*0.4-clock*3)))
			dot(q,DARK,1,10-j/3)
			dot(q+Vector2.DOWN,COLORS[i],1,8-j/3)
		dot(foot-Vector2(2,2),GOLD,5,2)

func draw_machines() -> void:
	for i in lifts.size():
		var x:int=LIFT_X[stage][i]
		var y:=roundi(deck_y(i))
		if stage==PULLEY:
			dot(Vector2(x-1,30),DARK,2,y-30)
			dot(Vector2(x,30),GOLD,1,y-30)
		else:
			for rail in [x-16,x+16]:
				dot(Vector2(rail,51),SHADE,2,88)
				for j in range(51,139,6): dot(Vector2(rail,j),MOSS,2,2)
		plank(Rect2(x-deck_width()/2,y,deck_width(),5),true)
	for i in 2:
		var x:int=PADS[stage][i]
		var y:=137 if pads[i] else 134
		dot(Vector2(x-12,y),DARK,24,139-y)
		dot(Vector2(x-10,y+1),LIME if pads[i] else GOLD,20,138-y)
		dot(Vector2(x-9,y),IVORY,18)
		if stage==PULLEY and heart_holder<0:
			var direction_x:=1-2*i
			var tail:=Vector2(x-direction_x*4,112)
			var head:=tail+Vector2(direction_x*(8+round(sin(clock*4))),0)
			for offset in [Vector2.DOWN,Vector2.ZERO]:
				var ink:=DARK if offset==Vector2.DOWN else (LIME if pads[i] else GOLD)
				segment(tail+offset,head+offset,ink)
				for side in [-1,1]:
					segment(head+offset,head+offset+Vector2(-4*direction_x,4*side),ink)
		else:
			for side in [-1,1]:
				var tip:=Vector2(x,125+round(sin(clock*4)))
				segment(tip,tip+Vector2(4*side,-4),DARK)
				segment(tip-Vector2.DOWN,tip+Vector2(4*side,-5),GOLD)

func machine_hint() -> String:
	if stage==HAMMER and strike>=0 and strike<IMPACT: return "当心，鸭锤盯上了%s！" % PLAYER_NAMES[target_slot]
	if notice_time>0: return notice
	if stage==PULLEY:
		if heart_holder>=0: return "带着心去右下双旗会合。最后持心的人先提问。"
		if pads[0] and pads[1]: return "两边都踩住了，平台暂停。想接心的人先松开，跳上自己的平台。"
		if not heart_docked():
			if pads[0]==pads[1]: return "心停在半路了。踩住左边送往右上，踩住右边送往左上。"
			return "继续踩住，把心送到右上。换踩右边可以送回左上。" if pads[0] else "继续踩住，把心送到左上。换踩左边可以送回右上。"
		if pads[0]: return "心到右上了！从右侧升降台跳到台座，就能拿到心。"
		if pads[1]: return "心到左上了！从左侧升降台跳到台座，就能拿到心。"
		return "想把心送给谁？踩住按钮，升起对面的平台，把心送给搭档。"
	if gate_open: return "两人分踩按钮降下平台，再一起向中间跳。松开任一按钮，平台上升。"
	if heart_holder>=0: return PLAYER_NAMES[heart_holder]+"带心碰右边的心锁。开门后，地刺才会收起。"
	if maxf(pair[0].position.x,pair[1].position.x)<420: return "踩头跳上两级高台，先到的人在台沿固定，接搭档上来。"
	if pivot_slot>=0: return role_hint("{swing}向右跑出台沿，轻按反方向减速，绷紧绳子荡过爱心，再向右荡到心锁。")
	return role_hint("{anchor}向右跳到金框里固定，{swing}在台沿挂绳，荡过地刺取心。")

func _draw() -> void:
	if stage not in [PULLEY,HAMMER]:
		super()
		return
	draw_set_transform(Vector2.ZERO,0,Vector2(4,4))
	draw_texture(SKY,Vector2.ZERO)
	dot(Vector2.ZERO,Color("59387322"),320,180)
	atmosphere()
	garden(0,139,320)
	if stage==PULLEY: draw_pulley()
	else:
		for i in [1,2]: garden(ISLANDS[i][0],ISLANDS[i][1],ISLANDS[i][2])
		plank(FINISH)
		draw_crossing()
		draw_hammer()
	draw_machines()
	draw_goal()
	if heart_holder<0: jewel(heart_position()+Vector2(0,round(sin(clock*3))))
	draw_pair()
	if stage==HAMMER and heart_holder>=0 and not gate_open:
		jewel((pair[heart_holder].position/4).round()+Vector2(-11,-9))
	draw_set_transform(Vector2.ZERO)
	if finished: return
	draw_controls()
	draw_rect(Rect2(0,568,1280,36),DARK)
	label(machine_hint(),640,592,18,GOLD)
