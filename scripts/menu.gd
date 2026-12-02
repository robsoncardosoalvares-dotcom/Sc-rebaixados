extends Control

var _buttons := {}
var _specs: Label
var _desc: Label


func _ready() -> void:
	_build_ui()
	_select(GameState.car_id)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.08, 0.11)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var title := Label.new()
	title.text = "SC REBAIXADOS"
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.25))
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.position = Vector2(0, 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.custom_minimum_size = Vector2(1280, 0)
	add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Carros brasileiros · Batidas com deformação · Suspensão a ar"
	subtitle.add_theme_font_size_override("font_size", 20)
	subtitle.add_theme_color_override("font_color", Color(0.7, 0.73, 0.8))
	subtitle.set_anchors_preset(Control.PRESET_CENTER_TOP)
	subtitle.position = Vector2(0, 118)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.custom_minimum_size = Vector2(1280, 0)
	add_child(subtitle)

	var center := HBoxContainer.new()
	center.set_anchors_preset(Control.PRESET_CENTER)
	center.position = Vector2(-420, -140)
	center.add_theme_constant_override("separation", 40)
	add_child(center)

	var list := VBoxContainer.new()
	list.custom_minimum_size = Vector2(380, 0)
	list.add_theme_constant_override("separation", 10)
	center.add_child(list)

	for id in CarData.CARS:
		var cfg: Dictionary = CarData.CARS[id]
		var b := Button.new()
		b.text = "   %s" % cfg.name
		b.custom_minimum_size = Vector2(380, 58)
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 24)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.13, 0.15, 0.20)
		sb.set_corner_radius_all(10)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("focus", sb)
		var sbp: StyleBoxFlat = sb.duplicate()
		sbp.bg_color = Color(cfg.color.r * 0.6 + 0.2, cfg.color.g * 0.6 + 0.2, cfg.color.b * 0.6 + 0.2)
		sbp.border_width_left = 8
		sbp.border_color = cfg.color
		b.add_theme_stylebox_override("pressed", sbp)
		b.pressed.connect(_select.bind(id))
		list.add_child(b)
		_buttons[id] = b

	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(420, 0)
	right.add_theme_constant_override("separation", 14)
	center.add_child(right)

	_desc = Label.new()
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size = Vector2(420, 60)
	_desc.add_theme_font_size_override("font_size", 20)
	_desc.add_theme_color_override("font_color", Color(0.8, 0.82, 0.88))
	right.add_child(_desc)

	_specs = Label.new()
	_specs.text = ""
	_specs.custom_minimum_size = Vector2(420, 120)
	_specs.add_theme_font_size_override("font_size", 19)
	_specs.add_theme_color_override("font_color", Color(0.6, 0.85, 1.0))
	right.add_child(_specs)

	var start := Button.new()
	start.text = "▶  COMEÇAR"
	start.custom_minimum_size = Vector2(420, 72)
	start.focus_mode = Control.FOCUS_NONE
	start.add_theme_font_size_override("font_size", 32)
	var sb_start := StyleBoxFlat.new()
	sb_start.bg_color = Color(0.9, 0.65, 0.1)
	sb_start.set_corner_radius_all(12)
	start.add_theme_stylebox_override("normal", sb_start)
	var sb_start_p: StyleBoxFlat = sb_start.duplicate()
	sb_start_p.bg_color = Color(1.0, 0.78, 0.25)
	start.add_theme_stylebox_override("pressed", sb_start_p)
	start.add_theme_color_override("font_color", Color(0.1, 0.07, 0.02))
	start.pressed.connect(_start)
	right.add_child(start)

	var hint := Label.new()
	hint.text = "Celular: botões na tela  ·  PC: W/S acelera e freia, A/D vira, Espaço freio de mão, C câmera, R respawn"
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color(0.5, 0.53, 0.6))
	hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint.position = Vector2(0, -50)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.custom_minimum_size = Vector2(1280, 0)
	add_child(hint)


func _select(id: String) -> void:
	GameState.car_id = id
	var cfg: Dictionary = CarData.CARS[id]
	_buttons[id].button_pressed = true
	_desc.text = cfg.desc
	var drive_txt := "Dianteira" if cfg.drive == "FWD" else "Traseira"
	var engine_txt := "Dianteiro" if cfg.engine_front else "Traseiro (a ar!)"
	var gears: int = cfg.gears.size() - 2
	_specs.text = "Torque: %d Nm  ·  Peso: %d kg\nTração: %s  ·  Motor: %s\nCâmbio: %d marchas + ré\nCorte: %d rpm" % [
		roundi(cfg.max_torque), roundi(cfg.mass), drive_txt, engine_txt, gears, roundi(cfg.redline),
	]


func _start() -> void:
	get_tree().change_scene_to_file("res://scenes/world.tscn")
