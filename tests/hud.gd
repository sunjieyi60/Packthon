extends "res://tests/shoulder.gd"

func press(key:Key, echo:=false) -> void:
	var e:=InputEventKey.new()
	e.keycode=key
	e.pressed=true
	e.echo=echo
	room._unhandled_key_input(e)

func capture(id:String) -> void:
	await physics_frame
	if "preview" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/hud-"+id+".png")

func run() -> void:
	room=load("res://main.tscn").instantiate()
	root.add_child(room)
	room.enter(0)
	await capture("start")
	press(KEY_G)
	if room.heart_holder!=-1: return quit(1)
	room.reset_room(room.PULLEY)
	await capture("pulley")
	room.heart_holder=1
	if room.role_hint("{anchor}/{swing}")!="蓝色/粉色": return quit(1)
	var before:Color=room.role_color(0)
	press(KEY_TAB)
	if room.role_color(1)!=before or room.role_color(0)==before or room.heart_holder!=1: return quit(1)
	if room.role_hint("{anchor}/{swing}")!="粉色/蓝色": return quit(1)
	await capture("swap")
	press(KEY_H)
	press(KEY_H,true)
	if room.skills_visible or room.heart_holder!=1: return quit(1)
	await capture("hidden")
	press(KEY_G)
	press(KEY_G,true)
	if room.heart_holder!=0: return quit(1)
	press(KEY_G)
	if room.heart_holder!=1: return quit(1)
	room.reset_room(room.HAMMER)
	if room.skills_visible: return quit(1)
	press(KEY_H)
	if not room.skills_visible: return quit(1)
	await capture("hammer")
	room.reset_room(4)
	await capture("lesson")
	if "preview" in OS.get_cmdline_user_args():
		room.reset_room(6)
		for tick in 65:
			keys([KEY_W,KEY_D] if tick==5 else [KEY_D] if tick<36 else [])
			await physics_frame
			if tick==23: await capture("jump")
		await capture("landing")
	print("PASS HUD")
	quit()
