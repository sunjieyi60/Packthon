extends Node
## One authoritative room. Only the host runs physics. Both roles use the warm key set.
const PORT := 24567
const VERSION := 16
enum Mode { OFF, LOBBY, WAITING, JOINING, HOST, GUEST }
var mode := Mode.OFF
var peer: ENetMultiplayerPeer
var guest := 0
var epoch := 0
var game
var remote_dir := Vector2.ZERO
var remote_pull := false
var last_seen := 0
var actions := []
var serial := 0
var last_serial := -1
var last_tick := -1
var targets := []
var restart_time := 0
var status := ""
var ping := 0

func _ready() -> void:
	game = get_parent()
	multiplayer.connected_to_server.connect(_connected)
	multiplayer.connection_failed.connect(_failed)
	multiplayer.server_disconnected.connect(_failed)
	multiplayer.peer_connected.connect(_peer_joined)
	multiplayer.peer_disconnected.connect(_left)

func active() -> bool:
	return mode==Mode.HOST or mode==Mode.GUEST

func close(reason: String = "", back_home := false) -> void:
	mode = Mode.OFF if back_home else Mode.LOBBY
	if peer:
		peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		peer = null
	guest = 0
	status = reason
	game.local_slot = -1
	game.show_home()
	actions.clear()
	targets.clear()

func host() -> void:
	if mode != Mode.LOBBY: return
	peer = ENetMultiplayerPeer.new()
	if peer.create_server(PORT,1) != OK:
		peer = null
		status = "无法创建房间，请检查 UDP 24567 是否已被占用。"
		return
	mode = Mode.WAITING
	multiplayer.multiplayer_peer = peer
	status = "房间已开放，等待搭档加入…"

func join(address: String) -> void:
	if mode != Mode.LOBBY: return
	address = address.strip_edges()
	if not address.is_valid_ip_address() or ":" in address:
		status = "请输入房主的 IPv4 地址，例如 192.168.1.8"
		return
	peer = ENetMultiplayerPeer.new()
	if peer.create_client(address,PORT)!=OK:
		peer = null
		status = "连接失败，请检查地址和网络。"
		return
	last_seen = Time.get_ticks_msec()
	mode = Mode.JOINING
	multiplayer.multiplayer_peer = peer
	status = "正在连接 "+address+"…"

func _connected() -> void:
	if mode==Mode.JOINING: hello.rpc_id(1,VERSION)

func _peer_joined(id: int) -> void:
	if mode==Mode.WAITING:
		guest=id
		last_seen=Time.get_ticks_msec()

func _left(id: int) -> void:
	if guest==id and mode in [Mode.WAITING,Mode.HOST]:
		close.call_deferred("对方已离开，请重新建房。")

func _failed() -> void:
	if mode in [Mode.JOINING,Mode.GUEST]:
		close.call_deferred("连接中断，请检查房主地址与局域网。")

@rpc("any_peer","call_remote","reliable")
func hello(version: int) -> void:
	if mode!=Mode.WAITING or multiplayer.get_remote_sender_id()!=guest: return
	if version!=VERSION:
		close.call_deferred("游戏版本不一致，请使用同一份试玩包。")
		return
	mode = Mode.HOST
	peer.refuse_new_connections = true
	new_round(7)

func new_round(index:=-1) -> void:
	epoch += 1
	restart_time = Time.get_ticks_msec()
	start_level(game.stage if index<0 else index)
	begin.rpc_id(guest,epoch,game.tuning,game.stage)

@rpc("authority","call_remote","reliable")
func begin(number: int,values:Dictionary,index:int) -> void:
	if mode not in [Mode.JOINING,Mode.GUEST]: return
	mode = Mode.GUEST
	epoch = number
	start_level(index)
	game.tuning=values

func start_level(index:int) -> void:
	game.home=false
	game.selected=0
	game.reset_room(index)
	game.local_slot = 0 if mode==Mode.HOST else 1
	if mode==Mode.GUEST:
		for p in game.pair: p.freeze=true
	last_seen=Time.get_ticks_msec()
	last_tick=-1
	last_serial=-1
	remote_dir=Vector2.ZERO
	remote_pull=false
	actions.clear()
	targets.clear()

func key(ev: InputEventKey) -> void:
	if ev.echo: return
	if ev.keycode==KEY_R and ev.pressed:
		if mode==Mode.HOST:
			if Time.get_ticks_msec()-restart_time>450: new_round()
		else: retry.rpc_id(1,epoch)
		return
	var button: int = game.GIFT if ev.keycode==KEY_G else game.SWAP if ev.keycode==KEY_TAB else game.KEYS[0].find(ev.keycode)
	if button not in [2,3,4,6,game.SWAP,game.GIFT] or (not ev.pressed and button!=4) or game.finished: return
	if mode==Mode.HOST:
		actions.append([0,button,ev.pressed])
	else:
		serial+=1
		action.rpc_id(1,epoch,serial,button,ev.pressed)

func from_guest(number: int) -> bool:
	return mode==Mode.HOST and number==epoch and multiplayer.get_remote_sender_id()==guest

@rpc("any_peer","call_remote","reliable")
func retry(number: int) -> void:
	if not game.finished and from_guest(number) and Time.get_ticks_msec()-restart_time>450: new_round()

@rpc("any_peer","call_remote","reliable")
func action(number: int, seq: int, button: int, pressed: bool) -> void:
	if not from_guest(number) or seq<=last_serial: return
	if button not in [2,3,4,6,game.SWAP,game.GIFT] or actions.size()>=24: return
	last_serial=seq
	actions.append([1,button,pressed])

@rpc("any_peer","call_remote","unreliable_ordered",1)
func held(number: int, d: Vector2, pull: bool) -> void:
	if not from_guest(number) or not d.is_finite(): return
	last_seen=Time.get_ticks_msec()
	remote_dir=d.normalized()
	remote_pull=pull

func before_step() -> void:
	if Time.get_ticks_msec()-last_seen>200:
		remote_dir=Vector2.ZERO
		remote_pull=false
	for cmd in actions:
		if game.finished: break
		var i: int=cmd[0]
		game.apply_action(i,cmd[1],cmd[2])
	actions.clear()

func send_turn(step:int,text:String,skip:bool) -> void:
	if mode==Mode.GUEST: turn_request.rpc_id(1,epoch,step,text,skip)

@rpc("any_peer","call_remote","reliable")
func turn_request(number:int,step:int,text:String,skip:bool) -> void:
	if from_guest(number): game.talk.accept(1,step,text,skip)

func send_world() -> void:
	if not multiplayer.get_peers().has(guest): return
	var bodies := []
	for p in game.pair:
		bodies.append([p.position,p.linear_velocity,p.anchored,p.grounded])
	world.rpc_id(guest,epoch,Engine.get_physics_frames(),bodies,
		[game.linked,game.sucking,game.reeling,game.length_px,game.cooldown,game.face,
		game.reached,game.elapsed,game.finished,game.burst_origin,game.sever,
		game.notice if game.notice_time>0 else "",game.rock,game.heart_holder,game.links,game.badges,game.bounce_time,game.talk.step,game.talk.question,game.talk.answer,game.talk.skipped,game.guide_step,game.guide_left,game.mechanism_state()])

@rpc("authority","call_remote","unreliable_ordered",2)
func world(number: int,tick: int,bodies: Array,state: Array) -> void:
	if mode!=Mode.GUEST or epoch!=number or tick<=last_tick: return
	last_seen=Time.get_ticks_msec()
	var initial:=last_tick<0
	last_tick=tick
	targets=bodies
	for i in 2:
		var p=game.pair[i]
		p.anchored=bodies[i][2]
		p.grounded=bodies[i][3]
		p.linear_velocity=bodies[i][1]
	game.linked=state[0]
	game.sucking=state[1]
	game.reeling=state[2]
	game.length_px=state[3]
	game.cooldown=state[4]
	game.face=state[5]
	game.reached=state[6]
	game.elapsed=state[7]
	game.finished=state[8]
	game.burst_origin=state[9]
	game.sever=state[10]
	game.notice=state[11]
	game.rock=state[12]
	game.heart_holder=state[13]
	game.links=state[14]
	for title in state[15]:
		if initial and title not in game.badges: game.badges.append(title)
		else: game.award(title)
	game.bounce_time=state[16]
	game.talk.step=state[17]
	game.talk.question=state[18]
	game.talk.answer=state[19]
	game.talk.skipped=state[20]
	game.guide_step=state[21]
	game.guide_left=state[22]
	game.receive_mechanisms(state[23])
	game.talk.refresh()
	game.notice_time=0 if game.notice=="" else 0.2

func guest_step(dt: float) -> void:
	var d: Vector2=game.direction(0)
	if multiplayer.get_peers().has(1):
		held.rpc_id(1,epoch,d,Input.is_key_pressed(KEY_Q))
	game.clock+=dt
	if game.finished: game.guide_time+=dt
	for i in targets.size():
		var p=game.pair[i]
		var pos: Vector2=targets[i][0]
		if p.anchored or game.finished or p.position.distance_to(pos)>80:
			p.position=pos
		else:
			p.position=p.position.lerp(pos,1-exp(-70*dt))
	game.gap=game.pair[0].position.distance_to(game.pair[1].position)
	game.update_guide(dt)
	game.queue_redraw()

func _process(_dt: float) -> void:
	if not peer: return
	if active() or mode==Mode.JOINING or guest!=0:
		if Time.get_ticks_msec()-last_seen>8000:
			close("连接超时，请确认在同一网络，且防火墙允许 UDP 24567。")
			return
	if active() and Engine.get_process_frames()%30==0:
		var id := guest if mode==Mode.HOST else 1
		if multiplayer.get_peers().has(id):
			ping = int(peer.get_peer(id).get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))
			game.lan_ping=ping
