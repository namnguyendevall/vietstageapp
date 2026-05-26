extends Control

# UI References
@onready var menu_panel = $MenuPanel
@onready var rhythm_panel = $RhythmPanel
@onready var quiz_panel = $QuizPanel
@onready var melody_panel = $MelodyPanel

# Global high scores
@onready var rhythm_high_score_lbl = $MenuPanel/RhythmBtn/VBox/HighScore
@onready var quiz_high_score_lbl = $MenuPanel/QuizBtn/VBox/HighScore
@onready var melody_high_score_lbl = $MenuPanel/MelodyBtn/VBox/HighScore

# Rhythm Match Game Variables
@onready var note_spawn_point = $RhythmPanel/SpawnPoint
@onready var hit_line = $RhythmPanel/HitLine
@onready var rhythm_score_lbl = $RhythmPanel/ScoreLabel
@onready var rhythm_combo_lbl = $RhythmPanel/ComboLabel
@onready var rhythm_feedback_lbl = $RhythmPanel/FeedbackLabel

var rhythm_score = 0
var rhythm_combo = 0
var active_notes = [] # Danh sách các nốt đang rơi
var spawn_timer = 0.0
var spawn_interval = 1.3 # Giảm interval để nốt rơi dày dạn, thử thách hơn
var falling_speed = 350.0 # Tốc độ rơi nhanh hơn chút
var rhythm_active = false

# Ánh xạ 8 phím quãng tám đầy đủ (C4 -> C5)
var rhythm_keys = {
	KEY_A: "C4",
	KEY_S: "D4",
	KEY_D: "E4",
	KEY_F: "F4",
	KEY_G: "G4",
	KEY_H: "A4",
	KEY_J: "B4",
	KEY_K: "C5"
}

# 8 Làn rơi tương ứng cho 8 phím
var lanes_x = [80, 190, 300, 410, 520, 630, 740, 850]

# Note Quiz Game Variables
@onready var quiz_question_lbl = $QuizPanel/QuestionLabel
@onready var quiz_score_lbl = $QuizPanel/ScoreLabel
@onready var quiz_feedback_lbl = $QuizPanel/FeedbackLabel
@onready var quiz_btn_a = $QuizPanel/GridContainer/BtnA
@onready var quiz_btn_b = $QuizPanel/GridContainer/BtnB
@onready var quiz_btn_c = $QuizPanel/GridContainer/BtnC
@onready var quiz_btn_d = $QuizPanel/GridContainer/BtnD

var quiz_score = 0
var quiz_correct_answer = ""
var quiz_active = false
var quiz_total_questions = 0
# Mở rộng Note Quiz lên 8 nốt
var quiz_notes_pool = ["C4", "D4", "E4", "F4", "G4", "A4", "B4", "C5"]

# Melody Training Game Variables
@onready var song_1_btn = $MelodyPanel/SongSelector/Song1Btn
@onready var song_2_btn = $MelodyPanel/SongSelector/Song2Btn
@onready var song_3_btn = $MelodyPanel/SongSelector/Song3Btn
@onready var note_sheet_container = $MelodyPanel/NoteSheetScroll/NoteSheetContainer
@onready var info_label = $MelodyPanel/InstrumentVisual/Label

# Danh sách bài hát truyền thống đầy đủ nốt nhạc
var song_data = {
	"trong_com": {
		"title": "Trống Cơm",
		"notes": ["C4", "C4", "D4", "E4", "G4", "A4", "G4", "C5", "A4", "G4", "A4", "G4", "E4", "D4", "C4"],
		"desc": "Bài hát: Trống Cơm (Quan họ Bắc Ninh)\nGiai điệu: Đô - Đô - Rê - Mi - Sol - La - Sol - Đô+ - La - Sol - La - Sol - Mi - Rê - Đô"
	},
	"ly_ngua_o": {
		"title": "Lý Ngựa Ô",
		"notes": ["G4", "G4", "C5", "C5", "B4", "A4", "G4", "A4", "G4", "E4", "G4", "A4", "G4"],
		"desc": "Bài hát: Lý Ngựa Ô (Dân ca Nam Bộ)\nGiai điệu: Sol - Sol - Đô+ - Đô+ - Si - La - Sol - La - Sol - Mi - Sol - La - Sol"
	},
	"beo_dat_may_troi": {
		"title": "Bèo Dạt Mây Trôi",
		"notes": ["C4", "D4", "E4", "G4", "A4", "G4", "E4", "D4", "C4", "D4", "C4", "D4", "E4"],
		"desc": "Bài hát: Bèo Dạt Mây Trôi (Dân ca Bắc Bộ)\nGiai điệu: Đô - Rê - Mi - Sol - La - Sol - Mi - Rê - Đô - Rê - Đô - Rê - Mi"
	}
}

var current_song_key = "trong_com"
var melody_current_index = 0
var melody_active = false
var melody_playing_demo = false

# Dan Bau simulator variables for melody complete
var active_db_player: AudioStreamPlayer = null
var db_bend_angle: float = 0.0
var db_base_pitch: float = 1.0

# Audio streams dictionary
var audio_streams = {}

func _ready():
	show_panel(menu_panel)
	
	# Load đầy đủ 8 nốt
	load_audio_assets()
	
	# Load high scores
	update_high_scores_display()
	
	# Kết nối nút chọn bài hát trong Melody Training
	if has_node("MelodyPanel/SongSelector/Song1Btn"):
		$MelodyPanel/SongSelector/Song1Btn.pressed.connect(select_song.bind("trong_com"))
	if has_node("MelodyPanel/SongSelector/Song2Btn"):
		$MelodyPanel/SongSelector/Song2Btn.pressed.connect(select_song.bind("ly_ngua_o"))
	if has_node("MelodyPanel/SongSelector/Song3Btn"):
		$MelodyPanel/SongSelector/Song3Btn.pressed.connect(select_song.bind("beo_dat_may_troi"))
	
	# Kết nối phím cảm ứng trong Rhythm Match
	var rhythm_pads = {
		"RhythmPanel/LanesGuide/LaneA": "C4",
		"RhythmPanel/LanesGuide/LaneS": "D4",
		"RhythmPanel/LanesGuide/LaneD": "E4",
		"RhythmPanel/LanesGuide/LaneF": "F4",
		"RhythmPanel/LanesGuide/LaneG": "G4",
		"RhythmPanel/LanesGuide/LaneH": "A4",
		"RhythmPanel/LanesGuide/LaneJ": "B4",
		"RhythmPanel/LanesGuide/LaneK": "C5"
	}
	for path in rhythm_pads:
		if has_node(path):
			var btn = get_node(path) as Button
			btn.pivot_offset = Vector2(50, 50)
			btn.pressed.connect(_on_rhythm_pad_pressed.bind(rhythm_pads[path], btn))
			
	# Thiết lập Bàn Mô phỏng Nhạc cụ sẽ được gọi khi vào màn hình Học Bản Nhạc.

func _on_rhythm_pad_pressed(note_key: String, btn: Button):
	# Hiệu ứng co giãn nhẹ khi bấm
	var btn_tween = create_tween()
	btn_tween.tween_property(btn, "scale", Vector2(1.15, 1.15), 0.05)
	btn_tween.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.08)
	
	if rhythm_active:
		check_rhythm_hit(note_key)

func _on_melody_pad_pressed(note_key: String, btn: Button):
	# Hiệu ứng co giãn nhẹ khi bấm
	var btn_tween = create_tween()
	btn_tween.tween_property(btn, "scale", Vector2(1.15, 1.15), 0.05)
	btn_tween.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.08)
	
	if melody_active and not melody_playing_demo:
		check_melody_input(note_key)

func load_audio_assets():
	audio_streams.clear()
	var inst = Global.current_instrument
	var notes = ["C4", "D4", "E4", "F4", "G4", "A4", "B4", "C5"]
	for note in notes:
		var path = "res://audio/" + inst + "_" + note + ".wav"
		if ResourceLoader.exists(path):
			audio_streams[note] = load(path)

# Polyphonic Audio System - Phát chồng âm (Hợp âm) mượt mà
func play_note_audio(note_key: String):
	if audio_streams.has(note_key):
		var dynamic_player = AudioStreamPlayer.new()
		add_child(dynamic_player)
		dynamic_player.stream = audio_streams[note_key]
		
		# Nếu là Đàn Bầu, áp dụng pitch bend hiện tại
		if Global.current_instrument == "dan_bau":
			active_db_player = dynamic_player
			db_base_pitch = 1.0
			var pitch_mult = 1.0 + (db_bend_angle * 1.0)
			dynamic_player.pitch_scale = db_base_pitch * pitch_mult
			
		dynamic_player.play()
		dynamic_player.finished.connect(func(): 
			if active_db_player == dynamic_player:
				active_db_player = null
			dynamic_player.queue_free()
		)

func update_high_scores_display():
	rhythm_high_score_lbl.text = "High Score: %d" % Global.game_data["high_scores"]["rhythm_match"]
	quiz_high_score_lbl.text = "High Score: %d" % Global.game_data["high_scores"]["note_quiz"]
	melody_high_score_lbl.text = "High Score: %d" % Global.game_data["high_scores"]["melody_complete"]

func show_panel(target_panel: Control):
	menu_panel.visible = false
	rhythm_panel.visible = false
	quiz_panel.visible = false
	melody_panel.visible = false
	
	target_panel.visible = true

func _on_back_to_menu_pressed():
	rhythm_active = false
	quiz_active = false
	melody_active = false
	
	for note in active_notes:
		if is_instance_valid(note["node"]):
			note["node"].queue_free()
	active_notes.clear()
	
	update_high_scores_display()
	show_panel(menu_panel)

func _on_back_to_main_pressed():
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

# ================= RHYTHM MATCH GAME LOGIC =================

func _on_rhythm_start_pressed():
	show_panel(rhythm_panel)
	rhythm_score = 0
	rhythm_combo = 0
	rhythm_score_lbl.text = "Score: 0"
	rhythm_combo_lbl.text = "Combo: 0"
	
	# Thiết lập nhịp độ theo đặc tính riêng của từng nhạc cụ
	var inst = Global.current_instrument
	var tempo_cfg = {
		"dan_tranh": {"interval": 0.9, "speed": 450.0, "label": "Nhanh (Presto)"},
		"dan_bau": {"interval": 1.8, "speed": 280.0, "label": "Chậm, truyền cảm (Adagio)"},
		"sao_truc": {"interval": 1.4, "speed": 330.0, "label": "Vừa phải (Andante)"},
		"trong": {"interval": 1.1, "speed": 400.0, "label": "Rộn rã, nhanh (Allegro)"}
	}
	var cfg = tempo_cfg.get(inst, {"interval": 1.3, "speed": 350.0, "label": "Vừa phải"})
	spawn_interval = cfg["interval"]
	falling_speed = cfg["speed"]
	
	rhythm_feedback_lbl.text = "GET READY!\nNhịp độ: " + cfg["label"]
	rhythm_feedback_lbl.modulate = Color(1.0, 1.0, 1.0)
	
	for note in active_notes:
		if is_instance_valid(note["node"]):
			note["node"].queue_free()
	active_notes.clear()
	
	rhythm_active = true

func _process(delta):
	if rhythm_active:
		# 1. Tự động spawn nốt nhạc
		spawn_timer += delta
		if spawn_timer >= spawn_interval:
			spawn_timer = 0.0
			spawn_falling_note()
			
		# 2. Di chuyển các nốt nhạc đang rơi
		var notes_to_remove = []
		for i in range(active_notes.size()):
			var note = active_notes[i]
			if is_instance_valid(note["node"]):
				note["node"].position.y += falling_speed * delta
				
				# Nếu rơi quá vạch nhịp (Miss)
				if note["node"].position.y > 1500:
					rhythm_combo = 0
					rhythm_combo_lbl.text = "Combo: 0"
					rhythm_feedback_lbl.text = "MISS"
					rhythm_feedback_lbl.modulate = Color(1.0, 0.2, 0.2)
					note["node"].queue_free()
					notes_to_remove.append(i)
					
		# Xóa nốt
		notes_to_remove.reverse()
		for index in notes_to_remove:
			active_notes.remove_at(index)

func spawn_falling_note():
	# Lấy ngẫu nhiên nốt trong 8 nốt
	var note_keys = ["C4", "D4", "E4", "F4", "G4", "A4", "B4", "C5"]
	var random_idx = randi() % note_keys.size()
	var random_note = note_keys[random_idx]
	
	# Tạo nốt rơi (Panel tròn viền vàng gold sang trọng)
	var note_panel = Panel.new()
	note_panel.custom_minimum_size = Vector2(100, 100)
	note_panel.position = Vector2.ZERO
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.25, 0.02, 0.02, 1)
	style.border_width_left = 4
	style.border_width_top = 4
	style.border_width_right = 4
	style.border_width_bottom = 4
	style.border_color = Color(1.0, 0.84, 0.0, 1) # Vàng Gold
	style.corner_radius_top_left = 50
	style.corner_radius_top_right = 50
	style.corner_radius_bottom_right = 50
	style.corner_radius_bottom_left = 50
	style.shadow_color = Color(1.0, 0.84, 0.0, 0.3)
	style.shadow_size = 8
	note_panel.add_theme_stylebox_override("panel", style)
	
	var label = Label.new()
	label.text = random_note
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.add_theme_font_size_override("font_size", 34)
	label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.0, 1))
	note_panel.add_child(label)
	
	# Đặt vị trí x tương ứng với làn rơi của phím đó
	var lane_x = lanes_x[random_idx]
	note_panel.position = Vector2(lane_x, 0)
	
	rhythm_panel.add_child(note_panel)
	active_notes.append({
		"node": note_panel,
		"note": random_note,
		"lane": lane_x
	})

# Nhận phím gõ khớp nhịp (hỗ trợ đa phím phát hợp âm)
func _input(event):
	if rhythm_active and event is InputEventKey and event.is_pressed() and not event.is_echo():
		if rhythm_keys.has(event.keycode):
			var expected_note = rhythm_keys[event.keycode]
			check_rhythm_hit(expected_note)
			
	if melody_active and not melody_playing_demo and event is InputEventKey and event.is_pressed() and not event.is_echo():
		_input_melody(event)

func check_rhythm_hit(expected_note: String):
	var target_hit_y = hit_line.position.y # Vạch nhịp
	var closest_note_idx = -1
	var min_distance = 9999.0
	
	for i in range(active_notes.size()):
		var note = active_notes[i]
		if is_instance_valid(note["node"]) and note["note"] == expected_note:
			var dist = abs(note["node"].position.y - target_hit_y)
			if dist < min_distance:
				min_distance = dist
				closest_note_idx = i
				
	if closest_note_idx != -1 and min_distance < 110.0:
		var target_note = active_notes[closest_note_idx]
		rhythm_combo += 1
		var pts = 100
		
		# Phân loại timing
		if min_distance < 40.0:
			rhythm_feedback_lbl.text = "PERFECT!"
			rhythm_feedback_lbl.modulate = Color(0.0, 1.0, 1.0) # Cyan
			pts = 150
		elif min_distance < 75.0:
			rhythm_feedback_lbl.text = "GREAT"
			rhythm_feedback_lbl.modulate = Color(0.4, 1.0, 0.4) # Green
			pts = 100
		else:
			rhythm_feedback_lbl.text = "GOOD"
			rhythm_feedback_lbl.modulate = Color(1.0, 1.0, 0.2) # Yellow
			pts = 50
			
		rhythm_score += pts * rhythm_combo
		rhythm_score_lbl.text = "Score: %d" % rhythm_score
		rhythm_combo_lbl.text = "Combo: %d" % rhythm_combo
		
		# Phát âm thanh đa âm
		play_note_audio(expected_note)
		
		# Lưu điểm cao
		if rhythm_score > Global.game_data["high_scores"]["rhythm_match"]:
			Global.game_data["high_scores"]["rhythm_match"] = rhythm_score
			Global.save_game()
			
		# Xóa nốt
		target_note["node"].queue_free()
		active_notes.remove_at(closest_note_idx)
	else:
		# Bấm sai hoặc bấm hụt
		pass

# ================= NOTE QUIZ GAME LOGIC =================

func _on_quiz_start_pressed():
	show_panel(quiz_panel)
	quiz_score = 0
	quiz_total_questions = 0
	quiz_score_lbl.text = "Questions: 0/10"
	quiz_feedback_lbl.text = "Listen carefully!"
	quiz_feedback_lbl.modulate = Color(1.0, 1.0, 1.0)
	quiz_active = true
	
	next_quiz_question()

func next_quiz_question():
	if quiz_total_questions >= 10:
		quiz_feedback_lbl.text = "QUIZ COMPLETED! Score: %d/10" % quiz_score
		quiz_feedback_lbl.modulate = Color(1.0, 0.84, 0.0)
		
		var final_score_pts = quiz_score * 100
		if final_score_pts > Global.game_data["high_scores"]["note_quiz"]:
			Global.game_data["high_scores"]["note_quiz"] = final_score_pts
			Global.save_game()
		return
		
	quiz_total_questions += 1
	quiz_score_lbl.text = "Questions: %d/10" % quiz_total_questions
	
	# Lấy ngẫu nhiên nốt đúng từ 8 nốt
	quiz_correct_answer = quiz_notes_pool[randi() % quiz_notes_pool.size()]
	
	var choices = [quiz_correct_answer]
	var pool_copy = quiz_notes_pool.duplicate()
	pool_copy.erase(quiz_correct_answer)
	pool_copy.shuffle()
	
	for i in range(3):
		choices.append(pool_copy[i])
		
	choices.shuffle()
	
	quiz_btn_a.text = choices[0]
	quiz_btn_b.text = choices[1]
	quiz_btn_c.text = choices[2]
	quiz_btn_d.text = choices[3]
	
	get_tree().create_timer(0.5).timeout.connect(func():
		play_note_audio(quiz_correct_answer)
	)

func _on_quiz_answer_pressed(button_index: int):
	if not quiz_active or quiz_total_questions > 10:
		return
		
	var chosen_text = ""
	match button_index:
		0: chosen_text = quiz_btn_a.text
		1: chosen_text = quiz_btn_b.text
		2: chosen_text = quiz_btn_c.text
		3: chosen_text = quiz_btn_d.text
		
	if chosen_text == quiz_correct_answer:
		quiz_score += 1
		quiz_feedback_lbl.text = "CORRECT!"
		quiz_feedback_lbl.modulate = Color(0.2, 1.0, 0.2)
	else:
		quiz_feedback_lbl.text = "INCORRECT! (It was %s)" % quiz_correct_answer
		quiz_feedback_lbl.modulate = Color(1.0, 0.2, 0.2)
		
	quiz_active = false
	get_tree().create_timer(1.5).timeout.connect(func():
		quiz_active = true
		next_quiz_question()
	)

# ================= MELODY COMPLETION GAME LOGIC =================

# ================= MELODY TRAINING GAME LOGIC =================

func _on_melody_start_pressed():
	show_panel(melody_panel)
	setup_melody_simulator_board()
	melody_active = true
	select_song("trong_com")

func select_song(song_key: String):
	current_song_key = song_key
	melody_current_index = 0
	info_label.text = song_data[song_key]["desc"]
	
	# Xây dựng lại bản đồ nốt nhạc trực quan
	build_note_sheet_ui()
	
	# Phát giai điệu demo một lần cho người chơi nghe
	play_melody_demo()

func build_note_sheet_ui():
	# Xóa các nốt cũ
	for child in note_sheet_container.get_children():
		child.queue_free()
		
	var notes = song_data[current_song_key]["notes"]
	for i in range(notes.size()):
		var note_name = notes[i]
		
		# Tạo bong bóng nốt nhạc (Panel tròn)
		var bubble = Panel.new()
		bubble.custom_minimum_size = Vector2(80, 80)
		bubble.name = "NoteBubble_" + str(i)
		
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0.20, 0.01, 0.01, 1) # Màu đỏ chu sa mặc định
		style.border_width_left = 3
		style.border_width_top = 3
		style.border_width_right = 3
		style.border_width_bottom = 3
		style.border_color = Color(0.83, 0.69, 0.22, 1) # Viền Vàng Gold
		style.corner_radius_top_left = 40
		style.corner_radius_top_right = 40
		style.corner_radius_bottom_right = 40
		style.corner_radius_bottom_left = 40
		bubble.add_theme_stylebox_override("panel", style)
		
		var label = Label.new()
		label.text = note_name
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		label.add_theme_font_size_override("font_size", 24)
		label.add_theme_color_override("font_color", Color(0.97, 0.92, 0.70, 1))
		bubble.add_child(label)
		
		note_sheet_container.add_child(bubble)
		
	update_note_sheet_highlight()

func update_note_sheet_highlight():
	var notes = song_data[current_song_key]["notes"]
	for i in range(notes.size()):
		var bubble = note_sheet_container.get_node_or_null("NoteBubble_" + str(i)) as Panel
		if bubble:
			var label = bubble.get_child(0) as Label
			var style = bubble.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
			
			if i < melody_current_index:
				# Nốt đã chơi đúng: Màu ngọc lục bảo viền vàng
				style.bg_color = Color(0.04, 0.23, 0.13, 1)
				style.border_color = Color(0.83, 0.69, 0.22, 1)
				label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1))
			elif i == melody_current_index:
				# Nốt hiện tại cần chơi: Nổi bật màu vàng viền trắng nhấp nháy
				style.bg_color = Color(0.83, 0.69, 0.22, 1)
				style.border_color = Color(1.0, 1.0, 1.0, 1)
				label.add_theme_color_override("font_color", Color(0.20, 0.01, 0.01, 1))
				
				# Tạo hiệu ứng pulsing nhẹ cho nốt hiện tại
				bubble.pivot_offset = Vector2(40, 40)
				var pulse_tween = create_tween().set_loops()
				pulse_tween.tween_property(bubble, "scale", Vector2(1.15, 1.15), 0.4).set_trans(Tween.TRANS_SINE)
				pulse_tween.tween_property(bubble, "scale", Vector2(1.0, 1.0), 0.4).set_trans(Tween.TRANS_SINE)
			else:
				# Nốt chưa chơi đến: Nút chu sa mặc định
				style.bg_color = Color(0.20, 0.01, 0.01, 1)
				style.border_color = Color(0.83, 0.69, 0.22, 0.5)
				label.add_theme_color_override("font_color", Color(0.97, 0.92, 0.70, 0.5))
				bubble.scale = Vector2(1.0, 1.0)
				
			bubble.add_theme_stylebox_override("panel", style)

func play_melody_demo():
	melody_playing_demo = true
	info_label.text = "Lắng nghe giai điệu mẫu..."
	
	var notes = song_data[current_song_key]["notes"]
	var inst = Global.current_instrument
	var demo_intervals = {
		"dan_tranh": 0.35,
		"dan_bau": 0.65,
		"sao_truc": 0.50,
		"trong": 0.40
	}
	var interval = demo_intervals.get(inst, 0.45)
	
	for i in range(notes.size()):
		var note = notes[i]
		get_tree().create_timer(i * interval).timeout.connect(func():
			if melody_active:
				play_note_audio(note)
				# Cho nốt demo phát sáng tạm thời
				var bubble = note_sheet_container.get_node_or_null("NoteBubble_" + str(i)) as Panel
				if bubble:
					var b_tween = create_tween()
					b_tween.tween_property(bubble, "scale", Vector2(1.2, 1.2), 0.08)
					b_tween.tween_property(bubble, "scale", Vector2(1.0, 1.0), 0.12)
				
				# Đồng bộ thế bấm mẫu lên sáo trúc 2D
				if Global.current_instrument == "sao_truc":
					highlight_sao_fingering_on_ui(note)
		)
		
	get_tree().create_timer(notes.size() * interval + 0.3).timeout.connect(func():
		if melody_active:
			melody_playing_demo = false
			info_label.text = song_data[current_song_key]["desc"] + "\n\nHÃY CHƠI CÁC NỐT THEO THỨ TỰ TRÊN NHẠC CỤ ẢO!"
			if Global.current_instrument == "sao_truc":
				highlight_sao_fingering_on_ui(notes[0]) # Thế bấm gợi ý cho nốt đầu tiên
	)

func check_melody_input(note_key: String):
	var notes = song_data[current_song_key]["notes"]
	var expected_note = notes[melody_current_index]
	
	if note_key == expected_note:
		# Gõ đúng nốt!
		play_note_audio(note_key)
		melody_current_index += 1
		
		# Cập nhật giao diện bản đồ nốt nhạc
		update_note_sheet_highlight()
		
		if melody_current_index >= notes.size():
			# Hoàn thành cả bài hát!
			info_label.text = "CHÚC MỪNG! BẠN ĐÃ HOÀN THÀNH BẢN NHẠC: " + song_data[current_song_key]["title"].to_upper()
			
			var final_score_pts = 100
			if final_score_pts > Global.game_data["high_scores"]["melody_complete"]:
				Global.game_data["high_scores"]["melody_complete"] = final_score_pts
				Global.save_game()
				update_high_scores_display()
				
			# Hiệu ứng chúc mừng rực rỡ
			var scale_tween = create_tween()
			scale_tween.tween_property(info_label, "theme_override_colors/font_color", Color(0, 1, 0), 0.2)
			scale_tween.tween_property(info_label, "theme_override_colors/font_color", Color(1, 0.84, 0), 0.2)
		else:
			info_label.text = song_data[current_song_key]["desc"] + "\n\nChính xác! Nốt tiếp theo..."
			if Global.current_instrument == "sao_truc":
				highlight_sao_fingering_on_ui(notes[melody_current_index])
	else:
		# Gõ sai nốt!
		info_label.text = "SAI NỐT! Cần chơi nốt " + expected_note + ".\nNghe lại giai điệu mẫu..."
		
		# Nháy đỏ nốt hiện tại biểu thị gõ sai
		var bubble = note_sheet_container.get_node_or_null("NoteBubble_" + str(melody_current_index)) as Panel
		if bubble:
			var style = bubble.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
			style.bg_color = Color(1.0, 0.2, 0.2, 1) # Màu đỏ cảnh báo
			bubble.add_theme_stylebox_override("panel", style)
			
		# Phát lại giai điệu demo từ đầu sau 1.5 giây
		melody_playing_demo = true
		get_tree().create_timer(1.5).timeout.connect(func():
			if melody_active:
				play_melody_demo()
				update_note_sheet_highlight()
		)

func _input_melody(event):
	if melody_active and not melody_playing_demo:
		if rhythm_keys.has(event.keycode):
			var expected_note = rhythm_keys[event.keycode]
			# Nháy hiệu ứng phím ảo tương ứng trên Simulator Board
			var active_btn: Button = null
			match Global.current_instrument:
				"dan_tranh":
					active_btn = get_node_or_null("MelodyPanel/SimulatorBoard/DanTranhBoard/StringsContainer/String" + expected_note) as Button
				"dan_bau":
					active_btn = get_node_or_null("MelodyPanel/SimulatorBoard/DanBauBoard/ZonesContainer/Zone" + expected_note) as Button
				"trong":
					if expected_note == "C4":
						active_btn = get_node_or_null("MelodyPanel/SimulatorBoard/TrongBoard/DrumRim/DrumCenter") as Button
					elif expected_note == "G4":
						active_btn = get_node_or_null("MelodyPanel/SimulatorBoard/TrongBoard/DrumRim") as Button
			if active_btn:
				active_btn.pivot_offset = active_btn.size / 2.0
				var btn_tween = create_tween()
				btn_tween.tween_property(active_btn, "scale", Vector2(1.1, 1.1), 0.05)
				btn_tween.tween_property(active_btn, "scale", Vector2(1.0, 1.0), 0.08)
				
			check_melody_input(expected_note)

# Thiết lập và kết nối Bàn Mô Phỏng Nhạc Cụ 2D cho Học Bản Nhạc
func setup_melody_simulator_board():
	var dt_board = get_node_or_null("MelodyPanel/SimulatorBoard/DanTranhBoard")
	var db_board = get_node_or_null("MelodyPanel/SimulatorBoard/DanBauBoard")
	var st_board = get_node_or_null("MelodyPanel/SimulatorBoard/SaoTrucBoard")
	var tr_board = get_node_or_null("MelodyPanel/SimulatorBoard/TrongBoard")
	
	if dt_board: dt_board.visible = false
	if db_board: db_board.visible = false
	if st_board: st_board.visible = false
	if tr_board: tr_board.visible = false
	
	var inst = Global.current_instrument
	
	match inst:
		"dan_tranh":
			if dt_board: dt_board.visible = true
		"dan_bau":
			if db_board: db_board.visible = true
		"sao_truc":
			if st_board: st_board.visible = true
		"trong":
			if tr_board: tr_board.visible = true

	var notes = ["C4", "D4", "E4", "F4", "G4", "A4", "B4", "C5"]
	
	# 1. Kết nối Đàn Tranh
	for note in notes:
		var path = "MelodyPanel/SimulatorBoard/DanTranhBoard/StringsContainer/String" + note
		if has_node(path):
			var btn = get_node(path) as Button
			btn.pivot_offset = btn.size / 2.0
			if not btn.pressed.is_connected(_on_melody_pad_pressed):
				btn.pressed.connect(_on_melody_pad_pressed.bind(note, btn))
				
	# 2. Kết nối Đàn Bầu
	for note in notes:
		var path = "MelodyPanel/SimulatorBoard/DanBauBoard/ZonesContainer/Zone" + note
		if has_node(path):
			var btn = get_node(path) as Button
			btn.pivot_offset = btn.size / 2.0
			if not btn.pressed.is_connected(_on_melody_pad_pressed):
				btn.pressed.connect(_on_melody_pad_pressed.bind(note, btn))
				
	# 3. Kết nối Sáo Trúc
	for i in range(1, 7):
		var path = "MelodyPanel/SimulatorBoard/SaoTrucBoard/FluteBody/HolesContainer/Hole" + str(i)
		if has_node(path):
			var btn = get_node(path) as Button
			if not btn.toggled.is_connected(_on_melody_sao_hole_toggled):
				btn.toggled.connect(_on_melody_sao_hole_toggled)
				
	var blow_path = "MelodyPanel/SimulatorBoard/SaoTrucBoard/BlowBtn"
	if has_node(blow_path):
		var btn = get_node(blow_path) as Button
		btn.pivot_offset = btn.size / 2.0
		if not btn.pressed.is_connected(_on_melody_blow_pressed):
			btn.pressed.connect(_on_melody_blow_pressed.bind(btn))
			
	# 4. Kết nối Trống Chầu
	var center_path = "MelodyPanel/SimulatorBoard/TrongBoard/DrumRim/DrumCenter"
	if has_node(center_path):
		var btn = get_node(center_path) as Button
		btn.pivot_offset = btn.size / 2.0
		if not btn.pressed.is_connected(_on_melody_pad_pressed):
			btn.pressed.connect(_on_melody_pad_pressed.bind("C4", btn))
			
	var rim_path = "MelodyPanel/SimulatorBoard/TrongBoard/DrumRim"
	if has_node(rim_path):
		var btn = get_node(rim_path) as Button
		btn.pivot_offset = btn.size / 2.0
		if not btn.pressed.is_connected(_on_melody_pad_pressed):
			btn.pressed.connect(_on_melody_pad_pressed.bind("G4", btn))
			
	# 5. Kết nối kéo cần Đàn Bầu
	var stick = get_node_or_null("MelodyPanel/SimulatorBoard/DanBauBoard/StickVisual")
	if stick:
		if not stick.gui_input.is_connected(_on_melody_stick_gui_input):
			stick.gui_input.connect(_on_melody_stick_gui_input)

func _on_melody_sao_hole_toggled(_is_toggled: bool):
	pass

# Xử lý thổi sáo trúc trong mini-game giai điệu
func _on_melody_blow_pressed(btn: Button):
	var btn_tween = create_tween()
	btn_tween.tween_property(btn, "scale", Vector2(1.1, 1.1), 0.05)
	btn_tween.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.08)
	
	var detected_note = get_melody_sao_note_from_fingering()
	if melody_active and not melody_playing_demo:
		if detected_note != "":
			check_melody_input(detected_note)
		else:
			info_label.text = "SAI THẾ BẤM SÁO TRÚC!\nHãy bịt/mở các lỗ sáo 2D cho đúng nốt."
			# Nháy đỏ nốt hiện tại biểu thị gõ sai
			var bubble = note_sheet_container.get_node_or_null("NoteBubble_" + str(melody_current_index)) as Panel
			if bubble:
				var style = bubble.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
				style.bg_color = Color(1.0, 0.2, 0.2, 1)
				bubble.add_theme_stylebox_override("panel", style)
			
			melody_playing_demo = true
			get_tree().create_timer(1.5).timeout.connect(func():
				if melody_active:
					play_melody_demo()
					update_note_sheet_highlight()
			)

# Đọc thế bấm 6 lỗ sáo của mini-game
func get_melody_sao_note_from_fingering() -> String:
	var current = []
	var sao_fingering = {
		"C4": [1, 1, 1, 1, 1, 1], # Bịt hết
		"D4": [1, 1, 1, 1, 1, 0],
		"E4": [1, 1, 1, 1, 0, 0],
		"F4": [1, 1, 1, 0, 0, 0],
		"G4": [1, 1, 0, 0, 0, 0],
		"A4": [1, 0, 0, 0, 0, 0],
		"B4": [0, 0, 0, 0, 0, 0],
		"C5": [0, 1, 1, 1, 1, 1]
	}
	for i in range(1, 7):
		var hole_btn = get_node_or_null("MelodyPanel/SimulatorBoard/SaoTrucBoard/FluteBody/HolesContainer/Hole" + str(i)) as Button
		if hole_btn:
			current.append(1 if hole_btn.button_pressed else 0)
		else:
			current.append(0)
			
	for note in sao_fingering:
		var chart = sao_fingering[note]
		var match_found = true
		for i in range(6):
			if chart[i] != current[i]:
				match_found = false
				break
		if match_found:
			return note
	return ""

# Gợi ý thế bấm nốt sáo trúc trên giao diện 2D
func highlight_sao_fingering_on_ui(note_key: String):
	var sao_fingering = {
		"C4": [1, 1, 1, 1, 1, 1],
		"D4": [1, 1, 1, 1, 1, 0],
		"E4": [1, 1, 1, 1, 0, 0],
		"F4": [1, 1, 1, 0, 0, 0],
		"G4": [1, 1, 0, 0, 0, 0],
		"A4": [1, 0, 0, 0, 0, 0],
		"B4": [0, 0, 0, 0, 0, 0],
		"C5": [0, 1, 1, 1, 1, 1]
	}
	var chart = sao_fingering.get(note_key, [0, 0, 0, 0, 0, 0])
	for i in range(6):
		var hole_btn = get_node_or_null("MelodyPanel/SimulatorBoard/SaoTrucBoard/FluteBody/HolesContainer/Hole" + str(i + 1)) as Button
		if hole_btn:
			hole_btn.set_pressed_no_signal(chart[i] == 1)

# Xử lý uốn cần Đàn Bầu bằng cách kéo rê ngón tay trong màn game
func _on_melody_stick_gui_input(event):
	if event is InputEventScreenDrag or (event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		var sensitivity = 0.002
		db_bend_angle += event.relative.x * sensitivity
		db_bend_angle = clamp(db_bend_angle, -0.45, 0.45)
		
		var stick_visual = get_node_or_null("MelodyPanel/SimulatorBoard/DanBauBoard/StickVisual")
		if stick_visual:
			stick_visual.pivot_offset = Vector2(stick_visual.size.x / 2.0, stick_visual.size.y)
			stick_visual.rotation = db_bend_angle
			
		# Uốn cao độ nốt nhạc đang ngân
		if is_instance_valid(active_db_player) and active_db_player.playing:
			var pitch_mult = 1.0 + (db_bend_angle * 1.1)
			active_db_player.pitch_scale = db_base_pitch * pitch_mult
			
	elif (event is InputEventMouseButton and not event.pressed) or (event is InputEventScreenTouch and not event.pressed):
		# Khi nhả tay, trả cần đàn về vị trí neutral
		var stick_visual = get_node_or_null("MelodyPanel/SimulatorBoard/DanBauBoard/StickVisual")
		var return_tween = create_tween().set_parallel(true)
		
		return_tween.tween_property(self, "db_bend_angle", 0.0, 0.2).set_trans(Tween.TRANS_SINE)
		if stick_visual:
			return_tween.tween_property(stick_visual, "rotation", 0.0, 0.2).set_trans(Tween.TRANS_SINE)
			
		return_tween.finished.connect(func():
			if is_instance_valid(active_db_player) and active_db_player.playing:
				active_db_player.pitch_scale = db_base_pitch
		)
