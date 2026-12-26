extends "res://tests/machines.gd"

func show_album(file:String) -> void:
	if "preview" not in OS.get_cmdline_user_args(): return
	room.show_home()
	room.enter(2)
	await wait_frames(3)
	await capture(file)
	room.album=false

func rebound(i:int) -> void:
	var p=room.pair[i]
	var hit:Vector2=room.BOARD*4+room.BOARD_AXIS*70+room.NORMAL*25
	place(i,hit.x,hit.y)
	p.linear_velocity=-room.NORMAL*340
	await wait_frames(4)

func run() -> void:
	room=load("res://main.tscn").instantiate()
	root.add_child(room)
	await show_album("badges")
	room.enter(0)
	await wait_frames(4)
	for title in room.AWARDS: check(room.stamps.textures.has(title),"icon "+title)
	await rebound(0)
	await rebound(0)
	check(room.badges==["扶‘腰’直上九万里"],"same player bounces twice")
	room.reset_room(7,true)
	await wait_frames(4)
	await rebound(1)
	check("第二件半价" not in room.badges,"retry resets bounces")
	await rebound(0)
	check("第二件半价" in room.badges,"two different bounces")
	room.reset_room(room.PULLEY)
	await wait_frames(5)
	place(0,416,532)
	await wait_frames(158)
	check(room.heart_position()==room.RIGHT_DOCK and "偏心" not in room.badges,"one way")
	place(0,76,532)
	place(1,820,532)
	await wait_frames(158)
	check(room.heart_position()==room.LEFT_DOCK and "偏心" in room.badges,"return to sender")
	room.reset_room(room.HAMMER)
	await wait_frames(4)
	place(0,670,500)
	await wait_frames(5)
	room.reset_room(room.HAMMER,true)
	await wait_frames(4)
	for i in [1,1,0]:
		place(i,670,500)
		await wait_frames(5)
		check(("双人刺身" in room.badges)==(i==0),"distinct spike victims, same round")
	check(room.badges.size()==4,"no bonus cascade")
	await show_album("badges-secret")
	print("PASS secrets")
	quit()
