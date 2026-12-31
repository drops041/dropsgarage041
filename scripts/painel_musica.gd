class_name PainelMusica
extends PanelContainer
## (30/12) SOM: música liga/desliga e três volumes (música, efeitos, motor). O gráfico e a hora saíram daqui: na rua ficam no
## botão CÂMERA (painel_camera.gd). Troca de faixa na rua e na garagem.
## PASTA abre a pasta das músicas do jogador (scripts/minhas_musicas.gd): o que ele puser lá entra na lista.
const LINHAS := [["musica", "MÚSICA"], ["efeitos", "EFEITOS"], ["motor", "MOTOR"]]

var play: Button
var nome: Label
var conta: Label
var barras := {}
var numeros := {}
var _completo := false


func _init(completo := false) -> void:
	_completo = completo
	add_theme_stylebox_override("panel", estilo())
	visible = false
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	nome = Label.new()
	nome.add_theme_font_size_override("font_size", 17 if completo else 15)
	nome.add_theme_color_override("font_color", Color("ffd400"))
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS      # nome de arquivo pode ser enorme
	nome.custom_minimum_size = Vector2(230, 0)
	col.add_child(nome)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 6)
	col.add_child(linha)
	var alto := 40 if completo else 34
	botao(linha, "<<", 54 if completo else 40, alto).pressed.connect(func(): Dados.proxima_musica(-1); atualiza())
	play = botao(linha, "", 150 if completo else 130, alto)
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao(linha, ">>", 54 if completo else 40, alto).pressed.connect(func(): Dados.proxima_musica(1); atualiza())
	if Dados.MINHAS.vale():
		var pb := botao(col, "PÔR MINHAS MÚSICAS", 200, 32)
		pb.pressed.connect(func(): Dados.MINHAS.abrir_pasta())
		conta = Label.new()
		conta.add_theme_font_size_override("font_size", 13)
		conta.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
		conta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(conta)
	play.pressed.connect(func(): Dados.tocar_musica(not Dados.som_ligado()); atualiza())
	for par in LINHAS:
		var qual: String = par[0]
		var l := HBoxContainer.new()
		l.add_theme_constant_override("separation", 8)
		col.add_child(l)
		var t := Label.new()
		t.text = par[1]
		t.custom_minimum_size = Vector2(66, 0)
		t.add_theme_font_size_override("font_size", 14)
		l.add_child(t)
		var b := HSlider.new()
		b.min_value = 0
		b.max_value = 100
		b.step = 5
		b.custom_minimum_size = Vector2(118, 30)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.focus_mode = Control.FOCUS_NONE
		b.value_changed.connect(func(v: float): Dados.mudar_volume_de(qual, v / 100.0); atualiza())
		b.drag_ended.connect(func(mudou: bool): if mudou: Dados.salvar())
		l.add_child(b)
		barras[qual] = b
		var n := Label.new()
		n.custom_minimum_size = Vector2(30, 0)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		n.add_theme_font_size_override("font_size", 13)
		n.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
		l.add_child(n)
		numeros[qual] = n
	visibility_changed.connect(_abriu)


static func estilo() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.04, 0.06, 0.92)
	sb.border_color = Color("ffd400")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(10)
	return sb


static func botao(pai: Node, t: String, largura: int, altura := 34) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(largura, altura)
	b.add_theme_font_size_override("font_size", 15)
	for e in ["normal", "hover", "pressed"]:           # o botão do tema é gordo (feito pra tela cheia de menu): aqui é o fininho
		var s := StyleBoxFlat.new()
		s.bg_color = {"normal": Color(0.13, 0.13, 0.16), "hover": Color(0.2, 0.2, 0.24), "pressed": Color(0.27, 0.27, 0.31)}[e]
		s.set_corner_radius_all(7)
		s.content_margin_left = 8
		s.content_margin_right = 8
		b.add_theme_stylebox_override(e, s)
	pai.add_child(b)
	return b


## pinta o botão escolhido de amarelo
static func marcar(b: Button, sim: bool) -> void:
	for e in ["normal", "hover", "pressed"]:
		var s := b.get_theme_stylebox(e) as StyleBoxFlat
		if s:
			s.bg_color = Color("ffd400") if sim else {"normal": Color(0.13, 0.13, 0.16), "hover": Color(0.2, 0.2, 0.24), "pressed": Color(0.27, 0.27, 0.31)}[e]
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Color.BLACK if sim else Color.WHITE)


func _ready() -> void:
	# ligado a um método deste painel: quando o painel some (troca de tela), a ligação some junto
	Dados.musica.finished.connect(_acabou)
	atualiza()


func _abriu() -> void:
	if is_visible_in_tree():
		Dados.achar_minhas()
	atualiza()


## voltou pro jogo depois de pôr música na pasta: olha de novo
func _notification(q: int) -> void:
	if q == NOTIFICATION_APPLICATION_FOCUS_IN and is_visible_in_tree():
		_abriu()


func atualiza() -> void:
	if play == null:
		return
	if nome:
		nome.text = "♫ " + Dados.nome_musica()
	if conta:
		conta.text = "nenhuma sua ainda" if Dados.minhas.is_empty() else ("1 música sua" if Dados.minhas.size() == 1 else "%d músicas suas" % Dados.minhas.size())
	play.text = ("MÚSICA LIGADA" if Dados.som_ligado() else "MÚSICA DESLIGADA") if _completo else ("LIGADA" if Dados.som_ligado() else "DESLIGADA")
	marcar(play, Dados.som_ligado())
	for q in barras:
		var v := roundf(Dados.volume_de(q) * 100.0)
		(barras[q] as HSlider).set_value_no_signal(v)
		(numeros[q] as Label).text = str(int(v))


func _acabou() -> void:
	atualiza.call_deferred()
