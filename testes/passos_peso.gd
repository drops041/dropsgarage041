extends RefCounted
## (24/12) quanto pesa cada lugar: chamadas de desenho, triângulos, memória de vídeo e tempo de script/física.
## DROPS_TESTE=peso  DROPS_RAIO=600  (raio da cidade carregada em volta, metros)
var m: Node
var t := 0
var k := -1
var lugares: Array = []
var soma := [0.0, 0.0, 0.0, 0.0, 0]

func _init(main: Node) -> void:
	m = main
	if OS.has_environment("DROPS_RAIO"):
		m.mapa.raio_carregar = float(OS.get_environment("DROPS_RAIO"))
		m.mapa.raio_descarregar = m.mapa.raio_carregar + 150.0
		m.mapa.distancia_construcoes = m.mapa.raio_carregar + 50.0
	lugares = [["salao", Vector3(2.5, 1.7, 14.2), Vector3(4.0, 1.4, 26.0)], ["salao_pra_rua", Vector3(2.5, 1.7, 26.0), Vector3(2.4, 1.4, 0.0)],
		["segundo_andar", Vector3(1.4, 6.6, 15.2), Vector3(1.0, 5.6, 28.0)], ["andar_janela", Vector3(2.6, 6.5, 26.6), Vector3(3.0, 5.6, 14.0)],
		["rua_portao", Vector3(2.5, 1.8, -8.0), Vector3(2.5, 1.5, 10.0)], ["rua_comprida", Vector3(2.0, 2.2, -6.0), Vector3(80.0, 1.0, -7.0)], ["rua_outro_lado", Vector3(2.0, 2.2, -6.0), Vector3(-80.0, 1.0, -7.0)]]


func passo() -> void:
	t += 1
	if t == 30:
		m.intro = 0.0
	if OS.has_environment("DROPS_TEXTURAS"):
		if t == 200:
			texturas()
			m.get_tree().quit()
		return
	m.get_viewport().disable_3d = t < 895 # deixa a cidade carregar sem desenhar (aqui o desenho é no processador: lento)
	if t < 900:
		return
	if OS.has_environment("DROPS_QUEM"):
		quem()
		return
	var f := (t - 900) % 16
	if f == 0:
		k += 1
		if k >= lugares.size():
			m.get_tree().quit()
			return
		m.cam_teste = Transform3D(Basis(), m.mapa.drops_ponto(lugares[k][1])).looking_at(m.mapa.drops_ponto(lugares[k][2]), Vector3.UP)
		m.usar_cam_teste = true
		soma = [0.0, 0.0, 0.0, 0.0, 0]
	elif f > 8:
		soma[0] += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		soma[1] += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		soma[2] += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		soma[3] += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		soma[4] += 1
		if f == 15:
			var n := float(soma[4])
			print("ps %-16s desenhos %5d  triangulos %6.2f M  script %5.2f ms  fisica %5.2f ms  video %5d MB  nos %d  blocos %d" % [lugares[k][0], soma[0] / n, soma[1] / n / 1e6, soma[2] / n, soma[3] / n,
				Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), m.mapa._carregados.size()])


## o que mais ocupa a memória de vídeo (conta pelos materiais de tudo que está na cena; funciona sem placa de vídeo)
const BPP := {Image.FORMAT_DXT1: 0.5, Image.FORMAT_DXT3: 1.0, Image.FORMAT_DXT5: 1.0, Image.FORMAT_RGTC_R: 0.5, Image.FORMAT_RGTC_RG: 1.0, Image.FORMAT_BPTC_RGBA: 1.0,
	Image.FORMAT_BPTC_RGBF: 1.0, Image.FORMAT_BPTC_RGBFU: 1.0, Image.FORMAT_L8: 1.0, Image.FORMAT_R8: 1.0, Image.FORMAT_RG8: 2.0, Image.FORMAT_LA8: 2.0, Image.FORMAT_RGB8: 4.0, Image.FORMAT_RGBA8: 4.0}

func texturas() -> void:
	var tex := {}
	var malhas := {}
	var dono := {}
	for n in m.get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var mats: Array = [(n as GeometryInstance3D).material_override, (n as GeometryInstance3D).material_overlay]
		var mesh: Mesh = null
		if n is MeshInstance3D:
			mesh = n.mesh
			if mesh:
				for i in mesh.get_surface_count():
					mats.append(n.get_active_material(i))
		elif n is MultiMeshInstance3D and n.multimesh:
			mesh = n.multimesh.mesh
			if mesh:
				for i in mesh.get_surface_count():
					mats.append(mesh.surface_get_material(i))
		var topo := caminho(n)
		if mesh is ArrayMesh and not malhas.has(mesh):
			var b := 0
			for i in mesh.get_surface_count():
				b += mesh.surface_get_array_len(i) * 48 + mesh.surface_get_array_index_len(i) * 4
			malhas[mesh] = [b, topo, mesh.resource_path]
		for mt in mats:
			if mt == null:
				continue
			for pr in mt.get_property_list():
				if pr["type"] == TYPE_OBJECT:
					var v = mt.get(pr["name"])
					if v is Texture2D and not tex.has(v):
						tex[v] = [int(v.get_width() * v.get_height() * float(BPP.get(v.get_format() if v.has_method("get_format") else Image.FORMAT_RGBA8, 4.0)) * 1.33), v.resource_path, v.get_width(), v.get_height(), v.get_format() if v.has_method("get_format") else -1, topo]
	for par in [["texturas", tex], ["malhas", malhas]]:
		var g := {}
		var tot := 0
		for q in par[1].values():
			tot += int(q[0])
			var tp: String = q[5] if par[0] == "texturas" else q[1]
			if not g.has(tp):
				g[tp] = [0, 0]
			g[tp][0] += int(q[0])
			g[tp][1] += 1
		print("ps == %s: %.0f MB em %d" % [par[0], tot / 1048576.0, par[1].size()])
		var ks := g.keys()
		ks.sort_custom(func(a, b): return g[a][0] > g[b][0])
		for q in ks.slice(0, 22):
			print("ps   %7.1f MB %4d  %s" % [g[q][0] / 1048576.0, g[q][1], q])
	var l := tex.values()
	l.sort_custom(func(a, b): return a[0] > b[0])
	for q in l.slice(0, 40):
		print("ps tex %6.1f MB %dx%d f%d %s [%s]" % [q[0] / 1048576.0, q[2], q[3], q[4], str(q[1]).trim_prefix("res://"), q[5]])


func caminho(n: Node) -> String:
	var p := []
	var a := n
	while a != null and a != m and p.size() < 40:
		p.push_front(String(a.name).rstrip("0123456789"))
		a = a.get_parent()
	return "/".join(p.slice(0, 3))


## quem pesa: em cada lugar, esconde/desliga uma coisa por vez e mostra quanto caiu. DROPS_QUEM="salao,andar_janela"
var _fila: Array = []
var _base := [0, 0.0]
var _volta := Callable()
var _nome := ""

func quem() -> void:
	if t == 900:
		for lg in OS.get_environment("DROPS_QUEM").split(","):
			for l in lugares:
				if l[0] == lg:
					_fila.append(["# " + lg, func():
						m.cam_teste = Transform3D(Basis(), m.mapa.drops_ponto(l[1])).looking_at(m.mapa.drops_ponto(l[2]), Vector3.UP)
						m.usar_cam_teste = true
						return Callable()])
			_fila.append(["sombra do sol", func(): return liga(m.sol_luz, "shadow_enabled")])
			var luzes: Array = m.get_tree().root.find_children("*", "Light3D", true, false).filter(func(x): return x.shadow_enabled and x.is_visible_in_tree() and not (x is DirectionalLight3D))
			_fila.append(["sombra das %d lampadas" % luzes.size(), func(): return varios(luzes, "shadow_enabled")])
			for lz in luzes:
				_fila.append(["  sombra %s %s alc %.1f" % [lz.get_parent().name, m.oficina.local(lz.global_position).snapped(Vector3.ONE * 0.1), lz.omni_range if lz is OmniLight3D else lz.spot_range], func(): return liga(lz, "shadow_enabled")])
			_fila.append(["parede de rodas", func(): return liga(m.oficina.raiz.get_node("ParedeDasRodas"), "visible")])
			_fila.append(["cidade (blocos)", func(): return varios(m.mapa._carregados.values(), "visible")])
			_fila.append(["predio da drops", func(): return liga(m.mapa.drops, "visible")])
			_fila.append(["segundo andar", func(): return liga(m.oficina.cima, "visible")])
			_fila.append(["dinamometro", func(): return liga(m.oficina.dina, "visible")])
			_fila.append(["elevador", func(): return liga(m.oficina.elev, "visible")])
			_fila.append(["oficina toda", func(): return liga(m.oficina.raiz, "visible")])
			_fila.append(["barracao", func(): return liga(m.barracao, "visible")])
			_fila.append(["seu carro", func(): return liga(m.carro, "visible")])
			_fila.append(["resto do jogo", func(): return varios(m.get_children().filter(func(x): return x is Node3D and x != m.mapa and x != m.carro and x != m.barracao and x != m.cam and not (x is Light3D)), "visible")])
	if (t - 900) % 6 == 5 and _nome != "":
		var d := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		var tr := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6
		if _nome.begins_with("#"):
			_base = [d, tr]
			print("ps %s: desenhos %d triangulos %.2f M" % [_nome, d, tr])
		else:
			print("ps   sem %-46s -%5d desenhos  -%5.2f M" % [_nome, _base[0] - d, _base[1] - tr])
		if _volta.is_valid():
			_volta.call()
		_nome = ""
	if (t - 900) % 6 == 0:
		if _fila.is_empty():
			m.get_tree().quit()
			return
		var q: Array = _fila.pop_front()
		_nome = q[0]
		_volta = q[1].call()


func liga(n: Object, prop: String) -> Callable:
	return varios([n], prop)


func varios(ns: Array, prop: String) -> Callable:
	var ant := ns.map(func(x): return x.get(prop) if is_instance_valid(x) else null)
	for x in ns:
		if is_instance_valid(x):
			x.set(prop, false)
	return func():
		for i in ns.size():
			if is_instance_valid(ns[i]):
				ns[i].set(prop, ant[i])
