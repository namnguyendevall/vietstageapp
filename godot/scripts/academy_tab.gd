extends Control

func _ready():
	if Global.username:
		$Root/Scroll/SContent/MarginA/Welcome.text = "CHÀO MỪNG TRỞ LẠI, " + Global.username.to_upper() + "!"
		
	# Dynamic Level Badge
	$Root/Header/HeaderRow/LvBadge/Label.text = "Cấp " + str(Global.game_data.get("level", 1))
	
	# Dynamic Stats
	$Root/Scroll/SContent/MarginC/StatsRow/S1/Inner/Val.text = str(Global.game_data.get("completed_lessons", 0))
	$Root/Scroll/SContent/MarginC/StatsRow/S2/Inner/Val.text = str(Global.game_data.get("streak", 0))
	$Root/Scroll/SContent/MarginC/StatsRow/S3/Inner/Val.text = str(Global.game_data.get("badges", 0))
	
	# Dynamic Progress Card
	var inst = Global.current_instrument
	var inst_name = "Đàn Tranh"
	var next_desc = "Đang tải..."
	var next_lesson_name = "Bài học tiếp theo"
	var next_lesson_sub = "Chương I • 10 phút"
	
	match inst:
		"dan_tranh":
			inst_name = "Đàn Tranh"
			next_desc = "Tiếp theo: Bài 3: Thực hành bài Trống Cơm"
			next_lesson_name = "Bài 3: Thực hành bài Trống Cơm"
			next_lesson_sub = "Chương I • 15 phút"
		"dan_bau":
			inst_name = "Đàn Bầu"
			next_desc = "Tiếp theo: Bài 3: Thực hành bài Lý Ngựa Ô"
			next_lesson_name = "Bài 3: Thực hành bài Lý Ngựa Ô"
			next_lesson_sub = "Chương I • 12 phút"
		"sao_truc":
			inst_name = "Sáo Trúc"
			next_desc = "Tiếp theo: Bài 3: Thực hành bài Bèo Dạt Mây Trôi"
			next_lesson_name = "Bài 3: Thực hành bài Bèo Dạt Mây Trôi"
			next_lesson_sub = "Chương I • 18 phút"
		"trong":
			inst_name = "Trống Chầu"
			next_desc = "Tiếp theo: Bài 3: Thực hành bài Trống Cơm"
			next_lesson_name = "Bài 3: Thực hành bài Trống Cơm"
			next_lesson_sub = "Chương I • 10 phút"
			
	$Root/Scroll/SContent/MarginB/ProgCard/ProgInner/ProgRow/ProgTitle.text = "Hành trình " + inst_name
	
	var progress_dict = Global.game_data.get("instrument_progress", {})
	var pct = progress_dict.get(inst, 0)
	$Root/Scroll/SContent/MarginB/ProgCard/ProgInner/ProgRow/ProgPct.text = str(pct) + "%"
	
	# Set progress bar fill
	$Root/Scroll/SContent/MarginB/ProgCard/ProgInner/BarBG/BarFill.anchor_right = pct / 100.0
	$Root/Scroll/SContent/MarginB/ProgCard/ProgInner/NextQuest.text = next_desc
	
	# Set Next Lesson Card
	$Root/Scroll/SContent/MarginE/LessonCard/LInner/LInfo/LName.text = next_lesson_name
	$Root/Scroll/SContent/MarginE/LessonCard/LInner/LInfo/LSub.text = next_lesson_sub
	
	# Make LessonCard clickable
	var lesson_card = $Root/Scroll/SContent/MarginE/LessonCard
	if not lesson_card.gui_input.is_connected(_on_lesson_card_input):
		lesson_card.gui_input.connect(_on_lesson_card_input)

func _on_lesson_card_input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var next_lesson_name = "Bài 3: Thực hành bài nhạc"
		match Global.current_instrument:
			"dan_tranh": next_lesson_name = "Bài 3: Thực hành bài Trống Cơm"
			"dan_bau": next_lesson_name = "Bài 3: Thực hành bài Lý Ngựa Ô"
			"sao_truc": next_lesson_name = "Bài 3: Thực hành bài Bèo Dạt Mây Trôi"
			"trong": next_lesson_name = "Bài 3: Thực hành bài Trống Cơm"
			
		Global.current_lesson_name = next_lesson_name
		get_tree().change_scene_to_file("res://scenes/practice_hud_3d.tscn")

