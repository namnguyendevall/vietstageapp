extends Control

@onready var leaderboard_btn = $Root/TabButtonsRow/LeaderboardBtn
@onready var achievements_btn = $Root/TabButtonsRow/AchievementsBtn
@onready var leaderboard_content = $Root/ScrollContainer/VBox/LeaderboardContent
@onready var achievements_content = $Root/ScrollContainer/VBox/AchievementsContent

const STYLE_ACTIVE = preload("res://scenes/main_app.tscn") # Dummy reference just to hold StyleBoxFlat

func _ready():
	leaderboard_btn.pressed.connect(_on_leaderboard_tab)
	achievements_btn.pressed.connect(_on_achievements_tab)
	_on_leaderboard_tab()

func _on_leaderboard_tab():
	leaderboard_content.visible = true
	achievements_content.visible = false
	
	# Stylize buttons
	leaderboard_btn.add_theme_color_override("font_color", Color(0.914, 0.757, 0.463, 1))
	achievements_btn.add_theme_color_override("font_color", Color(0.5, 0.45, 0.37, 1))

func _on_achievements_tab():
	leaderboard_content.visible = false
	achievements_content.visible = true
	
	# Stylize buttons
	leaderboard_btn.add_theme_color_override("font_color", Color(0.5, 0.45, 0.37, 1))
	achievements_btn.add_theme_color_override("font_color", Color(0.914, 0.757, 0.463, 1))
