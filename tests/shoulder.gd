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
	room = load("res://shoulder.tscn").instantiate()
	root.add_child(room)
	for swap in [false,true]:
		if swap:
			keys([])
			room.reset_room(6)
			room.pair[0].position.x = 672
			room.pair[1].position.x = 576
		await cross(swap)
		if not room.finished:
			quit(1)
			return
	print("PASS")
	quit()

func cross(swap: bool) -> void:
	var mirror := {KEY_TAB:KEY_TAB,KEY_DOWN:KEY_S,KEY_S:KEY_DOWN,KEY_D:KEY_RIGHT,KEY_RIGHT:KEY_D,KEY_W:KEY_UP,KEY_UP:KEY_W,KEY_C:KEY_L,KEY_A:KEY_LEFT,KEY_J:KEY_Q}
	for tick in 375:
		var want := []
		if tick==1 and swap: want.append(KEY_TAB)
		if tick==8: want.append(KEY_DOWN)
		if tick>=15 and tick<54: want.append(KEY_D)
		if tick==25: want.append(KEY_W)
		if tick==42: want.append(KEY_C)
		if tick==98: want.append(KEY_TAB)
		if tick>100 and tick<195:
			if room.pair[int(swap)].position.x>814: want.append(KEY_A)
			elif tick==165: want.append(KEY_W)
			elif tick==194: want.append(KEY_S)
		if tick==280: want.append(KEY_S)
		if tick>=199 and tick<272:
			want.append(KEY_RIGHT)
			if tick==204: want.append(KEY_UP)
			if tick>=205: want.append(KEY_J)
		keys(want.map(func(key): return mirror[key]) if swap else want)
		await physics_frame
		if tick%100==0: print(tick," ",room.pair[0].position," ",room.pair[1].position)
	print("Finished ",room.finished)

