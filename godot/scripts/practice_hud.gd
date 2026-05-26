extends Control

func _ready():
	$Header/BackBtn.pressed.connect(_on_back)
	
func _on_back():
	# Return to main app (Lessons tab)
	if get_parent() and get_parent().has_method("switch_tab"):
		get_parent().switch_tab(2)
