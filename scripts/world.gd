extends Node3D

const CameraDistance: float = 4.6

var car: CarVehicle
var hud: GameHud
var camera: Camera3D
var cam_mode: int = 0
var _spawn_transform: Transform3D


func _ready() -> void:
	_build_environment()
	_build_track()
	_spawn_car()
	hud = GameHud.new()
	add_child(hud)
	hud.setup(car, self)
	hud.respawn_requested.connect(_respawn)
	hud.camera_requested.connect(_toggle_camera)
	hud.menu_requested.connect(_go_menu)


func _process(delta: float) -> void:
	if car == null or camera == null:
		return
	if cam_mode == 0:
		var target := car.global_position + car.global_transform.basis * Vector3(0.0, 2.0, -CameraDistance)
		var t := 1.0 - exp(-6.0 * delta)
		camera.global_position = camera.global_position.lerp(target, t)
		camera.look_at(car.global_position + Vector3(0.0, 0.8, 0.0))
	else:
		camera.global_position = car.global_position + car.global_transform.basis * Vector3(0.28, 1.05, 0.35)
		camera.global_transform.basis = car.global_transform.basis * Basis(Vector3.UP, PI)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_C:
			_toggle_camera()
		elif event.keycode == KEY_R:
			_respawn()
		elif event.keycode == KEY_ESCAPE:
			_go_menu()


func _toggle_camera() -> void:
	cam_mode = (cam_mode + 1) % 2


func _respawn() -> void:
	if car != null:
		car.respawn(_spawn_transform)


func _go_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/menu.tscn")


func _spawn_car() -> void:
	var cfg := GameState.car_cfg()
	car = CarVehicle.new()
	add_child(car)
	_spawn_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, cfg.ride_height + 0.25, 8.0))
	car.global_transform = _spawn_transform
	camera = Camera3D.new()
	camera.fov = 70.0
	add_child(camera)
	camera.position = Vector3(0.0, 3.0, 14.0)
	camera.look_at(car.global_position)


func _build_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color(0.22, 0.44, 0.78)
	mat.sky_horizon_color = Color(0.72, 0.78, 0.86)
	mat.ground_bottom_color = Color(0.20, 0.22, 0.22)
	mat.ground_horizon_color = Color(0.68, 0.73, 0.78)
	sky.sky_material = mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	add_child(sun)


func _make_material(color: Color, rough := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m


func _static_box(pos: Vector3, size: Vector3, color: Color, rot_x_deg := 0.0, rot_y_deg := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	var basis := Basis.from_euler(Vector3(deg_to_rad(rot_x_deg), deg_to_rad(rot_y_deg), 0.0))
	body.transform = Transform3D(basis, pos)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = _make_material(color)
	mi.mesh = bm
	body.add_child(mi)
	add_child(body)
	return body


func _visual_plane(pos: Vector3, size: Vector2, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	pm.material = _make_material(color)
	mi.mesh = pm
	mi.position = pos
	add_child(mi)


func _rigid_prop(pos: Vector3, size: Vector3, color: Color, prop_mass: float, cylinder := false) -> void:
	var rb := RigidBody3D.new()
	rb.mass = prop_mass
	rb.position = pos
	var cs := CollisionShape3D.new()
	var mi := MeshInstance3D.new()
	var mat := _make_material(color)
	if cylinder:
		var shape := CylinderShape3D.new()
		shape.radius = size.x
		shape.height = size.y
		cs.shape = shape
		var cm := CylinderMesh.new()
		cm.top_radius = size.x
		cm.bottom_radius = size.x
		cm.height = size.y
		cm.material = mat
		mi.mesh = cm
	else:
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		var bm := BoxMesh.new()
		bm.size = size
		bm.material = mat
		mi.mesh = bm
	rb.add_child(cs)
	rb.add_child(mi)
	add_child(rb)


func _build_track() -> void:
	_static_box(Vector3(0.0, -1.0, 0.0), Vector3(400.0, 2.0, 400.0), Color(0.30, 0.52, 0.25))
	_visual_plane(Vector3(0.0, 0.02, 0.0), Vector2(80.0, 110.0), Color(0.22, 0.23, 0.25))
	_visual_plane(Vector3(0.0, 0.03, -70.0), Vector2(12.0, 180.0), Color(0.24, 0.25, 0.27))
	_visual_plane(Vector3(-60.0, 0.03, 20.0), Vector2(180.0, 12.0), Color(0.24, 0.25, 0.27))
	for i in 16:
		_visual_plane(Vector3(0.0, 0.04, -70.0 - 87.5 + i * 11.5), Vector2(0.25, 4.0), Color(0.9, 0.9, 0.85))
	for i in 12:
		_visual_plane(Vector3(-60.0 - 75.0 + i * 13.6, 0.04, 20.0), Vector2(4.0, 0.25), Color(0.9, 0.9, 0.85))
	_static_box(Vector3(0.0, 1.05, -34.0), Vector3(7.0, 0.5, 10.0), Color(0.45, 0.46, 0.48), -14.0)
	_static_box(Vector3(-20.0, 1.5, -14.0), Vector3(5.0, 0.6, 11.0), Color(0.45, 0.46, 0.48), -20.0)
	_static_box(Vector3(14.0, 0.9, 30.0), Vector3(6.0, 0.4, 9.0), Color(0.45, 0.46, 0.48), -12.0, 25.0)
	_static_box(Vector3(0.0, 0.07, 16.0), Vector3(10.0, 0.14, 1.4), Color(0.85, 0.82, 0.5))
	_static_box(Vector3(30.0, 0.4, 40.0), Vector3(14.0, 0.8, 0.6), Color(0.8, 0.8, 0.78))
	_static_box(Vector3(30.0, 1.6, 40.4), Vector3(14.0, 2.4, 0.2), Color(0.9, 0.3, 0.25))
	_static_box(Vector3(-45.0, 0.4, -45.0), Vector3(10.0, 0.8, 0.6), Color(0.8, 0.8, 0.78))
	_static_box(Vector3(0.0, 1.5, -60.5), Vector3(130.0, 3.0, 1.0), Color(0.5, 0.5, 0.52))
	_static_box(Vector3(0.0, 1.5, 60.5), Vector3(130.0, 3.0, 1.0), Color(0.5, 0.5, 0.52))
	_static_box(Vector3(-65.5, 1.5, 0.0), Vector3(1.0, 3.0, 130.0), Color(0.5, 0.5, 0.52))
	_static_box(Vector3(65.5, 1.5, 0.0), Vector3(1.0, 3.0, 130.0), Color(0.5, 0.5, 0.52))
	var cone_color := Color(1.0, 0.45, 0.05)
	var cone_spots := [
		Vector3(6.0, 0.3, 2.0), Vector3(8.2, 0.3, 0.0), Vector3(6.0, 0.3, -2.0),
		Vector3(-6.0, 0.3, 6.0), Vector3(-8.0, 0.3, 8.0),
		Vector3(0.0, 0.3, -20.0), Vector3(1.6, 0.3, -22.0),
		Vector3(-4.0, 0.3, -30.0), Vector3(-2.4, 0.3, -32.0),
		Vector3(12.0, 0.3, 12.0), Vector3(-12.0, 0.3, -4.0), Vector3(18.0, 0.3, -8.0),
	]
	for p in cone_spots:
		_rigid_prop(p, Vector3(0.22, 0.6, 0.22), cone_color, 1.6, true)
	var crate_color := Color(0.72, 0.55, 0.3)
	for i in 4:
		_rigid_prop(Vector3(22.0 + (i % 2) * 0.7, 0.32 + (i / 2) * 0.66, -18.0 - (i / 2) * 0.2), Vector3(0.62, 0.62, 0.62), crate_color, 7.0)
	for i in 3:
		_rigid_prop(Vector3(-14.0 + i * 2.2, 0.32, 22.0), Vector3(0.62, 0.62, 0.62), crate_color, 7.0)
	var building_colors := [Color(0.6, 0.35, 0.3), Color(0.35, 0.45, 0.6), Color(0.65, 0.6, 0.5), Color(0.4, 0.55, 0.4), Color(0.55, 0.5, 0.6), Color(0.6, 0.55, 0.35)]
	var buildings := [
		Vector3(-95.0, 12.0, -90.0), Vector3(-70.0, 16.0, 95.0), Vector3(90.0, 10.0, -95.0),
		Vector3(105.0, 14.0, 60.0), Vector3(-110.0, 9.0, 10.0), Vector3(80.0, 18.0, 110.0),
	]
	for i in buildings.size():
		var b: Vector3 = buildings[i]
		_static_box(b, Vector3(18.0, b.y * 2.0, 18.0), building_colors[i % building_colors.size()])
