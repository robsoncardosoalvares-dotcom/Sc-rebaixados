extends Node


func _ready() -> void:
	_run()


func _run() -> void:
	var only := OS.get_environment("TEST_CARS")
	for id in (CarData.CARS.keys() if only == "" else only.split(",")):
		GameState.car_id = id
		var world: Node3D = load("res://scenes/world.tscn").instantiate()
		add_child(world)
		for i in 10:
			await get_tree().physics_frame
		var car: CarVehicle = world.car
		car.touch_throttle = 1.0
		for i in 240:
			await get_tree().physics_frame
		var speed := car.linear_velocity.length()
		print("CAR %s | speed=%.1f m/s | rpm=%.0f | gear=%d | damage=%.2f" % [id, speed, car.engine_rpm, car.gear_index, car.total_damage])
		if speed < 5.0:
			print("FAIL %s: carro não acelerou (velocidade %.1f m/s)" % [id, speed])
		car.touch_throttle = 0.0
		car.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, 50.0))
		car.linear_velocity = Vector3(0.0, 0.0, 30.0)
		for i in 120:
			await get_tree().physics_frame
		var wheels_txt := "%.1f/%.1f/%.1f/%.1f" % [car.wheel_health[0], car.wheel_health[1], car.wheel_health[2], car.wheel_health[3]]
		print("CAR %s | pos-impacto: damage=%.2f | engine=%.2f | wheels=%s | flip=%s" % [
			id, car.total_damage, car.engine_health, wheels_txt, str(car.flipped),
		])
		if car.total_damage < 0.01:
			print("FAIL %s: batida não gerou dano" % id)
		world.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	print("TEST DONE")
	get_tree().quit()
