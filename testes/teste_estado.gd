extends Node
## (29/12) CARRO NOVO x PISEIRA na aba PINTURA. DROPS_CARRO escolhe o carro. DROPS_FOTO=/tmp/est_%s.png
func _estado(n: String, g: Node) -> void:
	var c: Dictionary = Dados.configs.get(Dados.carro()["id"], {})
	print("est ", n, ": carro ", Dados.carro()["id"], " amassados ", (c.get("amassados", []) as Array).size(), " desgaste ", c.get("desgaste", {}), " reforma ", Dados.reforma, " na lataria ", (g.visual.c.get("amassados", []) as Array).size())
	for i in 6:
		await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % n)


func _ready() -> void:
	Dados.modo = "livre"
	Dados._ir_para(OS.get_environment("DROPS_CARRO") if OS.has_environment("DROPS_CARRO") else "fortuner")
	Dados.configs.erase(Dados.carro()["id"])
	Dados.reforma = false
	var tam := Vector2i(1280, 723)
	get_window().content_scale_size = tam
	get_window().size = tam
	var g = load("res://cenas/garagem.tscn").instantiate()
	get_tree().root.add_child.call_deferred(g)
	await get_tree().create_timer(3.0).timeout
	while g.aba != "pintura":
		g._ir_cat(1)
		await get_tree().create_timer(0.8).timeout
	await _estado("0_padrao", g)
	g.deixar_piseira()
	await _estado("1_piseira", g)
	g._trocar_carro(1)
	await _estado("2_proximo", g)
	g._trocar_carro(-1)
	g.deixar_novo()
	await _estado("3_novo", g)
	g._trocar_carro(2)
	await _estado("4_outro_novo", g)
	get_tree().quit()
