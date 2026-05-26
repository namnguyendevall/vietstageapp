extends Control

func _on_back_button_pressed():
	# Quay lại Main Menu
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _on_lesson_pressed(lesson_name: String):
	# Cấu hình loại nhạc cụ tương ứng dựa trên bài học được chọn
	match lesson_name:
		"Lesson 1":
			Global.current_instrument = "dan_bau"
		"Lesson 2":
			Global.current_instrument = "dan_tranh"
		"Lesson 3":
			Global.current_instrument = "sao_truc"
		"Lesson 4":
			Global.current_instrument = "trong"
		_:
			Global.current_instrument = "dan_tranh"
		
	# Đi tới màn hình luyện tập 3D của bài học được chọn
	get_tree().change_scene_to_file("res://scenes/practice_hud_3d.tscn")

func _input(event):
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		if event.keycode == KEY_ESCAPE:
			_on_back_button_pressed()

