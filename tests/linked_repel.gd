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
		print("start ",start,room.pair[0].grounded)
		room.apply_action(0,6,true)
		var peak:=start
		var returning:=false
		for tick in 28:
			await physics_frame
			peak=maxf(peak,room.gap)
			returning=returning or room.sling==room.Sling.RETURNING
		print("pinned ",pinned," stretch ",peak-start," return ",returning)
		if room.linked==pinned or peak-start<45 or pinned!=returning: return fail("ground launch")
	room.reset_room(5)
	place(room.pair[1],Vector2(680,100))
	place(room.pair[0],Vector2(680,370))
	room.apply_action(1,3,true)
	room.apply_action(0,4,true)
	room.apply_action(0,6,true)
	var peak:=0.0
	var fastest:=0.0
	for tick in 27:
		await physics_frame
		peak=maxf(peak,room.gap)
		fastest=minf(fastest,room.pair[0].linear_velocity.y)
	print("long rope peak ",peak," return speed ",fastest)
	if peak<380 or fastest>-750 or room.sling_armed or room.linked: return fail("long rope")
	# Simulate a contact reversing the body velocity on the release frame.
	for side in [-1,1]:
		room.reset_room(5)
		var reed=room.pair[0]
		place(room.pair[1],Vector2(640,180))
		place(reed,Vector2(640+side*120,180))
		room.apply_action(1,3,true)
		room.apply_action(0,4,true)
		room.apply_action(0,6,true)
		var incoming:=Vector2.ZERO
		for tick in 40:
			await physics_frame
			if room.sling==room.Sling.RETURNING and room.gap>room.length_px and side*reed.linear_velocity.x < -500:
				incoming=reed.linear_velocity
				place(reed,Vector2(640+side*119,180))
				reed.linear_velocity=-incoming
				await physics_frame
				break
		if incoming.is_zero_approx() or room.linked or reed.linear_velocity.dot(incoming.normalized())<incoming.length()*0.95:
			return fail("Reversed on release "+str(incoming)+" -> "+str(reed.linear_velocity))
	print("PASS linked repel")
	quit()
