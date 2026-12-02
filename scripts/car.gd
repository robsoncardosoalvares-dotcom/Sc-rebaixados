class_name CarVehicle
extends VehicleBody3D

signal damaged(info: Dictionary)

const MIX_RATE: int = 22050
const MAX_STEER: float = 0.62
const DRAG: float = 0.45

var cfg: Dictionary
var engine_rpm: float = 800.0
var gear_index: int = 2
var auto_gearbox: bool = true
var engine_health: float = 1.0
var wheel_health := [1.0, 1.0, 1.0, 1.0]
var total_damage: float = 0.0
var steer_pull: float = 0.0
var ride_adjust: float = 0.0
var sound_on: bool = true
var flipped: bool = false

var touch_throttle: float = 0.0
var touch_brake: float = 0.0
var touch_steer: float = 0.0
var touch_handbrake: bool = false

var _wheels: Array = []
var _wheel_meshes: Array = []
var _meshes: Array = []
var _pending_impacts: Array = []
var _steer_target: float = 0.0
var _steer_smooth: float = 0.0
var _speed_fwd: float = 0.0
var _throttle: float = 0.0
var _brake: float = 0.0
var _handbrake: bool = false
var _shift_timer: float = 0.0
var _deform_cooldown: float = 0.0
var _flip_timer: float = 0.0
var _totalled: bool = false
var _rest_length: float = 0.32
var _travel: float = 0.22
var _n_traction: int = 2
var _audio_player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _phase: float = 0.0


func _ready() -> void:
	cfg = GameState.car_cfg()
	mass = cfg.mass
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, -0.12, 0.0)
	linear_damp = 0.05
	angular_damp = 0.3
	contact_monitor = true
	max_contacts_reported = 6
	_build_collision()
	_build_body_meshes()
	_build_wheels()
	_build_lights()
	_setup_audio()


func _physics_process(delta: float) -> void:
	_deform_cooldown = maxf(0.0, _deform_cooldown - delta)
	_read_input()
	_speed_fwd = global_transform.basis.z.dot(linear_velocity)
	_update_gearbox(delta)
	_update_engine(delta)
	_apply_drivetrain()
	_apply_steering(delta)
	_update_wheel_friction()
	_process_impacts()
	_update_suspension(delta)
	_update_flip(delta)


func _process(_delta: float) -> void:
	_fill_audio_buffer()


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var count := state.get_contact_count()
	for i in count:
		_pending_impacts.append({
			"pos": state.get_contact_local_position(i),
			"magnitude": state.get_contact_impulse(i).length(),
		})


func _read_input() -> void:
	var th := touch_throttle
	var br := touch_brake
	var st := touch_steer
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		th = 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		br = 1.0
	var st_k := 0.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		st_k -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		st_k += 1.0
	if absf(st_k) > 0.0:
		st = st_k
	_throttle = clampf(th, 0.0, 1.0)
	_brake = clampf(br, 0.0, 1.0)
	_steer_target = clampf(st, -1.0, 1.0)
	_handbrake = touch_handbrake or Input.is_physical_key_pressed(KEY_SPACE)


func _current_ratio() -> float:
	return cfg.gears[gear_index]


func _update_gearbox(delta: float) -> void:
	if not auto_gearbox:
		return
	_shift_timer = maxf(0.0, _shift_timer - delta)
	if _shift_timer > 0.0:
		return
	var gears: Array = cfg.gears
	if _speed_fwd < 0.6:
		if _brake > 0.2 and _throttle < 0.1 and gear_index != 0:
			gear_index = 0
			_shift_timer = 0.3
		elif _throttle > 0.2 and _brake < 0.1 and gear_index != 2:
			gear_index = 2
			_shift_timer = 0.3
		return
	if gear_index < 2:
		return
	if engine_rpm > cfg.redline * 0.92 and gear_index < gears.size() - 1:
		gear_index += 1
		_shift_timer = 0.6
	elif engine_rpm < cfg.redline * 0.34 and gear_index > 2:
		gear_index -= 1
		_shift_timer = 0.6


func _update_engine(delta: float) -> void:
	var ratio := _current_ratio()
	var wheel_rpm := 0.0
	var n := 0
	for i in 4:
		if _wheels[i].use_as_traction:
			wheel_rpm += absf(_wheels[i].get_rpm())
			n += 1
	var measured := 0.0
	if n > 0 and absf(ratio) > 0.01:
		measured = (wheel_rpm / n) * absf(ratio) * cfg.final_drive
	if measured < cfg.idle_rpm:
		measured = cfg.idle_rpm + _throttle * 600.0
	engine_rpm = lerpf(engine_rpm, clampf(measured, cfg.idle_rpm, cfg.redline), minf(1.0, 10.0 * delta))
	if absf(ratio) < 0.01:
		var free: float = cfg.idle_rpm + _throttle * (cfg.redline - cfg.idle_rpm) * 0.9
		engine_rpm = lerpf(engine_rpm, free, minf(1.0, 4.0 * delta))


func _wheel_force(ratio: float) -> float:
	var t: float = CarData.torque_at(cfg.max_torque, engine_rpm, cfg.redline, cfg.get("turbo", false))
	t *= 0.35 + 0.65 * engine_health
	if engine_rpm > cfg.redline - 60.0:
		t = 0.0
	return t * ratio * cfg.final_drive * 0.85 / cfg.wheel_radius


func _apply_drivetrain() -> void:
	var drive_force := 0.0
	var braking := false
	var ratio := 0.0
	var fwd := _speed_fwd
	if _throttle > 0.02:
		if fwd < -0.5:
			braking = true
		else:
			ratio = absf(_current_ratio())
			drive_force = _wheel_force(ratio) * _throttle
	elif _brake > 0.02:
		if fwd > 1.2:
			braking = true
		else:
			ratio = absf(cfg.gears[0])
			drive_force = -_wheel_force(ratio) * _brake
	engine_force = 0.0
	brake = 0.0
	var brake_pedal := 0.0
	if braking:
		brake_pedal = _throttle if fwd < -0.5 else _brake
	for i in 4:
		var w: VehicleWheel3D = _wheels[i]
		w.engine_force = 0.0
		w.brake = 0.0
		if braking:
			w.brake = clampf(brake_pedal * 30.0, 0.0, 40.0)
		elif absf(ratio) > 0.01 and w.use_as_traction:
			var f := drive_force / float(_n_traction)
			if _handbrake:
				f *= 0.3
			w.engine_force = f
		if _handbrake and i >= 2:
			w.brake = 40.0
	if linear_velocity.length() > 0.5:
		apply_central_force(-linear_velocity.normalized() * DRAG * linear_velocity.length_squared())


func _apply_steering(delta: float) -> void:
	var speed_factor: float = 1.0 / (1.0 + absf(_speed_fwd) * 0.09)
	var target: float = _steer_target * MAX_STEER * speed_factor + steer_pull * (0.5 + 0.5 * speed_factor)
	_steer_smooth = lerpf(_steer_smooth, target, minf(1.0, 10.0 * delta))
	for i in 2:
		_wheels[i].steering = _steer_smooth


func _update_wheel_friction() -> void:
	for i in 4:
		var slip: float = cfg.slip * (0.45 + 0.55 * wheel_health[i])
		if _handbrake and i >= 2:
			slip *= 0.45
		_wheels[i].wheel_friction_slip = slip


func _process_impacts() -> void:
	if _pending_impacts.is_empty():
		return
	for imp in _pending_impacts:
		var sev: float = imp.magnitude / mass
		if sev < 1.2:
			continue
		var local_hit := to_local(imp.pos)
		var amount: float = clampf((sev - 1.5) * 0.05, 0.0, 0.32)
		if amount > 0.005 and _deform_cooldown <= 0.0:
			for m in _meshes:
				_deform_mesh(m, local_hit, amount)
			_deform_cooldown = 0.12
		var l: float = cfg.length
		var engine_zone := Vector3(0.0, 0.0, (0.3 if cfg.engine_front else -0.3) * l)
		var d_eng: float = clampf(1.0 - local_hit.distance_to(engine_zone) / 1.3, 0.0, 1.0)
		engine_health = maxf(0.0, engine_health - sev * 0.02 * d_eng)
		for i in 4:
			var dw := local_hit.distance_to(_wheels[i].position)
			if dw < 0.9:
				var f: float = 1.0 - dw / 0.9
				wheel_health[i] = maxf(0.0, wheel_health[i] - sev * 0.02 * f)
				var side: float = 1.0 if _wheels[i].position.x > 0.0 else -1.0
				_wheel_meshes[i].rotation.z = side * randf_range(0.05, 0.18) * (1.0 - wheel_health[i])
		if steer_pull == 0.0 and sev > 2.2 and randf() < 0.5:
			steer_pull = randf_range(0.015, 0.05) * (1.0 if randf() < 0.5 else -1.0)
		total_damage = minf(1.0, total_damage + sev * 0.012)
		damaged.emit({
			"severity": sev,
			"engine": engine_health,
			"wheel": wheel_health.duplicate(),
			"total": total_damage,
		})
	_pending_impacts.clear()


func _deform_mesh(m: Dictionary, local_hit: Vector3, amount: float) -> void:
	var verts: PackedVector3Array = m.arrays[Mesh.ARRAY_VERTEX]
	var dir := (-local_hit + Vector3(0.0, -0.25, 0.0)).normalized()
	var radius: float = 0.55 + amount * 2.0
	var changed := false
	for i in verts.size():
		var d := verts[i].distance_to(local_hit)
		if d < radius:
			var f := 1.0 - d / radius
			f = f * f
			var noise := fposmod(sin(verts[i].x * 12.9898 + verts[i].y * 78.233 + verts[i].z * 37.719) * 43758.5453, 1.0)
			verts[i] += dir * amount * f
			verts[i].y += (noise * 2.0 - 1.0) * amount * 0.3 * f
			changed = true
	if not changed:
		return
	m.arrays[Mesh.ARRAY_VERTEX] = verts
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.arrays)
	am.surface_set_material(0, m.material)
	m.node.mesh = am


func _update_suspension(delta: float) -> void:
	var target_y: float = cfg.wheel_radius - _ride_height() + (_rest_length - _travel * 0.5)
	for i in 4:
		var w: VehicleWheel3D = _wheels[i]
		w.position.y = lerpf(w.position.y, target_y, minf(1.0, 3.0 * delta))


func _update_flip(delta: float) -> void:
	if global_transform.basis.y.y < 0.2:
		_flip_timer += delta
	else:
		_flip_timer = 0.0
	flipped = _flip_timer > 2.5


func _ride_height() -> float:
	return cfg.ride_height + ride_adjust


func shift_up() -> void:
	auto_gearbox = false
	if gear_index < cfg.gears.size() - 1:
		gear_index += 1


func shift_down() -> void:
	auto_gearbox = false
	if gear_index > 0:
		gear_index -= 1


func set_auto_gearbox(on: bool) -> void:
	auto_gearbox = on
	if on and gear_index < 2:
		gear_index = 2


func adjust_suspension(step: float) -> void:
	ride_adjust = clampf(ride_adjust + step, -0.08, 0.20)


func respawn(pos: Transform3D) -> void:
	global_transform = pos
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	engine_health = 1.0
	wheel_health = [1.0, 1.0, 1.0, 1.0]
	total_damage = 0.0
	steer_pull = 0.0
	_totalled = false
	_flip_timer = 0.0
	flipped = false
	_steer_smooth = 0.0
	engine_rpm = cfg.idle_rpm
	for m in _meshes:
		m.arrays = m.base.duplicate(true)
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.arrays)
		am.surface_set_material(0, m.material)
		m.node.mesh = am
	for i in 4:
		_wheel_meshes[i].rotation.z = 0.0


static func _comp(v: Vector3, axis: int) -> float:
	if axis == 0:
		return v.x
	if axis == 1:
		return v.y
	return v.z


static func _with_axis(axis: int, a: float, b: float, c: float) -> Vector3:
	if axis == 0:
		return Vector3(a, b, c)
	if axis == 1:
		return Vector3(b, a, c)
	return Vector3(b, c, a)


static func _box_arrays(size: Vector3, seg: Vector3i) -> Array:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var half := size * 0.5
	for d in 3:
		var u := (d + 1) % 3
		var v := (d + 2) % 3
		var su := int(seg.x) if u == 0 else (int(seg.y) if u == 1 else int(seg.z))
		var sv := int(seg.x) if v == 0 else (int(seg.y) if v == 1 else int(seg.z))
		var su_f := float(su) if su > 0 else 1.0
		var sv_f := float(sv) if sv > 0 else 1.0
		for s in [1, -1]:
			var base := verts.size()
			for j in sv + 1:
				for i in su + 1:
					var pu := -_comp(half, u) + _comp(size, u) * i / su_f
					var pv := -_comp(half, v) + _comp(size, v) * j / sv_f
					verts.append(_with_axis(d, _comp(half, d) * s, pu, pv))
					norms.append(_with_axis(d, s, 0.0, 0.0))
					uvs.append(Vector2(i / su_f, j / sv_f))
			for j in sv:
				for i in su:
					var a := base + j * (su + 1) + i
					var b := a + 1
					var c := a + su + 2
					var d2 := a + su + 1
					if s > 0:
						idx.append_array([a, b, c, a, c, d2])
					else:
						idx.append_array([a, c, b, a, d2, c])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	return arrays


func _build_collision() -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var h: float = cfg.height
	box.size = Vector3(cfg.width * 0.94, h * 0.94, cfg.length)
	shape.shape = box
	shape.position = Vector3(0.0, h * 0.21, 0.0)
	add_child(shape)


func _paint_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cfg.color
	m.metallic = 0.35
	m.roughness = 0.35
	return m


func _glass_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.08, 0.10, 0.13)
	m.metallic = 0.7
	m.roughness = 0.15
	return m


func _add_part(size: Vector3, pos: Vector3, seg: Vector3i, mat: Material, taper := Vector2.ONE) -> void:
	var arrays := _box_arrays(size, seg)
	if taper != Vector2.ONE:
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in verts.size():
			if verts[i].y > 0.0:
				verts[i].x *= taper.x
				verts[i].z *= taper.y
		arrays[Mesh.ARRAY_VERTEX] = verts
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	am.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.position = pos
	add_child(mi)
	_meshes.append({"node": mi, "arrays": arrays, "base": arrays.duplicate(true), "material": mat})


func _build_body_meshes() -> void:
	var w: float = cfg.width
	var h: float = cfg.height
	var l: float = cfg.length
	var paint := _paint_material()
	var style: String = cfg.style
	if style == "pickup":
		_add_part(Vector3(w, 0.50 * h, l), Vector3(0.0, 0.0, 0.0), Vector3i(5, 2, 10), paint, Vector2(0.94, 0.98))
		_add_part(Vector3(w * 0.88, 0.42 * h, l * 0.32), Vector3(0.0, 0.44 * h, -l * 0.26), Vector3i(4, 2, 4), _glass_material(), Vector2(0.82, 0.75))
		_add_part(Vector3(w * 0.66, 0.05 * h, l * 0.24), Vector3(0.0, 0.66 * h, -l * 0.24), Vector3i(2, 1, 3), paint)
	else:
		var cabin_z := l * 0.03 if style == "fusca" else -0.02 * l
		var cabin_taper := Vector2(0.72, 0.80) if style == "fusca" else Vector2(0.84, 0.78)
		_add_part(Vector3(w, 0.52 * h, l), Vector3(0.0, 0.0, 0.0), Vector3i(5, 2, 10), paint, Vector2(0.96, 0.98))
		_add_part(Vector3(w * 0.90, 0.42 * h, l * 0.52), Vector3(0.0, 0.44 * h, cabin_z), Vector3i(4, 2, 7), _glass_material(), cabin_taper)
		_add_part(Vector3(w * 0.90 * cabin_taper.x * 0.9, 0.05 * h, l * 0.52 * cabin_taper.y * 0.85), Vector3(0.0, 0.44 * h + 0.42 * h * 0.5, cabin_z), Vector3i(2, 1, 4), paint)


func _make_wheel_visual(wheel: VehicleWheel3D, radius: float) -> Node3D:
	var wrapper := Node3D.new()
	wheel.add_child(wrapper)
	var tire := MeshInstance3D.new()
	var tire_mesh := CylinderMesh.new()
	tire_mesh.top_radius = radius
	tire_mesh.bottom_radius = radius
	tire_mesh.height = 0.24
	tire_mesh.radial_segments = 16
	var tire_mat := StandardMaterial3D.new()
	tire_mat.albedo_color = Color(0.07, 0.07, 0.07)
	tire_mat.roughness = 0.9
	tire_mesh.material = tire_mat
	tire.mesh = tire_mesh
	tire.rotation.z = PI / 2.0
	wrapper.add_child(tire)
	var rim := MeshInstance3D.new()
	var rim_mesh := CylinderMesh.new()
	rim_mesh.top_radius = radius * 0.55
	rim_mesh.bottom_radius = radius * 0.55
	rim_mesh.height = 0.25
	rim_mesh.radial_segments = 10
	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = Color(0.80, 0.80, 0.82)
	rim_mat.metallic = 0.8
	rim_mat.roughness = 0.3
	rim_mesh.material = rim_mat
	rim.mesh = rim_mesh
	rim.rotation.z = PI / 2.0
	wrapper.add_child(rim)
	return wrapper


func _build_wheels() -> void:
	var wb: float = cfg.wheelbase
	var tr: float = cfg.track
	var radius: float = cfg.wheel_radius
	var y_conn: float = radius - _ride_height() + (_rest_length - _travel * 0.5)
	var positions := [
		Vector3(-tr * 0.5, y_conn, -wb * 0.5),
		Vector3(tr * 0.5, y_conn, -wb * 0.5),
		Vector3(-tr * 0.5, y_conn, wb * 0.5),
		Vector3(tr * 0.5, y_conn, wb * 0.5),
	]
	var front_drive: bool = cfg.drive == "FWD" or cfg.drive == "AWD"
	var rear_drive: bool = cfg.drive == "RWD" or cfg.drive == "AWD"
	_n_traction = 0
	for i in 4:
		var wheel := VehicleWheel3D.new()
		wheel.position = positions[i]
		wheel.wheel_radius = radius
		wheel.wheel_rest_length = _rest_length
		wheel.suspension_travel = _travel
		wheel.suspension_stiffness = 40.0
		wheel.suspension_max_force = mass * 15.0
		wheel.damping_compression = 0.88
		wheel.damping_relaxation = 0.88
		wheel.wheel_friction_slip = cfg.slip
		wheel.wheel_roll_influence = 0.08
		wheel.use_as_steering = i < 2
		wheel.use_as_traction = (i < 2 and front_drive) or (i >= 2 and rear_drive)
		if wheel.use_as_traction:
			_n_traction += 1
		add_child(wheel)
		_wheels.append(wheel)
		_wheel_meshes.append(_make_wheel_visual(wheel, radius))


func _build_lights() -> void:
	var w: float = cfg.width
	var l: float = cfg.length
	var h: float = cfg.height
	var head := StandardMaterial3D.new()
	head.albedo_color = Color(1.0, 0.97, 0.8)
	head.emission_enabled = true
	head.emission = Color(1.0, 0.95, 0.7)
	head.emission_energy_multiplier = 2.0
	var tail := StandardMaterial3D.new()
	tail.albedo_color = Color(0.6, 0.05, 0.03)
	tail.emission_enabled = true
	tail.emission = Color(1.0, 0.1, 0.05)
	tail.emission_energy_multiplier = 1.5
	for sx in [-1.0, 1.0]:
		var mi_f := MeshInstance3D.new()
		var box_f := BoxMesh.new()
		box_f.size = Vector3(0.22, 0.10, 0.06)
		box_f.material = head
		mi_f.mesh = box_f
		mi_f.position = Vector3(sx * w * 0.30, 0.05 * h, l * 0.5 + 0.03)
		add_child(mi_f)
		var mi_t := MeshInstance3D.new()
		var box_t := BoxMesh.new()
		box_t.size = Vector3(0.24, 0.10, 0.06)
		box_t.material = tail
		mi_t.mesh = box_t
		mi_t.position = Vector3(sx * w * 0.30, 0.08 * h, -l * 0.5 - 0.03)
		add_child(mi_t)


func _setup_audio() -> void:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = MIX_RATE
	gen.buffer_length = 0.2
	_audio_player = AudioStreamPlayer.new()
	_audio_player.stream = gen
	_audio_player.volume_db = -8.0
	add_child(_audio_player)
	_audio_player.play()
	_playback = _audio_player.get_stream_playback()


func _fill_audio_buffer() -> void:
	if not sound_on or _playback == null:
		return
	var frames := mini(_playback.get_frames_available(), 2048)
	if frames <= 0:
		return
	var freq := clampf(engine_rpm / 60.0 * (cfg.cylinders / 2.0), 20.0, 240.0)
	var amp := 0.04 + 0.10 * _throttle + 0.08 * (1.0 - engine_health)
	var buf := PackedVector2Array()
	buf.resize(frames)
	for i in frames:
		_phase += freq / MIX_RATE
		if _phase >= 1.0:
			_phase -= 1.0
		var saw := _phase * 2.0 - 1.0
		var sub := sin(_phase * TAU * 0.5)
		var v := (saw * 0.6 + sub * 0.4) * amp
		if engine_health < 1.0:
			v += (randf() * 2.0 - 1.0) * amp * 1.5 * (1.0 - engine_health)
		buf[i] = Vector2(v, v)
	_playback.push_buffer(buf)
