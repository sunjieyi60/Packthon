extends RefCounted

# Original pixel stamps. Each row is centered inside a 16 px tile.
const PALETTE := {
	"k":"2a203e","w":"fff5cd","p":"ff809d","r":"d63960","b":"80e7ff",
	"s":"4976c6","g":"ffca56","o":"dc7038","m":"97dd9c","v":"8d739e"
}
const ART := {
	"磁铁":[
		"wwww....wwww","wbbw....wppw","ssss....rrrr","bbbb....pppp",
		"bbkb.gg.pkpp","bbkb.gg.pkpp","bbbb....pppp","sbbbkkkkpppr",
		"sbbbpwwppppr",".sbbbpppppr.",".ssbbpppprr.","..ssssrrrr.."],
	"天平":[
		"..........p.p.","..g.......prr.","..g.....g..r..",".ggg....g.....",
		"w...w...gggggg","w..gggggk....w","gggg....k....w","w...w...k....w",
		"bbbbb...k..ppp",".sss...ggg..r.","......ggogg...","....gggggggg.."],
	"鸭锤":[
		"......gg......",".....goog.....",".....goog.....",
		"ppggggggggggpp","prgwwwwwwwwgrp","prggkggggkggrp","prggkggggkggrp",
		"prgggoooogggrp","prgggkookgggrp","ppoooooooooopp","..w...g....w..",".www..g...www."],
	"怦然心动":[
		".ppp....ppp.", "pwwwp..ppppr","pwwppppppppr","pwpppppppppr",
		"ppkpppppkppr","ppkpppppkppr","ppppkkkkpppr",".pppkwwkppr.",".rpppkkpprr.",
		"..rppppprr..","...rppprr...","....rprr....",".....rr....."],
	"秘密":[
		".....gggg.....","...gg....gg...","..gg......gg..","..go......go..",
		".vvvvvvvvvvvv.","vvvwwwwwwwvvvv","vvwwvvvvvwwvvv","vvvvvvvwwwvvvv",
		"vvvvvvwwvvvvvv","vvvvvvwwvvvvvv","vvvvvvvvvvvvvv","vvvvvvwwvvvvvv",
		".ssssssssssss."],
	"偏心":[
		"....g.........","...gg.........","..gggggggggg..",".gggggggggggg.",
		"..gg.......gg.","...g.......gg.","...........oo.",
		".pp..pp.......","pwwppppr......","pwpppppr......","pppppppr......",
		".rppppr.......","..rppr........","...rr........."],
	"扶‘腰’直上九万里":[
		"..........rr.",".........rpr.","........rwwr.",".......wwwwr.",
		"....rrwwkbwr.","...rrwwbbwr..","....wwwwwr...","...rswwwrr...",
		".g..sswrr....","ggg..s.r.....","..og..r......",".og.g........","g............"],
	"钉子户":[
		"....gggg....","...g....g...","...g....g...","..bbbbbbbb..",
		".bwbbbbbbbs.","bwbbbbbbbbbs","bbkkbbbbkkbs","bbbbkbbkbbbs",
		"bbbbbbbbbbbs","bsbbkkkkbbss","bssbbbbbbsss","ssssssssssss","wwwwwwwwwwww"],
	"反复拉扯":[
		"...p......b...","..pp......bb..",".pppp....bbbb.","pppp......bbbb",
		"..p..gggg..b..","..p.g....g.b..","..ppgg..ggbb..","....gggggg....",
		".....goog.....","..gggg..gggg..",".og........go."],
	"这颗给你":[
		".pp..pp..pp..",".p.pppppp.p..","..pppppppp...","wwwwwggwwwww.",
		"prrrrggprrrr.","pppppggppppp.",".ppppggpppp..",".ppkpggppkp..",
		".ppkpggppkp..",".ppppggpppp..",".rrrroogrrr.."],
	"You jump, I jump":[
		"...p......b...","..ppp....bbb..",".ppppp..bbbbb.","pppppppbbbbbbb",
		"pwkpwkpbbkwbkw","ppkppkpbbkbbkb",".ppkkp..bkkbb.","..rrr....sss..",
		"...w......w...",".w...w..w...w.","...w......w..."],
	"第二件半价":[
		"..p........b..",".ppp......bbb.","ppppp....bbbbb","..p........b..",
		"..............",".ppppp..bbbbb.","pwpppppbwbbbbb","pkpkpppbkbkbbb",
		"ppppkkpbbbbkkb",".rrrrr..sssss.","..............","gggggggggggggg",
		"o.o.oooooo.o.o",".o.o......o.o."],
	"双人刺身":[
		"...w......w...","...w......w...","..wrw....wbw..","..wrw....wsw..",
		".ppppp..bbbbb.","pwwppprbwwbbbs","pkpkpkrbkbkbks","ppkkpprbbkkbbs",
		".rrrrr..sssss.","..wow....wow..","..wow....wow..","mmmmmmmmmmmmmm",
		".gggggggggggg.","..oooooooooo.."],
	"坚‘钉’不移":[
		".....gg......",".....go......","..bbbbbbbbb..","..bwwwwwwbs..",
		"..bssssssss..","g.....g.....g",".g....g....g.","...ppppppp...",
		".ppkpkppkpkp.","ppppkppppkppp","pppkpkppkpkpp","rrrrrrrrrrrrr"],
	"淡定，演的":[
		"...gggggg...","..gwwggggg..",".gwgggggggg.","gggggggggggg",
		"kkkkkkkkkkkk","gkwkkggkwkkg","gkkkkggkkkkg","ggkkggggkkgg",
		".gggggggkggo",".gggkkkkggo.","..oggggggo..","....oooo...."],
	"爱情买卖":[
		"..gggggggg..",".gwwggggggo.","gwgggkkggggo","gggkkkkkkggo",
		"gggkgkkggggo","gggkkkkkkggo","gggggkkgkggo","gggkkkkkkggo",
		"gggggkkggggo",".oggggggggo.","..oooooooo.."]
}
var textures:Dictionary={}

func _init() -> void:
	for key in ART:
		var tile:=Image.create(16,16,false,Image.FORMAT_RGBA8)
		var rows:Array=ART[key]
		for y in rows.size():
			var row:String=rows[y]
			for x in row.length():
				if row[x]==".": continue
				var at:=Vector2i(x+(16-row.length())/2,y+(16-rows.size())/2)
				tile.set_pixelv(at,Color(PALETTE[row[x]]))
		for y in 16:
			for x in 16:
				if tile.get_pixel(x,y).a==0: continue
				if tile.get_pixel(x,y)==Color(PALETTE.k): continue
				for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.UP]:
					var q:Vector2i=Vector2i(x,y)+d
					if tile.get_pixelv(q).a==0: tile.set_pixelv(q,Color(PALETTE.k))
		textures[key]=ImageTexture.create_from_image(tile)

func paint(canvas:CanvasItem,key:String,at:Vector2,scale_px:int,lit:=true) -> void:
	canvas.draw_texture_rect(textures[key],Rect2(at,Vector2.ONE*16*scale_px),false,Color.WHITE if lit else Color("b2a7c4"))
