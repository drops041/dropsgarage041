class_name ToqueMao extends Control
## (28/12) CELULAR: controles de dedo do trabalho na mão (pintar, lixar, polir, martelinho e WAP).
## No PC é mouse preso na mira + teclas; aqui: lado esquerdo anda, lado direito mira arrastando, e o botão grande é o
## gatilho (segurando ele também dá pra arrastar, então mira e pinta com o mesmo dedo). Cada dedo é seguido sozinho.

const RAIO_STICK := 78.0
const SENS := 0.0042          # radianos por ponto de tela

var dono                       # PinturaMao
var gatilho := false           # é o que a ferramenta olha no lugar do botão do mouse
var _dedos := {}               # dedo -> "anda" | "mira" | "gatilho"
var _centro := Vector2.ZERO    # onde o dedo encostou pra andar
var _aperto := {}              # botão pequeno -> tempo do brilho
var _bts: Array = []           # [nome, texto, centro, raio]
var _marca := ""
var _tam := Vector2.ZERO        # tela (o "size" daqui fica zero: o pai não tem tamanho próprio)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func soltar_tudo() -> void:
	_dedos.clear()
	gatilho = false
	if dono and dono.m:
		dono.m.stick_v = Vector2.ZERO


func _cores_abertas() -> bool:
	return dono.painel_cor != null and dono.painel_cor.visible


func _process(dt: float) -> void:
	if dono == null or not dono.ativo:
		return
	for k in _aperto.keys():
		_aperto[k] = float(_aperto[k]) - dt
		if float(_aperto[k]) <= 0.0:
			_aperto.erase(k)
	_tam = get_viewport_rect().size
	var marca := "%s%s%s%s%s" % [dono.ferramenta, dono.jato, _tam, _cores_abertas(), dono.m.pessoa.agachado]
	if marca != _marca:
		_marca = marca
		_montar()
	queue_redraw()


func _montar() -> void:
	_bts.clear()
	if _cores_abertas():
		soltar_tudo()
		return
	var seg: float = dono.m._margem_segura()
	var t := _tam
	var dx := t.x - 26.0 - seg
	var g := Vector2(dx - 84.0, t.y - 112.0)
	_bts.append(["gatilho", {"pistola": "PINTAR", "lixa": "LIXAR", "politriz": "POLIR", "martelo": "BATER", "wap": "JATO"}.get(dono.ferramenta, "USAR"), g, 82.0])
	var lista: Array = []
	match str(dono.ferramenta):
		"pistola": lista = [["leque", "LEQUE"], ["cores", "CORES"], ["desfazer", "DESFAZ"], ["falta", "ONDE\nFALTA"]]
		"wap": lista = [["jato", "USAR\nÁGUA" if dono.jato == "espuma" else "USAR\nESPUMA"]]
		"lixa", "politriz": lista = [["falta", "ONDE\nFALTA"]]
	lista = [["agachar", "LEVANTA" if dono.m.pessoa.agachado else "AGACHA"], ["banco", "BANCO"]] + lista
	# em volta do gatilho: de baixo pra cima, em arco
	var pos := [Vector2(-150, 34), Vector2(-138, -62), Vector2(-66, -138), Vector2(38, -152), Vector2(-240, -22), Vector2(-226, -120)]
	for i in lista.size():
		_bts.append([lista[i][0], lista[i][1], g + pos[i], 42.0])
	_bts.append(["sair", "TERMINAR", Vector2(dx - 62.0, 64.0), 50.0])


func _botao_em(p: Vector2) -> String:
	for b in _bts:
		if p.distance_to(b[2]) <= float(b[3]) + 8.0:
			return b[0]
	return ""


func _input(e: InputEvent) -> void:
	if dono == null or not dono.ativo or not is_visible_in_tree() or _cores_abertas():
		return
	if e is InputEventScreenTouch:
		var i: int = e.index
		if not e.pressed:
			if _dedos.has(i):
				if _dedos[i] == "anda":
					dono.m.stick_v = Vector2.ZERO
				elif _dedos[i] == "gatilho":
					gatilho = false
				_dedos.erase(i)
			return
		var b := _botao_em(e.position)
		if b == "gatilho":
			_dedos[i] = "gatilho"
			gatilho = true
			if dono.ferramenta == "martelo":
				dono.bater()
		elif b != "":
			_aperto[b] = 0.18
			_apertou(b)
		elif e.position.x < _tam.x * 0.42 and e.position.y > _tam.y * 0.3:
			if not "anda" in _dedos.values():
				_dedos[i] = "anda"
				_centro = e.position
		else:
			_dedos[i] = "mira"
		get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag and _dedos.has(e.index):
		if _dedos[e.index] == "anda":
			dono.m.stick_v = ((e.position - _centro) / RAIO_STICK).limit_length(1.0)
		else:
			dono.mirar_por(e.relative * SENS)
		get_viewport().set_input_as_handled()


func _apertou(b: String) -> void:
	match b:
		"agachar": dono.m.pessoa.agachado = not dono.m.pessoa.agachado
		"banco": dono.of.banco.puxar()
		"leque": dono.trocar_leque()
		"cores": dono._mostrar_cores(true)
		"desfazer": dono.desfazer()
		"falta": dono._mostrar_falta(not dono._ver_falta)
		"jato": dono.trocar_jato()
		"sair":
			soltar_tudo()
			dono.fechar()


func _draw() -> void:
	if dono == null or not dono.ativo or _cores_abertas():
		return
	var fonte := get_theme_default_font()
	# direcional: onde o dedo encostou (ou apagadinho no canto, pra mostrar que é ali)
	var anda: bool = "anda" in _dedos.values()
	var c := _centro if anda else Vector2(126.0 + dono.m._margem_segura(), _tam.y - 132.0)
	draw_circle(c, 92.0, Color(0.04, 0.04, 0.06, 0.45 if anda else 0.28))
	draw_arc(c, 92.0, 0, TAU, 48, Color(1, 1, 1, 0.5 if anda else 0.25), 2.0, true)
	draw_circle(c + (dono.m.stick_v as Vector2) * 62.0, 34.0, Color(1.0, 0.83, 0.0, 0.85) if anda else Color(1, 1, 1, 0.3))
	for b in _bts:
		var liga: bool = (b[0] == "gatilho" and gatilho) or _aperto.has(b[0]) or (b[0] == "falta" and dono._ver_falta)
		draw_circle(b[2], b[3], Color(1.0, 0.83, 0.0, 0.88) if liga else Color(0.04, 0.04, 0.06, 0.6))
		draw_arc(b[2], b[3], 0, TAU, 48, Color(1.0, 0.83, 0.0, 0.95) if b[0] == "gatilho" else Color(1, 1, 1, 0.55), 3.0 if b[0] == "gatilho" else 2.0, true)
		var ls: PackedStringArray = str(b[1]).split("\n")
		var tam := 24 if b[0] == "gatilho" else 15
		var y: float = b[2].y + tam * 0.35 - (ls.size() - 1) * tam * 0.55
		for l in ls:
			var w := fonte.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
			draw_string(fonte, Vector2(b[2].x - w / 2.0, y), l, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color.BLACK if liga else Color.WHITE)
			y += tam * 1.1
