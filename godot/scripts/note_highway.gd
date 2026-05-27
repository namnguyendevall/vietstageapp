extends Control
class_name NoteHighway

signal note_hit(precision: float, note_key: String)
signal note_missed()
signal song_finished()

# Layout
@export var scroll_speed : float = 400.0 # pixels per second
@export var hit_zone_x : float = 150.0
@export var auto_play : bool = true # Bật tiếng auto-play cho tutorial

# Colors matching practice_hud_3d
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

# State
var is_playing : bool = false
var song_time : float = 0.0
var song_data : Array = [] # [{time: 1.0, note: "C4"}, ...]
var active_notes : Array = []
var custom_y_coords : Dictionary = {}

@onready var notes_container = $NotesContainer
@onready var hit_line = $HitLine

func _ready():
	hit_line.position.x = hit_zone_x
	set_process(false)

func start_song(data: Array):
	song_data = data.duplicate()
	song_time = -1.5 # Start slightly negative to give 1.5s delay before first notes appear if they are at t=0
	is_playing = true
	
	# Clear existing
	for child in notes_container.get_children():
		child.queue_free()
	active_notes.clear()
	
	# Pre-spawn all notes
	for note_info in song_data:
		_spawn_note(note_info["time"], note_info["note"])
		
	set_process(true)

func _spawn_note(time: float, note_key: String):
	var note_node = ColorRect.new()
	var size = 46.0
	note_node.size = Vector2(size, size)
	note_node.pivot_offset = Vector2(size/2, size/2)
	note_node.color = Color(0, 0, 0, 0)
	note_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	# Clean premium gold color (from our theme)
	var theme_gold = Color(0.91, 0.76, 0.46)
	
	# Style rounded corners
	var sb = StyleBoxFlat.new()
	sb.bg_color = theme_gold
	sb.corner_radius_top_left = 23
	sb.corner_radius_top_right = 23
	sb.corner_radius_bottom_left = 23
	sb.corner_radius_bottom_right = 23
	sb.shadow_size = 4
	sb.shadow_color = Color(0, 0, 0, 0.4)
	var panel = Panel.new()
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note_node.add_child(panel)
	
	var lbl = Label.new()
	var note_names_vn = {
		"C4": "Đô", "D4": "Rê", "E4": "Mi", "F4": "Fa",
		"G4": "Sol", "A4": "La", "B4": "Si", "C5": "Đô♪"
	}
	lbl.text = note_names_vn.get(note_key, note_key)
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_color_override("font_color", Color.BLACK)
	lbl.add_theme_font_size_override("font_size", 18)
	note_node.add_child(lbl)
	
	notes_container.add_child(note_node)
	
	# We store metadata for processing
	var note_dict = {
		"node": note_node,
		"time": time,
		"note": note_key,
		"hit": false,
		"missed": false
	}
	active_notes.append(note_dict)
	
	# Initial position
	_update_note_position(note_dict)

func get_note_y(note_key: String) -> float:
	if Global.current_instrument == "dan_tranh":
		if custom_y_coords.has(note_key):
			return custom_y_coords[note_key] - 23.0 # 23 is half note size
		var notes = ["C4", "D4", "E4", "F4", "G4", "A4", "B4", "C5"]
		var idx = notes.find(note_key)
		if idx == -1: idx = 0
		var h = self.size.y
		var step = h / 8.0
		return step * idx + step / 2.0 - 23.0
	else:
		return self.size.y / 2.0 - 23.0

func _update_note_position(note_dict: Dictionary):
	if note_dict["hit"] or note_dict["missed"]:
		return
		
	var time_diff = note_dict["time"] - song_time
	# x = hit_zone_x + time_diff * scroll_speed
	var x_pos = hit_zone_x + time_diff * scroll_speed
	
	var y_pos = get_note_y(note_dict["note"])
	note_dict["node"].position = Vector2(x_pos, y_pos)

func _process(delta):
	if not is_playing: return
	
	song_time += delta
	
	var all_done = true
	for note_dict in active_notes:
		if note_dict["hit"] or note_dict["missed"]:
			continue
			
		all_done = false
		_update_note_position(note_dict)
		
		# Check auto play
		var time_diff = note_dict["time"] - song_time
		if auto_play and time_diff <= 0.0:
			_hit_note_visual(note_dict, 100.0) # 100% precision
			continue
			
		# Check for miss (if note goes too far left behind hit zone)
		if time_diff < -0.35: # Miss threshold (0.35s late)
			note_dict["missed"] = true
			note_dict["node"].modulate.a = 0.3 # Fade out
			emit_signal("note_missed")
			
	if all_done and song_time > song_data.back()["time"] + 2.0:
		is_playing = false
		set_process(false)
		emit_signal("song_finished")

# Called by HUD when user presses a note
func handle_input(note_key: String) -> bool:
	if not is_playing: return false
	
	# Find closest active note matching note_key
	var closest_note = null
	var closest_diff = 999.0
	
	for note_dict in active_notes:
		if note_dict["hit"] or note_dict["missed"]: continue
		if note_dict["note"] != note_key: continue
		
		var time_diff = abs(note_dict["time"] - song_time)
		if time_diff < closest_diff:
			closest_diff = time_diff
			closest_note = note_dict
			
	if closest_note != null and closest_diff < 0.35: # within hit window
		var precision = 0.0
		if closest_diff <= 0.1:
			precision = randf_range(95.0, 100.0) # Perfect
		elif closest_diff <= 0.2:
			precision = randf_range(85.0, 94.9) # Great
		else:
			precision = randf_range(70.0, 84.9) # Good
			
		_hit_note_visual(closest_note, precision)
		return true # handled hit
		
	return false

func _hit_note_visual(note_dict: Dictionary, precision: float):
	note_dict["hit"] = true
	var node = note_dict["node"]
	var t = create_tween()
	t.tween_property(node, "scale", Vector2(1.5, 1.5), 0.1)
	t.parallel().tween_property(node, "modulate:a", 0.0, 0.1)
	t.tween_callback(node.queue_free)
	emit_signal("note_hit", precision, note_dict["note"])
