extends Control

@onready var username_lbl = $Panel/VBoxContainer/HeaderInfo/UsernameLabel
@onready var status_lbl = $Panel/VBoxContainer/HeaderInfo/StatusLabel

# High scores
@onready var score_rhythm = $Panel/VBoxContainer/StatsGrid/ScoreRhythm
@onready var score_quiz = $Panel/VBoxContainer/StatsGrid/ScoreQuiz
@onready var score_melody = $Panel/VBoxContainer/StatsGrid/ScoreMelody

# Lesson stars
@onready var star_l1 = $Panel/VBoxContainer/StarsGrid/StarL1
@onready var star_l2 = $Panel/VBoxContainer/StarsGrid/StarL2
@onready var star_l3 = $Panel/VBoxContainer/StarsGrid/StarL3
@onready var star_l4 = $Panel/VBoxContainer/StarsGrid/StarL4

func _ready():
	update_profile_ui()

func update_profile_ui():
	username_lbl.text = Global.username
	if Global.is_logged_in:
		status_lbl.text = "Trạng thái: ĐÃ ĐĂNG NHẬP"
		status_lbl.add_theme_color_override("font_color", Color(0.15, 0.85, 0.45)) # Green
		$Panel/VBoxContainer/LogoutButton.text = "ĐĂNG XUẤT"
	else:
		status_lbl.text = "Trạng thái: GUEST (CHƠI TẠM THỜI)"
		status_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.0)) # Gold
		$Panel/VBoxContainer/LogoutButton.text = "ĐĂNG NHẬP / ĐĂNG KÝ"
		
	# High scores
	score_rhythm.text = "Rhythm Match: %d điểm" % Global.game_data["high_scores"]["rhythm_match"]
	score_quiz.text = "Note Recognition Quiz: %d điểm" % Global.game_data["high_scores"]["note_quiz"]
	score_melody.text = "Melody Completion: %d điểm" % Global.game_data["high_scores"]["melody_complete"]
	
	# Stars
	star_l1.text = "Bài học 1 (Đàn Bầu): %s" % _get_stars_string(Global.game_data["stars"]["lesson_1"])
	star_l2.text = "Bài học 2 (Đàn Tranh): %s" % _get_stars_string(Global.game_data["stars"]["lesson_2"])
	star_l3.text = "Bài học 3 (Sáo Trúc): %s" % _get_stars_string(Global.game_data["stars"]["lesson_3"])
	star_l4.text = "Bài học 4 (Trống Chầu): %s" % _get_stars_string(Global.game_data["stars"]["lesson_4"])

func _get_stars_string(count: int) -> String:
	var s = ""
	for i in range(3):
		if i < count:
			s += "★"
		else:
			s += "☆"
	return s

func _on_logout_button_pressed():
	if Global.is_logged_in:
		Global.logout_user()
		update_profile_ui()
	else:
		get_tree().change_scene_to_file("res://scenes/login.tscn")

func _on_back_button_pressed():
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _input(event):
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		if event.keycode == KEY_ESCAPE:
			_on_back_button_pressed()
