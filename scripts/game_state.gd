extends Node

## Estado global do jogo: carro escolhido e acessórios.

var car_id: String = "fusca"
var sound_on: bool = true


func car_cfg() -> Dictionary:
	return CarData.CARS.get(car_id, CarData.CARS["fusca"])
