extends Control
## (19/12) PRÉ-TESTE DA OFICINA (link do navegador): escolhe um dos 3 carros e entra direto na Drops Garage
## (só a oficina, sem a cidade). Os carros que não vêm no pacote principal baixam aqui na hora.

const FRASES := {
	"saveirog5": "A G5 Cross rebaixada, o carro principal do jogo.",
	"astrag": "Desmonta tudo: portas, capô (com motor) e porta-malas.",
	"saveirog3": "A G3 clássica, chegando acabada pra reforma.",
}
var _aviso: Label
var _botoes: Array[Button] = []
var _esperando := ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color(0.05, 0.05, 0.06)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	centro.add_child(vb)
	if ResourceLoader.exists("res://imagens/logo_drops_limpa.png"):
		var logo := TextureRect.new()
		logo.texture = load("res://imagens/logo_drops_limpa.png")
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.custom_minimum_size = Vector2(0, 150)
		vb.add_child(logo)
	var t := Label.new()
	t.text = "PRÉ-TESTE DA OFICINA"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 40)
	t.add_theme_color_override("font_color", Oficina.AMARELO)
	vb.add_child(t)
	var s := Label.new()
	s.text = "Todo carro chega acabado: lava, desamassa no martelinho, lixa, pinta e monta do seu jeito."
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.add_theme_font_size_override("font_size", 17)
	s.add_theme_color_override("font_color", Color(0.85, 0.85, 0.88))
	vb.add_child(s)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 16)
	vb.add_child(hb)
	for i in Dados.carros.size():
		var c: Dictionary = Dados.carros[i]
		var b := Button.new()
		b.text = str(c["nome"]).to_upper() + "\n\n" + str(FRASES.get(str(c["id"]), ""))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(250, 150)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 18)
		b.add_theme_stylebox_override("normal", _estilo(Color(0.12, 0.12, 0.14), Oficina.AMARELO))
		b.add_theme_stylebox_override("hover", _estilo(Color(0.2, 0.18, 0.08), Oficina.AMARELO))
		b.add_theme_stylebox_override("pressed", _estilo(Color(0.25, 0.22, 0.08), Color.WHITE))
		b.pressed.connect(_escolher.bind(i))
		hb.add_child(b)
		_botoes.append(b)
	var ajuda := Label.new()
	ajuda.text = "Dedo esquerdo: andar  ·  Dedo direito: olhar  ·  Botão amarelo: usar" if Dados.celular() else "WASD: andar  ·  Mouse: olhar  ·  E: usar / falar  ·  M: serviços da oficina  ·  ESC: voltar"
	ajuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ajuda.add_theme_font_size_override("font_size", 15)
	ajuda.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	vb.add_child(ajuda)
	_aviso = Label.new()
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.add_theme_font_size_override("font_size", 18)
	_aviso.add_theme_color_override("font_color", Oficina.AMARELO)
	vb.add_child(_aviso)
	Dados.carro_baixado.connect(_baixou)


func _estilo(cor: Color, borda: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = cor
	st.border_color = borda
	st.set_border_width_all(2)
	st.set_corner_radius_all(12)
	st.set_content_margin_all(14)
	return st


func _escolher(i: int) -> void:
	if _esperando != "":
		return
	Dados.idx = i
	var id := str(Dados.carros[i]["id"])
	if Dados.carro_pronto(id):
		_entrar()
		return
	_esperando = id
	Dados.baixar_carro(id)
	for b in _botoes:
		b.disabled = true


func _process(_dt: float) -> void:
	if _esperando != "":
		_aviso.text = "Baixando %s...  %d%%" % [Dados.carro()["nome"], int(Dados.progresso_download() * 100.0)]


func _baixou(id: String, ok: bool) -> void:
	if id != _esperando:
		return
	_esperando = ""
	for b in _botoes:
		b.disabled = false
	if ok:
		_entrar()
	else:
		_aviso.text = "Não deu pra baixar o carro. Confere a internet e escolhe de novo."


func _entrar() -> void:
	_aviso.text = "Abrindo a oficina..."
	Dados.salvar()
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://cenas/main.tscn")
