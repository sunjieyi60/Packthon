extends "res://shoulder.gd"

const GIFT := 8
const HEART := Vector2(215,110)
const LID := Rect2(820,368,80,20)
const EXIT_Y := 152.0
var swing_side := 0
var guide_step := 0
var guide_left := 0.0
var stalled := 0.0
var attempting := false
const CLUES := [
	"先别固定。跳到搭档头顶，再跳一次。",
	"先上去的人在台沿跳起固定，搭档跳起吸引。",
	"第二级可互斥，或在缺口上方固定、收绳荡过。",
	"想拿心？{anchor}站到盖板上，{swing}从侧面荡入。",
	"{swing}从右柱跳到{anchor}右上方，点互斥弹向斜板。",
	"先到终点的人按 Tab 换能力，在台沿固定，接搭档上来。"
]
var heart_holder := -1
var bounce_time := 0.0

# Tile columns and heights in art pixels. Both collision and drawing use these.
const STEPS := [[0,139,320],[54,115,56],[144,92,44],[242,92,38]]
const BOARD := Vector2(272,23)
const BOARD_AXIS := Vector2(0.6,0.8)
const NORMAL := Vector2(-0.8,0.6)
const BOARD_SIZE := 46
const ROOM_ICONS := {7:"磁铁",PULLEY:"天平",HAMMER:"鸭锤"}
var stamps:=preload("res://icons.gd").new()
const AWARDS := {
	"怦然心动":"第一关，从盖板下荡出那颗心",
	"扶‘腰’直上九万里":"第一关，被斜板弹飞。腰还好吗？",
	"这颗给你":"第一次把心送给搭档",
	"爱情买卖":"同一颗心转手三次，拒收运费",
	"钉子户":"连着绳子固定十秒，谁劝都不搬",
	"反复拉扯":"一局挂绳五次，你俩到底分不分？",
	"You jump, I jump":"两人起跳相差不到 0.15 秒",
	"坚‘钉’不移":"当支点时被真锤敲飞",
	"淡定，演的":"心锁还没开，稳当支点扛过假锤",
	"第二件半价":"同一局里，两人都被斜板弹飞",
	"偏心":"心送到最右边没人收，又送回最左边",
	"双人刺身":"同一局里，两个人都扎过地刺"
}
const SECRETS := {
	"第二件半价":"这块斜板有双人优惠。",
	"偏心":"收件人不在，能原路退回吗？",
	"双人刺身":"一人一份，谁也别替谁吃。"
}

var bounced:=[false,false]
var badges := []
var gifts:=0
var links := 0
var held_time := 0.0
var last_jump := [-1.0,-1.0]

func next_room() -> int:
	match stage:
		4: return SWING_LESSON
		SWING_LESSON: return 7
	return super()

func release_rope() -> void:
	if stage==SWING_LESSON and phase==1 and pair[rock].anchored and not pair[1-rock].grounded:
		phase=2
	super()

func teach() -> void:
	if not rope_lesson():
		super()
		return
	var reed:=pair[1-rock]
	if stage==SWING_LESSON and linked and pair[rock].anchored and not reed.grounded and gap>=length_px-3 and reed.linear_velocity.x>50:
		phase=1
	if phase==2 and not linked and reed.grounded and reed.position.x>=820 and absf(reed.position.y-514)<3:
		done=1.6

func message() -> String:
	if not rope_lesson(): return super()
	var reed:=pair[1-rock]
	if done>0: return "手动松绳成功！准备进入心有引力。"
	if rock!=1 or not pair[rock].anchored or reed.position.y>580: return "按 R 重试本段，让蓝色固定在峡谷上方。"
	if phase==2 and not linked: return "落到右岸金色标记处。没落稳，按 R 再来一次。"
	if not linked:
		if reed.position.x>540: return "要在空中按 E 松绳。按 R 回到出发台再试。"
		return "蓝色已固定。粉色按 E 挂绳，再按住 D 走出平台。"
	if reed.grounded and reed.position.x>=820: return "到岸前就要按 E 松绳。按 R 再试一次。"
	if phase==1 and reed.position.x>680 and reed.linear_velocity.x>0: return "现在按 E 松绳，继续按住 D 落到右岸。"
	return "粉色按住 D 向右荡，越过最低点后按 E 手动松绳。"


func reset_progress() -> void:
	guide_step=0
	guide_left=0
	stalled=0
	attempting=false
	swing_side = 0
	heart_holder = -1
	last_jump = [-1.0,-1.0]
	bounce_time = 0
	gifts=0
	bounced.fill(false)
	links = 0
	held_time = 0

func build_demo() -> void:
	reset_progress()
	for step in STEPS:
		block(Rect2(step[0]*4,step[1]*4,step[2]*4,400))
	block(LID)
	block(Rect2(568,EXIT_Y+24,440,24))
	floor_root.get_child(-1).get_child(0).one_way_collision = true

func at_exit(p: RigidBody2D) -> bool:
	return p.position.x>=752 and p.position.x<=932 and absf(p.position.y-EXIT_Y)<3 and absf(p.linear_velocity.y)<5

var badge_title:=""
var badge_extra:=0
var badge_left:=0.0
var badge_view:=Node2D.new()

func award(title:String) -> void:
	if title in badges: return
	badges.append(title)
	# Independent discoveries share one toast. Never queue a second wave.
	if badge_title.is_empty():
		badge_left=4.0
		badge_title=title
		badge_extra=0
	else:
		badge_extra+=1
		if title in SECRETS:
			badge_title=title
			badge_left=4.0
	badge_view.queue_redraw()

func tick_badges(dt:float) -> void:
	if badge_title.is_empty(): return
	badge_left-=dt
	if badge_left<=0:
		badge_title=""
		badge_view.queue_redraw()

func draw_badge() -> void:
	if badge_title.is_empty(): return
	var secret:=badge_title in SECRETS
	var accent:=ROSE if secret else GOLD
	badge_view.draw_rect(Rect2(844,4,424,68),DARK)
	badge_view.draw_rect(Rect2(844,4,5,68),accent)
	stamps.paint(badge_view,badge_title,Vector2(859,14),3)
	badge_view.draw_string(font,Vector2(916,30),"隐藏成就" if secret else "成就解锁",0,-1,17,accent)
	badge_view.draw_string(font,Vector2(998,30),badge_title,0,-1,22,IVORY)
	badge_view.draw_string(font,Vector2(916,56),AWARDS[badge_title],0,-1,16,IVORY)
	if badge_extra>0: badge_view.draw_string(font,Vector2(1228,30),"+%d" % badge_extra,0,-1,17,GOLD)

func update_clue(dt:float) -> void:
	guide_left=maxf(0,guide_left-dt)
	var next:=0
	var climbed:=0
	for p in pair:
		if p.grounded or p.anchored:
			if p.position.x>=216 and p.position.y<445: climbed+=1
			if p.position.x>=576 and p.position.y<355: next=maxi(next,3)
			if p.position.x>=965 and p.position.y<355: next=4
			if at_exit(p):
				next=5
				break
	next=maxi(next,climbed)
	if next>guide_step:
		guide_step=next
		guide_left=0
		stalled=0
		attempting=false
	if direction(0)!=Vector2.ZERO or direction(1)!=Vector2.ZERO: attempting=true
	if attempting and stalled<12:
		stalled+=dt
		if stalled>=12: guide_left=4.5

func _physics_process(dt: float) -> void:
	if not campaign() or finished:
		super(dt)
		return
	if stage==7: update_clue(dt)
	bounce_time=maxf(0,bounce_time-dt)
	if linked and not was_linked:
		links+=1
		if links==5: award("反复拉扯")
	held_time = held_time+dt if linked and pair[rock].anchored else 0.0
	if held_time>=10: award("钉子户")
	super(dt)
	for i in 2:
		var p=pair[i]
		if p.grounded and p.linear_velocity.y < -300 and not p.anchored:
			last_jump[i]=elapsed
			if elapsed-last_jump[1-i]<0.15: award("You jump, I jump")
		if stage!=7: continue
		# Swept contact against the visible face, including high-speed impacts.
		var offset: Vector2 = p.position-BOARD*4
		var distance := offset.dot(NORMAL)
		var along := offset.dot(BOARD_AXIS)
		var closing: float = -p.linear_velocity.dot(NORMAL)
		if not p.anchored and closing>0 and along>=0 and along<=BOARD_SIZE*4 and distance>=0 and distance<=24+closing*dt:
			bounce_time=0.14
			p.linear_velocity=Vector2(-430,(EXIT_Y-p.position.y)/0.7-225)
			bounced[i]=true
			award("第二件半价" if bounced[1-i] else "扶‘腰’直上九万里")
	if stage==7 and heart_holder==-1: check_swing()

func first_step() -> bool:
	return stage==7 and guide_step==0 and maxf(pair[0].position.x,pair[1].position.x)<216

func in_heart_gap() -> bool:
	var q:=pair[1-rock].position
	return q.x>=752 and q.x<=968 and q.y>=312

func check_swing() -> void:
	var reed:=pair[1-rock]
	var anchor:=pair[rock]
	var pos:=reed.position
	if not linked or not anchor.anchored or reed.grounded or sucking or pos.y<anchor.position.y+48:
		swing_side=0
		return
	if pos.y<LID.end.y: return
	if pos.x<LID.position.x or pos.x>LID.end.x:
		swing_side=1 if pos.x<LID.position.x else -1
		return
	var radial:=anchor.position.direction_to(pos)
	var tangent:=reed.linear_velocity-radial*reed.linear_velocity.dot(radial)
	if swing_side*tangent.x>50 and gap>=length_px-2 and pos.distance_to(HEART*4)<=40:
		heart_holder=1-rock
		award("怦然心动")

func _unhandled_key_input(event: InputEvent) -> void:
	if campaign() and event.pressed and not event.echo and event.keycode==KEY_G:
		if heart_holder>=0: apply_action(heart_holder,GIFT,true)
		return
	super(event)

func apply_action(i: int, button: int, pressed: bool) -> void:
	if campaign() and pressed:
		attempting=true
		if first_step() and button in [3,6]:
			hint("先踩头跳上矮台，落稳后再用技能。")
			return
		if button in [3,4,SWAP]: swing_side=0
	if button!=GIFT:
		super(i,button,pressed)
	elif pressed and campaign() and not finished and heart_holder==i:
		heart_holder=1-i
		gifts+=1
		if gifts==1: award("这颗给你")
		elif gifts==3: award("爱情买卖")

func draw_album() -> void:
	draw_set_transform(Vector2.ZERO,0,Vector2(4,4))
	draw_texture(SKY,Vector2.ZERO)
	draw_set_transform(Vector2.ZERO)
	panel(100,32,1080,656)
	label("双人成就    %d / %d" % [badges.size(),AWARDS.size()],640,89,32,GOLD)
	for i in AWARDS.size():
		var title:String=AWARDS.keys()[i]
		var earned:=title in badges
		var secret:=title in SECRETS
		var masked:=secret and not earned
		var pos:=Vector2(128+(i%3)*344,114+(i/3)*132)
		draw_rect(Rect2(pos,Vector2(336,122)),Color("53405b") if earned else Color("413756"))
		if secret: draw_rect(Rect2(pos,Vector2(336,4)),ROSE)
		stamps.paint(self,"秘密" if masked else title,pos+Vector2(12,10),4,earned)
		var status:="已获得" if earned else "未获得"
		if secret: status="0%d   隐藏成就   ·   %s" % [SECRETS.keys().find(title)+1,status]
		draw_string(font,pos+Vector2(84,36),status,0,-1,15,LEAF if earned else (ROSE if secret else Color("b7a4be")))
		draw_string(font,pos+Vector2(84,65),"？？？" if masked else title,0,-1,22,GOLD if earned else IVORY)
		draw_string(font,pos+Vector2(16,103),SECRETS[title] if masked else AWARDS[title],0,-1,17,Color("eadbf0"))
	label("本次运行保留   ·   任意键返回",640,665,17,GOLD)

# Palette shared by the cliff edges, gate and rebound shield.
const MOSS := Color("478582")
const LEAF := Color("96c893")
const LIME := Color("e3e9a0")
const SHADE := Color("354363")
const ROSE := Color("ff8390")

func vine(x:int,y:int,h:int) -> void:
	for j in h:
		var q:=Vector2(x+round(sin(j*0.32)*1.3),y+j)
		dot(q,SHADE,1,2)
		if j%3==0:
			var d:=1 if j%2 else -1
			dot(q+Vector2(d-1,1),MOSS,3,2)
			dot(q+Vector2(d,1),LEAF)
	if h>9: dot(Vector2(x,y+h),GOLD,1,2)

func garden(x:int,y:int,w:int) -> void:
	# Fluted basalt with a warm rim and moss draped over the cap.
	for k in range(0,w,4):
		var at:=Vector2(x+k,y)
		var depth:=139-y if y<139 else 41
		var n:=(k*37+x*17)%23
		dot(at,DARK,4,depth)
		dot(at+Vector2(0,5),[Color("433958"),Color("514362"),SHADE][n%3],4,mini(depth-5,8+n))
		dot(at+Vector2(0,5),Color("766080"),1,mini(depth-5,3+n/2))
		if n%3==1: dot(at+Vector2(1,7+n/2),Color("93748a"),2,2)
		if n%5==0: vine(x+k,y+3,mini(depth-4,6+n))
		if n%4==0:
			dot(at+Vector2(0,-3),MOSS,4,3)
			dot(at+Vector2(1,-4),LEAF,3,2)
			dot(at+Vector2(2,-5),LIME,1,2)
			if n%8==0: star(at+Vector2(0,-4),ROSE)
		dot(at,SHADE,4,5+n%3)
		dot(at,MOSS,4,3+n%3)
		dot(at,LEAF,4,2+n%2)
		dot(at,IVORY,4,1)
		if n%2: dot(at+Vector2(1,1),LIME,2)
	if y<139:
		for side in [x-1,x+w-1]:
			vine(side,y+1,10+x%9)
			vine(side+2,y+1,5+w%7)

func gate() -> void:
	for k in range(142,252):
		var depth:=roundi(4+8*sin((k-142)*PI/110)+2*sin(k*0.4))
		dot(Vector2(k,58),DARK,1,depth)
		dot(Vector2(k,59),SHADE,1,depth-3)
		dot(Vector2(k,58),Color("cd977a"),1,4)
		dot(Vector2(k,58),IVORY,1,2)
		if k%8==0: dot(Vector2(k,60),DARK,1,2)
	for x in [145,148,156,167,239,243,249]: vine(x,60,5+x%11)
	# Flags bracket the exact shared landing zone. Each rises independently.
	for i in 2:
		var x:=188+45*i
		var sign_x:=1 if i==0 else -1
		var y:=28 if reached[i] else 35
		dot(Vector2(x,27),DARK,2,31)
		dot(Vector2(x,27),IVORY,1,30)
		star(Vector2(x,26),GOLD)
		for j in range(1,15):
			var v:=Vector2(x+sign_x*j,y+round(sin(j*0.42-clock*3)))
			var h:=11-j/3
			dot(v,DARK,1,h+2)
			dot(v+Vector2.DOWN,COLORS[i],1,h)
			if j<6: dot(v+Vector2(0,2),IVORY)
		if reached[i]: star(Vector2(x+sign_x*7,y+5),IVORY)
		dot(Vector2(x-2,55),DARK,6,3)
		dot(Vector2(x-1,55),GOLD,4,1)
		dot(Vector2(190+i*21,58),COLORS[i] if reached[i] else IVORY,21,2)
	for x in [157,163,176,244,248]:
		dot(Vector2(x,55),MOSS,3,3)
		star(Vector2(x+1,54),ROSE if x%2 else IVORY)

func shield() -> void:
	for j in BOARD_SIZE:
		var q:=BOARD+BOARD_AXIS*j
		var thick:=roundi(3+5*sin(PI*j/BOARD_SIZE))
		for d in range(-thick,2):
			dot(q+NORMAL*d,DARK if d==-thick else (Color("95607d") if d< -2 else GOLD),2,2)
		dot(q+NORMAL*2,IVORY if bounce_time==0 else ROSE,2,2)
		if j%9==4: star(q-NORMAL*3,IVORY)
	for end in [BOARD,BOARD+BOARD_AXIS*BOARD_SIZE]:
		dot(end-Vector2(2,2),DARK,5,5)
		dot(end-Vector2.ONE,GOLD,3,3)
		star(end,IVORY)
	for j in 3:
		var pos:=Vector2(277-j*5,42)
		for k in [-1,1]: segment(pos,pos+Vector2(2,k*2),DARK)

func jewel(at:Vector2) -> void:
	for r in [13,10,8]:
		draw_circle(at,r,Color("ffecd32a"))
	var rows:=[".####.####.","#3111#1112#","#344111112#","#341111112#","#311111122#",".#1111122#.","..#11122#..","...#122#...","....#2#....",".....#....."]
	var colors:={"#":Color("832547"),"1":Color("fc3959"),"2":Color("c72451"),"3":Color("ff9b96"),"4":IVORY}
	for y in rows.size():
		for x in 11:
			var key:String=rows[y][x]
			if key!=".": dot(at+Vector2(x-5,y-5),colors[key])
	star(at+Vector2(8,-5),IVORY)
	star(at+Vector2(-9,3),GOLD)

func _draw() -> void:
	if stage!=7:
		super()
		return
	draw_set_transform(Vector2.ZERO,0,Vector2(4,4))
	draw_texture(SKY,Vector2.ZERO)
	dot(Vector2.ZERO,Color("59387322"),320,180)
	atmosphere()
	for step in STEPS: garden(step[0],step[1],step[2])
	draw_set_transform(Vector2(0,EXIT_Y-208),0,Vector2(4,4))
	gate()
	draw_set_transform(Vector2.ZERO,0,Vector2(4,4))
	var lid:=LID.position/4
	dot(lid,DARK,20,5)
	dot(lid,IVORY,20)
	dot(lid+Vector2(1,1),Color("ba785b"),18,3)
	for x in [2,7,12,17]: dot(lid+Vector2(x,1),GOLD,1,3)
	star(lid+Vector2(10,2),IVORY)
	shield()
	if heart_holder==-1: jewel(HEART+Vector2(0,round(sin(clock*3))))
	var guiding:=not finished and guide_left>0 and notice_time<=0
	if guiding:
		draw_set_transform(Vector2(144,195+round(sin(clock*2))*4),0,Vector2(3,3))
		guide_sprite(Vector2.ZERO)
	draw_set_transform(Vector2.ZERO,0,Vector2(4,4))
	draw_pair()
	draw_set_transform(Vector2.ZERO)
	if finished: return
	draw_controls(guiding)

func draw_controls(guiding:=false) -> void:
	panel(26,20,250,46)
	stamps.paint(self,ROOM_ICONS[stage],Vector2(36,27),2)
	label(ROOM_NAMES[stage],170,51,21,IVORY)
	if badge_title.is_empty():
		panel(964,16,292,42)
		label("R 重试   Esc 首页   成就 %d/%d" % [badges.size(),AWARDS.size()],1110,44,17,IVORY)
	if stage==7 and (guiding or notice_time>0):
		var tip:String=notice if notice_time>0 else role_hint(CLUES[guide_step])
		var width:=int(font.get_string_size(tip,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x)+36
		panel(206,156,width,44)
		label(tip,206+width/2,185,18,GOLD if notice_time>0 else IVORY)
	draw_skill_panels(heart_holder,badge_title.is_empty())
