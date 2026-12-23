extends Node3D
## (23/12) quanto custa pôr cada carro da loja na tela (ler o arquivo x montar)
func _ready() -> void:
	var tl := 0
	var tm := 0
	for i in Dados.carros.size():
		var d: Dictionary = Dados.carros[i]
		var arq := Dados.modelo("res://modelos/carros/%s.glb" % d["id"])
		var t0 := Time.get_ticks_msec()
		var r = load(arq)
		var t1 := Time.get_ticks_msec()
		var cfg: Dictionary = (d["padrao"] as Dictionary).duplicate(true)
		cfg["neon"] = "off"; cfg["som"] = "off"; cfg["acabamento"] = "brilho"
		var cv := CarroVisual.new()
		add_child(cv)
		cv.montar(d, cfg, true)
		var t2 := Time.get_ticks_msec()
		var tri := 0
		var n := 0
		for g in cv.find_children("*", "MeshInstance3D", true, false):
			n += 1
			for s in (g as MeshInstance3D).mesh.get_surface_count():
				var a = (g as MeshInstance3D).mesh.surface_get_array_index_len(s) if (g as MeshInstance3D).mesh is ArrayMesh else 0
				tri += a / 3
		print("%-14s preco %7d ler %5d ms montar %5d ms malhas %3d tri %d" % [d["id"], int(d.get("preco", 0)), t1 - t0, t2 - t1, n, tri])
		tl += t1 - t0
		tm += t2 - t1
		cv.queue_free()
		await get_tree().process_frame
	print("TOTAL ler ", tl, " montar ", tm)
	get_tree().quit()
