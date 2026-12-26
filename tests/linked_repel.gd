extends "res://tests/rope.gd"

func run() -> void:
	room=load("res://main.tscn").instantiate()
	root.add_child(room)
	room.enter(1)
	for pinned in [false,true]:
		room.reset_room(4)
		for tick in 40: await physics_frame
		if pinned: room.apply_action(1,3,true)
		room.apply_action(0,4,true)
		var start:float=room.gap
		room.apply_action(0,6,true)
		var impulse:float=room.tuning.REPEL_IMPULSE
		if absf(room.pair[0].linear_velocity.x+impulse)>0.1: return fail("reed impulse")
		if absf(room.pair[1].linear_velocity.x-(0.0 if pinned else impulse))>0.1: return fail("rock impulse")
		var peak:=start
		for tick in 90:
			await physics_frame
			peak=maxf(peak,room.gap)
		if not room.linked or peak<=start+5: return fail("ground repel")
	room.reset_room(5)
	place(room.pair[1],Vector2(680,100))
	place(room.pair[0],Vector2(680,370))
	room.apply_action(1,3,true)
	room.apply_action(0,4,true)
	room.apply_action(0,6,true)
	for tick in 100: await physics_frame
	if not room.linked or not room.pair[1].anchored: return fail("long rope detached")
	room.apply_action(0,4,true)
	if room.linked: return fail("manual release")
	print("PASS linked repel")
	quit()
