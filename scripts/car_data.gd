class_name CarData
extends RefCounted

## Catálogo de carros brasileiros do jogo.
## gears: [ré, neutro, 1ª, 2ª, 3ª, ...] — razões do câmbio.
## engine_front: false para motor-traseiro (Fusca e Brasília).

const CARS := {
	"fusca": {
		"name": "VW Fusca 1300",
		"desc": "O clássico arrefecido a ar. Motor atrás, lento, mas quase indestrutível.",
		"color": Color(0.72, 0.12, 0.10),
		"mass": 800.0,
		"width": 1.60, "height": 1.50, "length": 4.00,
		"wheelbase": 2.10, "track": 1.30,
		"wheel_radius": 0.31,
		"max_torque": 95.0, "redline": 4200.0, "idle_rpm": 750.0,
		"gears": [-3.90, 0.0, 3.80, 2.06, 1.29, 0.91, 0.73],
		"final_drive": 4.375,
		"drive": "RWD", "engine_front": false,
		"ride_height": 0.55, "slip": 1.10,
		"style": "fusca", "cylinders": 4,
	},
	"brasilia": {
		"name": "VW Brasília",
		"desc": "A perua do povo, motor a ar atrás e jeitão de aventura.",
		"color": Color(0.85, 0.62, 0.10),
		"mass": 870.0,
		"width": 1.59, "height": 1.36, "length": 3.86,
		"wheelbase": 2.00, "track": 1.29,
		"wheel_radius": 0.31,
		"max_torque": 105.0, "redline": 4600.0, "idle_rpm": 750.0,
		"gears": [-3.90, 0.0, 3.80, 2.06, 1.29, 0.91, 0.73],
		"final_drive": 4.375,
		"drive": "RWD", "engine_front": false,
		"ride_height": 0.55, "slip": 1.15,
		"style": "hatch", "cylinders": 4,
	},
	"uno": {
		"name": "Fiat Uno Mille Fire",
		"desc": "Econômico, leve e eterno campeão de modulo flex.",
		"color": Color(0.15, 0.30, 0.70),
		"mass": 830.0,
		"width": 1.54, "height": 1.42, "length": 3.64,
		"wheelbase": 2.38, "track": 1.32,
		"wheel_radius": 0.29,
		"max_torque": 86.0, "redline": 5800.0, "idle_rpm": 850.0,
		"gears": [-3.90, 0.0, 3.91, 2.16, 1.35, 0.97, 0.77],
		"final_drive": 4.10,
		"drive": "FWD", "engine_front": true,
		"ride_height": 0.52, "slip": 1.15,
		"style": "hatch", "cylinders": 4,
	},
	"gol": {
		"name": "VW Gol 1.6 Power",
		"desc": "O carro mais brasileiro que existe. Apimentado na faixa de potência.",
		"color": Color(0.90, 0.90, 0.90),
		"mass": 950.0,
		"width": 1.66, "height": 1.42, "length": 3.90,
		"wheelbase": 2.46, "track": 1.38,
		"wheel_radius": 0.30,
		"max_torque": 145.0, "redline": 6000.0, "idle_rpm": 850.0,
		"gears": [-3.60, 0.0, 3.40, 2.00, 1.30, 1.00, 0.80],
		"final_drive": 4.18,
		"drive": "FWD", "engine_front": true,
		"ride_height": 0.54, "slip": 1.25,
		"style": "hatch", "cylinders": 4,
	},
	"saveiro": {
		"name": "VW Saveiro CS",
		"desc": "Pickup do dia a dia. Cama baixa, suspensão firme.",
		"color": Color(0.75, 0.76, 0.78),
		"mass": 1010.0,
		"width": 1.68, "height": 1.62, "length": 4.53,
		"wheelbase": 2.72, "track": 1.40,
		"wheel_radius": 0.32,
		"max_torque": 155.0, "redline": 5800.0, "idle_rpm": 850.0,
		"gears": [-3.60, 0.0, 3.40, 2.00, 1.32, 1.00, 0.81],
		"final_drive": 4.18,
		"drive": "FWD", "engine_front": true,
		"ride_height": 0.62, "slip": 1.20,
		"style": "pickup", "cylinders": 4,
	},
	"strada": {
		"name": "Fiat Strada Working",
		"desc": "Compacta, versátil e pronta para carregar (e bater) tudo.",
		"color": Color(0.75, 0.10, 0.08),
		"mass": 1040.0,
		"width": 1.71, "height": 1.60, "length": 4.47,
		"wheelbase": 2.72, "track": 1.42,
		"wheel_radius": 0.32,
		"max_torque": 125.0, "redline": 5750.0, "idle_rpm": 850.0,
		"gears": [-3.90, 0.0, 3.91, 2.16, 1.35, 0.97, 0.78],
		"final_drive": 4.10,
		"drive": "FWD", "engine_front": true,
		"ride_height": 0.62, "slip": 1.20,
		"style": "pickup", "cylinders": 4,
	},
	"onix": {
		"name": "Chevrolet Onix 1.0 Turbo",
		"desc": "Turbinado moderno: torque cheio em qualquer rotação.",
		"color": Color(0.10, 0.25, 0.60),
		"mass": 1090.0,
		"width": 1.73, "height": 1.48, "length": 4.07,
		"wheelbase": 2.60, "track": 1.44,
		"wheel_radius": 0.31,
		"max_torque": 166.0, "redline": 6200.0, "idle_rpm": 800.0,
		"gears": [-3.50, 0.0, 3.60, 2.10, 1.40, 1.00, 0.77, 0.63],
		"final_drive": 3.90,
		"drive": "FWD", "engine_front": true,
		"ride_height": 0.56, "slip": 1.30,
		"style": "hatch", "cylinders": 3, "turbo": true,
	},
}


static func torque_at(peak: float, rpm: float, redline: float, turbo := false) -> float:
	var x := clampf(rpm / redline, 0.0, 1.0)
	var c: float
	if x < 0.2:
		c = 0.45 + x * 1.2
	elif x < 0.55:
		c = 0.69 + (x - 0.2) / 0.35 * 0.31
	elif x < 0.75:
		c = 1.0
	else:
		var t := (x - 0.75) / 0.25
		c = 1.0 - t * (0.35 if not turbo else 0.5)
	return peak * c
