extends Node
## (23/12) foto de todas as abas da garagem com a G5 (menu, ícone de cima e o carro). DROPS_FOTO=/tmp/gar_%s.png
func _ready() -> void:
	Dados.modo = "livre"
	Dados._ir_para("saveirog5")
	Dados.cfg()["som"] = "tampao"
	var tam := Vector2i(1280, 723)
	get_window().content_scale_size = tam
	get_window().size = tam
	var g = load("res://cenas/garagem.tscn").instantiate()
	get_tree().root.add_child.call_deferred(g)
	await get_tree().create_timer(3.5).timeout
	var cats: Array = g.CATS
	for i in cats.size():
		g._ir_cat(1)
		await get_tree().create_timer(1.2).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % (str(i) + "_" + str(g.aba)))
	OS.kill(OS.get_process_id())
