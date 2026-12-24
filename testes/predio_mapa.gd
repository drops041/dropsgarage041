extends "res://mapa_cic/mapa_cic.gd"
## só o prédio da Drops, sem carregar a cidade (pra testar a luz do PC com pouca memória)
func _ready() -> void:
	dados = {"drops_garage": {}}
	_criar_drops()

func _process(_d: float) -> void:
	pass

func _physics_process(_d: float) -> void:
	pass

func xf(_n: String) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, 0.0), Vector3.ZERO)
