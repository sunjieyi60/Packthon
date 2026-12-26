extends SceneTree
func _initialize() -> void:
	run.call_deferred()

func capture(file:String) -> void:
	if not OS.get_cmdline_user_args().has("preview"): return
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://docs/"+file+".png")

func run() -> void:
	var room=load("res://main.tscn").instantiate()
	root.add_child(room)
	room.enter(0)
	var t=room.talk
	room.heart_holder=0
	room.finished=true
	t.refresh()
	t.suggest()
	await capture("question")
	t.accept(1,0,"wrong",false)
	if t.step!=0: return quit(1)
	t.submit()
	if t.step!=1 or t.entry.text!="": return quit(1)
	t.entry.text="从柱子上跳下来的时候，我知道你会拉住我。"
	t.submit()
	await capture("answer")
	if t.step!=2 or t.answer=="": return quit(1)
	t.submit()
	if t.visible or t.question!="": return quit(1)
	room.heart_holder=1
	room.finished=true
	t.refresh()
	t.cancel()
	if not t.skipped or t.step!=2: return quit(1)
	room.enter(0)
	room.finished=true
	t.refresh()
	if t.step!=2 or t.skipped: return quit(1)
	print("PASS talk")
	quit()
