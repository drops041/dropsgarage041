extends SceneTree
## (30/12) fundo da caixa de roda de cada carro: x da parede de dentro, atrás da roda (0 = não tem parede). Grava "carros" em
## modelos/carros/suspensao/medidas.json ({id: [frente, trás]}), pro amortecedor aparecer na frente dela (scripts/suspensao_carro.gd).
## uso: godot --headless --path . -s res://ferramentas/medir_caixa_roda.gd [-- ids]
const ARQ := "res://modelos/carros/suspensao/medidas.json"
func _init() -> void:
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ARQ)) if FileAccess.file_exists(ARQ) else {}
	var out: Dictionary = m.get("carros", {})
	var so := OS.get_cmdline_user_args()
	for d in JSON.parse_string(FileAccess.get_file_as_string("res://carros.json")):
		var arq := "res://modelos/carros/%s.glb" % d["id"]
		if not ResourceLoader.exists(arq) or (not so.is_empty() and not str(d["id"]) in so):
			continue
		var no: Node3D = load(arq).instantiate()
		root.add_child(no)
		var ms := []
		for mi: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
			var t := mi.transform
			var p := mi.get_parent()
			while p != no and p is Node3D:
				t = (p as Node3D).transform * t
				p = p.get_parent()
			ms.append([mi.mesh.generate_triangle_mesh(), t.affine_inverse(), t])
		var W := float(d["W"])
		var res := []
		for ax in ["axF", "axR"]:
			var xs := []
			for dy: float in [0.08, 0.13, 0.18]:
				for dz: float in [-0.07, 0.0, 0.07]:
					var de := Vector3(W / 2.0 + 0.3, float(d["wy"]) + dy, float(d[ax]) + dz)
					var x := -9.0
					for q in ms:
						if q[0] == null:
							continue
						var h: Dictionary = (q[0] as TriangleMesh).intersect_ray((q[1] as Transform3D) * de, ((q[1] as Transform3D).basis * Vector3.LEFT).normalized())
						if not h.is_empty():
							x = maxf(x, ((q[2] as Transform3D) * (h["position"] as Vector3)).x)
					xs.append(x)
			xs.sort()
			res.append(snappedf(xs[4], 0.001) if xs[4] > 0.2 and xs[4] < W / 2.0 - 0.1 else 0.0)
		out[str(d["id"])] = res
		no.free()
	m["carros"] = out
	var f := FileAccess.open(ARQ, FileAccess.WRITE)
	f.store_string(JSON.stringify(m, "", true))
	f.close()
	print("CAIXAS ", out)
	quit()
