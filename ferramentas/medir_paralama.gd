extends SceneTree
## (30/12) perfil do para-lama de cada carro ACIMA do arco: meia largura da lataria de 2 em 2 cm (até 24 cm). Com o carro aterrado a roda
## entra o tanto certo pro pneu não atravessar a lataria (CarroVisual.x_roda_eixo). Grava em carros.json: arcos.f[2] e arcos.t[2]
## (este grava /tmp/paralama.json; ferramentas/gravar_paralama.py junta no carros.json). Também mostra a inclinação da soleira (carro torto = "nivel" na ficha).
## uso: godot --headless --path . -s res://ferramentas/medir_paralama.gd [-- ids]
func _init() -> void:
	var out := {}
	var so := OS.get_cmdline_user_args()
	for d in JSON.parse_string(FileAccess.get_file_as_string("res://carros.json")):
		var arq := "res://modelos/carros/%s.glb" % d["id"]
		if not ResourceLoader.exists(arq) or (not so.is_empty() and not str(d["id"]) in so) or not (d.get("arcos") is Dictionary):
			continue
		var no: Node3D = load(arq).instantiate()
		root.add_child(no)
		var ms := []
		for mi: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
			var nm := mi.mesh.surface_get_material(0).resource_name if mi.mesh and mi.mesh.get_surface_count() > 0 and mi.mesh.surface_get_material(0) else ""
			if nm.begins_with("PNEU") or nm.begins_with("ARO") or mi.mesh == null:
				continue
			var t := mi.transform
			var p := mi.get_parent()
			while p != no and p is Node3D:
				t = (p as Node3D).transform * t
				p = p.get_parent()
			ms.append([mi.mesh.generate_triangle_mesh(), t.affine_inverse(), t])
		var W := float(d["W"])
		var res := {}
		for par in [["f", "axF"], ["t", "axR"]]:
			var a = d["arcos"].get(par[0])
			if a == null:
				continue
			var prof := []
			for k in range(1, 13):
				var pior := 9.0
				for dz: float in [-0.20, -0.15, -0.10, -0.05, 0.0, 0.05, 0.10, 0.15, 0.20]:
					var x := _raio(ms, Vector3(W / 2.0 + 0.5, float(a[0]) + 0.02 * k, float(d[par[1]]) + dz), Vector3.LEFT, 0)
					if x > W / 2.0 - 0.30 and x < W / 2.0 + 0.2:
						pior = minf(pior, x)
				prof.append(snappedf(pior, 0.001) if pior < 8.0 else (prof[-1] if not prof.is_empty() else float(a[1])))
			res[par[0]] = prof
		var sol := []
		for z: float in [float(d["axF"]) - 0.55, float(d["axR"]) + 0.55]:
			var ys := []
			for dz: float in [-0.06, 0.0, 0.06]:
				ys.append(_raio(ms, Vector3(W / 2.0 - 0.10, -0.5, z + dz), Vector3.UP, 1))
			ys.sort()
			sol.append(ys[1])
		var ang := atan((sol[1] - sol[0]) / (float(d["axF"]) - float(d["axR"]) - 1.1))
		res["soleira_graus"] = snappedf(rad_to_deg(ang), 0.01)
		out[str(d["id"])] = res
		no.free()
	var f := FileAccess.open("/tmp/paralama.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	quit()


func _raio(ms: Array, de: Vector3, dir: Vector3, eixo: int) -> float:
	var m := -9.0 if dir == Vector3.LEFT else 9.0
	for q in ms:
		if q[0] == null:
			continue
		var h: Dictionary = (q[0] as TriangleMesh).intersect_ray((q[1] as Transform3D) * de, ((q[1] as Transform3D).basis * dir).normalized())
		if not h.is_empty():
			var p: Vector3 = (q[2] as Transform3D) * (h["position"] as Vector3)
			m = maxf(m, p.x) if eixo == 0 else minf(m, p.y)
	return m
