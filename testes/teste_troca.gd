extends Node3D
## (30/12) quanto demora montar cada carro (o engasgo da garagem ao trocar): ler o arquivo e montar as peças
func _ready() -> void:
	var tl := 0.0
	var tm := 0.0
	for k in 2:
		for c in Dados.carros:
			var arq := Dados.modelo("res://modelos/carros/%s.glb" % c["id"])
			var t0 := Time.get_ticks_usec()
			var r = load(arq)
			var t1 := Time.get_ticks_usec()
			var v := CarroVisual.new()
			add_child(v)
			v.montar(c, Dados.cfg(Dados.carros.find(c)), true)
			var t2 := Time.get_ticks_usec()
			print("tr %-14s ler %6.1f ms  montar %6.1f ms" % [c["id"], (t1 - t0) / 1000.0, (t2 - t1) / 1000.0])
			tl += (t1 - t0) / 1000.0
			tm += (t2 - t1) / 1000.0
			v.queue_free()
			await get_tree().process_frame
	print("tr media ler %.1f montar %.1f" % [tl / Dados.carros.size() / 2, tm / Dados.carros.size() / 2])
	for k in CarroVisual.TT_: print("fase %-30s %.1f ms" % [k, CarroVisual.TT_[k] / Dados.carros.size() / 2])
	get_tree().quit()
