extends SceneTree

var room
var held := []
func keys(want: Array) -> void:
	for k in [KEY_TAB,KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT,KEY_W,KEY_UP,KEY_S,KEY_DOWN,KEY_Q,KEY_E,KEY_J,KEY_K,KEY_C,KEY_L]:
		if held.has(k) != want.has(k):
			var ev := InputEventKey.new()
			ev.keycode = k
			ev.pressed = want.has(k)
			Input.parse_input_event(ev)
	held = want

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	room = load("res://lesson.tscn").instantiate()
	root.add_child(room)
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
				9:
					if t<0.85: want=[KEY_K]
					elif t>1.3 and t<1.85: want=[KEY_C,KEY_D]
				7:
					room.reset_room(5)
				5:
					for tick in 110:
						var input := [KEY_RIGHT]
						if tick==0: input.append(KEY_TAB)
						if tick==1: input.append(KEY_S)
						if tick==5: input.append(KEY_UP)
						if tick==11: input.append(KEY_L)
						if tick>47: input = []
						keys(input)
						await physics_frame
					print("landing ",room.pair[1].position)
					if room.pair[1].position.x<820 or not room.pair[1].grounded:
						fail("crossing")
						return
					for tick in 240:
						var input := []
						if room.pair[1].position.x > 858:
							input = [KEY_LEFT]
						elif not room.pair[1].anchored:
							input = [KEY_TAB,KEY_DOWN]
						elif room.pair[0].position.x < 830:
							input = [KEY_D]
							if room.pair[0].position.x >= 475:
								input.append(KEY_W)
							if room.pair[0].position.x >= 500:
								input.append(KEY_Q)
						keys(input)
						await physics_frame
					print("second ",room.pair[0].position)
					if room.pair[0].position.x<820 or not room.pair[0].grounded:
						fail("second crossing")
						return
					print("PASS")
					quit()
					return
		keys(want)
	fail("timeout")

func fail(reason: String) -> void:
	print("FAIL ",reason," ",room.stage," ",room.gap," ",room.pair[0].position,room.pair[1].position)
	quit(1)
