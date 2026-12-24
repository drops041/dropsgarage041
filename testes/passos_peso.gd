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
	if OS.has_environment("DROPS_CONTA"):
		if t == 900:
			if OS.get_environment("DROPS_CONTA") == "junta":
				junta()
			else:
				conta()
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
			var gr := {"parede de rodas": [m.oficina.raiz.get_node("ParedeDasRodas")], "cidade (blocos)": m.mapa._carregados.values(), "predio da drops": [m.mapa.drops],
				"segundo andar": [m.oficina.cima], "dinamometro": [m.oficina.dina], "elevador": [m.oficina.elev], "oficina (moveis)": [m.oficina.raiz], "barracao": [m.barracao], "seu carro": [m.carro],
				"resto": m.get_children().filter(func(x): return x is Node3D and not (x in [m.mapa, m.carro, m.barracao, m.cam, m.oficina]) and not (x is Light3D)),
				"resto do mapa": m.mapa.get_children().filter(func(x): return x is Node3D and x != m.mapa.drops and not (x in m.mapa._carregados.values()))}
			for g in gr:
				_fila.append([g, func(): return varios(gr[g], "visible")])
				_fila.append(["   so a sombra de " + g, func(): return sem_sombra(gr[g])])
		for i in int(OS.get_environment("DROPS_PULA")):      # aqui falta memória pra medir tudo de uma vez
			_fila.remove_at(1)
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


func sem_sombra(ns: Array) -> Callable:
	var gs: Array = []
	for n in ns:
		if is_instance_valid(n):
			gs.append_array((n as Node).find_children("*", "GeometryInstance3D", true, false))
			if n is GeometryInstance3D:
				gs.append(n)
	return varios(gs, "cast_shadow")


func liga(n: Object, prop: String) -> Callable:
	return varios([n], prop)


func varios(ns: Array, prop: String) -> Callable:
	var ant := ns.map(func(x): return x.get(prop) if is_instance_valid(x) else null)
	for x in ns:
		if is_instance_valid(x):
			x.set(prop, 0 if prop == "cast_shadow" else false)
	return func():
		for i in ns.size():
			if is_instance_valid(ns[i]):
				ns[i].set(prop, ant[i])


## conta de cabeça (sem placa de vídeo): o que cada lâmpada com sombra e o sol precisam desenhar, por dono. DROPS_CONTA=1
func conta() -> void:
	var gi: Array = []
	for n in m.get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree() or g.layers == 0 or g is Label3D or g is Sprite3D:
			continue
		var mesh: Mesh = g.mesh if g is MeshInstance3D else (g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh else null)
		if mesh == null:
			continue
		var tri := 0
		for i in mesh.get_surface_count():
			if mesh is ArrayMesh:
				tri += (mesh.surface_get_array_index_len(i) if mesh.surface_get_array_index_len(i) > 0 else mesh.surface_get_array_len(i)) / 3
			else:
				tri += 100
		var vezes: int = g.multimesh.visible_instance_count if g is MultiMeshInstance3D else 1
		if g is MultiMeshInstance3D and vezes < 0:
			vezes = g.multimesh.instance_count
		gi.append([g, g.global_transform * g.get_aabb(), mesh.get_surface_count(), tri * vezes, caminho(g)])
	print("ct instancias visiveis ", gi.size())
	var bx: Transform3D = m.barracao.xf
	print("ct barracao na oficina ", m.oficina.local(bx.origin), " portao olha pra ", (m.oficina.xf.basis.inverse() * bx.basis.z).snapped(Vector3.ONE * 0.01), " sol (local barracao) vai pra ", (bx.basis.inverse() * -m.sol_luz.global_basis.z).snapped(Vector3.ONE * 0.01), " sol (local oficina) vai pra ", (m.oficina.xf.basis.inverse() * -m.sol_luz.global_basis.z).snapped(Vector3.ONE * 0.01))
	for c in m.get_children():
		if c is Node3D:
			var n: int = c.find_children("*", "GeometryInstance3D", true, false).size()
			if n > 20:
				print("ct filho ", c.name, " ", c.get_class(), " ", c.get_script().resource_path if c.get_script() else "", " malhas ", n, " visivel ", c.is_visible_in_tree(), " em ", m.oficina.local(c.global_position).snapped(Vector3.ONE), " anims ", c.find_children("*", "AnimationPlayer", true, false).filter(func(a): return a.is_playing()).size())
	print("ct camadas: sem sol ", gi.filter(func(e): return e[0].layers == Leveza.SEM_SOL).size(), " andar ", gi.filter(func(e): return e[0].layers == Leveza.ANDAR).size(), " andar sem sol ", gi.filter(func(e): return e[0].layers == Leveza.ANDAR_SEM_SOL).size(),
		" oclusores ", m.find_children("Oclusor*", "OccluderInstance3D", true, false).map(func(o): return [o.get_parent().name, o.occluder.get_indices().size() / 3]))
	for lg in lugares:
		var cam := Camera3D.new()
		m.add_child(cam)
		cam.fov = m.cam.fov
		cam.far = m.cam.far
		cam.global_transform = Transform3D(Basis(), m.mapa.drops_ponto(lg[1])).looking_at(m.mapa.drops_ponto(lg[2]), Vector3.UP)
		var pl := cam.get_frustum()
		var tot := {}
		var s := [0, 0, 0]
		for e in gi:
			var g: GeometryInstance3D = e[0]
			var cx: AABB = e[1]
			if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				continue
			var d := cam.global_position.distance_to(cx.get_center())
			if g.visibility_range_end > 0.0 and d > g.visibility_range_end:
				continue
			var fora := false
			for q in pl:
				var pt := cx.position
				if q.normal.x < 0: pt.x += cx.size.x
				if q.normal.y < 0: pt.y += cx.size.y
				if q.normal.z < 0: pt.z += cx.size.z
				if q.distance_to(pt) > 0.0:
					fora = true
					break
			if fora:
				continue
			for q in [tot.get_or_add(e[4], [0, 0, 0]), s]:
				q[0] += 1
				q[1] += e[2]
				q[2] += e[3]
		print("ct CAMERA ", lg[0], ": objetos ", s[0], " superficies ", s[1], " triangulos %.2f M" % (s[2] / 1e6))
		var ch := tot.keys()
		ch.sort_custom(func(a, b): return tot[a][1] > tot[b][1])
		for c in ch.slice(0, 9):
			print("ct      %-70s obj %4d sup %4d tri %.3f M" % [c, tot[c][0], tot[c][1], tot[c][2] / 1e6])
		cam.free()
	for l in m.get_tree().root.find_children("*", "Light3D", true, false):
		if not l.shadow_enabled or not l.is_visible_in_tree():
			continue
		var tot := {}
		var s := [0, 0, 0]
		for e in gi:
			var g: GeometryInstance3D = e[0]
			if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or (g.layers & l.shadow_caster_mask) == 0:
				continue
			var cx: AABB = e[1]
			if l is DirectionalLight3D:
				if cx.get_center().distance_to(m.mapa.drops_ponto(Vector3(2.0, 2.0, 18.0))) - cx.size.length() / 2.0 > l.directional_shadow_max_distance:
					continue
			else:
				var alc: float = l.omni_range if l is OmniLight3D else l.spot_range
				var o: Vector3 = l.global_position
				if o.distance_to(o.clamp(cx.position, cx.end)) > alc:
					continue
			var t2: Array = tot.get_or_add(e[4], [0, 0, 0])
			for q in [t2, s]:
				q[0] += 1
				q[1] += e[2]
				q[2] += e[3]
		print("ct LUZ ", l.get_parent().name, " ", m.oficina.local(l.global_position).snapped(Vector3.ONE * 0.1), " ", l.get_class(), ": objetos ", s[0], " superficies ", s[1], " triangulos %.2f M" % (s[2] / 1e6))
		var ch := tot.keys()
		ch.sort_custom(func(a, b): return tot[a][1] > tot[b][1])
		for c in ch.slice(0, 14):
			print("ct      %-70s obj %4d sup %4d tri %.3f M" % [c, tot[c][0], tot[c][1], tot[c][2] / 1e6])


## quanto cairia juntando as peças paradas que têm o mesmo material (DROPS_CONTA=junta)
func junta() -> void:
	var g := {}
	for n in m.get_tree().root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.skin != null or m.carro.is_ancestor_of(mi):
			continue
		var dono: Node = mi
		while dono != m and dono.get_script() == null and dono.get_parent() != m:
			dono = dono.get_parent()
		var nd: String = String(dono.name).rstrip("0123456789") + " " + (str(dono.get_script().resource_path).get_file() if dono.get_script() else "")
		if dono is CarroVisual:
			nd = "carro_visual (todos)"
		if not g.has(nd):
			g[nd] = [0, 0, {}, 0, {}]
		var e: Array = g[nd]
		e[0] += 1
		e[4][dono] = true
		for i in mi.mesh.get_surface_count():
			e[1] += 1
			var mt := mi.get_active_material(i)
			e[2][[dono, mt, mi.cast_shadow, mi.layers, mi.visibility_range_end]] = true
			e[3] += (mi.mesh.surface_get_array_index_len(i) / 3) if mi.mesh is ArrayMesh else 12
	var ch := g.keys()
	ch.sort_custom(func(a, b): return g[a][1] - g[a][2].size() > g[b][1] - g[b][2].size())
	for c in ch.slice(0, 26):
		print("jt %-46s donos %3d  objetos %4d  superficies %4d -> %4d  tri %d" % [c, g[c][4].size(), g[c][0], g[c][1], g[c][2].size(), g[c][3]])
