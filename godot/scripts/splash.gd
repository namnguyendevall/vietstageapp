extends Control

@onready var tap_btn    := $TapBtn
@onready var title_lbl  := $TitleLbl
@onready var sub_lbl    := $SubtitleLbl
@onready var drum       := $DrumImage
@onready var drum_glow  := $DrumGlow
@onready var ring1      := $Ring1
@onready var ring2      := $Ring2
@onready var god_ray_a  := $GodRayA
@onready var particles  := $ParticleCanvas

var pulse_t      := 0.0
var drum_t       := 0.0
var transitioning := false

func _ready() -> void:
	# Start everything invisible then fade in
	modulate.a = 0.0
	var tin = create_tween()
	tin.tween_property(self, "modulate:a", 1.0, 1.0).set_ease(Tween.EASE_OUT)

	tap_btn.pressed.connect(_do_transition)
	_spawn_particles()

func _spawn_particles() -> void:
	var vp = get_viewport().get_visible_rect().size
	for i in range(20):
		var p := ColorRect.new()
		var w := randf_range(24.0, 64.0)
		p.size = Vector2(w, 2.0)
		p.pivot_offset = p.size * 0.5
		p.rotation_degrees = randf_range(-30.0, 30.0)
		p.color = Color(0.914, 0.757, 0.463, randf_range(0.1, 0.4))
		p.position = Vector2(
			randf_range(0.0, vp.x),
			randf_range(vp.y, vp.y + 300.0)
		)
		particles.add_child(p)
		_animate_particle(p, vp)

func _animate_particle(node: ColorRect, vp: Vector2) -> void:
	var dur   := randf_range(8.0, 22.0)
	var delay := randf_range(0.0, 12.0)
	var tw    := create_tween().set_loops()
	tw.tween_interval(delay)
	tw.tween_property(node, "position:y", -80.0, dur).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		node.position.x = randf_range(0.0, vp.x)
		node.position.y = vp.y + 20.0
	)

func _process(delta: float) -> void:
	if transitioning:
		return

	# ── Drum breathe ──────────────────────────────
	drum_t += delta * 0.5
	var db := (sin(drum_t) + 1.0) * 0.5
	var ds: float = lerp(0.95, 1.05, db)
	drum.scale        = Vector2(ds, ds)
	drum.pivot_offset = drum.size * 0.5
	drum.modulate.a   = lerp(0.75, 1.0, db)
	drum_glow.color.a = lerp(0.04, 0.14, db)
	ring1.modulate.a  = lerp(0.4, 1.0, db)
	ring2.modulate.a  = lerp(0.1, 0.4, db)

	# ── TAP TO START pulse ────────────────────────
	pulse_t += delta * 1.8
	var pp := (sin(pulse_t) + 1.0) * 0.5
	tap_btn.modulate.a = lerp(0.55, 1.0, pp)

	# ── God rays drift ────────────────────────────
	var gr := (sin(drum_t * 0.7) + 1.0) * 0.5
	god_ray_a.color.a = lerp(0.03, 0.08, gr)

	# ── Title subtle shimmer ──────────────────────
	var sh := (sin(drum_t * 1.1 + 1.0) + 1.0) * 0.5
	title_lbl.modulate.a = lerp(0.9, 1.0, sh)

func _do_transition() -> void:
	if transitioning:
		return
	transitioning = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.6).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "scale", Vector2(1.08, 1.08), 0.6).set_ease(Tween.EASE_IN)
	pivot_offset = get_viewport().get_visible_rect().size * 0.5
	tw.chain().tween_callback(func() -> void:
		get_tree().change_scene_to_file("res://scenes/login.tscn")
	)

func _gui_input(event: InputEvent) -> void:
	if transitioning:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_do_transition()
	elif event is InputEventScreenTouch and event.pressed:
		_do_transition()

func _unhandled_input(event: InputEvent) -> void:
	if transitioning:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		_do_transition()
