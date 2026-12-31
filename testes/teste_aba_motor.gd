extends Node
## (31/12) foto da aba MOTOR da garagem. DROPS_ABA=/tmp/am_%s.png DROPS_SO=chevette,golfgti,id4,saveirog5
func _ready() -> void:
	Dados.modo = "livre"
	var ids := OS.get_environment("DROPS_SO").split(",") if OS.has_environment("DROPS_SO") else PackedStringArray(["chevette", "golfgti", "id4", "saveirog5"])
	Dados._ir_para(ids[0])
	var tam := Vector2i(1360, 768)
	get_window().content_scale_size = tam
	get_window().size = tam
	var g = load("res://cenas/garagem.tscn").instantiate()
	get_tree().root.add_child.call_deferred(g)
	await get_tree().create_timer(4.0).timeout
	g.aba = "motor"
	for id in ids:
		if id != ids[0]:
			var lista: Array = Dados.escolhiveis()
			g._trocar_carro(lista.find(Dados.indice_de(id)) - lista.find(Dados.idx))
			await get_tree().create_timer(2.5).timeout
		g._montar_aba()
		await _foto(id + "_antes")
		g._por_motor(3)
		await get_tree().create_timer(2.5).timeout
		await _foto(id + "_turbina")
		print("am ", id, " motor ", Dados.cfg().get("motor", 0), " turbina ", g.visual.find_child("Turbina", true, false) != null)
	if OS.has_environment("DROPS_PITCH"):         # até onde a câmera sobe sem entrar no teto
		for q in [0.2, 0.3, 0.4, 0.5, 0.8]:
			g.pitch = q
			await get_tree().create_timer(0.6).timeout
			await _foto("pitch_%.1f" % q)
	g._por_motor(0)
	await get_tree().create_timer(0.5).timeout
	print("am voltou pro original: turbina ", g.visual.find_child("Turbina", true, false) != null)
	Dados.entrar_historia()                     # conta da oficina no modo história
	Dados.historia["garagem"] = [str(Dados.carro()["id"])]
	g._guardar_base()
	g._mudar("motor", 3)
	print("am história: ", g._orcamento())
	OS.kill(OS.get_process_id())


func _foto(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_ABA") % n)
