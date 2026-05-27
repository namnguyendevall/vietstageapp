extends Control

@onready var texture_rect = $CarouselCard/VBox/ImageContainer/TextureRect
@onready var pill_label = $CarouselCard/VBox/ImageContainer/Pill/Label
@onready var name_label = $CarouselCard/VBox/InfoMargin/InfoVBox/Name
@onready var desc_label = $CarouselCard/VBox/InfoMargin/InfoVBox/Desc
@onready var prog_label = $CarouselCard/VBox/InfoMargin/InfoVBox/ProgressLabel
@onready var continue_btn = $CarouselCard/VBox/InfoMargin/InfoVBox/ContinueBtn
@onready var dots = [
	$Pagination/Dot1,
	$Pagination/Dot2,
	$Pagination/Dot3,
	$Pagination/Dot4,
]

var inst_data = [
	{
		"name": "Đàn Tranh",
		"img": "res://assets/instruments/dan_tranh.png",
		"desc": "Đàn tranh là nhạc cụ dây truyền thống có 16 dây. Âm thanh trong trẻo, réo rắt bay bổng.",
		"mastery": "TIẾN TRÌNH: 45%",
		"level": "LV. 12 APPRENTICE",
		"locked": false
	},
	{
		"name": "Đàn Bầu",
		"img": "res://assets/instruments/dan_bau.png",
		"desc": "Đàn bầu là nhạc cụ một dây độc đáo của Việt Nam. Âm thanh ngân vang, sâu lắng đi vào lòng người.",
		"mastery": "TIẾN TRÌNH: 10%",
		"level": "LV. 2 BEGINNER",
		"locked": false
	},
	{
		"name": "Sáo Trúc",
		"img": "res://assets/instruments/sao_truc.png",
		"desc": "Sáo trúc làm từ thân tre trúc tự nhiên. Âm sắc thanh tao, mộc mạc mang hồn quê hương xứ sở.",
		"mastery": "TIẾN TRÌNH: 0%",
		"level": "KHÓA (LV. 10)",
		"locked": true
	},
	{
		"name": "Trống Chầu",
		"img": "res://assets/instruments/trong_chau.png",
		"desc": "Trống chầu dùng trong nghệ thuật ca trù truyền thống. Giữ nhịp vững vàng và tạo điểm nhấn tôn nghiêm.",
		"mastery": "TIẾN TRÌNH: 0%",
		"level": "KHÓA (LV. 15)",
		"locked": true
	}
]

var current_idx = 0

func _ready():
	$LeftBtn.pressed.connect(_on_left)
	$RightBtn.pressed.connect(_on_right)
	continue_btn.pressed.connect(_on_continue)
	
	# Connect side cards click to trigger carousel navigation
	$CardLeft.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_on_left()
	)
	$CardRight.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_on_right()
	)
	_update_ui()

func _on_left():
	current_idx = (current_idx - 1 + inst_data.size()) % inst_data.size()
	_update_ui()

func _on_right():
	current_idx = (current_idx + 1) % inst_data.size()
	_update_ui()

func _update_ui():
	var data = inst_data[current_idx]
	texture_rect.texture = load(data["img"])
	name_label.text = data["name"]
	desc_label.text = data["desc"]
	prog_label.text = data["mastery"]
	var is_locked = data["locked"]
	var display_level = data["level"]
	
	if not Global.is_logged_in:
		is_locked = false
		if data["locked"]:
			display_level = "MỞ KHÓA TẠM THỜI (GUEST)"
			
	pill_label.text = display_level
	
	if is_locked:
		continue_btn.text = "CẦN ĐẠT CẤP ĐỘ ĐỂ MỞ"
		continue_btn.disabled = true
	else:
		continue_btn.text = "> Tiếp Tục Vào Học"
		continue_btn.disabled = false
		
	# Update Left/Right side preview cards
	var left_idx = (current_idx - 1 + inst_data.size()) % inst_data.size()
	$CardLeft/TextureRect.texture = load(inst_data[left_idx]["img"])
	
	var right_idx = (current_idx + 1) % inst_data.size()
	$CardRight/TextureRect.texture = load(inst_data[right_idx]["img"])
	
	# Pop animation for the center card to feel active and alive
	var card = $CarouselCard
	card.pivot_offset = card.size / 2.0
	card.scale = Vector2(0.97, 0.97)
	var t = create_tween()
	t.tween_property(card, "scale", Vector2(1.0, 1.0), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		
	# Update dots
	for i in range(dots.size()):
		if i == current_idx:
			dots[i].custom_minimum_size = Vector2(32, 8)
			dots[i].color = Color(0.914, 0.757, 0.463, 1)
		else:
			dots[i].custom_minimum_size = Vector2(8, 8)
			dots[i].color = Color(0.3, 0.25, 0.2, 1)

func _on_continue():
	# Update active instrument in Global
	if current_idx == 0:
		Global.current_instrument = "dan_tranh"
	elif current_idx == 1:
		Global.current_instrument = "dan_bau"
	elif current_idx == 2:
		Global.current_instrument = "sao_truc"
	elif current_idx == 3:
		Global.current_instrument = "trong"
		
	# Switch to lessons tab
	var p = get_parent()
	while p:
		if p.has_method("switch_tab"):
			p.switch_tab(2)
			break
		p = p.get_parent()

