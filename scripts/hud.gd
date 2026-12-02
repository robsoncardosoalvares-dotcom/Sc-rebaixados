class_name GameHud
extends CanvasLayer

signal respawn_requested
signal camera_requested
signal menu_requested

var car: CarVehicle
var _speed_label: Label
var _gear_label: Label
var _rpm_bar: ProgressBar
var _damage_label: Label
var _flip_label: Label
var _gear_mode_btn: Button


func setup(p_car: CarVehicle, _world: Node) -> void:
	car = p_car
	_build_ui()


func _build_ui() -> void:
	var top_left := VBoxContainer.new()
	top_left.position = Vector2(24, 20)
	top_left.add_theme_constant_override("separation", 4)
	add_child(top_left)

	_speed_label = Label.new()
	_speed_label.text = "0 km/h"
	_speed_label.add_theme_font_size_override("font_size", 44)
	_speed_label.add_theme_color_override("font_color", Color.WHITE)
	_speed_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_speed_label.add_theme_constant_override("outline_size", 8)
	top_left.add_child(_speed_label)

	_gear_label = Label.new()
	_gear_label.text = "N"
	_gear_label.add_theme_font_size_override("font_size", 26)
	_gear_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_gear_label.add_theme_constant_override("outline_size", 6)
	top_left.add_child(_gear_label)

	_rpm_bar = ProgressBar.new()
	_rpm_bar.custom_minimum_size = Vector2(230, 16)
	_rpm_bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.5)
	bg.set_corner_radius_all(8)
	var fg := StyleBoxFlat.new()
	fg.bg_color = Color(1.0, 0.35, 0.15)
	fg.set_corner_radius_all(8)
	_rpm_bar.add_theme_stylebox_override("background", bg)
	_rpm_bar.add_theme_stylebox_override("fill", fg)
	top_left.add_child(_rpm_bar)

	_damage_label = Label.new()
	_damage_label.text = ""
	_damage_label.add_theme_font_size_override("font_size", 18)
	_damage_label.add_theme_color_override("font_color", Color(1.0, 0.75, 0.3))
	_damage_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_damage_label.add_theme_constant_override("outline_size", 5)
	top_left.add_child(_damage_label)

	_flip_label = Label.new()
	_flip_label.text = "Capotou! Toque em 🔄 para voltar à pista"
	_flip_label.add_theme_font_size_override("font_size", 26)
	_flip_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.25))
	_flip_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_flip_label.add_theme_constant_override("outline_size", 8)
	_flip_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_flip_label.position = Vector2(360, 90)
	_flip_label.visible = false
	add_child(_flip_label)

	var steer_box := HBoxContainer.new()
	steer_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	steer_box.position = Vector2(24, -170)
	steer_box.add_theme_constant_override("separation", 20)
	steer_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(steer_box)

	var btn_left := _make_button("◀", Vector2(130, 130), 52)
	var btn_right := _make_button("▶", Vector2(130, 130), 52)
	steer_box.add_child(btn_left)
	steer_box.add_child(btn_right)
	_wire_hold(btn_left, func(): car.touch_steer = -1.0, func(): car.touch_steer = 0.0)
	_wire_hold(btn_right, func(): car.touch_steer = 1.0, func(): car.touch_steer = 0.0)

	var right_box := VBoxContainer.new()
	right_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	right_box.position = Vector2(-320, -180)
	right_box.add_theme_constant_override("separation", 12)
	right_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(right_box)

	var btn_hand := _make_button("FREIO DE MÃO", Vector2(296, 56), 20)
	right_box.add_child(btn_hand)
	_wire_hold(btn_hand, func(): car.touch_handbrake = true, func(): car.touch_handbrake = false)

	var pedals := HBoxContainer.new()
	pedals.add_theme_constant_override("separation", 16)
	right_box.add_child(pedals)

	var btn_brake := _make_button("FREIO", Vector2(140, 130), 30)
	var btn_gas := _make_button("GÁS", Vector2(140, 130), 34)
	pedals.add_child(btn_brake)
	pedals.add_child(btn_gas)
	_wire_hold(btn_gas, func(): car.touch_throttle = 1.0, func(): car.touch_throttle = 0.0)
	_wire_hold(btn_brake, func(): car.touch_brake = 1.0, func(): car.touch_brake = 0.0)

	var tools := HBoxContainer.new()
	tools.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tools.position = Vector2(-24, 20)
	tools.add_theme_constant_override("separation", 8)
	tools.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(tools)

	var btn_up := _make_button("⬆︎", Vector2(64, 60), 26)
	var btn_down := _make_button("⬇︎", Vector2(64, 60), 26)
	var btn_gear_up := _make_button("▲", Vector2(64, 60), 24)
	var btn_gear_down := _make_button("▼", Vector2(64, 60), 24)
	_gear_mode_btn = _make_button("AUTO", Vector2(76, 60), 18)
	var btn_cam := _make_button("📷", Vector2(64, 60), 24)
	var btn_respawn := _make_button("🔄", Vector2(64, 60), 24)
	var btn_sound := _make_button("🔊", Vector2(64, 60), 24)
	var btn_menu := _make_button("🏠", Vector2(64, 60), 24)
	for b in [btn_up, btn_down, btn_gear_up, btn_gear_down, _gear_mode_btn, btn_cam, btn_respawn, btn_sound, btn_menu]:
		tools.add_child(b)

	btn_up.pressed.connect(func(): car.adjust_suspension(0.05))
	btn_down.pressed.connect(func(): car.adjust_suspension(-0.05))
	btn_gear_up.pressed.connect(func(): car.shift_up())
	btn_gear_down.pressed.connect(func(): car.shift_down())
	_gear_mode_btn.pressed.connect(_toggle_gearbox)
	btn_cam.pressed.connect(func(): camera_requested.emit())
	btn_respawn.pressed.connect(func(): respawn_requested.emit())
	btn_menu.pressed.connect(func(): menu_requested.emit())
	btn_sound.pressed.connect(func():
		car.sound_on = not car.sound_on
		btn_sound.text = "🔊" if car.sound_on else "🔇")


func _toggle_gearbox() -> void:
	car.set_auto_gearbox(not car.auto_gearbox)
	_gear_mode_btn.text = "AUTO" if car.auto_gearbox else "MANUAL"


func _make_button(text: String, size: Vector2, font_size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.0, 0.0, 0.0, 0.45)
	sb.set_corner_radius_all(14)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	var sbp: StyleBoxFlat = sb.duplicate()
	sbp.bg_color = Color(0.2, 0.6, 1.0, 0.65)
	b.add_theme_stylebox_override("pressed", sbp)
	var sbf: StyleBoxFlat = sb.duplicate()
	sbf.draw_center = false
	b.add_theme_stylebox_override("focus", sbf)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	return b


func _wire_hold(btn: Button, on_down: Callable, on_up: Callable) -> void:
	btn.button_down.connect(on_down)
	btn.button_up.connect(on_up)
	btn.mouse_exited.connect(on_up)


func _process(_delta: float) -> void:
	if car == null:
		return
	var kmh := roundi(car.linear_velocity.length() * 3.6)
	_speed_label.text = "%d km/h" % kmh
	var gear_text := "R" if car.gear_index == 0 else ("N" if car.gear_index == 1 else "%dª" % (car.gear_index - 1))
	_gear_label.text = "%s  ·  %d rpm" % [gear_text, roundi(car.engine_rpm)]
	_rpm_bar.max_value = car.cfg.redline
	_rpm_bar.value = car.engine_rpm
	var lataria := roundi((1.0 - car.total_damage) * 100.0)
	var motor := roundi(car.engine_health * 100.0)
	_damage_label.text = "Lataria %d%%  ·  Motor %d%%" % [lataria, motor]
	_flip_label.visible = car.flipped
