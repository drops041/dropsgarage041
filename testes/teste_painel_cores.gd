extends Node
## teste: foto do painel de cores da pistola (DROPS_FOTO=/caminho.png)
func _ready() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.25, 0.27, 0.3)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var of := Oficina.new()
	var pm := PinturaMao.new(of)
	add_child(pm)
	pm.hud = Control.new()
	pm.hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(pm.hud)
	Dados.mudar("acabamento", OS.get_environment("DROPS_ACAB") if OS.has_environment("DROPS_ACAB") else "perola")
	pm._montar_cores()
	pm.painel_cor.visible = true
	pm._usar_cor(Color("#e45a9c"))
	for i in 8:
		await get_tree().process_frame
	print("painel ", pm.painel_cor.size, " pos ", pm.painel_cor.global_position)
	get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO"))
	get_tree().quit()
