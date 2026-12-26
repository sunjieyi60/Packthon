extends "res://tests/shoulder.gd"

func run() -> void:
	room = load("res://main.tscn").instantiate()
	root.add_child(room)
	for side in [-1,1]:
		room.enter(0)
		room.reset_room(5)
		var reed = room.pair[0]
		var peak := 0.0
		var returning := false
		# Walk off the ledge, hook below the anchor, then lock the reel.
		for tick in 440:
			await physics_frame
			var want := []
			if tick<38: want.append(KEY_RIGHT)
			if tick==8: want.append(KEY_UP)
			if tick==38: want.append(KEY_DOWN)
			if tick>=18 and tick<72: want.append(KEY_D)
			if tick>=72 and tick<95: want.append(KEY_A)
			if tick==85: want.append(KEY_E)
			if tick>=90 and tick<135: want.append(KEY_K)
			if tick==196: want.append(KEY_C)
			if tick>=207 and tick<222: want.append_array([KEY_W,KEY_D if side==1 else KEY_A])
			keys(want)
			if tick>=197 and tick<221:
				peak = maxf(peak,room.gap)
				returning = returning or room.sling==room.Sling.RETURNING
				if room.reeling or room.length_px!=88 or not room.linked:
					push_error("Spring test requires a locked rope")
					quit(1)
					return
			if tick==220 and side==1 and OS.get_cmdline_user_args().has("preview"):
				root.get_texture().get_image().save_png("/tmp/sling-return.png")
			if tick==221 and room.gap>room.length_px:
				push_error("Released before rest length")
				quit(1)
				return
			if tick==223:
				var v: Vector2 = reed.linear_velocity
				if room.linked or room.sling!=room.Sling.IDLE or v.x*side<600 or v.y>-550:
					push_error("Release failed: "+str(v))
					quit(1)
					return
		var landed: bool = reed.position.x>820 if side>0 else reed.position.x<540
		if peak<222 or not returning or not landed or not reed.grounded or not room.pair[1].anchored:
			push_error("Missed bank or reset")
			quit(1)
			return
		print("PASS sling ",side," peak ",peak," landing ",reed.position)
	for cancel in [KEY_E,KEY_TAB,KEY_DOWN]:
		room.enter(0)
		room.reset_room(5)
		await physics_frame
		keys([KEY_DOWN,KEY_E])
		await physics_frame
		keys([KEY_K])
		for tick in 5: await physics_frame
		keys([KEY_C])
		await physics_frame
		keys([])
		await physics_frame
		if room.sling!=room.Sling.STRETCH:
			push_error("Expected stretch")
			quit(1)
			return
		keys([cancel])
		await physics_frame
		keys([])
		await physics_frame
		if room.sling!=room.Sling.IDLE:
			push_error("Expected cancellation")
			quit(1)
			return
	print("PASS cancellation")
	quit()
