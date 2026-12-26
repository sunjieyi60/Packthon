extends "res://tests/shoulder.gd"

func run() -> void:
	room=load("res://main.tscn").instantiate()
	root.add_child(room)
	room.enter(0)
	# One partner launches, swaps at the flags, then receives the other.
	for i in 2:
		var body=room.pair[i]
		body.position=Vector2(980+50*i,344)
		PhysicsServer2D.body_set_state(body.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,body.global_transform)
	for tick in 280:
		await physics_frame
		var want:=[]
		if tick==3: want.append(KEY_DOWN)
		if tick>=4 and tick<32: want.append(KEY_D)
		if tick==10: want.append(KEY_W)
		if tick==25: want.append(KEY_C)
		if tick==110: want.append(KEY_TAB)
		if tick==113: want.append(KEY_S)
		if tick==120: want.append(KEY_UP)
		if tick>=122 and tick<205: want.append(KEY_J)
		keys(want)
		if tick%20==0: print(tick," ",room.pair[0].position,room.pair[1].position)
		if room.finished: break
	keys([])
	if room.heart_holder!=-1 or not room.finished or "扶‘腰’直上九万里" not in room.badges:
		quit(1)
		return
	room.enter(0)
	room.pair[1].position=room.HEART*4
	PhysicsServer2D.body_set_state(room.pair[1].get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,room.pair[1].global_transform)
	for tick in 3: await physics_frame
	if room.heart_holder!=-1:
		quit(1)
		return
	room.enter(0)
	for i in 2:
		var p=room.pair[i]
		p.position=Vector2(742 if i==0 else 860,344)
		PhysicsServer2D.body_set_state(p.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,p.global_transform)
	for tick in 115:
		await physics_frame
		var want:=[]
		if tick==3: want=[KEY_DOWN,KEY_E]
		if tick>=6 and tick<26 or tick>=65: want.append(KEY_D)
		if tick>=65 and tick<80:
			want.append(KEY_Q)
			if room.sucking:
				quit(1)
				return
		keys(want)
	keys([])
	if room.heart_holder!=0:
		quit(1)
		return
	var gift:=InputEventKey.new()
	gift.keycode=KEY_H
	gift.pressed=true
	room._unhandled_key_input(gift)
	if room.heart_holder!=0:
		quit(1)
		return
	gift.keycode=KEY_G
	room._unhandled_key_input(gift)
	if room.heart_holder!=1 or "这颗给你" not in room.badges:
		quit(1)
		return
	room.enter(0)
	if room.heart_holder!=-1 or "怦然心动" not in room.badges:
		quit(1)
		return
	for tick in 30:
		keys([KEY_UP,KEY_W] if tick==12 else [])
		await physics_frame
	if "You jump, I jump" not in room.badges:
		push_error("jump award missing")
		quit(1)
		return
	room.enter(0)
	room.pair[0].position=Vector2(990,344)
	room.pair[1].position=Vector2(1090,344)
	room.apply_action(0,6,true)
	if room.cooldown<=0 or absf(room.pair[0].linear_velocity.x)>300:
		quit(1)
		return
	room.enter(0)
	room.apply_action(0,6,true)
	if room.cooldown>0:
		quit(1)
		return
	print("PASS demo")
	quit()
