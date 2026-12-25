extends SceneTree

func _initialize() -> void:
	capture.call_deferred()

func capture() -> void:
	var room = load("res://shoulder.tscn").instantiate()
	root.add_child(room)
	for size in [Vector2i(960,540),Vector2i(1280,720)]:
		root.size = size
		for i in 12:
			await process_frame
		await RenderingServer.frame_post_draw
		var file := "/tmp/post-small.png" if size.x == 960 else "res://docs/shoulder.png"
		root.get_texture().get_image().save_png(file)
	quit()
