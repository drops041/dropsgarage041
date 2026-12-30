extends RefCounted
## (30/12, 30f) quem faz sombra nas lâmpadas de dentro da Drops: quantos pedidos de desenho cada grupo custa. DROPS_TESTE=sombras
var m: Node
var n := 0


func _init(main: Node) -> void:
	m = main


func passo() -> void:
	m.intro = 0.0
	n += 1
	if n < 400:
		return
	var tot := {}
	var luzes: Array = m.mapa.drops.find_children("*", "Light3D", true, false).filter(func(l): return l.shadow_enabled)
	for l: Light3D in luzes:
		var r: float = l.omni_range if l is OmniLight3D else l.spot_range
		var soma := 0
		var tri := 0
		var g := {}
		for x: GeometryInstance3D in m.find_children("*", "GeometryInstance3D", true, false):
			if x.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or not x.is_visible_in_tree() or not (x.layers & l.shadow_caster_mask) or x is Label3D or not (x is MeshInstance3D) or x.mesh == null:
				continue
			var cx: AABB = x.global_transform * x.get_aabb()
			var p := l.global_position.clamp(cx.position, cx.end)
			if p.distance_to(l.global_position) > r:
				continue
			var s: int = x.mesh.get_surface_count()
			var t := 0
			for i in s:
				t += (x.mesh.surface_get_array_index_len(i) if x.mesh is ArrayMesh else 36) / 3
			soma += s
			tri += t
			if OS.has_environment("DROPS_LISTA") and l == luzes[0]:
				print("sb item ", str(m.get_path_to(x)).right(90), " ", s, " ", t, " ", (cx.size * 100).round())
			var c := str(m.get_path_to(x)).split("/")
			var k := "/".join(c.slice(0, 3 if c.size() > 3 else c.size() - 1))
			var e: Array = g.get_or_add(k, [0, 0])
			e[0] += s
			e[1] += t
		print("sb ", l.get_path().get_concatenated_names().right(40), " ", l.get_class(), " alcance ", r, " modo ", l.omni_shadow_mode if l is OmniLight3D else -1, ": ", soma, " superfícies, ", tri / 1000, " mil tri")
		var ks := g.keys()
		ks.sort_custom(func(a, b): return g[a][0] > g[b][0])
		for k in ks.slice(0, 14):
			print("sb     %-70s %4d sup %6d tri" % [k, g[k][0], g[k][1]])
	var par: Node = m.oficina.raiz.get_node("ParedeDasRodas")
	var sup := 0
	var tri2 := 0
	var mats := {}
	for x: MeshInstance3D in par.find_children("*", "MeshInstance3D", true, false):
		if x.layers and x.mesh:
			for i in x.mesh.get_surface_count():
				sup += 1
				tri2 += (x.mesh.surface_get_array_index_len(i) if x.mesh is ArrayMesh else 36) / 3
				mats[x.get_active_material(i)] = true
	print("sb parede de rodas: ", par.get_child_count(), " filhos, ", sup, " superfícies, ", tri2 / 1000, " mil tri, ", mats.size(), " materiais")
	for x: MeshInstance3D in m.carro.find_children("*", "MeshInstance3D", true, false):
		if x.cast_shadow and x.is_visible_in_tree() and x.mesh and x.layers:
			var t := 0
			for i in x.mesh.get_surface_count():
				t += (x.mesh.surface_get_array_index_len(i) if x.mesh is ArrayMesh else 36) / 3
			print("sb carro ", str(m.carro.get_path_to(x)).right(80), " sup ", x.mesh.get_surface_count(), " tri ", t, " cast ", x.cast_shadow)
	var gr := {}
	for x: MeshInstance3D in m.oficina.raiz.find_children("*", "MeshInstance3D", true, false):
		if x.layers and x.mesh and x.is_visible_in_tree():
			var k := str(m.oficina.raiz.get_path_to(x)).get_slice("/", 0)
			gr[k] = int(gr.get(k, 0)) + x.mesh.get_surface_count()
	var ks2 := gr.keys()
	ks2.sort_custom(func(a, b): return gr[a] > gr[b])
	for k in ks2.slice(0, 16):
		print("sb desenho ", k, " ", gr[k])
	m.get_tree().quit()
