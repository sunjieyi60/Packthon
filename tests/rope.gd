extends SceneTree

var room

func _initialize() -> void:
	run.call_deferred()

func fail(reason: String) -> void:
	print("FAIL ",reason)
	quit(1)

func place(p: RigidBody2D, at: Vector2) -> void:
	p.position = at
	PhysicsServer2D.body_set_state(p.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,p.global_transform)

func run() -> void:
	room = load("res://main.tscn").instantiate()
	root.add_child(room)
	room.enter(0)
	room.reset_room(5)
	var reed = room.pair[0]
	var rock = room.pair[1]
	room.apply_action(0,3,true)
	room.apply_action(1,6,true)
	if reed.anchored or room.cooldown>0:
		return fail("role restrictions")
	room.apply_action(1,3,true)
	place(rock,Vector2(650,310))
	place(reed,Vector2(650,420))
	reed.linear_velocity = Vector2.UP * 850
	for tick in 15: await physics_frame
	if reed.position.y >= rock.position.y-48:
		return fail("fixed anchor blocked passage")
	room.apply_action(1,3,true)
	place(rock,Vector2(490,386))
	reed.linear_velocity = Vector2.ZERO
	place(reed,rock.position+Vector2.UP*65)
	for tick in 25: await physics_frame
	room.apply_action(0,2,true)
	for tick in 8: await physics_frame
	if reed.position.y > rock.position.y-78:
		return fail("head jump")
	room.reset_room(5)
	place(rock,Vector2(680,210))
	place(reed,Vector2(830,210))
	room.apply_action(1,3,true)
	room.apply_action(0,4,true)
	for tick in 70: await physics_frame
	print("swing ",reed.position)
	if reed.position.x>=680 or reed.position.y>420:
		return fail("swing")
	room.reset_room(5)
	place(rock,Vector2(640,316))
	place(reed,Vector2(585,590))
	reed.linear_velocity = Vector2(250,0)
	room.apply_action(1,3,true)
	room.apply_action(0,4,true)
	room.apply_action(1,4,true)
	var initial:float=room.length_px
	for tick in 34: await physics_frame
	room.apply_action(1,4,false)
	var locked: float = room.length_px
	for tick in 3: await physics_frame
	print("launch ",reed.position,reed.linear_velocity," length ",locked)
	if absf(initial-locked-136)>0.1 or locked!=room.length_px or reed.linear_velocity.y > -320:
		return fail("reel")
	room.apply_action(0,4,true)
	await physics_frame
	if room.linked or reed.linear_velocity.y > -310:
		return fail("release")
	for tick in 175: await physics_frame
	print("landing ",reed.position)
	if reed.position.x<820 or not reed.grounded:
		return fail("landing")
	room.apply_action(0,room.SWAP,true)
	if rock.anchored or room.rock!=0:
		return fail("swap")
	print("PASS rope")
	quit()
