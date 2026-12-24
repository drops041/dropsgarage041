extends SceneTree
## (24/12) passo 1 e 3 da sombra simples dos carros (o passo 2 é o ferramentas/sombra_carros.py, que chama este aqui)
## godot --headless --path . -s res://ferramentas/sombra_carros.gd -- tirar|montar PASTA [id ...]
var _feito := false

func _process(_d: float) -> bool:
	if _feito:
		return true
	_feito = true
	OS.set_environment("DROPS_SEM_ALIVIO", "1")       # monta o carro do jeito antigo (senão ele já vem com a sombra simples)
	var a := OS.get_cmdline_user_args()
	var pasta := a[1]
	var dados = get_root().get_node("Dados")
	for d: Dictionary in dados.carros:
		if a.size() > 2 and not (d["id"] in a.slice(2)):
			continue
		if a[0] == "tirar":
			_tirar(d, pasta)
		else:
			_montar(str(d["id"]), pasta)
	return true


func _tirar(d: Dictionary, pasta: String) -> void:
	var cv = load("res://scripts/carro_visual.gd").new()
	get_root().add_child(cv)
	var c: Dictionary = (d["padrao"] as Dictionary).duplicate(true)
	c["som"] = "off"
	cv.montar(d, c, false)
	var g := {}
	for mi: MeshInstance3D in cv.modelo.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		var raiz: Node3D = cv.modelo
		var id := "corpo"
		for p in cv.pecas:
			if (cv.pecas[p] as Node).is_ancestor_of(mi):
				raiz = cv.pecas[p]
				id = p
		var x := raiz.global_transform.affine_inverse() * mi.global_transform
		for s in mi.mesh.get_surface_count():
			if not cv.faz_sombra(mi.get_active_material(s)):
				continue
			var ar := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = x * (ar[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var l: PackedVector3Array = g.get(id, PackedVector3Array())
			if ar[Mesh.ARRAY_INDEX] == null:
				l.append_array(v)
			else:
				for i in ar[Mesh.ARRAY_INDEX]:
					l.append(v[i])
			g[id] = l
	for k in g:
		var f := FileAccess.open("%s/%s~%s.tri" % [pasta, d["id"], k], FileAccess.WRITE)
		f.store_buffer((g[k] as PackedVector3Array).to_byte_array())
	cv.free()


func _montar(id: String, pasta: String) -> void:
	var r = load("res://scripts/sombra_carro.gd").new()
	var tot := 0
	for arq in DirAccess.get_files_at(pasta):
		if not arq.begins_with(id + "~") or not arq.ends_with(".sim"):
			continue
		var b := FileAccess.get_file_as_bytes(pasta + "/" + arq)
		var nv := b.decode_u32(0)
		var ni := b.decode_u32(4)
		var ar := []
		ar.resize(Mesh.ARRAY_MAX)
		ar[Mesh.ARRAY_VERTEX] = b.slice(8, 8 + nv * 12).to_vector3_array()
		ar[Mesh.ARRAY_INDEX] = b.slice(8 + nv * 12, 8 + nv * 12 + ni * 4).to_int32_array()
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
		r.malhas[arq.get_slice("~", 1).get_basename()] = m
		tot += ni / 3
	if r.malhas.is_empty():
		return
	DirAccess.make_dir_recursive_absolute("res://modelos/carros/sombra")
	var saida := "res://modelos/carros/sombra/%s.res" % id
	ResourceSaver.save(r, saida, ResourceSaver.FLAG_COMPRESS)
	print("sombra ", id, ": ", tot, " triângulos, ", FileAccess.get_file_as_bytes(saida).size() / 1024, " KB, ", r.malhas.keys())
