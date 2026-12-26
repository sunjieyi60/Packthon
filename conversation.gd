extends CanvasLayer

enum Step { ASK, REPLY, DONE }
const NAMES := ["小粉","小蓝"]
const INK := Color("302840")
const PAPER := Color("fff4db")
const SOFT := Color("c9bdd9")
const IDEAS := ["刚才哪一刻，你最想让我接住你？","下一次，你想选粉色还是蓝色？","如果再来一次，你会把心送给谁？"]
var game
var step := Step.ASK
var question := ""
var answer := ""
var skipped := false
var shown := -1
var idea := 0
var entry := LineEdit.new()
var primary := Button.new()
var secondary := Button.new()
var inspire := Button.new()
var title := Label.new()
var subtitle := Label.new()
var first := Label.new()
var second := Label.new()
var status := Label.new()

func box(color:Color,radius:int) -> StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=color
	s.set_corner_radius_all(radius)
	s.content_margin_left=16
	s.content_margin_right=16
	return s

func place(item:Control,rect:Rect2,size:int,color:Color) -> void:
	add_child(item)
	item.position=rect.position
	item.size=rect.size
	item.add_theme_font_override("font",game.font)
	item.add_theme_font_size_override("font_size",size)
	item.add_theme_color_override("font_color",color)
	if item is Label:
		item.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		item.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		item.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

func button(item:Button, rect:Rect2, action:Callable, bright:=false) -> void:
	var bg:=PAPER if bright else Color("514461")
	var fg:=INK if bright else PAPER
	place(item,rect,20,fg)
	for state in ["hover","pressed","focus"]:
		item.add_theme_color_override("font_"+state+"_color",fg)
	item.add_theme_stylebox_override("normal",box(bg,16))
	item.add_theme_stylebox_override("hover",box(bg.lightened(0.13),16))
	item.add_theme_stylebox_override("pressed",box(bg.darkened(0.14),16))
	item.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	item.pressed.connect(action)

func setup(room:Node) -> void:
	game=room
	layer=5
	visible=false
	var shade:=ColorRect.new()
	shade.color=Color("17112499")
	place(shade,Rect2(0,0,1280,720),1,PAPER)
	var panel:=Panel.new()
	panel.add_theme_stylebox_override("panel",box(Color("302840fc"),32))
	place(panel,Rect2(238,92,804,536),1,PAPER)
	for i in 2:
		var portrait:=Sprite2D.new()
		portrait.texture=game.ATLAS[i]
		portrait.region_enabled=true
		portrait.region_rect=Rect2(0,0,24,24)
		portrait.position=Vector2(319+i*642,167)
		portrait.flip_h=i==1
		portrait.scale=Vector2(4,4)
		portrait.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(portrait)
	place(subtitle,Rect2(274,119,732,38),18,Color("ffca80"))
	place(title,Rect2(274,163,732,56),35,PAPER)
	place(first,Rect2(292,228,696,92),22,PAPER)
	place(second,Rect2(292,332,696,96),22,PAPER)
	place(entry,Rect2(292,336,696,68),23,PAPER)
	entry.max_length=48
	entry.add_theme_stylebox_override("normal",box(Color("211d32"),15))
	var focus_box:=box(Color("211d32"),15)
	focus_box.set_border_width_all(2)
	focus_box.border_color=Color("f6cb90")
	entry.add_theme_stylebox_override("focus",focus_box)
	entry.add_theme_color_override("caret_color",PAPER)
	entry.text_submitted.connect(func(_text): submit())
	entry.text_changed.connect(func(t): primary.disabled=t.strip_edges().is_empty())
	place(status,Rect2(278,423,724,50),17,SOFT)
	button(secondary,Rect2(292,493,208,62),cancel)
	button(primary,Rect2(520,493,468,62),submit,true)
	button(inspire,Rect2(292,493,208,62),suggest)
	inspire.text="换个问题"
	var footer:=Label.new()
	place(footer,Rect2(268,570,744,34),16,SOFT)
	footer.text="Esc   离开本局"

func reset() -> void:
	visible=false
	shown=-1
	step=Step.ASK
	question=""
	answer=""
	skipped=false
	entry.clear()
	idea=0

func actor() -> int:
	return game.heart_holder if step==Step.ASK else 1-game.heart_holder

func mine() -> bool:
	return game.local_slot<0 or game.local_slot==actor()

func accept(slot:int, expected:int, text:String, skip:bool) -> void:
	if not game.finished or game.heart_holder<0 or step==Step.DONE or step!=expected: return
	if skip:
		skipped=true
		step=Step.DONE
	elif slot==actor():
		var clean:=text.replace("\n"," ").replace("\r"," ").strip_edges()
		if clean.is_empty() or clean.length()>48: return
		if step==Step.ASK:
			question=clean
			step=Step.REPLY
		else:
			answer=clean
			step=Step.DONE
	refresh()

func suggest() -> void:
	entry.text=IDEAS[idea]
	idea=(idea+1)%IDEAS.size()
	primary.disabled=false
	entry.grab_focus()
	entry.caret_column=entry.text.length()

func submit() -> void:
	if step==Step.DONE:
		game.play_room(game.ROOMS[(game.ROOMS.find(game.stage)+1)%game.ROOMS.size()])
		return
	if mine() and not entry.text.strip_edges().is_empty():
		send(entry.text,false)

func cancel() -> void:
	if step!=Step.DONE: send("",true)
	elif game.local_slot<0: game.show_home()
	else: game.lan.close("",true)

func send(text:String,skip:bool) -> void:
	if game.local_slot==1: game.lan.send_turn(step,text,skip)
	else: accept(actor() if game.local_slot<0 else 0,step,text,skip)

func refresh() -> void:
	if not game.finished or not game.campaign(): return
	var holder:int=game.heart_holder
	if holder<0: step=Step.DONE
	if shown==step: return
	shown=step
	visible=true
	entry.clear()
	var done:=step==Step.DONE
	var writing:=not done and mine()
	var local:bool=game.local_slot<0
	var asking:=step==Step.ASK
	var who:String=NAMES[actor()] if not done else ""
	subtitle.text="%s     ·     连接 %d 次     ·     %s" % [game.ROOM_NAMES[game.stage],game.links,"同屏双人" if local else "联机  /  我是"+NAMES[game.local_slot]]
	if done:
		title.text="一起到了！"
	elif writing:
		title.text=(who if local else "轮到你")+("提问" if asking else "回答")
	else:
		title.text=who+("正在写问题…" if asking else "正在回答…")
	second.add_theme_color_override("font_color",PAPER)
	first.text="这次没有带走爱心。" if holder<0 else NAMES[holder]+"拿到了心，可以问搭档一个问题。"
	first.add_theme_color_override("font_color",PAPER if holder<0 else game.COLORS[holder])
	if question!="": first.text=NAMES[holder]+"问  ·  "+question
	second.text="提交后，两个人都能看到。"
	if done:
		second.text="这次跳过了问答。" if skipped else ("两个人一起到达了双旗台。" if holder<0 else NAMES[1-holder]+"答  ·  "+answer)
		if answer!="": second.add_theme_color_override("font_color",game.COLORS[1-holder])
	else:
		second.add_theme_color_override("font_color",PAPER)
	second.visible=not writing
	entry.visible=writing
	entry.placeholder_text="写下想问搭档的话…" if asking else "写下你的回答…"
	inspire.visible=writing and asking
	secondary.position=Vector2(292,493)
	secondary.size=Vector2(208,62)
	if inspire.visible:
		secondary.position=Vector2(514,493)
		secondary.size.x=130
	primary.position=Vector2(658 if inspire.visible else 520,493)
	primary.size.x=330 if inspire.visible else 468
	primary.disabled=not done and entry.text.strip_edges().is_empty()
	primary.visible=writing or (done and game.local_slot!=1)
	var advance:="从第一关再玩" if game.stage==game.HAMMER else "下一关"
	primary.text=advance if done else ("送出问题" if asking else "送出回答")
	secondary.text=("返回首页" if local else "离开房间") if done else "跳过问答"
	if not primary.visible: secondary.position.x=536
	status.text="最多 48 字    ·    Enter 提交" if writing else "等待搭档提交，你也可以跳过。"
	if done: secondary.release_focus()
	if done: status.text="等待房主继续" if game.local_slot==1 else "Space   "+advance+"       R   重试本关"
	if writing: entry.grab_focus()
