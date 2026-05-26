extends Control

@onready var email_in   := $Card/EmailIn
@onready var pwd_in     := $Card/PwdIn
@onready var login_btn  := $Card/LoginBtn
@onready var google_btn := $Card/GoogleBtn
@onready var guest_btn  := $Card/GuestBtn
@onready var err_panel  := $Card/ErrPanel
@onready var err_lbl    := $Card/ErrPanel/ErrLbl
@onready var card       := $Card

var err_visible := false

func _ready() -> void:
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.5)
	login_btn.pressed.connect(_on_login)
	google_btn.pressed.connect(_on_guest)
	guest_btn.pressed.connect(_on_guest)

func _show_err(msg: String) -> void:
	err_lbl.text = msg
	err_panel.visible = true

func _hide_err() -> void:
	err_panel.visible = false

func _on_login() -> void:
	var u: String = email_in.text.strip_edges()
	var p: String = pwd_in.text
	if u.is_empty():
		_show_err("Vui long nhap email hoac ten dang nhap!")
		return
	if p.is_empty():
		_show_err("Vui long nhap mat khau!")
		return
	var res: String = Global.login_user(u, p)
	if res.is_empty():
		_go_home()
	else:
		_show_err(res)

func _on_guest() -> void:
	Global.username = "Khach"
	_go_home()

func _go_home() -> void:
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.5)
	tw.chain().tween_callback(func():
		get_tree().change_scene_to_file("res://scenes/main_app.tscn")
	)
