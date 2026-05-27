extends Node3D

# UI Nodes (CanvasLayer)
@onready var note_label = $HUD/NotePanel/VBoxContainer/NoteLabel
@onready var accuracy_label = $HUD/StatsPanel/HBoxContainer/AccuracyBox/AccuracyValue
@onready var combo_label = $HUD/StatsPanel/HBoxContainer/ComboBox/ComboValue
@onready var timing_label = $HUD/FeedbackLabel
@onready var progress_bar = $HUD/ProgressBar
@onready var simulator_notice = $HUD/SimulatorNotice
@onready var note_highway = $HUD/NoteHighway

# 3D Showcase Nodes
@onready var character = $Character
@onready var table = $Character/Table
@onready var camera = $Camera3D
@onready var point_light = $LanternLight

# 3D Instruments
@onready var dan_tranh = $Character/Instruments/DanTranh
@onready var dan_bau = $Character/Instruments/DanBau
@onready var dan_bau_stick = $Character/Instruments/DanBau/Stick
@onready var sao_truc = $Character/Instruments/SaoTruc
@onready var trong_chau = $Character/Instruments/Trong

# Audio Stream Preloads
var audio_streams = {}

# Game State
var total_notes : int = 0
var hit_notes : int = 0
var combo : int = 0
var max_combo : int = 0
var accuracy : float = 0.0 # 0..100
var active_db_player: AudioStreamPlayer = null
var active_dt_players: Array = []
var db_base_pitch: float = 1.0
var db_bend_angle: float = 0.0
var last_pluck_string_idx : int = -1

# Animation Tween reference
var idle_tween : Tween
var action_tween : Tween

# Dynamic Fingering & Visual materials
var mat_hole_closed : StandardMaterial3D
var mat_hole_open : StandardMaterial3D

# Floating note label pool
var floating_labels : Array = []
var MAX_FLOATING_LABELS := 6

# Sáo Trúc fingering chart (6 holes: 1=bịt, 0=mở)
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

# Dan Bau stick angles
var dan_bau_angles = {
	"C4": -0.42, "D4": -0.34, "E4": -0.26, "F4": -0.18,
	"G4": -0.10, "A4": -0.02, "B4": 0.06,  "C5": 0.14
}

# Physical keyboard mapping (PC)
var rhythm_keys = {
	KEY_A: "C4", KEY_S: "D4", KEY_D: "E4", KEY_F: "F4",
	KEY_G: "G4", KEY_H: "A4", KEY_J: "B4", KEY_K: "C5"
}

# Vietnamese note names
var note_names_vn = {
	"C4": "Đô", "D4": "Rê", "E4": "Mi", "F4": "Fa",
	"G4": "Sol", "A4": "La", "B4": "Si", "C5": "Đô♪"
}

# Rainbow note colors
var note_colors = {
	"C4": Color(1.0, 0.35, 0.35),
	"D4": Color(1.0, 0.65, 0.1),
	"E4": Color(0.95, 0.95, 0.1),
	"F4": Color(0.2, 1.0, 0.3),
	"G4": Color(0.15, 0.85, 1.0),
	"A4": Color(0.45, 0.45, 1.0),
	"B4": Color(0.85, 0.25, 1.0),
	"C5": Color(1.0, 0.35, 0.85)
}

# ─── READY ───────────────────────────────────────────────
func _ready():
	mat_hole_closed = StandardMaterial3D.new()
	mat_hole_closed.albedo_color = Color(0.06, 0.03, 0.01)
	mat_hole_closed.roughness = 0.9
	
	mat_hole_open = StandardMaterial3D.new()
	mat_hole_open.albedo_color = Color(0.08, 0.36, 0.22)
	mat_hole_open.emission_enabled = true
	mat_hole_open.emission = Color(0.08, 0.36, 0.22)
	mat_hole_open.emission_energy_multiplier = 2.5
	
	update_ui()
	timing_label.text = "Chạm vào nhạc cụ để chơi!"
	timing_label.modulate = Color(1.0, 0.84, 0.0, 0.9)
	progress_bar.value = 0.0
	
	_create_floating_label_pool()
	load_audio_assets()
	setup_instrument_pose()
	
	# Thiết lập SimulatorBoard fullscreen trong suốt
	_setup_simulator_fullscreen()
	
	# SimulatorBoard HIỆN mặc định (là giao diện chính)
	$HUD/SimulatorBoard.visible = true
	
	setup_virtual_keypad_signals()
	start_idle_animation()
	
	# Ẩn TouchHintOverlay
	var hint = get_node_or_null("HUD/TouchHintOverlay")
	if hint: hint.visible = false
	
	# Connect Note Highway signals
	if note_highway:
		note_highway.note_hit.connect(_on_highway_note_hit)
		note_highway.note_missed.connect(trigger_miss)
		note_highway.song_finished.connect(_on_song_finished)
		
		# Auto start song if defined
		if Global.songs.has(Global.current_song_id):
			get_tree().create_timer(1.0).timeout.connect(func():
				timing_label.text = "Sẵn sàng... Bắt đầu!"
				timing_label.modulate = Color(1, 0.8, 0.2)
				note_highway.start_song(Global.songs[Global.current_song_id]["notes"])
			)
		else:
			get_tree().create_timer(0.8).timeout.connect(_auto_demo_on_start)
	else:
		# Auto demo sau 0.8s
		get_tree().create_timer(0.8).timeout.connect(_auto_demo_on_start)
		
	# Setup Dan Tranh bend zone
	var bend_zone = get_node_or_null("HUD/SimulatorBoard/DanTranhBoard/BendZone")
	if bend_zone:
		bend_zone.gui_input.connect(_on_bend_zone_gui_input)

func _on_bend_zone_gui_input(event):
	if event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouseMotion or event is InputEventMouseButton:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and event.pressed) or event is InputEventScreenDrag:
			var bend_zone = get_node_or_null("HUD/SimulatorBoard/DanTranhBoard/BendZone")
			var local_y = event.position.y
			var center_y = bend_zone.size.y / 2.0
			var offset = (center_y - local_y) / center_y # -1.0 to 1.0
			var pitch = 1.0 + (offset * 0.15) # Max 15% pitch bend
			for p in active_dt_players:
				if is_instance_valid(p): p.pitch_scale = pitch
		elif (event is InputEventMouseButton and not event.pressed) or (event is InputEventScreenTouch and not event.pressed):
			for p in active_dt_players:
				if is_instance_valid(p): p.pitch_scale = 1.0

func _on_highway_note_hit(precision: float, note_key: String):
	var note_vn = note_names_vn.get(note_key, note_key)
	trigger_hit(note_vn, precision, note_key)

func _on_song_finished():
	timing_label.text = "HOÀN THÀNH BÀI NHẠC! 🌟"
	timing_label.modulate = Color(1.0, 0.84, 0.0)
	var t = create_tween()
	t.tween_property(timing_label, "scale", Vector2(1.5, 1.5), 0.3).set_trans(Tween.TRANS_BACK)
	t.tween_property(timing_label, "scale", Vector2(1.0, 1.0), 0.3)
	
	# Lên cấp hoặc cộng nhiều kinh nghiệm khi xong bài hát
	Global.add_xp(50)

# ─── SETUP SIMULATOR FULLSCREEN ─────────────────────────
func _setup_simulator_fullscreen():
	var board = get_node_or_null("HUD/SimulatorBoard") as Control
	if board:
		# Full-screen bên dưới header (120px)
		board.set_anchors_preset(Control.PRESET_FULL_RECT)
		board.offset_left = 0
		board.offset_top = 120
		board.offset_right = 0
		board.offset_bottom = 0
		
	var nh = get_node_or_null("HUD/NoteHighway") as Control
	if nh:
		nh.set_anchors_preset(Control.PRESET_FULL_RECT)
		nh.offset_left = 0
		nh.offset_top = 120
		nh.offset_right = 0
		nh.offset_bottom = 0
	
	# Nền trong suốt để thấy 3D phía sau (giảm opacity xuống để 3D rõ nét hơn)
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color(0.02, 0.01, 0.01, 0.28) # 28% opacity is perfect to see the 3D room!
	board.add_theme_stylebox_override("panel", bg)
	
	# Kết nối sự kiện thay đổi kích thước để cập nhật responsive
	if not board.resized.is_connected(_adjust_simulator_layout):
		board.resized.connect(_adjust_simulator_layout)
		
	# Cập nhật layout ban đầu
	_adjust_simulator_layout()

func _on_simulator_board_resized():
	_adjust_simulator_layout()

# ─── RESPONSIVE LAYOUT ENGINE ────────────────────────────
func _get_centered_square_rect(parent_size: Vector2) -> Rect2:
	var sq_size = min(parent_size.x, parent_size.y)
	var x_offset = (parent_size.x - sq_size) / 2.0
	var y_offset = (parent_size.y - sq_size) / 2.0
	return Rect2(x_offset, y_offset, sq_size, sq_size)

func _adjust_simulator_layout():
	var board = get_node_or_null("HUD/SimulatorBoard") as Control
	if not board: return
	
	var board_size = board.size
	if board_size.x <= 0 or board_size.y <= 0:
		return
		
	var sq_rect = _get_centered_square_rect(board_size)
	var sq_x = sq_rect.position.x
	var sq_y = sq_rect.position.y
	var sq_size = sq_rect.size.x
	
	# Cấu hình vị trí từng loại nhạc cụ dựa trên khung vuông căn giữa
	_layout_dan_tranh(sq_x, sq_y, sq_size)
	_layout_dan_bau(sq_x, sq_y, sq_size)
	_layout_sao_truc(sq_x, sq_y, sq_size)
	_layout_trong(sq_x, sq_y, sq_size)

# ─── ĐÀN TRANH LAYOUT ───────────────────────────────────
func _layout_dan_tranh(sq_x: float, sq_y: float, sq_size: float):
	var dt_board = get_node_or_null("HUD/SimulatorBoard/DanTranhBoard") as Control
	if not dt_board or not dt_board.visible: return
	
	dt_board.set_anchors_preset(Control.PRESET_FULL_RECT)
	dt_board.offset_left = 0; dt_board.offset_top = 0
	dt_board.offset_right = 0; dt_board.offset_bottom = 0
	
	# Hiện ảnh nền chất lượng cao
	var img = dt_board.get_node_or_null("InstrumentImage") as TextureRect
	if img:
		img.visible = false
	
	var sc = dt_board.get_node_or_null("StringsContainer") as Control
	if sc:
		sc.set_anchors_preset(Control.PRESET_FULL_RECT)
		sc.anchor_left = 0.0
		sc.anchor_right = 1.0
		sc.anchor_top = 0.0
		sc.anchor_bottom = 1.0
		sc.offset_left = 0; sc.offset_right = 0
		sc.offset_top = 0; sc.offset_bottom = 0
		
		# Position each string button exactly on the projected Y-coordinate of the 3D string!
		var camera = $Camera3D as Camera3D
		if camera and dan_tranh:
			var notes = ["C4", "D4", "E4", "F4", "G4", "A4", "B4", "C5"]
			var y_coords = []
			
			for note in notes:
				var string_node = dan_tranh.get_node_or_null("String" + note) as Node3D
				if string_node:
					var screen_pos = camera.unproject_position(string_node.global_position)
					# Convert to local Y coordinate in DanTranhBoard
					var local_pos = dt_board.get_global_transform().affine_inverse() * screen_pos
					y_coords.append(local_pos.y)
				else:
					y_coords.append(0.0)
					
			# Make sure we have 8 coordinates and they are valid
			var coords_are_valid = true
			if y_coords.size() == 8:
				for i in range(1, 8):
					if y_coords[i] <= y_coords[i-1]:
						coords_are_valid = false
						break
			else:
				coords_are_valid = false
				
			if coords_are_valid:
				# Calculate non-overlapping boundaries for each button
				for i in range(8):
					var note = notes[i]
					var btn = sc.get_node_or_null("String" + note) as Button
					if btn:
						btn.set_anchors_preset(Control.PRESET_FULL_RECT)
						btn.anchor_left = 0.0
						btn.anchor_right = 1.0
						btn.anchor_top = 0.0
						btn.anchor_bottom = 0.0
						btn.offset_left = 0
						btn.offset_right = 0
						
						var y_curr = y_coords[i]
						var top_boundary = 0.0
						var bottom_boundary = 0.0
						
						if i == 0:
							var diff = y_coords[1] - y_curr
							top_boundary = y_curr - diff / 2.0
							bottom_boundary = (y_curr + y_coords[1]) / 2.0
						elif i == 7:
							var diff = y_curr - y_coords[6]
							top_boundary = (y_coords[6] + y_curr) / 2.0
							bottom_boundary = y_curr + diff / 2.0
						else:
							top_boundary = (y_coords[i-1] + y_curr) / 2.0
							bottom_boundary = (y_curr + y_coords[i+1]) / 2.0
							
						btn.offset_top = top_boundary
						btn.offset_bottom = bottom_boundary
				
				# Update NoteHighway custom coordinates!
				if note_highway:
					var nh_coords = {}
					for i in range(8):
						# NoteHighway is full-rect under HUD (starts at Y=120).
						# So its local space is identical to DanTranhBoard local space!
						nh_coords[notes[i]] = y_coords[i]
					note_highway.custom_y_coords = nh_coords
			else:
				# Fallback layout (equally spaced)
				for i in range(8):
					var note = notes[i]
					var btn = sc.get_node_or_null("String" + note) as Button
					if btn:
						btn.set_anchors_preset(Control.PRESET_FULL_RECT)
						btn.anchor_left = 0.0
						btn.anchor_right = 1.0
						btn.anchor_top = i / 8.0
						btn.anchor_bottom = (i + 1) / 8.0
						btn.offset_left = 0; btn.offset_right = 0
						btn.offset_top = 0; btn.offset_bottom = 0
					


# ─── ĐÀN TRANH GLISSANDO & TOUCH OVERLAY INTERACTION ────
func _on_dan_tranh_touch_input(event):
	var overlay = get_node_or_null("HUD/SimulatorBoard/DanTranhBoard/TouchOverlay")
	if not overlay: return
	
	var is_press = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	var is_drag = event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var is_touch = event is InputEventScreenTouch and event.pressed
	var is_tdrag = event is InputEventScreenDrag
	var is_release = (event is InputEventMouseButton and not event.pressed) or (event is InputEventScreenTouch and not event.pressed)
	
	if is_press or is_touch or is_drag or is_tdrag:
		var pos = event.position
		var w = overlay.size.x
		var t = clamp(pos.x / w, 0.0, 0.99)
		var idx = int(t * 8)
		var notes = ["C4", "D4", "E4", "F4", "G4", "A4", "B4", "C5"]
		var note = notes[idx]
		
		if is_press or is_touch or idx != last_pluck_string_idx:
			last_pluck_string_idx = idx
			_highlight_dan_tranh_button(idx)
			
			var btn = get_node_or_null("HUD/SimulatorBoard/DanTranhBoard/StringsContainer/String" + note)
			var screen_pos = btn.get_global_rect().get_center() if btn else (overlay.get_global_rect().position + pos)
			_on_pad_pressed(note, screen_pos)
			
	elif is_release:
		last_pluck_string_idx = -1
		_clear_dan_tranh_highlights()

func _highlight_dan_tranh_button(idx: int):
	var sc = get_node_or_null("HUD/SimulatorBoard/DanTranhBoard/StringsContainer")
	if not sc: return
	
	var buttons = []
	for child in sc.get_children():
		if child is Button:
			buttons.append(child)
			
	for i in range(len(buttons)):
		var btn = buttons[i]
		var line = btn.get_node_or_null("StringVisualLine") as Panel
		if line:
			var ls = line.get_theme_stylebox("panel") as StyleBoxFlat
			if ls:
				var new_ls = ls.duplicate() as StyleBoxFlat
				if i == idx:
					new_ls.shadow_size = 14
					new_ls.shadow_color = Color(new_ls.bg_color.r, new_ls.bg_color.g, new_ls.bg_color.b, 0.9)
					new_ls.border_width_left = 2
					new_ls.border_width_right = 2
					new_ls.border_color = Color.WHITE
				else:
					new_ls.shadow_size = 4
					new_ls.shadow_color = Color(new_ls.bg_color.r, new_ls.bg_color.g, new_ls.bg_color.b, 0.4)
					new_ls.border_width_left = 0
					new_ls.border_width_right = 0
				line.add_theme_stylebox_override("panel", new_ls)
		
		if i == idx:
			btn.scale = Vector2(1.12, 1.0)
		else:
			btn.scale = Vector2(1.0, 1.0)

func _clear_dan_tranh_highlights():
	var sc = get_node_or_null("HUD/SimulatorBoard/DanTranhBoard/StringsContainer")
	if not sc: return
	for child in sc.get_children():
		if child is Button:
			child.scale = Vector2(1.0, 1.0)
			var line = child.get_node_or_null("StringVisualLine") as Panel
			if line:
				var ls = line.get_theme_stylebox("panel") as StyleBoxFlat
				if ls:
					var new_ls = ls.duplicate() as StyleBoxFlat
					new_ls.shadow_size = 4
					new_ls.shadow_color = Color(new_ls.bg_color.r, new_ls.bg_color.g, new_ls.bg_color.b, 0.4)
					new_ls.border_width_left = 0
					new_ls.border_width_right = 0
					line.add_theme_stylebox_override("panel", new_ls)

# ─── ĐÀN BẦU LAYOUT ─────────────────────────────────────
func _layout_dan_bau(sq_x: float, sq_y: float, sq_size: float):
	var db_board = get_node_or_null("HUD/SimulatorBoard/DanBauBoard") as Control
	if not db_board or not db_board.visible: return
	
	db_board.set_anchors_preset(Control.PRESET_FULL_RECT)
	db_board.offset_left = 0; db_board.offset_top = 0
	db_board.offset_right = 0; db_board.offset_bottom = 0
	
	var img = db_board.get_node_or_null("InstrumentImage") as TextureRect
	if img:
		img.visible = true
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.set_anchors_preset(Control.PRESET_FULL_RECT)
		img.offset_left = 0; img.offset_top = 0
		img.offset_right = 0; img.offset_bottom = 0
		
	# Dây đàn dọc chạy dọc thân đàn trên hình
	var string_line = db_board.get_node_or_null("StringLine") as Panel
	if string_line:
		string_line.anchor_left = 0.0; string_line.anchor_top = 0.0
		string_line.anchor_right = 0.0; string_line.anchor_bottom = 0.0
		# Đặt chính xác trùng với dây đàn màu vàng trên hình dọc
		string_line.position = Vector2(sq_x + sq_size * 0.5 - 2, sq_y + sq_size * 0.28)
		string_line.size = Vector2(4, sq_size * 0.67)
		
		var sl = StyleBoxFlat.new()
		sl.bg_color = Color(1.0, 0.84, 0.0)
		sl.shadow_color = Color(1.0, 0.84, 0.0, 0.5)
		sl.shadow_size = 6
		string_line.add_theme_stylebox_override("panel", sl)
		
	# Cần đàn (StickVisual) uốn cao độ, đặt ở góc trên bên trái của thân đàn
	var stick = db_board.get_node_or_null("StickVisual") as Panel
	if stick:
		stick.anchor_left = 0.0; stick.anchor_top = 0.0
		stick.anchor_right = 0.0; stick.anchor_bottom = 0.0
		var sx = sq_x + sq_size * 0.28
		var sy = sq_size * 0.12
		stick.position = Vector2(sx, sq_y + sy)
		stick.size = Vector2(sq_size * 0.12, sq_size * 0.18)
		
		var ss = StyleBoxFlat.new()
		ss.bg_color = Color(0.38, 0.28, 0.12, 0.82)
		ss.border_width_left = 3; ss.border_width_right = 3
		ss.border_width_top = 3; ss.border_width_bottom = 3
		ss.border_color = Color(1.0, 0.84, 0.0, 0.9)
		ss.corner_radius_top_left = 15; ss.corner_radius_top_right = 15
		ss.corner_radius_bottom_left = 15; ss.corner_radius_bottom_right = 15
		stick.add_theme_stylebox_override("panel", ss)
		
		var lbl = stick.get_node_or_null("StickLabel") as Label
		if not lbl:
			lbl = Label.new()
			lbl.name = "StickLabel"
			stick.add_child(lbl)
		lbl.text = "UỐN\nCẦN\n◄ ▬ ►"
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.0))
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		lbl.offset_left = 0
		lbl.offset_top = 0
		lbl.offset_right = 0
		lbl.offset_bottom = 0
			
	# Các vùng bấm nốt nhạc (VBoxContainer chạy dọc trên dây đàn)
	var zc = db_board.get_node_or_null("ZonesContainer") as VBoxContainer
	if zc:
		var w = sq_size * 0.24
		var x = sq_x + (sq_size - w) / 2.0
		var y = sq_size * 0.28
		var h = sq_size * 0.67
		
		zc.anchor_left = 0.0; zc.anchor_top = 0.0
		zc.anchor_right = 0.0; zc.anchor_bottom = 0.0
		zc.position = Vector2(x, sq_y + y)
		zc.size = Vector2(w, h)
		zc.add_theme_constant_override("separation", 4)
		
		var notes = ["C4", "D4", "E4", "F4", "G4", "A4", "B4", "C5"]
		var notes_vn_db = {"C4":"Đô (C4)", "D4":"Rê (D4)", "E4":"Mi (E4)", "F4":"Fa (F4)",
						   "G4":"Sol (G4)", "A4":"La (A4)", "B4":"Si (B4)", "C5":"Đô♪ (C5)"}
		for note in notes:
			var btn = zc.get_node_or_null("Zone" + note) as Button
			if not btn: continue
			btn.focus_mode = Control.FOCUS_NONE
			
			var nc = note_colors.get(note, Color.WHITE)
			
			var bs = StyleBoxFlat.new()
			bs.bg_color = Color(nc.r, nc.g, nc.b, 0.06)
			bs.border_width_left = 2; bs.border_width_right = 2
			bs.border_color = Color(nc.r, nc.g, nc.b, 0.4)
			bs.corner_radius_top_left = 6; bs.corner_radius_top_right = 6
			bs.corner_radius_bottom_left = 6; bs.corner_radius_bottom_right = 6
			btn.add_theme_stylebox_override("normal", bs)
			btn.add_theme_stylebox_override("focus", bs)
			
			var bsp = StyleBoxFlat.new()
			bsp.bg_color = Color(nc.r, nc.g, nc.b, 0.4)
			bsp.border_width_left = 3; bsp.border_width_right = 3
			bsp.border_color = nc
			bsp.corner_radius_top_left = 6; bsp.corner_radius_top_right = 6
			bsp.corner_radius_bottom_left = 6; bsp.corner_radius_bottom_right = 6
			btn.add_theme_stylebox_override("pressed", bsp)
			btn.add_theme_stylebox_override("hover", bsp)
			
			var lbl = btn.get_node_or_null("ZoneLabel") as Label
			if not lbl:
				lbl = Label.new()
				lbl.name = "ZoneLabel"
				btn.add_child(lbl)
			lbl.text = notes_vn_db.get(note, note)
			lbl.add_theme_font_size_override("font_size", 18)
			lbl.add_theme_color_override("font_color", nc)
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
			lbl.offset_left = 0
			lbl.offset_top = 0
			lbl.offset_right = 0
			lbl.offset_bottom = 0

# ─── SÁO TRÚC LAYOUT ─────────────────────────────────────
func _layout_sao_truc(sq_x: float, sq_y: float, sq_size: float):
	var st_board = get_node_or_null("HUD/SimulatorBoard/SaoTrucBoard") as Control
	if not st_board or not st_board.visible: return
	
	st_board.set_anchors_preset(Control.PRESET_FULL_RECT)
	st_board.offset_left = 0; st_board.offset_top = 0
	st_board.offset_right = 0; st_board.offset_bottom = 0
	
	var img = st_board.get_node_or_null("InstrumentImage") as TextureRect
	if img:
		img.visible = true
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.set_anchors_preset(Control.PRESET_FULL_RECT)
		img.offset_left = 0; img.offset_top = 0
		img.offset_right = 0; img.offset_bottom = 0
		
	var flute_body = st_board.get_node_or_null("FluteBody") as Panel
	if flute_body:
		# Thân sáo trong suốt hoàn toàn, chỉ dùng để chứa các nút chạm lỗ
		flute_body.set_anchors_preset(Control.PRESET_TOP_LEFT)
		flute_body.position = Vector2(sq_x, sq_y)
		flute_body.size = Vector2(sq_size, sq_size)
		flute_body.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		
		# Ẩn HolesContainer cũ và chuyển các Hole1..6 ra ngoài thân sáo
		var hc = flute_body.get_node_or_null("HolesContainer") as VBoxContainer
		if hc:
			var holes = []
			for child in hc.get_children():
				if child is Button:
					holes.append(child)
			for h in holes:
				hc.remove_child(h)
				flute_body.add_child(h)
			hc.visible = false
			
		# Định vị các lỗ sáo bằng tay để trùng khớp 100% với ảnh sáo dọc
		var hole_positions = [0.136, 0.450, 0.517, 0.586, 0.654, 0.732]
		var hole_size = sq_size * 0.08
		
		for i in range(6):
			var btn = flute_body.get_node_or_null("Hole" + str(i + 1)) as Button
			if btn:
				btn.visible = true
				btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
				btn.size = Vector2(hole_size, hole_size)
				
				var y_pos = (hole_positions[i] * sq_size) - (hole_size / 2.0)
				var x_pos = (sq_size - hole_size) / 2.0
				btn.position = Vector2(x_pos, y_pos)
				btn.focus_mode = Control.FOCUS_NONE
				
				var lbl = btn.get_node_or_null("HoleNumLbl") as Label
				if not lbl:
					lbl = Label.new()
					lbl.name = "HoleNumLbl"
					btn.add_child(lbl)
				lbl.text = str(i + 1)
				lbl.add_theme_font_size_override("font_size", 20)
				lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
				lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
				lbl.offset_left = 0
				lbl.offset_top = 0
				lbl.offset_right = 0
				lbl.offset_bottom = 0
				
		_update_sao_hole_visuals()
		
	# Nút THỔI nằm ở phía dưới thân sáo
	var blow_btn = st_board.get_node_or_null("BlowBtn") as Button
	if blow_btn:
		var btn_w = sq_size * 0.65
		var btn_h = sq_size * 0.12
		var bx = sq_x + (sq_size - btn_w) / 2.0
		var by = sq_size - btn_h - (sq_size * 0.03)
		
		blow_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
		blow_btn.position = Vector2(bx, sq_y + by)
		blow_btn.size = Vector2(btn_w, btn_h)
		blow_btn.focus_mode = Control.FOCUS_NONE
		blow_btn.text = "💨 THỔI SÁO"
		blow_btn.add_theme_font_size_override("font_size", 30)
		
		var blow_style = StyleBoxFlat.new()
		blow_style.bg_color = Color(0.04, 0.28, 0.18, 0.95)
		blow_style.border_width_left = 3; blow_style.border_width_right = 3
		blow_style.border_width_top = 3; blow_style.border_width_bottom = 3
		blow_style.border_color = Color(1.0, 0.84, 0.0)
		blow_style.corner_radius_top_left = 25; blow_style.corner_radius_top_right = 25
		blow_style.corner_radius_bottom_left = 25; blow_style.corner_radius_bottom_right = 25
		blow_btn.add_theme_stylebox_override("normal", blow_style)
		blow_btn.add_theme_stylebox_override("focus", blow_style)
		
		var blow_p = StyleBoxFlat.new()
		blow_p.bg_color = Color(0.0, 0.85, 0.45)
		blow_p.border_width_left = 3; blow_p.border_width_right = 3
		blow_p.border_width_top = 3; blow_p.border_width_bottom = 3
		blow_p.border_color = Color(1.0, 1.0, 1.0)
		blow_p.corner_radius_top_left = 25; blow_p.corner_radius_top_right = 25
		blow_p.corner_radius_bottom_left = 25; blow_p.corner_radius_bottom_right = 25
		blow_btn.add_theme_stylebox_override("pressed", blow_p)
		blow_btn.add_theme_stylebox_override("hover", blow_p)

func _update_sao_hole_visuals():
	for i in range(1, 7):
		var btn = get_node_or_null("HUD/SimulatorBoard/SaoTrucBoard/FluteBody/Hole" + str(i)) as Button
		if not btn: continue
		
		var is_closed = btn.button_pressed
		var bs = StyleBoxFlat.new()
		var r = btn.size.x / 2.0
		bs.corner_radius_top_left = r; bs.corner_radius_top_right = r
		bs.corner_radius_bottom_left = r; bs.corner_radius_bottom_right = r
		
		if is_closed:
			# Đóng: ngón tay bịt lỗ sáo, hiện màu sẫm viền cam sáng nổi bật
			bs.bg_color = Color(0.12, 0.06, 0.03, 0.90)
			bs.border_width_left = 4; bs.border_width_right = 4
			bs.border_width_top = 4; bs.border_width_bottom = 4
			bs.border_color = Color(0.95, 0.35, 0.15)
			bs.shadow_color = Color(0.95, 0.35, 0.15, 0.55)
			bs.shadow_size = 10
		else:
			# Mở: viền xanh lá neon phát sáng
			bs.bg_color = Color(0, 0, 0, 0.15)
			bs.border_width_left = 4; bs.border_width_right = 4
			bs.border_width_top = 4; bs.border_width_bottom = 4
			bs.border_color = Color(0.15, 0.85, 0.45)
			bs.shadow_color = Color(0.15, 0.85, 0.45, 0.55)
			bs.shadow_size = 14
			
		btn.add_theme_stylebox_override("normal", bs)
		btn.add_theme_stylebox_override("hover", bs)
		btn.add_theme_stylebox_override("pressed", bs)

# ─── TRỐNG CHẦU LAYOUT ───────────────────────────────────
func _layout_trong(sq_x: float, sq_y: float, sq_size: float):
	var tr_board = get_node_or_null("HUD/SimulatorBoard/TrongBoard") as Control
	if not tr_board or not tr_board.visible: return
	
	tr_board.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr_board.offset_left = 0; tr_board.offset_top = 0
	tr_board.offset_right = 0; tr_board.offset_bottom = 0
	
	var img = tr_board.get_node_or_null("InstrumentImage") as TextureRect
	if img:
		img.visible = true
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.set_anchors_preset(Control.PRESET_FULL_RECT)
		img.offset_left = 0; img.offset_top = 0
		img.offset_right = 0; img.offset_bottom = 0
		
	var rim = tr_board.get_node_or_null("DrumRim") as Button
	if rim:
		# Đường kính vành trống: bằng khoảng 84% ảnh vuông
		var rim_d = sq_size * 0.84
		var rx = sq_x + (sq_size - rim_d) / 2.0
		var ry = (sq_size - rim_d) / 2.0
		
		rim.set_anchors_preset(Control.PRESET_TOP_LEFT)
		rim.position = Vector2(rx, sq_y + ry)
		rim.size = Vector2(rim_d, rim_d)
		rim.focus_mode = Control.FOCUS_NONE
		
		var rr = rim_d / 2.0
		var rim_style = StyleBoxFlat.new()
		rim_style.bg_color = Color(0, 0, 0, 0)
		rim_style.border_width_left = 4; rim_style.border_width_right = 4
		rim_style.border_width_top = 4; rim_style.border_width_bottom = 4
		rim_style.border_color = Color(0.85, 0.7, 0.22, 0.3)
		rim_style.corner_radius_top_left = rr; rim_style.corner_radius_top_right = rr
		rim_style.corner_radius_bottom_left = rr; rim_style.corner_radius_bottom_right = rr
		rim.add_theme_stylebox_override("normal", rim_style)
		rim.add_theme_stylebox_override("focus", rim_style)
		rim.add_theme_stylebox_override("hover", rim_style)
		
		var rim_p = StyleBoxFlat.new()
		rim_p.bg_color = Color(1.0, 0.9, 0.4, 0.22)
		rim_p.border_width_left = 6; rim_p.border_width_right = 6
		rim_p.border_width_top = 6; rim_p.border_width_bottom = 6
		rim_p.border_color = Color(1.0, 0.9, 0.4, 0.9)
		rim_p.corner_radius_top_left = rr; rim_p.corner_radius_top_right = rr
		rim_p.corner_radius_bottom_left = rr; rim_p.corner_radius_bottom_right = rr
		rim_p.shadow_color = Color(1.0, 0.9, 0.4, 0.45)
		rim_p.shadow_size = 20
		rim.add_theme_stylebox_override("pressed", rim_p)
		
		var rl = rim.get_node_or_null("RimLabel") as Label
		if not rl:
			rl = Label.new()
			rl.name = "RimLabel"
			rim.add_child(rl)
		rl.text = "CẮC (Vành Trống)"
		rl.add_theme_font_size_override("font_size", 22)
		rl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4, 0.75))
		rl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		rl.offset_left = 0; rl.offset_top = -50
		rl.offset_right = 0; rl.offset_bottom = -15
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			
		var center = rim.get_node_or_null("DrumCenter") as Button
		if center:
			# Đường kính tâm trống: khoảng 62%
			var center_d = sq_size * 0.62
			var cx = (rim_d - center_d) / 2.0
			var cy = (rim_d - center_d) / 2.0
			
			center.set_anchors_preset(Control.PRESET_TOP_LEFT)
			center.position = Vector2(cx, cy)
			center.size = Vector2(center_d, center_d)
			center.focus_mode = Control.FOCUS_NONE
			
			var cr = center_d / 2.0
			var center_style = StyleBoxFlat.new()
			center_style.bg_color = Color(0, 0, 0, 0)
			center_style.corner_radius_top_left = cr; center_style.corner_radius_top_right = cr
			center_style.corner_radius_bottom_left = cr; center_style.corner_radius_bottom_right = cr
			center.add_theme_stylebox_override("normal", center_style)
			center.add_theme_stylebox_override("focus", center_style)
			center.add_theme_stylebox_override("hover", center_style)
			
			var center_p = StyleBoxFlat.new()
			center_p.bg_color = Color(0.95, 0.35, 0.15, 0.25)
			center_p.border_width_left = 5; center_p.border_width_right = 5
			center_p.border_width_top = 5; center_p.border_width_bottom = 5
			center_p.border_color = Color(0.95, 0.35, 0.15, 0.9)
			center_p.corner_radius_top_left = cr; center_p.corner_radius_top_right = cr
			center_p.corner_radius_bottom_left = cr; center_p.corner_radius_bottom_right = cr
			center_p.shadow_color = Color(0.95, 0.35, 0.15, 0.5)
			center_p.shadow_size = 25
			center.add_theme_stylebox_override("pressed", center_p)
			
			var cl = center.get_node_or_null("CenterLabel") as Label
			if not cl:
				cl = Label.new()
				cl.name = "CenterLabel"
				center.add_child(cl)
			cl.text = "TÙNG\n(Mặt Trống)"
			cl.add_theme_font_size_override("font_size", 36)
			cl.add_theme_color_override("font_color", Color(0.95, 0.35, 0.15, 0.8))
			cl.set_anchors_preset(Control.PRESET_FULL_RECT)
			cl.offset_left = 0
			cl.offset_top = 0
			cl.offset_right = 0
			cl.offset_bottom = 0
			cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

# ─── FLOATING LABELS ─────────────────────────────────────
func _create_floating_label_pool():
	var hud = $HUD
	for i in range(MAX_FLOATING_LABELS):
		var lbl = Label.new()
		lbl.name = "FloatingNote" + str(i)
		lbl.add_theme_font_size_override("font_size", 80)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.0))
		lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
		lbl.add_theme_constant_override("shadow_offset_x", 3)
		lbl.add_theme_constant_override("shadow_offset_y", 3)
		lbl.add_theme_constant_override("shadow_outline_size", 8)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.custom_minimum_size = Vector2(220, 90)
		lbl.position = Vector2(-500, -500)
		lbl.modulate = Color(1, 1, 1, 0)
		lbl.z_index = 110
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud.add_child(lbl)
		floating_labels.append(lbl)

func _spawn_ripple(screen_pos: Vector2, color: Color):
	var hud = $HUD
	var ripple = ColorRect.new()
	ripple.color = Color(color.r, color.g, color.b, 0.0)
	ripple.size = Vector2(24, 24)
	ripple.position = screen_pos - Vector2(12, 12)
	ripple.z_index = 95
	ripple.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(ripple)
	var t = create_tween().set_parallel(true)
	t.tween_property(ripple, "size", Vector2(200, 200), 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(ripple, "position", screen_pos - Vector2(100, 100), 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(ripple, "color", Color(color.r, color.g, color.b, 0.55), 0.08)
	t.chain().tween_property(ripple, "color", Color(color.r, color.g, color.b, 0.0), 0.38)
	t.chain().tween_callback(ripple.queue_free)

func _show_floating_note(screen_pos: Vector2, note_key: String):
	var lbl = floating_labels[0]
	floating_labels.remove_at(0)
	floating_labels.append(lbl)
	var note_vn = note_names_vn.get(note_key, note_key)
	var color = note_colors.get(note_key, Color.WHITE)
	lbl.text = note_vn
	lbl.add_theme_color_override("font_color", color)
	lbl.position = screen_pos - Vector2(110, 45)
	lbl.modulate = Color(1, 1, 1, 1.0)
	lbl.scale = Vector2(1.4, 1.4)
	var t = create_tween().set_parallel(true)
	t.tween_property(lbl, "position:y", lbl.position.y - 100, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(lbl, "scale", Vector2(1.0, 1.0), 0.18).set_trans(Tween.TRANS_BACK)
	t.chain().tween_property(lbl, "modulate:a", 0.0, 0.45).set_trans(Tween.TRANS_QUAD)

func _flash_screen(color: Color, alpha: float = 0.2):
	pass # Vô hiệu hóa nhấp nháy màn hình theo yêu cầu của người dùng để tránh rối mắt

func _flash_instrument_light(note_key: String):
	var light = $LanternLight as OmniLight3D
	if not light: return
	# Giữ nguyên màu vàng ấm mặc định của đèn, chỉ nhấp nháy cường độ sáng chứ không đổi màu sắc nhảy múa
	var t = create_tween()
	t.tween_property(light, "light_energy", 9.0, 0.04)
	t.tween_property(light, "light_energy", 3.0, 0.25)

func _auto_demo_on_start():
	if not is_inside_tree(): return
	var notes_demo : Array = []
	match Global.current_instrument:
		"dan_tranh": notes_demo = ["C4", "E4", "G4", "C5"]
		"dan_bau":   notes_demo = ["C4", "G4", "C5"]
		"sao_truc":  notes_demo = ["C4", "G4", "C5"]
		"trong":     notes_demo = ["C4", "G4", "C4"]
	
	var demo_intervals = {
		"dan_tranh": 0.35,
		"dan_bau": 0.65,
		"sao_truc": 0.50,
		"trong": 0.40
	}
	var interval = demo_intervals.get(Global.current_instrument, 0.42)
	
	var t = create_tween()
	t.tween_callback(func():
		timing_label.text = "🎵 Demo — hãy chạm vào nhạc cụ!"
		timing_label.modulate = Color(0.4, 1.0, 0.4)
	)
	for n in notes_demo:
		var capture = n
		t.tween_callback(func():
			play_note_audio(capture)
			play_instrument_hit_animation(capture, 100.0)
		)
		t.tween_interval(interval)
	t.tween_callback(func():
		timing_label.text = "Chạm vào nhạc cụ bên dưới! ✦"
		timing_label.modulate = Color(1.0, 0.84, 0.0)
	)

# ─── AUDIO ───────────────────────────────────────────────
func load_audio_assets():
	audio_streams.clear()
	var inst = Global.current_instrument
	var notes = ["C4", "D4", "E4", "F4", "G4", "A4", "B4", "C5"]
	for note in notes:
		var path = "res://audio/" + inst + "_" + note + ".wav"
		if ResourceLoader.exists(path):
			audio_streams[note] = load(path)

# ─── INSTRUMENT POSE ─────────────────────────────────────
func setup_instrument_pose():
	dan_tranh.visible = false
	dan_bau.visible = false
	sao_truc.visible = false
	trong_chau.visible = false
	
	var dt_board = get_node_or_null("HUD/SimulatorBoard/DanTranhBoard")
	var db_board = get_node_or_null("HUD/SimulatorBoard/DanBauBoard")
	var st_board = get_node_or_null("HUD/SimulatorBoard/SaoTrucBoard")
	var tr_board = get_node_or_null("HUD/SimulatorBoard/TrongBoard")
	if dt_board: dt_board.visible = false
	if db_board: db_board.visible = false
	if st_board: st_board.visible = false
	if tr_board: tr_board.visible = false
	
	# Reset NoteHighway for all instruments by default
	var nh = get_node_or_null("HUD/NoteHighway") as Control
	if nh:
		nh.set_anchors_preset(Control.PRESET_FULL_RECT)
		nh.anchor_top = 0.0
		nh.anchor_bottom = 1.0
		nh.offset_top = 120
		nh.offset_bottom = 0

	var lesson_suffix = " — " + Global.current_lesson_name
	match Global.current_instrument:
		"dan_tranh":
			dan_tranh.visible = true
			var sim_board = get_node_or_null("HUD/SimulatorBoard")
			if sim_board: sim_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
			
			if dt_board: 
				dt_board.visible = true
				dt_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var img = dt_board.get_node_or_null("InstrumentImage")
				if img: img.visible = false # Ẩn hình ảnh 2D dọc để lộ model 3D xoay ngang
				
				var sc = dt_board.get_node_or_null("StringsContainer") as Control
				if sc: sc.mouse_filter = Control.MOUSE_FILTER_IGNORE
				

				
				# Cập nhật tên nốt lên các dây đàn (nút bấm)
				var notes_map = {"C4":"Đô (C4)", "D4":"Rê (D4)", "E4":"Mi (E4)", "F4":"Fa (F4)", "G4":"Sol (G4)", "A4":"La (A4)", "B4":"Si (B4)", "C5":"Đô (C5)"}
				var note_to_key = {"C4":"A", "D4":"S", "E4":"D", "F4":"F", "G4":"G", "A4":"H", "B4":"J", "C5":"K"}
				for note in notes_map.keys():
					var btn = dt_board.get_node_or_null("StringsContainer/String" + note) as Button
					if btn:
						btn.text = "   " + notes_map[note] + "  [Phím " + note_to_key[note] + "]   "
						btn.alignment = HORIZONTAL_ALIGNMENT_RIGHT
						# Bỏ chặn chuột trên Button 2D để thao tác Drag (vuốt dây) rơi xuyên qua tới CharacterArea 3D!
						btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
						var vline = btn.get_node_or_null("StringVisualLine")
						if vline: vline.visible = false
				
			# Giữ nguyên góc quay ban đầu để dây đàn nằm ngang (trục X)
			dan_tranh.rotation_degrees = Vector3(0, 0, 0)
			# Đặt camera nhìn thẳng từ trên xuống ngay phía trên Đàn Tranh (vì đàn nằm ở Y=0.74, Z=0.5)
			camera.position = Vector3(0.0, 1.1, 0.5)
			camera.rotation_degrees = Vector3(-90, 0, 0)
			simulator_notice.text = "ĐÀN TRANH" + lesson_suffix
		"dan_bau":
			dan_bau.visible = true
			if db_board: db_board.visible = true
			camera.position = Vector3(0.0, 1.1, 1.1)
			camera.rotation = Vector3(-0.45, 0.0, 0.0)
			simulator_notice.text = "ĐÀN BẦU" + lesson_suffix
		"sao_truc":
			sao_truc.visible = true
			if st_board: st_board.visible = true
			camera.position = Vector3(0.0, 0.95, 0.75)
			camera.rotation = Vector3(-0.6, 0.0, 0.0)
			for i in range(1, 7):
				var hole = sao_truc.get_node("Hole" + str(i)) as MeshInstance3D
				if hole: hole.material_override = mat_hole_open
			simulator_notice.text = "SÁO TRÚC" + lesson_suffix
		"trong":
			trong_chau.visible = true
			if tr_board: tr_board.visible = true
			camera.position = Vector3(0.0, 0.85, 0.9)
			camera.rotation = Vector3(-0.45, 0.0, 0.0)
			simulator_notice.text = "TRỐNG CHẦU" + lesson_suffix
			
	_on_simulator_board_resized()


# ─── VIRTUAL KEYPAD ───────────────────────────────────────
func setup_virtual_keypad_signals():
	var notes = ["C4", "D4", "E4", "F4", "G4", "A4", "B4", "C5"]
	
	for note in notes:
		var dt_path = "HUD/SimulatorBoard/DanTranhBoard/StringsContainer/String" + note
		if has_node(dt_path):
			var btn = get_node(dt_path) as Button
			if not btn.pressed.is_connected(_on_pad_pressed_2d):
				btn.pressed.connect(_on_pad_pressed_2d.bind(note))
	
	for note in notes:
		var db_path = "HUD/SimulatorBoard/DanBauBoard/ZonesContainer/Zone" + note
		if has_node(db_path):
			var btn = get_node(db_path) as Button
			if not btn.pressed.is_connected(_on_pad_pressed_2d):
				btn.pressed.connect(_on_pad_pressed_2d.bind(note))
	
	# Kết nối lỗ sáo trực tiếp trên FluteBody vì đã được reparent
	for i in range(1, 7):
		var hole_path = "HUD/SimulatorBoard/SaoTrucBoard/FluteBody/Hole" + str(i)
		if has_node(hole_path):
			var btn = get_node(hole_path) as Button
			if not btn.toggled.is_connected(_on_sao_hole_toggled):
				btn.toggled.connect(_on_sao_hole_toggled)
	
	var blow_path = "HUD/SimulatorBoard/SaoTrucBoard/BlowBtn"
	if has_node(blow_path):
		var btn = get_node(blow_path) as Button
		if not btn.pressed.is_connected(_on_blow_btn_pressed):
			btn.pressed.connect(_on_blow_btn_pressed)
	
	var drum_center_path = "HUD/SimulatorBoard/TrongBoard/DrumRim/DrumCenter"
	if has_node(drum_center_path):
		var btn = get_node(drum_center_path) as Button
		if not btn.pressed.is_connected(_on_pad_pressed_2d):
			btn.pressed.connect(_on_pad_pressed_2d.bind("C4"))
	
	var drum_rim_path = "HUD/SimulatorBoard/TrongBoard/DrumRim"
	if has_node(drum_rim_path):
		var btn = get_node(drum_rim_path) as Button
		if not btn.pressed.is_connected(_on_pad_pressed_2d):
			btn.pressed.connect(_on_pad_pressed_2d.bind("G4"))
	
	var stick = get_node_or_null("HUD/SimulatorBoard/DanBauBoard/StickVisual")
	if stick:
		if not stick.gui_input.is_connected(_on_stick_gui_input):
			stick.gui_input.connect(_on_stick_gui_input)

# ─── PAD PRESSED ─────────────────────────────────────────
func _on_pad_pressed_2d(note_key: String):
	var screen_center = get_viewport().get_visible_rect().size / 2.0
	var btn_pos : Vector2 = screen_center
	
	match Global.current_instrument:
		"dan_tranh":
			var btn = get_node_or_null("HUD/SimulatorBoard/DanTranhBoard/StringsContainer/String" + note_key) as Button
			if btn: btn_pos = btn.get_global_rect().get_center()
		"dan_bau":
			var btn = get_node_or_null("HUD/SimulatorBoard/DanBauBoard/ZonesContainer/Zone" + note_key) as Button
			if btn: btn_pos = btn.get_global_rect().get_center()
		"trong":
			if note_key == "C4":
				var btn = get_node_or_null("HUD/SimulatorBoard/TrongBoard/DrumRim/DrumCenter") as Button
				if btn: btn_pos = btn.get_global_rect().get_center()
			else:
				var btn = get_node_or_null("HUD/SimulatorBoard/TrongBoard/DrumRim") as Button
				if btn: btn_pos = btn.get_global_rect().get_center()
	
	_on_pad_pressed(note_key, btn_pos)

func _on_pad_pressed(note_key: String, screen_pos: Vector2 = Vector2(-1, -1)):
	var vp_center = get_viewport().get_visible_rect().size / 2.0
	var use_pos = screen_pos if screen_pos.x >= 0 else vp_center
	
	var active_btn: Button = null
	match Global.current_instrument:
		"dan_tranh":
			active_btn = get_node_or_null("HUD/SimulatorBoard/DanTranhBoard/StringsContainer/String" + note_key)
		"dan_bau":
			active_btn = get_node_or_null("HUD/SimulatorBoard/DanBauBoard/ZonesContainer/Zone" + note_key)
		"trong":
			if note_key == "C4":
				active_btn = get_node_or_null("HUD/SimulatorBoard/TrongBoard/DrumRim/DrumCenter")
			else:
				active_btn = get_node_or_null("HUD/SimulatorBoard/TrongBoard/DrumRim")
		"sao_truc":
			active_btn = get_node_or_null("HUD/SimulatorBoard/SaoTrucBoard/BlowBtn")
	
	if active_btn:
		active_btn.pivot_offset = active_btn.size / 2.0
		var bt = create_tween()
		bt.tween_property(active_btn, "scale", Vector2(1.08, 1.08), 0.05)
		bt.tween_property(active_btn, "scale", Vector2(1.0, 1.0), 0.09)
	
	# Sử dụng hiệu ứng sóng tròn màu trắng vàng trung tính thay vì đổi màu liên tục
	var nc = Color(1.0, 0.9, 0.7, 0.6)
	_spawn_ripple(use_pos, nc)
	
	if note_highway and note_highway.is_playing:
		var handled = note_highway.handle_input(note_key)
		if handled:
			_show_floating_note(use_pos, note_key)
			_flash_instrument_light(note_key)
			if combo >= 5: _flash_screen(nc, 0.07)
			# trigger_hit is called via _on_highway_note_hit
		else:
			play_note_audio(note_key)
			play_instrument_hit_animation(note_key, 50.0)
	else:
		_show_floating_note(use_pos, note_key)
		_flash_instrument_light(note_key)
		if combo >= 5: _flash_screen(nc, 0.07)
		trigger_hit(note_names_vn.get(note_key, note_key), randf_range(88.0, 100.0), note_key)

# ─── SÁO TRÚC ────────────────────────────────────────────
func update_3d_flute_holes_from_ui():
	for i in range(6):
		var hole_btn = get_node_or_null("HUD/SimulatorBoard/SaoTrucBoard/FluteBody/Hole" + str(i + 1)) as Button
		var hole_mesh = sao_truc.get_node_or_null("Hole" + str(i + 1)) as MeshInstance3D
		if hole_btn and hole_mesh:
			hole_mesh.material_override = mat_hole_closed if hole_btn.button_pressed else mat_hole_open

func get_sao_note_from_fingering() -> String:
	var current = []
	for i in range(1, 7):
		var hole_btn = get_node_or_null("HUD/SimulatorBoard/SaoTrucBoard/FluteBody/Hole" + str(i)) as Button
		current.append(1 if (hole_btn and hole_btn.button_pressed) else 0)
	for note in sao_fingering:
		var chart = sao_fingering[note]
		var ok = true
		for i in range(6):
			if chart[i] != current[i]: ok = false; break
		if ok: return note
	return ""

func _on_sao_hole_toggled(_is_toggled: bool):
	update_3d_flute_holes_from_ui()
	_update_sao_hole_visuals()

func _on_blow_btn_pressed():
	var detected = get_sao_note_from_fingering()
	if detected != "":
		var vp_center = get_viewport().get_visible_rect().size / 2.0
		_on_pad_pressed(detected, vp_center)
	else:
		timing_label.text = "SAI THẾ BẤM! ✗"
		timing_label.modulate = Color(1.0, 0.4, 0.0)
		note_label.text = "---"
		trigger_miss()

# ─── IDLE & PROCESS ──────────────────────────────────────
func start_idle_animation():
	if idle_tween: idle_tween.kill()

func _process(delta):
	# Update progress bar to show current XP progress towards next level
	var cur_xp = Global.game_data.get("xp", 0)
	var needed = Global.game_data.get("xp_needed", 100)
	progress_bar.value = float(cur_xp) / needed * 100.0

# ─── INPUT ───────────────────────────────────────────────
func _input(event):
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		if rhythm_keys.has(event.keycode):
			var vp_center = get_viewport().get_visible_rect().size / 2.0
			_on_pad_pressed(rhythm_keys[event.keycode], vp_center)
		elif event.keycode == KEY_ESCAPE:
			_on_back_button_pressed()
		elif event.keycode == KEY_SPACE:
			if Global.current_instrument == "sao_truc":
				_on_blow_btn_pressed()

func _unhandled_input(event):
	var is_click = (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed)
	var is_drag  = (event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	var is_touch = (event is InputEventScreenTouch and event.pressed)
	var is_tdrag = event is InputEventScreenDrag
	
	if is_click or is_drag or is_touch or is_tdrag:
		if Global.current_instrument == "dan_tranh":
			var dt_board = get_node_or_null("HUD/SimulatorBoard/DanTranhBoard")
			if dt_board and dt_board.visible:
				var notes_list = ["C4", "D4", "E4", "F4", "G4", "A4", "B4", "C5"]
				for i in range(notes_list.size()):
					var note = notes_list[i]
					var btn = dt_board.get_node_or_null("StringsContainer/String" + note) as Button
					if btn and btn.get_global_rect().has_point(event.position):
						if is_click or is_touch or i != last_pluck_string_idx:
							last_pluck_string_idx = i
							_on_pad_pressed(note, event.position)
						break

# ─── HIT / MISS ──────────────────────────────────────────
func trigger_hit(note_name: String, precision: float, note_key: String = ""):
	total_notes += 1; hit_notes += 1; combo += 1
	if combo > max_combo: max_combo = combo
	accuracy = ((accuracy * (total_notes - 1)) + precision) / total_notes
	note_label.text = note_name
	
	var is_lvl_up = Global.add_xp(5)
	
	if is_lvl_up:
		timing_label.text = "LÊN CẤP! LEVEL " + str(Global.game_data.get("level", 0)) + "! 🌟"
		timing_label.modulate = Color(1.0, 0.84, 0.0) # Gold
		var bt = create_tween()
		bt.tween_property(timing_label, "scale", Vector2(1.8, 1.8), 0.15).set_trans(Tween.TRANS_BACK)
		bt.tween_property(timing_label, "scale", Vector2(1.0, 1.0), 0.2)
	else:
		if   precision >= 95.0: timing_label.text = "PERFECT! ✦"; timing_label.modulate = Color(0.0, 1.0, 1.0)
		elif precision >= 85.0: timing_label.text = "GREAT ✦";    timing_label.modulate = Color(0.4, 1.0, 0.4)
		else:                   timing_label.text = "GOOD";        timing_label.modulate = Color(1.0, 1.0, 0.2)
	
	var raw_note = note_key if note_key != "" else note_name
	play_note_audio(raw_note)
	play_instrument_hit_animation(raw_note, precision)
	update_ui()


func play_note_audio(note_key: String):
	if audio_streams.has(note_key):
		var p = AudioStreamPlayer.new()
		add_child(p)
		p.stream = audio_streams[note_key]
		if Global.current_instrument == "dan_bau":
			active_db_player = p
			db_base_pitch = 1.0
			p.pitch_scale = 1.0 + db_bend_angle
		elif Global.current_instrument == "dan_tranh":
			active_dt_players.append(p)
			
		p.play()
		p.finished.connect(func():
			if active_db_player == p: active_db_player = null
			if Global.current_instrument == "dan_tranh": active_dt_players.erase(p)
			p.queue_free()
		)

func trigger_miss():
	total_notes += 1; combo = 0
	accuracy = (accuracy * (total_notes - 1)) / total_notes
	note_label.text = "---"
	timing_label.text = "MISS ✗"
	timing_label.modulate = Color(1.0, 0.2, 0.2)
	play_character_miss_animation()
	update_ui()

# ─── ANIMATIONS ──────────────────────────────────────────
func play_instrument_hit_animation(note_key: String, precision: float):
	if action_tween: action_tween.kill()
	if idle_tween:   idle_tween.pause()
	action_tween = create_tween()
	
	match Global.current_instrument:
		"dan_tranh":
			var str_node = dan_tranh.get_node_or_null("String" + note_key) as MeshInstance3D
			if str_node:
				# Chỉ rung dây đàn vật lý, không thay đổi màu sắc phát sáng của dây đàn
				action_tween.tween_property(str_node, "position:y", 0.09, 0.03)
				action_tween.tween_property(str_node, "position:y", 0.03, 0.03)
				action_tween.tween_property(str_node, "position:y", 0.07, 0.03)
				action_tween.tween_property(str_node, "position:y", 0.05, 0.05)
			action_tween.parallel().tween_property(dan_tranh, "rotation:z", 0.03, 0.04)
			action_tween.tween_property(dan_tranh, "rotation:z", 0.0, 0.09)
		
		"dan_bau":
			if abs(db_bend_angle) <= 0.01:
				var ta = dan_bau_angles.get(note_key, -0.1)
				action_tween.parallel().tween_property(dan_bau_stick, "rotation:y", ta, 0.06).set_trans(Tween.TRANS_QUAD)
				var sv = get_node_or_null("HUD/SimulatorBoard/DanBauBoard/StickVisual")
				if sv:
					action_tween.parallel().tween_property(sv, "rotation", (ta + 0.17) * 1.5, 0.06)
					action_tween.tween_property(sv, "rotation", 0.0, 0.15).set_trans(Tween.TRANS_SINE)
				action_tween.tween_property(dan_bau_stick, "rotation:y", -0.17, 0.15).set_trans(Tween.TRANS_SINE)
			var str_node = dan_bau.get_node_or_null("String") as MeshInstance3D
			if str_node:
				action_tween.parallel().tween_property(str_node, "position:y", 0.09, 0.03)
				action_tween.tween_property(str_node, "position:y", 0.04, 0.03)
				action_tween.tween_property(str_node, "position:y", 0.06, 0.04)
		
		"sao_truc":
			var chart = sao_fingering.get(note_key, [0,0,0,0,0,0])
			for i in range(6):
				var hm = sao_truc.get_node_or_null("Hole" + str(i+1)) as MeshInstance3D
				if hm: hm.material_override = mat_hole_closed if chart[i]==1 else mat_hole_open
				var hb = get_node_or_null("HUD/SimulatorBoard/SaoTrucBoard/FluteBody/Hole" + str(i+1)) as Button
				if hb: hb.set_pressed_no_signal(chart[i] == 1)
			_update_sao_hole_visuals()
			action_tween.parallel().tween_property(sao_truc, "rotation:z", 0.04, 0.04)
			action_tween.tween_property(sao_truc, "rotation:z", -0.02, 0.06)
			action_tween.tween_property(sao_truc, "rotation:z", 0.0, 0.06)
		
		"trong":
			var sc_target = Vector3(1.12, 0.88, 1.12) if note_key == "C4" else Vector3(1.06, 0.94, 1.06)
			action_tween.parallel().tween_property(trong_chau, "scale", sc_target, 0.04).set_trans(Tween.TRANS_QUAD)
			action_tween.tween_property(trong_chau, "scale", Vector3(1, 1, 1), 0.1)
	
	action_tween.tween_callback(func(): if idle_tween: idle_tween.play())

func play_character_miss_animation():
	if action_tween: action_tween.kill()
	if idle_tween:   idle_tween.pause()
	action_tween = create_tween()
	var ox = camera.position.x
	action_tween.tween_property(camera, "position:x", ox + 0.06, 0.04)
	action_tween.tween_property(camera, "position:x", ox - 0.06, 0.04)
	action_tween.tween_property(camera, "position:x", ox + 0.03, 0.03)
	action_tween.tween_property(camera, "position:x", ox, 0.03)
	action_tween.tween_callback(func(): if idle_tween: idle_tween.play())

# ─── UI ──────────────────────────────────────────────────
func update_ui():
	accuracy_label.text = "%.1f%%" % accuracy
	combo_label.text = "%d" % combo

func _on_back_button_pressed():
	get_tree().change_scene_to_file("res://scenes/main_app.tscn")

# ─── 3D DIRECT TOUCH ─────────────────────────────────────
func _on_character_area_input_event(_cam, event, pos_vec, _normal, _shape):
	var is_click = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	var is_drag  = event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var is_touch = event is InputEventScreenTouch and event.pressed
	var is_tdrag = event is InputEventScreenDrag
	
	if is_click or is_touch or is_drag or is_tdrag:
		var notes_list = ["C4", "D4", "E4", "F4", "G4", "A4", "B4", "C5"]
		var clicked_note = ""
		var sp : Vector2 = Vector2.ZERO
		if event is InputEventMouseButton or event is InputEventMouseMotion:
			sp = event.position
		elif event is InputEventScreenTouch or event is InputEventScreenDrag:
			sp = event.position
		
		match Global.current_instrument:
			"dan_tranh":
				pass # Handled by _unhandled_input using 2D screen positions for perfect UI alignment
			"dan_bau":
				var lp = dan_bau.to_local(pos_vec)
				var t = clamp((lp.x + 0.5) / 1.0, 0.0, 0.99)
				var idx = int(t * 8)
				if is_click or is_touch or idx != last_pluck_string_idx:
					last_pluck_string_idx = idx
					clicked_note = notes_list[idx]
			"sao_truc":
				if is_click or is_touch:
					var lp = sao_truc.to_local(pos_vec)
					var t = clamp((lp.y + 0.3) / 0.7, 0.0, 0.99)
					var idx = int(t * 6)
					var hb = get_node_or_null("HUD/SimulatorBoard/SaoTrucBoard/FluteBody/Hole" + str(idx+1)) as Button
					if hb:
						hb.button_pressed = not hb.button_pressed
						update_3d_flute_holes_from_ui()
						_update_sao_hole_visuals()
						_spawn_ripple(sp, Color(0.0, 0.8, 0.4) if not hb.button_pressed else Color(0.9, 0.3, 0.1))
			"trong":
				if is_click or is_touch or is_drag or is_tdrag:
					var lp = trong_chau.to_local(pos_vec)
					clicked_note = "G4" if Vector2(lp.x, lp.z).length() > 0.25 else "C4"
		
		if clicked_note != "":
			_on_pad_pressed(clicked_note, sp)
	
	if (event is InputEventMouseButton and not event.pressed) or (event is InputEventScreenTouch and not event.pressed):
		last_pluck_string_idx = -1

# ─── DAN BAU STICK DRAG ──────────────────────────────────
func _on_stick_gui_input(event):
	if event is InputEventScreenDrag or (event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		db_bend_angle = clamp(db_bend_angle + event.relative.x * 0.002, -0.45, 0.45)
		var sv = get_node_or_null("HUD/SimulatorBoard/DanBauBoard/StickVisual")
		if sv:
			sv.pivot_offset = Vector2(sv.size.x / 2.0, sv.size.y)
			sv.rotation = db_bend_angle
		if is_instance_valid(dan_bau_stick):
			dan_bau_stick.rotation.y = db_bend_angle
		if is_instance_valid(active_db_player) and active_db_player.playing:
			active_db_player.pitch_scale = 1.0 + db_bend_angle * 1.1
	
	elif (event is InputEventMouseButton and not event.pressed) or (event is InputEventScreenTouch and not event.pressed):
		var sv = get_node_or_null("HUD/SimulatorBoard/DanBauBoard/StickVisual")
		var rt = create_tween().set_parallel(true)
		rt.tween_property(self, "db_bend_angle", 0.0, 0.2).set_trans(Tween.TRANS_SINE)
		if sv: rt.tween_property(sv, "rotation", 0.0, 0.2).set_trans(Tween.TRANS_SINE)
		if is_instance_valid(dan_bau_stick):
			rt.tween_property(dan_bau_stick, "rotation:y", -0.17, 0.2).set_trans(Tween.TRANS_SINE)
		rt.finished.connect(func():
			if is_instance_valid(active_db_player) and active_db_player.playing:
				active_db_player.pitch_scale = db_base_pitch
		)

# ─── KEYPAD TOGGLE (Toggle SimulatorBoard) ───────────────
func _on_keypad_toggle_pressed():
	var board = get_node_or_null("HUD/SimulatorBoard")
	var toggle_btn = get_node_or_null("HUD/Header/KeypadToggleBtn") as Button
	if not board or not toggle_btn: return
	board.visible = not board.visible
	toggle_btn.text = "ẨN PHÍM" if board.visible else "HIỆN PHÍM"
