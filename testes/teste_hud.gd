extends "res://testes/teste_menu_elevador.gd"
## prévia da tela: botões de cima, de baixo e a barra do elevador com o tema novo (DROPS_FOTO, DROPS_FUNDO)
func _ready() -> void:
	var fundo := TextureRect.new()
	fundo.texture = ImageTexture.create_from_image(Image.load_from_file(OS.get_environment("DROPS_FUNDO")))
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(fundo)
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(hud)
	var cima := HBoxContainer.new()
	cima.add_theme_constant_override("separation", 8)
	cima.position = Vector2(560, 18)
	hud.add_child(cima)
	for par in [["GARAGEM", "garagem"], ["CARRO", "carro"], ["FOTO", "foto"], ["MÚSICA", "musica"], ["CÂMERA", "camera"]]:
		var b := Button.new()
		b.text = par[0]
		b.icon = load("res://imagens/icones/%s.svg" % par[1])
		b.add_theme_constant_override("icon_max_width", 22)
		b.add_theme_font_size_override("font_size", 19)
		b.focus_mode = Control.FOCUS_NONE
		cima.add_child(b)
	var baixo := HBoxContainer.new()
	baixo.add_theme_constant_override("separation", 8)
	var tt := get_viewport().get_visible_rect().size
	hud.add_child(baixo)
	pe_botoes = baixo
	var ac := Button.new()
	ac.text = "PINTAR"
	ac.custom_minimum_size = Vector2(220, 52)
	var sa := StyleBoxFlat.new()
	sa.bg_color = Color("ffd400")
	sa.set_corner_radius_all(10)
	ac.add_theme_stylebox_override("normal", sa)
	ac.add_theme_color_override("font_color", Color.BLACK)
	baixo.add_child(ac)
	for par in [["ENTRAR NO CARRO", "entrar"]]:
		var b := Button.new()
		b.text = par[0]
		b.icon = load("res://imagens/icones/%s.svg" % par[1])
		b.add_theme_constant_override("icon_max_width", 22)
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 52)
		baixo.add_child(b)
	var ab := Button.new()
	ab.text = "ABRIR PORTAS"
	ab.position = Vector2(560, 560)
	ab.custom_minimum_size = Vector2(0, 46)
	hud.add_child(ab)
	var din := Label.new()
	din.text = "R$ 1.069.411"
	din.position = Vector2(230, 20)
	din.add_theme_font_size_override("font_size", 26)
	din.add_theme_color_override("font_color", Color("7dff7a"))
	hud.add_child(din)
	var of := Oficina.new()
	of.m = self
	of._montar_barra()
	of.barra_elev.visible = true
	for i in 6:
		await get_tree().process_frame
	baixo.reset_size()
	baixo.position = Vector2(tt.x - 26 - baixo.size.x, tt.y - 26 - 80)
	await get_tree().process_frame
	of._atualizar_barra_pos()
	of._btn_elev.text = "SUBIR"
	for i in 120:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO"))
	get_tree().quit()
