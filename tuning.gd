extends RefCounted

# Each entry is [default, minimum, maximum]. Only known numeric keys are read.
const RULES := {
	"ATTRACT_RANGE": [540.0, 48, 1500],
	"ATTRACT_DISTANCE": [65.0, 48, 250],
	"ATTRACT_STRENGTH": [24.0, 1, 100],
	"ATTRACT_DAMPING": [7.0, 0, 30],
	"ATTRACT_MAX_ACCEL": [2800.0, 100, 15000],
	"LINK_RANGE": [350.0, 100, 1500],
	"LINK_MIN_LENGTH": [88.0, 48, 190],
	"REEL_SPEED": [240.0, 10, 2000],
	"LINK_STIFFNESS": [95.0, 1, 300],
	"LINK_DAMPING": [5.0, 0, 30],
	"MAX_PULL_ACCEL": [7500.0, 500, 30000],
	"REPEL_RANGE": [190.0, 50, 600],
	"REPEL_IMPULSE": [280.0, 10, 1200],
	"REPEL_COOLDOWN": [0.7, 0.1, 5],
	"LINK_REPEL_SPEED": [1100.0, 100, 2500],
	"SLING_SPEED": [1350.0, 100, 2500],
	"SLING_STIFFNESS": [60.0, 10, 200],
	"SLING_DAMPING": [0.45, 0, 15],
	"SLING_MAX_ACCEL": [13500.0, 500, 40000],
	"SLING_STEER_RATE": [5.0, 0, 14],
	"SLING_TANGENT": [0.25, 0, 1],
	"MAX_SPEED": [850.0, 300, 2500],
	"BOOST_MAX_SPEED": [1450.0, 400, 3000],
	"GROUND_ACCEL": [1760.0, 100, 6000],
	"AIR_ACCEL": [670.0, 50, 4000],
	"AIR_DRAG": [28.0, 0, 500],
	"AIR_BRAKE": [1600.0, 100, 5000],
}

static func load_values(path:String="") -> Dictionary:
	var result:Dictionary={}
	for key in RULES: result[key]=RULES[key][0]
	if path.is_empty():
		path=OS.get_executable_path().get_base_dir().path_join(".env") if OS.has_feature("standalone") else "res://.env"
	if not FileAccess.file_exists(path): return result
	for line in FileAccess.get_file_as_string(path).split("\n"):
		var parts:=line.get_slice("#",0).split("=",true,1)
		if parts.size()!=2: continue
		var key:=parts[0].strip_edges()
		if not RULES.has(key): continue
		var raw:=parts[1].strip_edges()
		var value:=raw.to_float()
		var rule:Array=RULES[key]
		if raw.is_valid_float() and is_finite(value) and value>=rule[1] and value<=rule[2]:
			result[key]=value
		else:
			push_warning("Invalid .env value for "+key)
	result.LINK_MIN_LENGTH=minf(result.LINK_MIN_LENGTH,minf(result.LINK_RANGE,result.REPEL_RANGE))
	return result
