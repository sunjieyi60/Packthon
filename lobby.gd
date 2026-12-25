extends CanvasLayer

const Lan = preload("res://lan.gd")
const INK := Color("332947")
const PAPER := Color("fff1c5")
const GOLD := Color("ffbf59")
var lan
var address := LineEdit.new()
var note := Label.new()
var create := Button.new()
var connect_btn := Button.new()
var back := Button.new()
var local := LineEdit.new()
var last := -1
var ui_font: Font

func place(parent: Node,item: Control,rect: Rect2,size:=20) -> void:
	parent.add_child(item)
	item.position=rect.position
	item.size=rect.size
	item.add_theme_font_override("font",ui_font)
	item.add_theme_font_size_override("font_size",size)
	item.add_theme_color_override("font_color",PAPER)

func caption(text: String,y: int,size: int,color: Color) -> Label:
	var l := Label.new()
	l.text=text
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	place(self,l,Rect2(220,y,840,42),size)
	l.add_theme_color_override("font_color",color)
	return l

func style(c: Color) -> StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=c
	s.set_corner_radius_all(5)
	return s

func button(b: Button,text: String,r: Rect2,callback: Callable) -> void:
	place(self,b,r,22)
	b.text=text
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal",style(Color("754865")))
	b.add_theme_stylebox_override("hover",style(Color("ac5558")))
	b.add_theme_stylebox_override("pressed",style(Color("944551")))
	b.pressed.connect(callback)

func setup(session: Node,font: Font) -> void:
	lan=session
	ui_font=font
	visible=false
	var wash:=ColorRect.new()
	wash.color=Color("221733aa")
	place(self,wash,Rect2(0,0,1280,720))
	var panel:=ColorRect.new()
	panel.color=INK
	place(self,panel,Rect2(200,95,880,530))
	caption("局域网双人    /    踩在我的肩膀上",126,32,GOLD)
	caption("同一局域网内，一人创建房间，另一人输入房主地址。",188,20,PAPER)
	var physical:=PackedStringArray()
	var other:=PackedStringArray()
	for device in IP.get_local_interfaces():
		var name_lower: String = (str(device.name)+" "+str(device.friendly)).to_lower()
		for ip in device.addresses:
			if ":" in ip or ip.begins_with("127.") or ip.begins_with("169.254."): continue
			if name_lower.begins_with("en") or name_lower.begins_with("eth") or name_lower.begins_with("wl") or "wi-fi" in name_lower or "ethernet" in name_lower or "以太网" in name_lower:
				physical.append(ip)
			else:
				other.append(ip)
	physical.append_array(other)
	local.text="   /   ".join(physical) if physical.size() else "未找到 IPv4，请检查网络"
	local.caret_column=0
	local.editable=false
	local.add_theme_color_override("font_uneditable_color",PAPER)
	place(self,local,Rect2(290,259,433,56))
	caption("本机 IPv4   ·   选与搭档同网段的地址   ·   UDP 24567",222,17,GOLD)
	button(create,"创建房间   ·   暖色",Rect2(743,259,247,56),lan.host)
	place(self,address,Rect2(290,339,433,56))
	address.placeholder_text="输入房主 IPv4 地址"
	address.max_length=15
	address.text_submitted.connect(func(ip): lan.join(ip))
	button(connect_btn,"加入房间   ·   蓝色",Rect2(743,339,247,56),func(): lan.join(address.text))
	place(self,note,Rect2(214,428,852,56))
	note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_color_override("font_color",GOLD)
	button(back,"返回首页",Rect2(505,509,270,58),cancel)

func cancel() -> void:
	lan.close("",lan.mode==Lan.Mode.LOBBY)

func _process(_delta: float) -> void:
	visible=lan.mode in [Lan.Mode.LOBBY,Lan.Mode.WAITING,Lan.Mode.JOINING]
	if not visible:
		if last!=-1:
			for c in [address,create,connect_btn,local,back]: c.release_focus()
			last=-1
		return
	note.text=lan.status if lan.status else "仅在可信网络内使用。第二位玩家加入后自动开始。"
	if last==lan.mode: return
	last=lan.mode
	var idle: bool=lan.mode==Lan.Mode.LOBBY
	create.disabled=not idle
	connect_btn.disabled=not idle
	address.editable=idle
	back.text="返回首页   Esc" if idle else "取消连接   Esc"
	if not idle: back.grab_focus()
