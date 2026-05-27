extends Control

# Template references
@onready var vbox_container = $Root/ScrollContainer/VBoxContainer
@onready var chapter_template = $Root/ScrollContainer/VBoxContainer/Chapter1
@onready var title_box_template = $Root/ScrollContainer/VBoxContainer/Chapter1/TitleBox
@onready var lesson1_template = $Root/ScrollContainer/VBoxContainer/Chapter1/Lesson1

# Lesson definitions for each instrument
var lessons_data = {
	"dan_tranh": [
		{
			"chapter_title": "Khởi Đầu Với Đàn Tranh",
			"lessons": [
				{"name": "Bài 1: Cấu Tạo Của Đàn Tranh", "req_level": 0},
				{"name": "Bài 2: Tư Thế Ngồi & Gảy Đàn", "req_level": 0},
				{"name": "Bài 3: Thực hành bài Trống Cơm", "req_level": 2},
				{"name": "Bài 4: Thực hành bài Bèo Dạt Mây Trôi", "req_level": 4}
			]
		}
	],
	"dan_bau": [
		{
			"chapter_title": "Nhập Môn Đàn Bầu",
			"lessons": [
				{"name": "Bài 1: Cấu Tạo & Nguyên Lý Đàn Bầu", "req_level": 0},
				{"name": "Bài 2: Kỹ Thuật Uốn Cần & Bấm Nốt", "req_level": 0},
				{"name": "Bài 3: Thực hành bài Lý Ngựa Ô", "req_level": 2},
				{"name": "Bài 4: Thực hành bài Trống Cơm", "req_level": 4}
			]
		}
	],
	"sao_truc": [
		{
			"chapter_title": "Khám Phá Sáo Trúc",
			"lessons": [
				{"name": "Bài 1: Cấu Tạo Sáo Trúc 6 Lỗ", "req_level": 0},
				{"name": "Bài 2: Luyện Hơi & Cách Bấm Lỗ", "req_level": 0},
				{"name": "Bài 3: Thực hành bài Bèo Dạt Mây Trôi", "req_level": 2},
				{"name": "Bài 4: Thực hành bài Lý Ngựa Ô", "req_level": 4}
			]
		}
	],
	"trong": [
		{
			"chapter_title": "Nhịp Phách Trống Chầu",
			"lessons": [
				{"name": "Bài 1: Cấu Tạo Của Trống Chầu", "req_level": 0},
				{"name": "Bài 2: Nhịp Phách Cơ Bản Trong Ca Trù", "req_level": 0},
				{"name": "Bài 3: Thực hành bài Trống Cơm", "req_level": 2},
				{"name": "Bài 4: Thực hành bài Lý Ngựa Ô", "req_level": 4}
			]
		}
	]
}

func _ready():
	# Hide static template chapter
	chapter_template.visible = false
	
	# Build lessons dynamically based on current instrument
	var inst = Global.current_instrument
	if not lessons_data.has(inst):
		inst = "dan_tranh" # fallback
		
	var chapters = lessons_data[inst]
	var user_level = Global.game_data.get("level", 0)
	
	for chapter_idx in range(chapters.size()):
		var ch = chapters[chapter_idx]
		
		# Create a VBoxContainer for this chapter
		var ch_node = VBoxContainer.new()
		ch_node.name = "ChapterNode_" + str(chapter_idx)
		ch_node.add_theme_constant_override("separation", 24)
		vbox_container.add_child(ch_node)
		
		var end_spacer = vbox_container.get_node_or_null("EndSpacer")
		if end_spacer:
			vbox_container.move_child(ch_node, end_spacer.get_index())
			
		# Duplicate TitleBox
		var tb = title_box_template.duplicate()
		tb.visible = true
		ch_node.add_child(tb)
		
		var title_lbl = tb.get_node("ChapTitle")
		title_lbl.text = ch["chapter_title"]
		
		var num_lbl = tb.get_node("NumberBg/Number")
		num_lbl.text = _to_roman(chapter_idx + 1)
		
		# Duplicate and populate lessons
		for lesson_idx in range(ch["lessons"].size()):
			var les = ch["lessons"][lesson_idx]
			
			var les_node = lesson1_template.duplicate()
			les_node.visible = true
			ch_node.add_child(les_node)
			
			var name_lbl = les_node.get_node("Margin/HBox/Info/Name")
			var status_lbl = les_node.get_node("Margin/HBox/Info/Status")
			var btn = les_node.get_node("Margin/HBox/Btn")
			
			name_lbl.text = les["name"]
			
			var req = les["req_level"]
			var is_locked = user_level < req
			
			if not Global.is_logged_in:
				is_locked = false
				
			if is_locked:
				status_lbl.text = "🔒 Khóa (Yêu cầu Cấp " + str(req) + ")"
				btn.text = "KHÓA"
				btn.disabled = true
				les_node.modulate = Color(1.0, 1.0, 1.0, 0.45)
			else:
				if not Global.is_logged_in and user_level < req:
					status_lbl.text = "⭐ Mở khóa tạm thời (Khách)"
				else:
					if lesson_idx == 0:
						status_lbl.text = "★ ★ ★ Đã thông thạo"
					elif lesson_idx == 1:
						status_lbl.text = "★ ★ ☆ Cần ôn luyện"
					else:
						status_lbl.text = "☆ ☆ ☆ Chưa học"
				
				btn.text = "VÀO CHƠI"
				btn.disabled = false
				les_node.modulate = Color(1.0, 1.0, 1.0, 1.0)
				var lesson_name = les["name"]
				btn.pressed.connect(func(): _start_practice(lesson_name))

func _start_practice(lesson_name: String):
	Global.current_lesson_name = lesson_name
	get_tree().change_scene_to_file("res://scenes/practice_hud_3d.tscn")

func _to_roman(num: int) -> String:
	match num:
		1: return "I"
		2: return "II"
		3: return "III"
		4: return "IV"
		5: return "V"
		_: return str(num)


