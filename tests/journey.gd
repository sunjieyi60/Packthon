extends "res://tests/shoulder.gd"

func tap(key: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		await physics_frame

func run() -> void:
	room = load("res://main.tscn").instantiate()
	root.add_child(room)
	var mouse:=InputEventMouseButton.new()
	mouse.button_index=MOUSE_BUTTON_LEFT
	mouse.position=room.card(0).get_center()
	mouse.pressed=true
	room._unhandled_input(mouse)
	mouse.position=Vector2(800,400)
	mouse.pressed=false
	room._unhandled_input(mouse)
	if not room.home:
		fail("drag cancel")
		return
	for i in room.ROOMS.size():
		mouse.position=room.shortcut(i).get_center()
		for pressed in [true,false]:
			mouse.pressed=pressed
			room._unhandled_input(mouse)
		if room.home or room.stage!=room.ROOMS[i]:
			fail("level shortcut")
			return
		room.show_home()
	await tap(KEY_C)
	if not room.album:
		fail("shortcut")
		return
	await tap(KEY_ESCAPE)
	await tap(KEY_Q)
	if room.home or room.stage != 0:
		fail("home")
		return
	for f in 2600:
		await physics_frame
		var want := []
		var t: float = room.elapsed
		if room.done <= 0 and t>0.25:
			match room.stage:
				0: want = [KEY_D,KEY_W] if t>0.53 else [KEY_D]
				1: want = [KEY_E]
				2:
					if t < 0.42:
						want = [KEY_K]
					elif room.linked:
						fail("range")
						return
					elif t>0.55:
						want = [KEY_Q]
				3: want = [KEY_W] if t<0.4 else [KEY_C]
				4:
					if room.turn==1 and room.rock==1:
						want = [KEY_TAB]
					elif t<0.38 or t>0.6:
						want = [KEY_DOWN if room.turn==0 else KEY_S]
				8:
					want=[KEY_D]
					if t<0.38 or (room.phase==1 and room.pair[0].position.x>718): want.append(KEY_E)
				7:
					keys([])
					await tap(KEY_ESCAPE)
					await tap(KEY_RIGHT)
					await tap(KEY_ENTER)
					if not room.album:
						fail("album")
						return
					await tap(KEY_ESCAPE)
					await tap(KEY_RIGHT)
					await tap(KEY_RIGHT)
					await tap(KEY_E)
					if room.stage!=7 or room.home:
						fail("demo")
						return
					print("PASS journey")
					quit()
					return

		keys(want)
	fail("timeout")

func fail(reason: String) -> void:
	print("FAIL ",reason," at ",room.stage)
	quit(1)
