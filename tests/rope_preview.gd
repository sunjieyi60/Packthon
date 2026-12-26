extends SceneTree
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var room=load("res://main.tscn").instantiate()
	root.add_child(room)
	room.enter(1)
	for i in [8,9]:
		room.reset_room(i)
		for j in 12: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/lesson-%s.png"%i)
	quit()
