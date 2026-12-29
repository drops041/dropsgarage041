extends RefCounted
## (29/12) QUEM PESA: para o carro num ponto (DROPS_ONDE="x,z"), espera carregar e conta triângulos e peças desenhadas por
## grupo dentro do alcance da câmera (sem contar o que está atrás dela nem o LOD). DROPS_TESTE=conta
var m: Node
var n := 0


func _init(main: Node) -> void:
	m = main


func passo() -> void:
	m.intro = 0.0
	n += 1
	if m.carro == null or n < 30:
		return
	var q := OS.get_environment("DROPS_ONDE").split_floats(",")
	var p: Vector3 = m.mapa.no_chao(Vector3(q[0], 0, q[1]), 0.45)
	m.carro.global_position = p
	m.carro.linear_velocity = Vector3.ZERO
	if n < int(OS.get_environment("DROPS_ESPERA") if OS.has_environment("DROPS_ESPERA") else "900"):
		return
	var tot := {}
	var luz := {}
	for g in m.get_tree().current_scene.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if not gi.is_visible_in_tree():
			continue
		var tri := 0
		var sup := 1
		if gi is MeshInstance3D and gi.mesh:
			tri = _tri(gi.mesh)
			sup = gi.mesh.get_surface_count()
		elif gi is MultiMeshInstance3D and gi.multimesh and gi.multimesh.mesh:
			var c: int = gi.multimesh.visible_instance_count
			tri = _tri(gi.multimesh.mesh) * (gi.multimesh.instance_count if c < 0 else c)
			sup = gi.multimesh.mesh.get_surface_count()
		var cx: AABB = gi.global_transform * gi.get_aabb()
		var perto := Vector3(clampf(p.x, cx.position.x, cx.end.x), clampf(p.y, cx.position.y, cx.end.y), clampf(p.z, cx.position.z, cx.end.z)).distance_to(p)
		var meio := cx.get_center().distance_to(p)
		if gi.visibility_range_end > 0.0 and meio > gi.visibility_range_end + gi.visibility_range_end_margin:
			continue
		var so_s := gi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		var gr := _grupo(gi)
		var a: Array = tot.get_or_add(gr, [0, 0, 0, 0, 0])
		if not so_s:
			a[0] += tri
			a[1] += sup
		if gi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and perto < 120.0:
			a[2] += tri
			a[3] += sup
		a[4] += 1
	var ks := tot.keys()
	ks.sort_custom(func(x, y): return tot[x][0] + tot[x][2] > tot[y][0] + tot[y][2])
	print("conta em ", p.round())
	var s := [0, 0, 0, 0, 0]
	for k in ks:
		for i in 5:
			s[i] += tot[k][i]
	for k in ks.slice(0, 45):
		print("conta %-46s tri %8d sup %5d | sombra tri %8d sup %5d | nós %d" % [k, tot[k][0], tot[k][1], tot[k][2], tot[k][3], tot[k][4]])
	print("conta TOTAL tri %d sup %d | sombra tri %d sup %d | nós %d" % s)
	m.get_tree().quit()


var _c := {}
func _tri(me: Mesh) -> int:
	if not _c.has(me):
		var t := 0
		for i in me.get_surface_count():
			if me is ArrayMesh:
				var k: int = (me as ArrayMesh).surface_get_array_index_len(i)
				t += (k if k > 0 else (me as ArrayMesh).surface_get_array_len(i)) / 3
			else:
				var ar := me.surface_get_arrays(i)
				t += (ar[Mesh.ARRAY_INDEX].size() if ar[Mesh.ARRAY_INDEX] else ar[Mesh.ARRAY_VERTEX].size()) / 3
		_c[me] = t
	return _c[me]


func _grupo(g: Node) -> String:
	var cam: Array[String] = []
	var x: Node = g
	var raiz := m.get_tree().current_scene
	while x and x != raiz:
		cam.push_front(str(x.name))
		x = x.get_parent()
	var r := cam[0]
	if cam.size() > 1:
		r += "/" + cam[1]
	if cam.size() > 2:
		var t := cam[2]
		for i in 10:
			t = t.replace(str(i), "")
		r += "/" + t.left(18)
	return r
