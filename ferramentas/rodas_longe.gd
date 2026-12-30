extends SceneTree
## (30/12, 30f) versão simples de cada roda, pra parede de rodas vista de longe (Oficina._rack junta 20 numa malha só).
## Rodar quando entrar roda nova:  godot --headless --path . --script ferramentas/rodas_longe.gd
## Sai modelos/rodas/longe.res (as rodas do repositório) e longe_pc.res (as que só ficam no PC: Alborz)
const SO_PC := ["bav5", "bav12", "bav16", "bav74", "bav128", "bav271", "bav295", "bav406", "bav444", "bav858", "bav862", "raio527", "raio201", "ciber", "fiosolto"]
const META := [1900, 420, 160]      # triângulos de cada parte: raios, borda, tambor
const MAIS := {"raiof4": 3, "m850": 3, "bav12": 2, "colmeia": 2}                     # roda que perdia os raios: quantas vezes mais triângulos
const ESCALA := Vector3(0.2, 0.235, 0.235)    # como ela fica na parede (largura, raio, raio): a normal já sai certa


func _init() -> void:
	var libs := [MeshLibrary.new(), MeshLibrary.new()]
	var tot := 0
	for f in DirAccess.get_files_at("res://modelos/rodas"):
		if not f.ends_with(".glb"):
			continue
		var id := f.get_basename()
		var c: Node = load("res://modelos/rodas/" + f).instantiate()
		var juntas := [SurfaceTool.new(), SurfaceTool.new(), SurfaceTool.new()]
		var tem := [false, false, false]
		var recorte := false              # raio desenhado em textura (trançada): fica a roda inteira mesmo
		for mi: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
			var x := mi.transform
			var p := mi.get_parent()
			while p is Node3D and p != c:
				x = (p as Node3D).transform * x
				p = p.get_parent()
			for s in mi.mesh.get_surface_count():
				var mt := mi.mesh.surface_get_material(s)
				var nm := mt.resource_name if mt else ""
				if nm == "RIM" and mt is BaseMaterial3D and (mt as BaseMaterial3D).albedo_texture:
					recorte = true
				var k := 1 if nm in ["LIP", "BOLT"] else (2 if nm == "BARREL" else 0)
				var ar := mi.mesh.surface_get_arrays(s)
				var so := []
				so.resize(Mesh.ARRAY_MAX)
				so[Mesh.ARRAY_VERTEX] = ar[Mesh.ARRAY_VERTEX]
				so[Mesh.ARRAY_NORMAL] = ar[Mesh.ARRAY_NORMAL]
				so[Mesh.ARRAY_INDEX] = ar[Mesh.ARRAY_INDEX]
				var tmp := ArrayMesh.new()
				tmp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, so)
				juntas[k].append_from(tmp, 0, x)
				tem[k] = true
		if recorte:
			print(id, " recorte")
			c.free()
			continue
		var sai := ArrayMesh.new()
		for k in 3:
			if not tem[k]:
				continue
			juntas[k].index()
			var a: Array = juntas[k].commit_to_arrays()
			var idx := _simples(a, META[k] * int(MAIS.get(id, 1)))
			for grade in [0.001, 0.003, 0.008]:      # peça toda picada em pedacinhos não simplifica: solda os pontos vizinhos
				if idx.size() / 3 <= META[k] * 3 * int(MAIS.get(id, 1)):
					break
				a = _soldar(a, grade)
				idx = _simples(a, META[k])
			# só os pontos usados, com a normal já na escala da parede
			var novo := {}
			var v2 := PackedVector3Array()
			var n2 := PackedVector3Array()
			var i2 := PackedInt32Array()
			for i in idx:
				if not novo.has(i):
					novo[i] = v2.size()
					v2.append(a[Mesh.ARRAY_VERTEX][i])
					n2.append((a[Mesh.ARRAY_NORMAL][i] / ESCALA).normalized())
				i2.append(novo[i])
			var o := []
			o.resize(Mesh.ARRAY_MAX)
			o[Mesh.ARRAY_VERTEX] = v2
			o[Mesh.ARRAY_NORMAL] = n2
			o[Mesh.ARRAY_INDEX] = i2
			sai.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o)
			sai.surface_set_name(sai.get_surface_count() - 1, str(k))
			tot += i2.size() / 3
		var lib: MeshLibrary = libs[1 if id in SO_PC else 0]
		var q := lib.get_last_unused_item_id()
		lib.create_item(q)
		lib.set_item_name(q, id)
		lib.set_item_mesh(q, sai)
		var t := 0
		for s in sai.get_surface_count():
			t += sai.surface_get_array_index_len(s) / 3
		print(id, " ", t)
		c.free()
	print("total ", tot, " triângulos | ", ResourceSaver.save(libs[0], "res://modelos/rodas/longe.res", ResourceSaver.FLAG_COMPRESS), " ", ResourceSaver.save(libs[1], "res://modelos/rodas/longe_pc.res", ResourceSaver.FLAG_COMPRESS))
	quit()


func _simples(a: Array, meta: int) -> PackedInt32Array:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(60.0, -1.0, [])
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for l in im.get_surface_lod_count(0):
		if idx.size() / 3 <= meta:
			break
		var prox := im.get_surface_lod_indices(0, l)
		if prox.size() / 3 < meta * 0.5 and idx.size() / 3 <= meta * 3:      # o degrau seguinte deixava a roda quadrada
			break
		idx = prox
	return idx


func _soldar(a: Array, g: float) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var onde := {}
	var v2 := PackedVector3Array()
	var n2 := PackedVector3Array()
	var de := PackedInt32Array()
	for i in v.size():
		# (a face olhando pro outro lado não solda junto: o raio fino não vira casca)
		var ch := [Vector3i((v[i] / g).round()), Vector3i((n[i] * 1.2).round())]
		if not onde.has(ch):
			onde[ch] = v2.size()
			v2.append(v[i])
			n2.append(Vector3.ZERO)
		var k: int = onde[ch]
		n2[k] += n[i]
		de.append(k)
	for i in n2.size():
		n2[i] = n2[i].normalized() if n2[i].length() > 0.001 else Vector3.RIGHT
	var ix := PackedInt32Array()
	var velho: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for t in range(0, velho.size(), 3):
		var q := [de[velho[t]], de[velho[t + 1]], de[velho[t + 2]]]
		if q[0] != q[1] and q[1] != q[2] and q[0] != q[2]:
			ix.append_array(PackedInt32Array(q))
	var o := []
	o.resize(Mesh.ARRAY_MAX)
	o[Mesh.ARRAY_VERTEX] = v2
	o[Mesh.ARRAY_NORMAL] = n2
	o[Mesh.ARRAY_INDEX] = ix
	return o
