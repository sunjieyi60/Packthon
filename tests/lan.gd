extends "res://tests/shoulder.gd"
const LAN = preload("res://lan.gd")

func tap(k: Key) -> void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=k
		e.pressed=down
		Input.parse_input_event(e)
		await physics_frame

func run() -> void:
	room=load("res://main.tscn").instantiate()
	root.add_child(room)
	var host:=OS.get_cmdline_user_args().has("host")
	await tap(KEY_F)
	for i in 5: await physics_frame
	var net=room.lan
	if host: net.host()
	else: net.join("127.0.0.1")
	print("starting ",host," mode ",net.mode)
	var tick := 0
	var swapped := false
	var won := false
	var retried := false
	var linked := false
	var detached := false
	for f in 1250:
		await physics_frame
		if net.active():
			tick+=1
			var want := []
			if net.epoch==1:
				if tick==25 and not host: await tap(KEY_TAB)
				if room.rock==0: swapped=true
				if room.linked: linked=true
				if linked and not room.linked: detached=true
				if tick==5 and not host or tick==16 and host: want=[KEY_E]
				if tick==35 and host:
					for i in 2:
						var body=room.pair[i]
						body.position=Vector2(1030-50*i,344)
						PhysicsServer2D.body_set_state(body.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,body.global_transform)
				if host:
					if tick==50: want.append(KEY_S)
					if tick==180: want.append(KEY_W)
					if tick>=182 and tick<275: want.append(KEY_Q)
					if tick==150: room.heart_holder=1
				else:
					if tick>=64 and tick<92: want.append(KEY_D)
					if tick==70: want.append(KEY_W)
					if tick==85: want.append(KEY_C)
					if tick==160: want.append(KEY_TAB)
					if tick==168: want.append(KEY_S)
				if room.finished and room.talk.visible and room.talk.step!=room.talk.Step.DONE and room.talk.mine():
					if host and room.talk.question!="一起跳吗？":
						quit(1)
						return
					room.talk.entry.text="好呀！" if host else "一起跳吗？"
					room.talk.submit()
				if room.finished and room.talk.answer=="好呀！" and room.badges.has("扶摇直上九万里"):
					won=true
					if host and tick>885: await tap(KEY_R)

			else:
				retried=not room.finished and room.pair[0].position.distance_to(Vector2(76,532))<2
				if tick>925 and not host:
					await tap(KEY_ESCAPE)
			keys(want)
			if tick%60==0: print(tick," ",room.pair[0].position,room.pair[1].position," pin ",room.pair[1].anchored)
		elif tick>0:
			print("linked ",linked," detached ",detached," won ",won," reset ",retried," home ",room.home)
			if swapped and room.rock==1 and won and retried and linked and detached and room.home:
				print("PASS LAN")
				quit()
				return
			break
		elif f>30 and net.mode==LAN.Mode.LOBBY: break
	print("FAIL ",net.status," mode ",net.mode," active ticks ",tick)
	quit(1)
