extends "res://tests/shoulder.gd"

func fail(reason:String) -> void:
	push_error(reason)
	quit(1)

func run() -> void:
	room=load("res://main.tscn").instantiate()
	root.add_child(room)
	room.enter(1)
	for side in 2:
		room.reset_room(4)
		room.rock=side
		for tick in 185:
			keys([KEY_Q if side==1 else KEY_J])
			await physics_frame
			if absf((room.pair[0].position.x+room.pair[1].position.x)/2-640)>1:
				return fail("Midpoint drift")
		print("center ",room.pair[0].position,room.pair[1].position)
		if absf(room.gap-65)>2: return fail("Arrived at wrong distance")
		keys([])
		await physics_frame
	for distance in [88,120,165]:
		var peaks:=[]
		for incoming in [-450,0,450]:
			room.reset_room(5)
			for i in 2:
				var p=room.pair[i]
				p.position=Vector2(680,200+distance*(1-i))
				PhysicsServer2D.body_set_state(p.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,p.global_transform)
			room.apply_action(1,3,true)
			room.apply_action(0,4,true)
			room.apply_action(1,4,true)
			for tick in 23: await physics_frame
			room.apply_action(1,4,false)
			room.pair[0].linear_velocity=Vector2(0,incoming)
			room.apply_action(0,6,true)
			if room.sling!=room.Sling.STRETCH: return fail("Arm")
			var peak:=0.0
			for tick in 25:
				await physics_frame
				peak=maxf(peak,room.gap)
			peaks.append(peak)
		print("peak ",distance," ",peaks)
		if peaks.max()-peaks.min()>1: return fail("Variable peak")
	print("PASS tuning")
	quit()
