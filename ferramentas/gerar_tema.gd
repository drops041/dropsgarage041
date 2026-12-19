extends SceneTree
## (18/12 noite) gera o tema do jogo (tema/tema_jogo.tres): fonte de corrida (Rajdhani), botões escuros de vidro com
## canto redondo, sombra e destaque amarelo, texto com sombra pra ler em cima do 3D.
## Rodar: godot --headless --path . -s ferramentas/gerar_tema.gd
const AMARELO := Color("ffd400")

func _caixa(fundo: Color, borda: Color, larg := 1, raio := 10, sombra := 6, baixo := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fundo
	s.border_color = borda
	s.set_border_width_all(larg)
	if baixo > 0:
		s.border_width_bottom = baixo
	s.set_corner_radius_all(raio)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = sombra
	s.shadow_offset = Vector2(0, 2)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	s.anti_aliasing = true
	return s

func _init() -> void:
	var fonte := FontVariation.new()
	fonte.base_font = load("res://fontes/Rajdhani-Bold.ttf")
	fonte.fallbacks = [load("res://fontes/DejaVuSans.ttf")]   # ♫ ◎ ▲▼ e outros símbolos
	fonte.spacing_glyph = 1
	ResourceSaver.save(fonte, "res://tema/fonte_jogo.tres")
	var t := Theme.new()
	t.default_font = load("res://tema/fonte_jogo.tres")
	t.default_font_size = 19
	# botão
	t.set_stylebox("normal", "Button", _caixa(Color(0.06, 0.065, 0.08, 0.82), Color(1, 1, 1, 0.13), 1, 10, 6, 3))
	t.set_stylebox("hover", "Button", _caixa(Color(0.12, 0.11, 0.06, 0.9), AMARELO, 2, 10, 8, 3))
	t.set_stylebox("pressed", "Button", _caixa(AMARELO, AMARELO.darkened(0.25), 2, 10, 4, 3))
	t.set_stylebox("disabled", "Button", _caixa(Color(0.06, 0.065, 0.08, 0.5), Color(1, 1, 1, 0.06), 1, 10, 0))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", Color(0.96, 0.96, 0.97))
	t.set_color("font_hover_color", "Button", AMARELO)
	t.set_color("font_pressed_color", "Button", Color(0.05, 0.05, 0.05))
	t.set_color("font_hover_pressed_color", "Button", Color(0.05, 0.05, 0.05))
	t.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.35))
	t.set_color("icon_hover_color", "Button", AMARELO)
	t.set_color("font_outline_color", "Button", Color(0, 0, 0, 0.55))
	t.set_constant("outline_size", "Button", 0)
	t.set_constant("h_separation", "Button", 6)
	# texto solto: sombra pra ler em cima da cena
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.7))
	t.set_constant("shadow_offset_x", "Label", 1)
	t.set_constant("shadow_offset_y", "Label", 2)
	t.set_constant("shadow_outline_size", "Label", 3)
	# painéis
	var painel := _caixa(Color(0.035, 0.04, 0.05, 0.9), Color(1, 1, 1, 0.1), 1, 14, 12)
	painel.content_margin_left = 16
	painel.content_margin_right = 16
	painel.content_margin_top = 12
	painel.content_margin_bottom = 12
	t.set_stylebox("panel", "PanelContainer", painel)
	t.set_stylebox("panel", "Panel", painel)
	t.set_stylebox("panel", "TooltipPanel", _caixa(Color(0.03, 0.03, 0.04, 0.95), AMARELO, 1, 8, 4))
	t.set_color("font_color", "TooltipLabel", Color.WHITE)
	# barra de progresso e slider
	var fundo_barra := _caixa(Color(0, 0, 0, 0.55), Color(1, 1, 1, 0.1), 1, 8, 0)
	var cheio := _caixa(AMARELO, AMARELO, 0, 8, 0)
	t.set_stylebox("background", "ProgressBar", fundo_barra)
	t.set_stylebox("fill", "ProgressBar", cheio)
	var trilho := _caixa(Color(1, 1, 1, 0.14), Color(0, 0, 0, 0), 0, 4, 0)
	trilho.content_margin_top = 3
	trilho.content_margin_bottom = 3
	t.set_stylebox("slider", "HSlider", trilho)
	var cheio_s := _caixa(AMARELO, AMARELO, 0, 4, 0)
	cheio_s.content_margin_top = 3
	cheio_s.content_margin_bottom = 3
	t.set_stylebox("grabber_area", "HSlider", cheio_s)
	t.set_stylebox("grabber_area_highlight", "HSlider", cheio_s)
	# rolagem fininha
	var rol := _caixa(Color(1, 1, 1, 0.25), Color(0, 0, 0, 0), 0, 4, 0)
	t.set_stylebox("grabber", "VScrollBar", rol)
	t.set_stylebox("grabber_highlight", "VScrollBar", _caixa(AMARELO, AMARELO, 0, 4, 0))
	t.set_stylebox("grabber_pressed", "VScrollBar", _caixa(AMARELO, AMARELO, 0, 4, 0))
	t.set_stylebox("scroll", "VScrollBar", _caixa(Color(1, 1, 1, 0.05), Color(0, 0, 0, 0), 0, 4, 0))
	ResourceSaver.save(t, "res://tema/tema_jogo.tres")
	print("tema gerado")
	quit()
