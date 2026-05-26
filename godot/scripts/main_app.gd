extends Control

@onready var content = $Layout/Content
@onready var btns = [
	$Layout/Nav/NavRow/BtnHome,
	$Layout/Nav/NavRow/BtnInstrument,
	$Layout/Nav/NavRow/BtnPractice,
	$Layout/Nav/NavRow/BtnSocial,
]
var scenes = [
	"res://scenes/academy_tab.tscn",
	"res://scenes/instruments_tab.tscn",
	"res://scenes/lessons_tab.tscn", # Direct entry to lessons paths
	"res://scenes/social_leaderboard.tscn",
]
var current_tab = -1

func _ready():
	for i in range(btns.size()):
		var idx = i
		btns[i].pressed.connect(func(): switch_tab(idx))
	switch_tab(Global.last_active_tab)

func switch_tab(idx: int):
	if idx == current_tab:
		return
	current_tab = idx
	Global.last_active_tab = idx
	for c in content.get_children():
		c.queue_free()
	var scene = load(scenes[idx]).instantiate()
	scene.set_anchors_and_offsets_preset(15)
	content.add_child(scene)
	for i in range(btns.size()):
		if i == idx:
			btns[i].add_theme_color_override("font_color", Color(0.914, 0.757, 0.463, 1))
		else:
			btns[i].add_theme_color_override("font_color", Color(0.68, 0.62, 0.55, 1))

