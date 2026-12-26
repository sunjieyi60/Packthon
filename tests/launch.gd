extends "res://tests/shoulder.gd"

func run() -> void:
	room=load("res://main.tscn").instantiate()
	root.add_child(room)
	room.enter(0)
	room.reset_room(5)
	for tick in 220:
		await physics_frame
		var want := []
		if tick<38: want.append(KEY_RIGHT)
		if tick==8: want.append(KEY_UP)
		if tick==38: want.append(KEY_DOWN)
		if tick>=18 and tick<145: want.append(KEY_D)
		if tick==81 or tick==99: want.append(KEY_E)
		if tick>=83 and tick<98: want.append(KEY_K)
		keys(want)
		if tick==98 and (not room.linked or room.length_px>90 or room.pair[0].linear_velocity.y>-350):
			push_error("Expected reel-assisted ascent")
			quit(1)
			return
	if room.linked or room.pair[0].position.x<820 or not room.pair[0].grounded:
		push_error("Missed the far bank")
		quit(1)
		return
	print("PASS launch ",room.pair[0].position)
	quit()
