extends RefCounted
## (24/12) o que está longe carrega aos poucos? Leva o carro pra perto de cada lugar e volta. DROPS_TESTE=perto DROPS_PERF=1
var m: Node
var t := 0
var i := 0
var lista: Array = []
var _pior := 0
var _ult := 0

func _init(main: Node) -> void:
	m = main
	var mp = m.mapa
	lista = [["na Drops", Vector3.INF], ["encontro a 420 m", mp.xf("hangar").origin + Vector3(-420, 0, 0)], ["encontro a 60 m", mp.xf("hangar").origin + Vector3(-60, 0, 30)], ["posto a 430 m", mp.xf("posto").origin + Vector3(430, 0, 0)],
		["delegacia a 400 m", m.del_xf.origin + Vector3(400, 0, 0)], ["de volta na Drops", mp.drops_ponto(Vector3(2, 0, -6))], ["de novo no encontro", mp.xf("hangar").origin + Vector3(-300, 0, 0)]]


func passo() -> void:
	t += 1
	var agora := Time.get_ticks_usec()
	if t > 5:
		_pior = maxi(_pior, agora - _ult)
	_ult = agora
	if t == 20:
		m.intro = 0.0
		print("pt abriu em ", Time.get_ticks_msec(), " ms, memoria ", int(OS.get_static_memory_usage() / 1048576.0), " MB, nos ", int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
	if t < 60:
		return
	if (t - 60) % 420 == 0:
		if i > 0:
			var n := {}
			for it in m.longe.itens:
				n[it["estado"]] = int(n.get(it["estado"], 0)) + 1
			print("pt ", lista[i - 1][0], ": estados ", n, " memoria ", int(OS.get_static_memory_usage() / 1048576.0), " MB, nos ", int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), ", pior quadro %.1f ms" % (_pior / 1000.0),
				", parados ", m.role.parados.filter(func(x): return is_instance_valid(x)).size(), " tarefas anim paradas ", m.longe._gente.filter(func(g): return not g[0].active).size(), "/", m.longe._gente.size())
		if i >= lista.size():
			m.get_tree().quit()
			return
		if (lista[i][1] as Vector3).is_finite():
			m.carro.freeze = true
			m.carro.global_position = m.mapa.no_chao(lista[i][1], 0.6)
			m._tem_xf = false
		_pior = 0
		i += 1
