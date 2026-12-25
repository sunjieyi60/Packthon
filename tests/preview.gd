extends SceneTree
func _initialize() -> void:
	capture.call_deferred()

func capture() -> void:
	var room = load("res://main.tscn").instantiate()
	root.add_child(room)
	for i in [-1,0,1,2,3,4,5,6]:
		if i>=0:
			room.home = false
			room.reset_room(i)
			room.update_guide(1)
		for j in 8: await process_frame
		await RenderingServer.frame_post_draw
		var path := "/tmp/post-%d.png" % i
		if i==-1: path="res://docs/title.png"
		if i==0: path="res://docs/tutorial.png"
		if i==6: path="res://docs/shoulder.png"
		root.get_texture().get_image().save_png(path)
	quit()
