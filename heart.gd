extends RigidBody2D

const GRAVITY_SCALE := 0.64
const TERRAIN := 1
const PLAYER := 2
var tuning:Dictionary
var side: int
var anchored := false
var tint: Color
var axis := 0.0
var grace := 0.0
const JUMP_SPEED := 310.0
var jump_buffer := 0.0
var grounded := false
var carried := false
var pressure := 0.0

func setup(index: int) -> void:
	side = index
	gravity_scale = GRAVITY_SCALE
	tint = Color("ff719e") if side == 0 else Color("538eee")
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
	carried = false
	anchored = value
	collision_layer = 0 if value else PLAYER
	collision_mask = TERRAIN if value else TERRAIN | PLAYER
	grace = 0
	jump_buffer = 0
	linear_velocity = Vector2.ZERO
	freeze = value
	queue_redraw()

func drive(force: Vector2, dt: float, boosted: bool, tethered: bool, attracting: bool, pushing: bool) -> void:
	if anchored:
		return
	grounded = false
	var floor_speed:=0.0
	for item in get_colliding_bodies():
		if item is RigidBody2D and item.collision_layer == PLAYER and item.position.y - position.y >= 39:
			grounded = true
		if item is StaticBody2D and item.is_in_group("floor"):
			if item.global_position.y - item.get_child(0).shape.size.y/2 >= position.y + 21:
				grounded = true
				if item is AnimatableBody2D: floor_speed=PhysicsServer2D.body_get_state(item.get_rid(),PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY).y
	var v := linear_velocity
	grace = 0.10 if grounded and v.y >= floor_speed-1 else maxf(0,grace-dt)
	if jump_buffer > 0 and grace > 0:
		v.y = -JUMP_SPEED
		grace = 0
		jump_buffer = 0
	jump_buffer = maxf(0,jump_buffer-dt)
	if attracting and axis==0:
		# Manual braking must not erase the previous frame's attraction.
		carried=false
	elif grounded and v.y>=floor_speed-1 and not pushing:
		carried = false
		if axis==0 or axis*v.x<0:
			v.x=0
		v.x=move_toward(v.x,axis*275,tuning.GROUND_ACCEL*dt)
	else:
		# Keep launch momentum until landing, even after the rope is released.
		if not force.is_zero_approx() or boosted or absf(v.x)>276:
			carried=true
		if axis==0:
			v.x=move_toward(v.x,0,(tuning.AIR_DRAG if carried or tethered else tuning.AIR_BRAKE)*dt)
		elif axis*v.x<275:
			v.x=move_toward(v.x,axis*275,(tuning.GROUND_ACCEL if grounded else (1650 if not carried and not tethered and axis*v.x<0 else tuning.AIR_ACCEL))*dt)
	v += force * dt
	linear_velocity = v.limit_length(tuning.BOOST_MAX_SPEED if boosted else tuning.MAX_SPEED)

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
