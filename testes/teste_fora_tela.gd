extends Node
## (23/12) procura botão/texto/painel que passa da borda da tela, em cada aba da garagem (modo história com conta aberta)
func _ready() -> void:
	Dados.entrar_historia()
	Dados.historia["garagem"] = ["saveirog2", "saveirog5"]
	Dados.dinheiro = 1016300
	var tam := Vector2i(1280, 723)
	get_window().content_scale_size = tam
	get_window().size = tam
	var g = load("res://cenas/garagem.tscn").instantiate()
	get_tree().root.add_child.call_deferred(g)
	await get_tree().create_timer(1.5).timeout
	print("tela ", get_viewport().get_visible_rect().size)
	conferir(g, "abriu")
	var cats: Array = g.get("CATS") if g.get("CATS") != null else []
	print("cats ", cats.size())
	g._mudar("aro", 20.0)
	g._mudar("cor", "#ff0000")
	g._mudar("ar", true)
	await get_tree().process_frame
	await get_tree().process_frame
	conferir(g, "com conta")
	for b in g.raiz_ui.get_node("baixo").find_children("*", "Button", true, false):
		if (b as Button).text == "NOVO JOGO":
			(b as Button).pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	conferir(g, "conta + novo jogo apertado")
	# todos os carros, nos dois modos, com e sem conta (cada carro tem portas/partes diferentes na barra de baixo)
	Dados.historia["garagem"] = Dados.carros.map(func(x): return x["id"])
	for modo in ["historia", "livre"]:
		g.queue_free()
		await get_tree().process_frame
		if modo == "livre":
			Dados.modo = "livre"
		g = load("res://cenas/garagem.tscn").instantiate()
		get_tree().root.add_child(g)
		await get_tree().create_timer(0.5).timeout
		for i in Dados.carros.size():
			g._trocar_carro(1)
			await get_tree().process_frame
			await get_tree().process_frame
			var nome: String = modo + " " + str(Dados.carro()["id"])
			for b in g.raiz_ui.get_node("baixo").find_children("*", "Button", true, false):
				if (b as Button).text == "NOVO JOGO":
					(b as Button).pressed.emit()
			await get_tree().process_frame
			await get_tree().process_frame
			conferir(g, nome)
			g._mudar("aro", 21.0)
			g._mudar("cor", "#123456")
			g._mudar("ar", true)
			await get_tree().process_frame
			await get_tree().process_frame
			conferir(g, nome + " com conta")
	print("fim: nada mais")
	get_tree().quit()


func conferir(n: Node, onde: String) -> void:
	var tela := get_viewport().get_visible_rect()
	for c in n.find_children("*", "Control", true, false):
		if not (c is Button or c is Label or c is PanelContainer) or not (c as Control).is_visible_in_tree():
			continue
		var r := (c as Control).get_global_rect()
		var pai := (c as Control).get_parent()
		var corta := false
		while pai is Control:
			if (pai as Control).clip_contents or pai is ScrollContainer:
				corta = true
			pai = pai.get_parent()
		if corta: continue
		if r.position.x < -1 or r.position.y < -1 or r.end.x > tela.size.x + 1 or r.end.y > tela.size.y + 1:
			print("FORA [", onde, "] ", c.get_class(), " '", c.get("text") if c.get("text") != null else "", "' ", r)
