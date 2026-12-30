extends Node
## (30/12, 30g) garagem -> tela de carregamento -> rua, como o jogador faz: confere o que o Aquecer deixou pronto
func _ready() -> void:
	_roda.call_deferred()
func _roda() -> void:
	get_parent().remove_child(self)
	Engine.get_main_loop().root.add_child(self)
	for volta in 2:
		var t0 := Time.get_ticks_msec()
		Carregando.ir("res://cenas/main.tscn")
		while Carregando._ocupado or Carregando.ativo():
			await get_tree().process_frame
		var m = get_tree().current_scene
		print("ir volta %d em %d s | terreo %s | rua prontos %d de %d | pausado %s | dist loja %.0f | de uma vez %s" % [volta, (Time.get_ticks_msec() - t0) / 1000, m.concessionaria.prontos(0), m.longe.itens.filter(func(i): return i["estado"] == AosPoucos.PRONTO).size(), m.longe.itens.size(), get_tree().paused, m.carro.global_position.distance_to(m.concessionaria.xf.origin), CarroVisual.de_uma_vez])
		var esc := 0
		for v in m.concessionaria.vagas:
			if v["cv"] and not v["cv"].visible:
				esc += 1
		print("ir carros escondidos na loja: ", esc)
		for i in 200:
			await get_tree().process_frame
		Carregando.ir("res://cenas/garagem.tscn")
		while Carregando._ocupado or Carregando.ativo():
			await get_tree().process_frame
		for i in 60:
			await get_tree().process_frame
	get_tree().quit()
