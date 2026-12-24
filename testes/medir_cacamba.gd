extends Node3D
## (23/12) mede a caçamba de cada picape por cima (raio de 1 em 1 cm) pra desenhar o tampão no formato certo.
## grava DROPS_SAIDA/<id>.txt: x0 z0 passo nx nz e, por ponto, altura e se é lataria pintada (P), outra coisa (o) ou nada (.)
func _ready() -> void:
	await get_tree().create_timer(0.5).timeout
	for i in Dados.carros.size():
		Dados.idx = i
		var d: Dictionary = Dados.carro()
		if not d.get("tampao", false):
			continue
		var cfg: Dictionary = Dados.cfg().duplicate(true)
		cfg["desgaste"] = {}
		cfg["amassados"] = []
		cfg["som"] = "off"
		var v := CarroVisual.new()
		add_child(v)
		v.montar(d, cfg, true)
		v.atualizar(cfg)
		v.corpo.transform = Transform3D()
		var pint := {}
		for mm in v.malhas_pintadas():
			pint[mm] = true
		var donos := {}
		for mi in v.corpo.find_children("*", "MeshInstance3D", true, false):
			var mm := mi as MeshInstance3D
			if mm.mesh == null or not mm.is_visible_in_tree():
				continue
			for s in mm.mesh.get_surface_count():
				var mt := mm.get_active_material(s)
				var arr := mm.mesh.surface_get_arrays(s)
				var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var idx = arr[Mesh.ARRAY_INDEX]
				var tri := PackedVector3Array()
				if idx == null or (idx as PackedInt32Array).is_empty():
					tri = vs
				else:
					tri.resize(idx.size())
					for k in idx.size():
						tri[k] = vs[idx[k]]
				if tri.size() < 3:
					continue
				var b := StaticBody3D.new()
				b.collision_layer = 1 << 19
				var cs := CollisionShape3D.new()
				var sh := ConcavePolygonShape3D.new()
				var tt := PackedVector3Array()
				tt.resize(tri.size())
				var g := mm.global_transform
				for k in tri.size():
					tt[k] = g * tri[k]
				sh.set_faces(tt)
				sh.backface_collision = true
				cs.shape = sh
				b.add_child(cs)
				add_child(b)
				var cor_pint := mt is ShaderMaterial and pint.has(mm) and (mt as ShaderMaterial).shader and str((mt as ShaderMaterial).shader.resource_path).contains("pintura")
				donos[b] = ["P" if cor_pint else "o", mt.resource_name if mt else "?", str(mm.name)]
		await get_tree().physics_frame
		await get_tree().physics_frame
		var tp: Dictionary = d["tampa"]
		var W := float(d["W"])
		var passo := 0.01
		var x0 := -W / 2.0 - 0.05
		var z0 := float(tp["z0"]) - 0.3
		var nx := int((W + 0.1) / passo)
		var nz := int((float(tp["z1"]) - float(tp["z0"]) + 0.75) / passo)
		var f := FileAccess.open(OS.get_environment("DROPS_SAIDA") + "/" + str(d["id"]) + ".txt", FileAccess.WRITE)
		f.store_line("%f %f %f %d %d %f %f %f" % [x0, z0, passo, nx, nz, float(tp["y"]), float(tp["z0"]), float(tp["z1"])])
		var q := PhysicsRayQueryParameters3D.new()
		q.collision_mask = 1 << 19
		var e := get_world_3d().direct_space_state
		var nomes := {}
		for iz in nz:
			var l := PackedStringArray()
			for ix in nx:
				q.from = Vector3(x0 + ix * passo, float(tp["y"]) + 0.28, z0 + iz * passo)
				q.to = q.from + Vector3(0, -3, 0)
				var h := e.intersect_ray(q)
				if h.is_empty():
					l.append(".")
				else:
					var dono: Array = donos[h["collider"]]
					l.append(dono[0] + "%.3f" % h["position"].y)
					var ch: String = str(dono[1]) + "|" + str(dono[2])
					nomes[ch] = int(nomes.get(ch, 0)) + 1
			f.store_line(" ".join(l))
		var ks := nomes.keys()
		ks.sort_custom(func(a, b): return nomes[a] > nomes[b])
		print("cac ", d["id"], " ", ks.slice(0, 6).map(func(k): return k + "=" + str(nomes[k])))
		for b in donos:
			b.queue_free()
		v.queue_free()
		await get_tree().process_frame
	get_tree().quit()
