extends RigidBody2D

var side: int
var anchored := false
var tint: Color
var axis := 0.0
var grace := 0.0
var jump_buffer := 0.0
var grounded := false
var pressure := 0.0

func setup(index: int) -> void:
	side = index
	tint = Color("ff785e") if side == 0 else Color("538eee")
	lock_rotation = true
	linear_damp_mode = DAMP_MODE_REPLACE
	linear_damp = 0
	can_sleep = false
	contact_monitor = true
	max_contacts_reported = 6
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 0
	var hit := CollisionShape2D.new()
	hit.shape = CircleShape2D.new()
	hit.shape.radius = 24
	add_child(hit)

func pin(value: bool) -> void:
	anchored = value
	grace = 0
	jump_buffer = 0
	linear_velocity = Vector2.ZERO
	freeze = value
	queue_redraw()

func drive(force: Vector2, dt: float) -> void:
	if anchored:
		return
	grounded = false
	for item in get_colliding_bodies():
		if item is StaticBody2D and item.is_in_group("floor"):
			if item.global_position.y - item.get_child(0).shape.size.y/2 >= position.y + 21:
				grounded = true
	var v := linear_velocity
	grace = 0.10 if grounded and v.y >= -1 else maxf(0,grace-dt)
	if jump_buffer > 0 and grace > 0:
		v.y = -390
		grace = 0
		jump_buffer = 0
	jump_buffer = maxf(0,jump_buffer-dt)
	if axis != 0:
		# Preserve momentum when a partner pushes us beyond running speed.
		if axis * v.x < 275:
			v.x = move_toward(v.x, axis * 275, (1760 if grounded else 670) * dt)
	else:
		v.x = move_toward(v.x, 0, (530 if grounded else 28) * dt)
	v += force * dt
	linear_velocity = v.limit_length(850)

func _draw() -> void:
	var white := Color("fffaf2")
	if anchored:
		draw_rect(Rect2(-32,-32,64,64),tint,false,4,true)
		for x in [-32,32]:
			for y in [-32,32]:
				draw_circle(Vector2(x,y),5,white)
	draw_circle(Vector2.ZERO,32 + pressure*13,Color(tint,0.18))
	draw_circle(Vector2.ZERO,26,white)
	draw_circle(Vector2.ZERO,23,tint)
	draw_arc(Vector2.ZERO,19,3.7,4.65,16,Color(white,0.55),3,true)
	for x in [-6,6]:
		var eye := Vector2(x+axis*3,-1)
		if anchored:
			draw_line(eye-Vector2(3,0),eye+Vector2(3,0),white,3,true)
		else:
			draw_circle(eye,2.6,white)
	draw_arc(Vector2(axis*3,4),4,0.25,PI-0.25,12,white,2,true)
	for i in range(side+1):
		draw_circle(Vector2((i-side*0.5)*10,-43),3.6,tint)
