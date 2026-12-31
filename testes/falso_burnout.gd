extends Node
## o "main" de mentira pras fotos do burnout (sem física)
var carro: VehicleBody3D
var visual: Node3D
var corpo_vis: Node3D
var dados: Dictionary
var mapa: Node3D
var rebaixo := 8.0
var rebaixo_t := 8.0
var AR_MAX := 18.0
var tremor := 0.0
var elev_y := 0.0
var rolo_vel := 0.0
var rodas: Array = [Roda.new(), Roda.new(), Roda.new(), Roda.new()]
var _susp := {"y": [0.0, 0.0, 0.0, 0.0]}

class Roda extends RefCounted:
	func is_in_contact() -> bool: return true
