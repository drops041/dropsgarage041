extends Node
## (30/12) a lanterna na garagem com a hora do dia em 0 e em 1 (tem que ser a de sempre: 0)
func _ready() -> void:
	get_window().size = Vector2i(1280, 720)
	if OS.has_environment("DROPS_GRAF"):
		Dados.graficos = OS.get_environment("DROPS_GRAF")
	var g: Node = load("res://cenas/garagem.tscn").instantiate()
	add_child(g)
	for i in 60:
		await get_tree().process_frame
	for k in ["como_abre", "zero", "um"]:
		if k == "zero": RenderingServer.global_shader_parameter_set("noite", 0.0)
		if k == "um": RenderingServer.global_shader_parameter_set("noite", 1.0)
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % k)
		print("foto ", k)
	get_tree().quit()
