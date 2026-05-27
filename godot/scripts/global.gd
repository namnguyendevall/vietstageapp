extends Node

var current_user = ""

func login(user: String):
	current_user = user

# Nhạc cụ hiện tại đang được chọn
# "dan_tranh", "dan_bau", "sao_truc", "trong"
var current_instrument : String = "dan_tranh"
var current_lesson_name : String = "Bài 1: Cấu Tạo Nhạc Cụ"
var last_active_tab : int = 0
var current_song_id : String = "trong_com"

# Thư viện bài hát đơn giản cho Note Highway
var songs = {
	"trong_com": {
		"name": "Trống Cơm",
		"notes": [
			{"time": 1.0, "note": "C4"},
			{"time": 1.5, "note": "D4"},
			{"time": 2.0, "note": "E4"},
			{"time": 2.5, "note": "G4"},
			{"time": 3.0, "note": "G4"},
			{"time": 3.5, "note": "A4"},
			{"time": 4.0, "note": "G4"},
			{"time": 4.5, "note": "E4"},
			{"time": 5.0, "note": "C4"},
			{"time": 5.5, "note": "D4"},
			{"time": 6.0, "note": "C4"}
		]
	},
	"ly_cay_bong": {
		"name": "Lý Cây Bông",
		"notes": [
			{"time": 1.0, "note": "C4"},
			{"time": 1.5, "note": "E4"},
			{"time": 2.0, "note": "G4"},
			{"time": 3.0, "note": "A4"},
			{"time": 3.5, "note": "G4"},
			{"time": 4.0, "note": "E4"},
			{"time": 4.5, "note": "C4"},
			{"time": 5.0, "note": "D4"}
		]
	}
}

# Trạng thái đăng nhập người dùng
var is_logged_in : bool = false
var username : String = "Guest"

# Cơ sở dữ liệu tài khoản cục bộ: { username: { "password": password, "game_data": game_data } }
var users_db : Dictionary = {}

# Đường dẫn lưu dữ liệu game cục bộ
const SAVE_PATH = "user://save_data.json"
const USERS_DB_PATH = "user://users_db.json"

# Dữ liệu game mặc định/hiện tại
var game_data = {
	"level": 0,
	"xp": 0,
	"xp_needed": 100,
	"completed_lessons": 0,
	"streak": 1,
	"badges": 0,
	"instrument_progress": {
		"dan_tranh": 0,
		"dan_bau": 0,
		"sao_truc": 0,
		"trong": 0
	},
	"high_scores": {
		"rhythm_match": 0,
		"note_quiz": 0,
		"melody_complete": 0
	},
	"stars": {
		"lesson_1": 0,
		"lesson_2": 0,
		"lesson_3": 0,
		"lesson_4": 0
	},
	"unlocked_lessons": ["Lesson 1"]
}

func _ready():
	load_users_db()
	load_game()

# Đăng ký tài khoản mới
func register_user(uname: String, pwd: String) -> String:
	if uname.strip_edges() == "":
		return "Tên đăng nhập không được trống!"
	if pwd.length() < 4:
		return "Mật khẩu phải từ 4 ký tự trở lên!"
	if users_db.has(uname):
		return "Tài khoản đã tồn tại!"
		
	users_db[uname] = {
		"password": pwd,
		"game_data": {
			"level": 0,
			"xp": 0,
			"xp_needed": 100,
			"completed_lessons": 0,
			"streak": 1,
			"badges": 0,
			"instrument_progress": { "dan_tranh": 0, "dan_bau": 0, "sao_truc": 0, "trong": 0 },
			"high_scores": { "rhythm_match": 0, "note_quiz": 0, "melody_complete": 0 },
			"stars": { "lesson_1": 0, "lesson_2": 0, "lesson_3": 0, "lesson_4": 0 },
			"unlocked_lessons": ["Lesson 1"]
		}
	}
	save_users_db()
	return "" # Thành công

# Đăng nhập tài khoản
func login_user(uname: String, pwd: String) -> String:
	if not users_db.has(uname):
		return "Tài khoản không tồn tại!"
	if users_db[uname]["password"] != pwd:
		return "Sai mật khẩu!"
		
	is_logged_in = true
	username = uname
	game_data = users_db[uname]["game_data"]
	return "" # Thành công

# Đăng xuất tài khoản
func logout_user():
	is_logged_in = false
	username = "Guest"
	# Reset về dữ liệu Guest mặc định
	game_data = {
		"level": 0,
		"xp": 0,
		"xp_needed": 100,
		"completed_lessons": 0,
		"streak": 1,
		"badges": 0,
		"instrument_progress": { "dan_tranh": 0, "dan_bau": 0, "sao_truc": 0, "trong": 0 },
		"high_scores": { "rhythm_match": 0, "note_quiz": 0, "melody_complete": 0 },
		"stars": { "lesson_1": 0, "lesson_2": 0, "lesson_3": 0, "lesson_4": 0 },
		"unlocked_lessons": ["Lesson 1"]
	}
	load_game() # Tải lại dữ liệu guest từ save_data.json

# Lưu dữ liệu cơ sở dữ liệu tài khoản
func save_users_db():
	var file = FileAccess.open(USERS_DB_PATH, FileAccess.WRITE)
	if file:
		var json_string = JSON.stringify(users_db)
		file.store_string(json_string)
		file.close()

# Tải cơ sở dữ liệu tài khoản
func load_users_db():
	if not FileAccess.file_exists(USERS_DB_PATH):
		return
	var file = FileAccess.open(USERS_DB_PATH, FileAccess.READ)
	if file:
		var json_string = file.get_as_text()
		file.close()
		var json = JSON.new()
		if json.parse(json_string) == OK:
			users_db = json.get_data()

# Lưu dữ liệu game hiện tại
func save_game():
	if is_logged_in:
		# Lưu vào dữ liệu tài khoản trong db
		if users_db.has(username):
			users_db[username]["game_data"] = game_data
			save_users_db()
	else:
		# Lưu guest
		var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if file:
			var json_string = JSON.stringify(game_data)
			file.store_string(json_string)
			file.close()

# Tải dữ liệu guest
func load_game():
	if is_logged_in: return
	if not FileAccess.file_exists(SAVE_PATH):
		save_game()
		return
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file:
		var json_string = file.get_as_text()
		file.close()
		var json = JSON.new()
		if json.parse(json_string) == OK:
			var data = json.get_data()
			for key in data.keys():
				if game_data.has(key):
					if typeof(game_data[key]) == TYPE_DICTIONARY:
						for sub_key in data[key].keys():
							game_data[key][sub_key] = data[key][sub_key]
					else:
						game_data[key] = data[key]

func add_xp(amount: int) -> bool:
	var leveled_up = false
	var current_xp = game_data.get("xp", 0) + amount
	var current_level = game_data.get("level", 0)
	var needed = game_data.get("xp_needed", 100)
	
	while current_xp >= needed:
		current_xp -= needed
		current_level += 1
		needed = (current_level + 1) * 100
		leveled_up = true
		
	game_data["xp"] = current_xp
	game_data["level"] = current_level
	game_data["xp_needed"] = needed
	
	# Upgrade completed lessons/badges based on level-up
	if leveled_up:
		game_data["completed_lessons"] = game_data.get("completed_lessons", 0) + 1
		if int(current_level) > 0 and int(current_level) % 3 == 0:
			game_data["badges"] = game_data.get("badges", 0) + 1
			
	# Update active instrument progress
	var inst = current_instrument
	if not game_data.has("instrument_progress"):
		game_data["instrument_progress"] = { "dan_tranh": 0, "dan_bau": 0, "sao_truc": 0, "trong": 0 }
	var current_prog = game_data["instrument_progress"].get(inst, 0)
	if current_prog < 100:
		game_data["instrument_progress"][inst] = min(100, current_prog + int(amount / 5.0))
		
	save_game()
	return leveled_up


