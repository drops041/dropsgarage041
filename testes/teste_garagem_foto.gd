extends Node
## foto da garagem no modo história com orçamento aberto (DROPS_FOTO3=arquivo)
func _ready() -> void:
	Dados.entrar_historia()
	Dados.historia["garagem"] = ["saveirog3"]
	Dados._ir_para("saveirog3")
	Dados.dinheiro = 13700
	var g = load("res://cenas/garagem.tscn").instantiate()
	get_tree().root.add_child.call_deferred(g)
	await get_tree().create_timer(1.0).timeout
	g._mudar("aro", 20.0)
	g._mudar("cor", "#ff0000")
	await get_tree().create_timer(2.0).timeout
	get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO3"))
	OS.kill(OS.get_process_id())
