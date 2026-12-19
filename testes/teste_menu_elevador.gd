extends Node
## teste: foto da barra do elevador com uma seção aberta (DROPS_FOTO, DROPS_SECAO, DROPS_FUNDO=imagem)
var hud: Control
var pe := true
var pessoa = null
var carro = null
var visual = null
var pe_botoes := Control.new()
var stick := Control.new()
var partes_box := Control.new()

func _estilo(cor: Color, borda: Color, raio := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.border_color = borda
	s.set_border_width_all(2)
	s.set_corner_radius_all(raio)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s

func _margem_segura() -> float:
	return 0.0

func _estilo_ar() -> void:
	pass

func _ready() -> void:
	var fundo := TextureRect.new()
	fundo.texture = ImageTexture.create_from_image(Image.load_from_file(OS.get_environment("DROPS_FUNDO")))
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(fundo)
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(hud)
	var of := Oficina.new()
	of.m = self
	of._montar_barra()
	of.barra_elev.visible = true
	of._montar_painel()
	of._secao = OS.get_environment("DROPS_SECAO")
	of._tit_painel.text = str(Oficina.SECOES[of._secao][0])
	of._btn_pistola.visible = of._secao == "pintura"
	for n in of._conteudo.get_children():
		n.queue_free()
	if of._secao == "interior":
		of._encher_interior(Dados.cfg())
	else:
		of._encher_rodas(Dados.cfg())
	for i in 6:
		await get_tree().process_frame
	of.barra_elev.reset_size()
	var t := get_viewport().get_visible_rect().size
	of.barra_elev.position = Vector2(maxf(268.0, (t.x - of.barra_elev.size.x) * 0.5), t.y - 18.0 - of.barra_elev.size.y)
	of._btn_elev.text = "SUBIR"
	if OS.has_environment("DROPS_SO_BARRA"):
		of.painel_pintura.visible = false
	else:
		of.barra_elev.visible = false
	for i in 200:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO"))
	get_tree().quit()
