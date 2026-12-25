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
	await tap(KEY_ENTER)
	if room.home or room.stage != 0:
		fail("home")
		return
	for f in 1800:
		await physics_frame
		var want := []
		var t: float = room.elapsed
		if room.done <= 0 and t>0.25:
			match room.stage:
				0: want = [KEY_D,KEY_W] if t>0.53 else [KEY_D]
				1:
					if t < 0.45:
						want = [KEY_Q,KEY_A]
					elif t < 0.58:
						if room.linked:
							fail("miss")
							return
					elif t < 0.85:
						want = [KEY_Q,KEY_D]
				2:
					if t < 0.42:
						want = [KEY_J,KEY_LEFT]
					elif room.linked:
						fail("range")
						return
					elif t>0.55:
						want = [KEY_K]
				3: want = [KEY_UP] if t<0.4 else [KEY_L]
				4:
					if t<0.38 or t>0.6:
						want = [KEY_S if room.turn==0 else KEY_DOWN]
				6:
					keys([])
					await cross(false)
					if not room.finished:
						fail("summit")
						return
					await tap(KEY_ESCAPE)
					if not room.home:
						fail("back")
						return
					await tap(KEY_LEFT)
					await tap(KEY_ENTER)
					if room.stage!=5 or room.home:
						fail("practice")
						return
					print("PASS journey")
					quit()
					return
		keys(want)
	fail("timeout")

func fail(reason: String) -> void:
	print("FAIL ",reason," at ",room.stage)
	quit(1)
