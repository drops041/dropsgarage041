extends RefCounted
## (24/12) quanto custa a conta de cada quadro (sem desenho): desliga um pedaço por vez e mede o relógio.
## DROPS_TESTE=cpu   (rodar com --headless --fixed-fps 60: o jogo corre o mais rápido que dá)
var m: Node
var t := 0
var fila: Array = []
var _t0 := 0
var _base := 0.0
var _nome := ""
var _volta := Callable()
const N := 240

func _init(main: Node) -> void:
	m = main


func passo() -> void:
	t += 1
	if t == 30:
		m.intro = 0.0
		print("cp abriu em ", Time.get_ticks_msec(), " ms, nos ", int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), " memoria ", int(OS.get_static_memory_usage() / 1048576.0), " MB")
	if t == 120 and OS.get_environment("DROPS_CONTA") == "carro":
		carro()
		m.get_tree().quit()
	if t < 900:
		return
	if t == 900:
		fila.append(["# tudo", []])
		fila.append(["# tudo (de novo)", []])
		for c in m.get_children():
			if c.name.begins_with("@") and not (c is CanvasLayer):
				continue
			fila.append([String(c.name) + " (" + c.get_class() + ")", [c]])
		fila.append(["todas as animacoes", m.find_children("*", "AnimationPlayer", true, false) + m.find_children("*", "AnimationTree", true, false)])
		fila.append(["carros parados (@)", m.get_children().filter(func(c): return c is CarroVisual)])
		for c in m.oficina.raiz.get_children() + m.oficina.get_children():
			if c.get_script() != null:
				fila.append(["  oficina/" + String(c.name) + " " + str(c.get_script().resource_path).get_file(), [c]])
	var f := (t - 900) % N
	if f == N - 1:
		var ms := (Time.get_ticks_usec() - _t0) / 1000.0 / (N - 11)
		if _nome.begins_with("#"):
			_base = ms
			print("cp %s: %.3f ms por quadro" % [_nome, ms])
		elif _base - ms > 0.03:
			print("cp   sem %-52s -%.3f ms" % [_nome, _base - ms])
		if _volta.is_valid():
			_volta.call()
	if f == 10:
		_t0 = Time.get_ticks_usec()
	if f == 0:
		if fila.is_empty():
			m.get_tree().quit()
			return
		var q: Array = fila.pop_front()
		_nome = q[0]
		var ns: Array = q[1].filter(func(n): return is_instance_valid(n))
		var ant := ns.map(func(n): return n.process_mode)
		for n in ns:
			n.process_mode = Node.PROCESS_MODE_DISABLED
		_volta = func():
			for i in ns.size():
				if is_instance_valid(ns[i]):
					ns[i].process_mode = ant[i]


## como o carro do jogador é montado (malhas, material e quem faz sombra). DROPS_CONTA=carro
func carro() -> void:
	for mi: MeshInstance3D in m.carro.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null: continue
		var nm := []
		for s in mi.mesh.get_surface_count():
			var mt := mi.get_active_material(s)
			nm.append(("SH:" + str(mt.shader.resource_path).get_file() if mt is ShaderMaterial else ("T%d" % mt.transparency if mt else "nulo")))
		var tri := 0
		for s in mi.mesh.get_surface_count():
			if mi.mesh is ArrayMesh: tri += mi.mesh.surface_get_array_index_len(s) / 3
		print("cr ", String(m.carro.get_path_to(mi)).right(70), " vis ", mi.is_visible_in_tree(), " cast ", mi.cast_shadow, " sup ", nm.size(), " tri ", tri, " ", nm)
