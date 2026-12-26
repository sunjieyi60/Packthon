extends "res://tests/shoulder.gd"

func setup_pair(a:Vector2,b:Vector2) -> void:
	keys([])
	room.enter(0)
	for i in 2:
		var p=room.pair[i]
		p.position=a if i==0 else b
		PhysicsServer2D.body_set_state(p.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,p.global_transform)

func run() -> void:
	room=load("res://main.tscn").instantiate()
	root.add_child(room)
	for route in 6:
		match route:
			0: setup_pair(Vector2(76,532),Vector2(152,532))
			1: setup_pair(Vector2(310,436),Vector2(410,436))
			2: setup_pair(Vector2(320,436),Vector2(409,436))
			3: setup_pair(Vector2(980,344),Vector2(1030,344))
			4: setup_pair(Vector2(150,532),Vector2(248,436))
			5: setup_pair(Vector2(185,532),Vector2(75,532))
		var peak:=532.0
		for t in 205:
			await physics_frame
			var w:=[]
			match route:
				0:
					if t==5 or t==47:w.append(KEY_W)
					if t>=10 and t<34 or t>=45 and t<78:w.append(KEY_D)
				1:
					if t==5:w.append(KEY_DOWN)
					if t>=8 and t<56:w.append(KEY_D)
					if t==14:w.append(KEY_W)
					if t==39:w.append(KEY_C)
					if t>=60 and t<88:w.append(KEY_A)
				2:
					if t>=4 and t<29:w.append(KEY_RIGHT)
					if t==7:w.append(KEY_UP)
					if t==37:w.append(KEY_DOWN)
					if (t>=24 and t<61 or t>=88 and t<134):w.append(KEY_D)
					if t>=134 and t<157:w.append(KEY_A)
					if t>=61 and t<86:w.append(KEY_A)
					if t==84 or t==108:w.append(KEY_E)
					if t>=85 and t<105:w.append(KEY_K)
				3:
					if t==3:w.append(KEY_DOWN)
					if t>=4 and t<32:w.append(KEY_D)
					if t==10:w.append(KEY_W)
					if t==25:w.append(KEY_C)
				4:
					if t==4:w.append(KEY_UP)
					if t==37:w.append(KEY_DOWN)
					if t==33:w.append(KEY_W)
					if t>=35:w.append(KEY_Q)
				5:
					if t==5: w.append(KEY_W)
					if t>6: w.append(KEY_D)
			peak=minf(peak,room.pair[0].position.y)
			keys(w)
		var target:float=[436,344,344,152,436,532][route]
		if absf(room.pair[0].position.y-target)>2 or (route==5 and peak<440) or (route==2 and room.links!=1):
			push_error("Route %d failed" % route)
			quit(1)
			return
			return
		print("PASS route ",route," peak ",peak)
	keys([])
	for tick in 100: await physics_frame
	if room.guide_left>0:
		quit(1)
		return
	print("PASS guide timeout")
	setup_pair(Vector2(600,344),Vector2(1030,344))
	keys([KEY_D])
	for tick in 22: await physics_frame
	var start:float=room.pair[0].position.x
	keys([])
	for tick in 15: await physics_frame
	var slip:float=room.pair[0].position.x-start
	print("Slide ",slip)
	if slip>5 or absf(room.pair[0].linear_velocity.x)>1:
		quit(1)
		return
	setup_pair(Vector2(600,344),Vector2(1030,344))
	keys([KEY_D])
	for tick in 22: await physics_frame
	keys([KEY_A])
	for tick in 3: await physics_frame
	if room.pair[0].linear_velocity.x>=0:
		quit(1)
		return
	setup_pair(Vector2(600,344),Vector2(1030,344))
	for tick in 25:
		keys([KEY_D,KEY_W] if tick==12 else [KEY_D])
		await physics_frame
	keys([])
	for tick in 13: await physics_frame
	if absf(room.pair[0].linear_velocity.x)>1 or room.pair[0].grounded:
		quit(1)
		return
	print("PASS reversal and air brake")
	for x in [80,510,860,1180]:
		setup_pair(Vector2(x,532),Vector2(310,436))
		var top:=532.0
		for tick in 88:
			keys([KEY_W] if tick==6 else [])
			await physics_frame
			top=minf(top,room.pair[0].position.y)
		if absf(top-458)>1 or absf(room.pair[0].position.x-x)>2:
			push_error("Unexpected jump or automatic reset")
			quit(1)
			return
	var retry:=InputEventKey.new()
	retry.keycode=KEY_R
	retry.pressed=true
	Input.parse_input_event(retry)
	for tick in 3: await physics_frame
	if room.pair[0].position.distance_to(Vector2(76,532))>2:
		quit(1)
		return
	print("PASS uniform jump and manual retry")
	quit()
