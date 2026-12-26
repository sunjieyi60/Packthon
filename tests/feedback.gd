extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var room=load("res://main.tscn").instantiate()
	root.add_child(room)
	room.enter(0)
	room.update_clue(15)
	assert(room.guide_left==0)
	room.attempting=true
	room.update_clue(11)
	assert(room.guide_left==0)
	room.update_clue(1)
	assert(room.guide_left>0)
	room.update_clue(5)
	room.update_clue(15)
	assert(room.guide_left==0)
	room.award("怦然心动")
	room.award("偏心")
	room.award("偏心")
	room.hint("挂绳")
	for i in 10: await process_frame
	assert(room.badge_queue.size()==2 and room.badge_queue[0]=="怦然心动")
	if "preview" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/heart-feedback.png")
	room.reset_room(7,true)
	room.tick_badges(4)
	assert(room.badge_queue[0]=="偏心")
	room.tick_badges(4)
	assert(room.badge_queue.is_empty())
	print("PASS feedback")
	quit()
