class_name NivelHud
extends Control
## (23/12) NÍVEL do jogador no alto da tela (modo história, pedido do dono): distintivo com o número, barra de
## experiência e o "+40 XP" subindo. Quando passa de nível, faixa no meio com o prêmio e o que melhorou.
## Com ferramenta na mão ele vai pro canto direito (o esquerdo é do painel da ferramenta).

const TAM := Vector2(250, 40)
var m: Node
var _mostra := 0.0            # 0..1 do nível, suave (a barra enche andando)
var _nivel := 1
var _pops: Array = []         # [texto, tempo]
var _faixa_t := 0.0
var _faixa: Array = []        # linhas da faixa de nível novo
var _fonte: Font
var _som: AudioStreamPlayer


func _init(main: Node) -> void:
	m = main
	name = "NivelHud"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fonte = ThemeDB.fallback_font if get_theme_default_font() == null else get_theme_default_font()
	_nivel = Dados.nivel()
	_mostra = Dados.xp_fracao()
	Dados.xp_ganho.connect(_ganhou)
	Dados.nivel_subiu.connect(_subiu)
	_som = AudioStreamPlayer.new()
	_som.bus = &"Efeitos"
	_som.stream = _acorde()
	_som.volume_db = -8.0
	add_child(_som)


func _ganhou(qtd: int, motivo: String) -> void:
	_pops.append(["+%d XP%s" % [qtd, "" if motivo == "" else "  ·  " + motivo], 0.0])
	if _pops.size() > 3:
		_pops.remove_at(0)


func _subiu(n: int, premio: int) -> void:
	_faixa = ["NÍVEL %d" % n, "+" + Dados.reais(premio)]
	var extra := Dados.novidade_do_nivel(n)
	if extra != "":
		_faixa.append(extra)
	_faixa_t = 5.0
	_som.play()


func _process(dt: float) -> void:
	visible = Dados.modo == "historia"
	if not visible:
		return
	if Dados.nivel() != _nivel:
		_nivel = Dados.nivel()
		_mostra = 0.0
	_mostra = move_toward(_mostra, Dados.xp_fracao(), dt * 0.6)
	for p in _pops:
		p[1] = float(p[1]) + dt / 2.2
	_pops = _pops.filter(func(p): return float(p[1]) < 1.0)
	_faixa_t = maxf(0.0, _faixa_t - dt)
	queue_redraw()


func _escrever(p: Vector2, t: String, tam: int, cor: Color, borda := 5) -> void:
	draw_string_outline(_fonte, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, borda, Color(0, 0, 0, cor.a))
	draw_string(_fonte, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


func _draw() -> void:
	var t := get_viewport_rect().size
	var mg: float = 26.0 + m._margem_segura()
	var trabalhando: bool = m.oficina != null and m.oficina.mao != null and m.oficina.mao.ativo
	var p := Vector2(t.x - mg - TAM.x, mg) if trabalhando else Vector2(mg + 214, mg - 2.0)
	var am := Color("ffd400")
	# distintivo
	var c := p + Vector2(20, 20)
	draw_circle(c, 21.0, Color(0.03, 0.03, 0.04, 0.92))
	draw_arc(c, 19.5, 0, TAU, 40, am, 2.5, true)
	var n := str(_nivel)
	var lw := _fonte.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x
	draw_string(_fonte, c + Vector2(-lw / 2.0, 8.5), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color.WHITE)
	# barra
	var b := Rect2(p + Vector2(48, 22), Vector2(TAM.x - 48, 11))
	draw_rect(b.grow(2.0), Color(0.03, 0.03, 0.04, 0.88))
	draw_rect(Rect2(b.position, Vector2(b.size.x * clampf(_mostra, 0.0, 1.0), b.size.y)), am)
	var f := Dados.xp_faixa()
	_escrever(p + Vector2(48, 15), "NÍVEL %d" % _nivel, 15, Color.WHITE, 4)
	var tx := "%d / %d XP" % [f[0], f[1]]
	var tw := _fonte.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	_escrever(p + Vector2(TAM.x - tw, 15), tx, 13, Color(0.8, 0.82, 0.86), 4)
	# "+40 XP" subindo do lado da barra
	for i in _pops.size():
		var k: float = _pops[i][1]
		var a := clampf((1.0 - k) * 3.0, 0.0, 1.0)
		var w := _fonte.get_string_size(str(_pops[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var x := p.x + TAM.x - w if trabalhando else p.x + 2.0      # embaixo do nível (ou do dinheiro)
		_escrever(Vector2(x, p.y + (66.0 if trabalhando else 94.0) + i * 24.0 - 8.0 * k), str(_pops[i][0]), 20, Color(am, a))
	# faixa do nível novo
	if _faixa_t > 0.0:
		var a2 := clampf(_faixa_t / 0.6, 0.0, 1.0) * clampf((5.0 - _faixa_t) / 0.25, 0.0, 1.0)
		var h := 118.0 + (34.0 if _faixa.size() > 2 else 0.0)
		var y := t.y * 0.36
		draw_rect(Rect2(0, y, t.x, h), Color(0.02, 0.02, 0.03, 0.82 * a2))
		draw_rect(Rect2(0, y, t.x, 3), Color(am, a2))
		draw_rect(Rect2(0, y + h - 3, t.x, 3), Color(am, a2))
		var tams := [54, 28, 21]
		var cores := [am, Color("7dff8a"), Color.WHITE]
		var yy := y + 56.0
		for i in _faixa.size():
			var w2 := _fonte.get_string_size(str(_faixa[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, tams[i]).x
			_escrever(Vector2((t.x - w2) / 2.0, yy), str(_faixa[i]), tams[i], Color(cores[i], a2), 6)
			yy += 40.0 if i == 0 else 34.0


## três notas subindo (feito aqui mesmo)
func _acorde() -> AudioStreamWAV:
	var hz := 22050
	var n := int(hz * 1.1)
	var b := PackedByteArray()
	b.resize(n * 2)
	for i in n:
		var s := float(i) / hz
		var v := 0.0
		for q in [[0.0, 523.25], [0.11, 659.25], [0.22, 783.99], [0.33, 1046.5]]:
			var u: float = s - float(q[0])
			if u > 0.0:
				v += (sin(u * TAU * float(q[1])) + 0.35 * sin(u * TAU * float(q[1]) * 2.0)) * exp(-u * 5.5) * 0.24
		b.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 30000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = hz
	w.data = b
	return w
