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
	await tap(KEY_L)
	for i in 5: await physics_frame
	var net=room.lan
	if host: net.host()
	else: net.join("127.0.0.1")
	print("starting ",host," mode ",net.mode)
	var tick := 0
	var won := false
	var retried := false
	var linked := false
	var detached := false
	for f in 1000:
		await physics_frame
		if net.active():
			tick+=1
			var want := []
			if net.epoch==1:
				if room.linked: linked=true
				if linked and not room.linked: detached=true
				if host:
					if tick>=48 and tick<87: want.append(KEY_D)
					if tick==58: want.append(KEY_W)
					if tick==75: want.append(KEY_C)
					if tick>133 and tick<228:
						if room.pair[0].position.x>814: want.append(KEY_A)
						elif not room.pair[0].anchored: want.append(KEY_S)
					if tick>=238 and tick<305: want.append(KEY_E)
				else:
					if tick>=4 and tick<10: want=[KEY_Q,KEY_A]
					if tick==19: want=[KEY_Q]
					if tick in [29,222]: want=[KEY_S]
					if tick>=232 and tick<305: want.append(KEY_D)
					if tick==237: want.append(KEY_W)
				if room.finished:
					won=true
					if not host and tick>345: await tap(KEY_R)
			else:
				retried=not room.finished and room.pair[0].position.distance_to(Vector2(576,528))<2
				if tick>385 and not host:
					await tap(KEY_ESCAPE)
			keys(want)
			if tick%60==0: print(tick," ",room.pair[0].position,room.pair[1].position," pin ",room.pair[1].anchored)
		elif tick>0:
			print("linked ",linked," detached ",detached," won ",won," reset ",retried," home ",room.home)
			if won and retried and linked and detached and room.home:
				print("PASS LAN")
				quit()
				return
			break
		elif f>30 and net.mode==LAN.Mode.LOBBY: break
	print("FAIL ",net.status," mode ",net.mode," active ticks ",tick)
	quit(1)
