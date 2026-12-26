extends "res://tests/shoulder.gd"

func run() -> void:
	room=load("res://main.tscn").instantiate()
	root.add_child(room)
	room.enter(0)
	room.reset_room(5)
	for tick in 10: await physics_frame
	keys([KEY_DOWN,KEY_E])
	for tick in 3: await physics_frame
	keys([KEY_K])
	for tick in 25: await physics_frame
	keys([KEY_C])
	for tick in 4: await physics_frame
	if not room.linked or room.length_px!=room.tuning.LINK_MIN_LENGTH or room.pair[0].linear_velocity.x>=0:
		push_error("Short rope repel failed")
		return quit(1)
	keys([KEY_TAB])
	for tick in 3: await physics_frame
	if room.rock!=0 or room.pair[1].anchored or not room.linked:
		push_error("Swap should release anchor and keep rope")
		return quit(1)
	keys([KEY_S])
	for tick in 50: await physics_frame
	keys([KEY_L])
	for tick in 5: await physics_frame
	if room.cooldown<=0 or not room.pair[0].anchored or not room.linked:
		push_error("Swapped repel failed")
		return quit(1)
	keys([KEY_K])
	for tick in 3: await physics_frame
	if room.linked:
		push_error("Blue player could not release rope")
		return quit(1)
	print("PASS repel and swap")
	quit()
