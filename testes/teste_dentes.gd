extends Node
## (23/12) em cada carro: quantos amassados nasciam escondidos (regra antiga) e quantos nascem agora, todos à vista
func _ready() -> void:
	for i in Dados.carros.size():
		var x: Dictionary = Dados.carros[i]
		if not Dados.carro_pronto(str(x["id"])):
			continue
		var v := CarroVisual.new()
		add_child(v)
		v.montar(x, Dados.cfg(i), false)
		await get_tree().process_frame
		var antes: Array = v.gerar_sucata(false)["amassados"]
		var ruins := antes.filter(func(a): return not v.dente_a_vista(Vector3(a[0], a[1], a[2]), a[3]))
		var t0 := Time.get_ticks_msec()
		var agora: Array = v.gerar_sucata()["amassados"]
		var ms := Time.get_ticks_msec() - t0
		var ruins2 := agora.filter(func(a): return not v.dente_a_vista(Vector3(a[0], a[1], a[2]), a[3]))
		print("%-14s antes %d (escondidos %d) | agora %d (escondidos %d) %d ms  %s" % [x["id"], antes.size(), ruins.size(), agora.size(), ruins2.size(), ms, str(agora.map(func(a): return v.lugar_do_dente(a)))])
		v.queue_free()
		await get_tree().process_frame
	get_tree().quit()
