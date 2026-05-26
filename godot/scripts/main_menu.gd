extends Control

func _on_start_button_pressed():
	get_tree().change_scene_to_file("res://scenes/lesson_select.tscn")

func _on_mini_games_button_pressed():
	get_tree().change_scene_to_file("res://scenes/mini_games.tscn")

func _on_profile_button_pressed():
	if Global.is_logged_in:
		get_tree().change_scene_to_file("res://scenes/profile.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/login.tscn")

func _on_quit_button_pressed():
	get_tree().quit()

