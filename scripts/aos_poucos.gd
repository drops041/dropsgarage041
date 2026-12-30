class_name AosPoucos
extends Node
## (24/12) CARREGA AOS POUCOS (pedido do dono): lugar longe da Drops (posto, delegacia, encontro no galpão) não entra mais na
## memória na abertura. Quando você vem chegando, o disco lê em segundo plano e o jogo monta uma coisa por vez, a uns 450 m
## (só dá pra ver a partir de 300 m). Olha também pra onde você está indo. Foi embora: sai da memória.
## Uso: por(centro, arquivos, montar) — montar() cria os nós em cima do main; o que ele criar é o que sai da memória.

const LIGA := 450.0
const DESLIGA := 700.0
enum {FORA, LENDO, PREPARANDO, PRONTO}

var m: Node
var itens: Array[Dictionary] = []
var _p_ult := Vector3.INF
var _vel := Vector3.ZERO
var _t := 0.0
var _folga := 0
var _gente: Array = []                             # [AnimationPlayer, de quem é, distância]: parado quando ninguém vê


func _init(main: Node) -> void:
	m = main
	name = "AosPoucos"


## "pai" = onde o montar() pendura as coisas (null = no main). "antes" = conta pesada que pode ser feita em segundo plano
func por(centro: Vector3, arquivos: Array, montar: Callable, pai: Node = null, antes := Callable()) -> void:
	itens.append({"centro": centro, "pai": pai if pai else m, "arqs": arquivos.filter(func(a): return ResourceLoader.exists(a)), "montar": montar, "antes": antes, "tarefa": -1,
		"estado": FORA, "res": [], "nos": []})


## bonecos animados que ficam na rua: longe (já não são desenhados) a animação para e não gasta conta
func gente(dono: Node3D, distancia: float) -> void:
	for a in dono.find_children("*", "AnimationPlayer", true, false):
		_gente.append([a, dono, distancia])


func _voce() -> Vector3:
	if m.pe and m.pessoa:
		return m.pessoa.global_position
	return m.carro.global_position if m.carro else Vector3.INF


## teleporte (missão, clandestina, garagem): monta na hora o que já dá pra ver do lugar novo
func ja(p: Vector3) -> void:
	for it in itens:
		if it["estado"] != PRONTO and _plano(it["centro"], p) < 330.0:
			_montar(it)


static func _plano(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _process(dt: float) -> void:
	_folga -= 1
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.1
	var p := _voce()
	if not p.is_finite():
		return
	if _p_ult.is_finite() and _p_ult.distance_to(p) < 30.0:
		_vel = _vel.lerp((p - _p_ult) / 0.1, 0.2)
	else:
		_vel = Vector3.ZERO
	_p_ult = p
	var cam := get_viewport().get_camera_3d()
	if cam:
		var some := false
		for g in _gente:
			if not is_instance_valid(g[0]) or not is_instance_valid(g[1]):
				some = true
				continue
			var perto := (g[1] as Node3D).global_position.distance_to(cam.global_position) < float(g[2])
			if (g[0] as AnimationPlayer).active != perto:
				(g[0] as AnimationPlayer).active = perto
		if some:
			_gente = _gente.filter(func(g): return is_instance_valid(g[0]) and is_instance_valid(g[1]))
	var frente := p + _vel * 4.0                      # onde você vai estar daqui a 4 segundos
	var melhor: Dictionary = {}
	var md := INF
	var lendo := 0
	for it in itens:
		var d := minf(_plano(it["centro"], p), _plano(it["centro"], frente))
		match int(it["estado"]):
			FORA:
				if d < LIGA and d < md:
					md = d
					melhor = it
			LENDO:
				lendo += 1
				if _leu(it):
					_segurar(it)
					if (it["antes"] as Callable).is_valid():
						it["tarefa"] = WorkerThreadPool.add_task(it["antes"])
					it["estado"] = PREPARANDO
			PREPARANDO:
				lendo += 1
				if _folga <= 0 and (int(it["tarefa"]) < 0 or WorkerThreadPool.is_task_completed(it["tarefa"])):
					_montar(it)
					_folga = 6 if d < 320.0 else 10          # uma coisa por vez, com uns quadros de descanso
			PRONTO:
				if _plano(it["centro"], p) > DESLIGA:
					_tirar(it)
	if not melhor.is_empty() and lendo < 3:
		for a in melhor["arqs"]:
			ResourceLoader.load_threaded_request(a)
		melhor["estado"] = LENDO


func _leu(it: Dictionary) -> bool:
	for a in it["arqs"]:
		if ResourceLoader.load_threaded_get_status(a) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
	return true


## guarda os arquivos lidos: o montar() pega eles prontos
func _segurar(it: Dictionary) -> void:
	it["res"] = []
	for a in it["arqs"]:
		it["res"].append(ResourceLoader.load_threaded_get(a) if it["estado"] == LENDO else load(a))


func _montar(it: Dictionary) -> void:
	var t0 := Time.get_ticks_usec()
	if it["estado"] in [FORA, LENDO]:
		_segurar(it)
	if int(it["tarefa"]) >= 0:
		WorkerThreadPool.wait_for_task_completion(it["tarefa"])
		it["tarefa"] = -1
	var pai: Node = it["pai"]
	var antes := pai.get_child_count()
	(it["montar"] as Callable).call()
	it["nos"] = pai.get_children().slice(antes)
	Medidor.fim("lugar " + "+".join((it["arqs"] as Array).slice(0, 2).map(func(a): return str(a).get_file().get_basename())), t0)
	it["estado"] = PRONTO
	if OS.has_environment("DROPS_PERF"):
		print("aos poucos: montou ", it["arqs"].map(func(a): return str(a).get_file()), " em %.1f ms, a %d m" % [(Time.get_ticks_usec() - t0) / 1000.0, int(_plano(it["centro"], _voce()))])


func _exit_tree() -> void:
	for it in itens:                                   # saiu da rua no meio: não deixa conta rodando sozinha
		if int(it["tarefa"]) >= 0:
			WorkerThreadPool.wait_for_task_completion(it["tarefa"])
			it["tarefa"] = -1


func _tirar(it: Dictionary) -> void:
	for n in it["nos"]:
		if is_instance_valid(n):
			(n as Node).queue_free()
	it["nos"] = []
	it["res"] = []
	it["estado"] = FORA
