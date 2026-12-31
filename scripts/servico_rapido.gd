class_name ServicoRapido
extends Node
## (23/12) MANUAL OU INSTANTÂNEO (pedido do dono). Com a ferramenta na mão, o E no carro abre a escolha: NA MÃO (primeira
## pessoa, como sempre foi) ou INSTANTÂNEO. No instantâneo passa uma ceninha de 5 segundos: três tomadas dele trabalhando em
## volta do carro, com a ferramenta encostada de verdade na lataria (raio na malha + IK do braço), e o serviço vai
## aparecendo da frente pra trás. No fim o carro inteiro está pronto.

const DUR := 5.0
const TOMADAS := 3
const VERBO := {"pistola": "PINTANDO", "lixa": "LIXANDO", "politriz": "POLINDO", "martelo": "DESAMASSANDO", "wap": "LAVANDO"}
const CHAVE := {"lixa": "f", "politriz": "p", "martelo": "d", "wap": "s"}
const PERTO := {"pistola": 0.68, "lixa": 0.5, "politriz": 0.52, "martelo": 0.52, "wap": 1.02}   # do peito até a lataria
const NIVEIS := 6                    # quantas "manchas" tem a beirada do que já foi feito

var of: Oficina
var m: Node
var ativo := false
var tipo := ""
var cor := Color.WHITE
var _t := 0.0
var _tomada := -1
var _n := TOMADAS                    # a WAP usa 4: espuma na frente e atrás, água na frente e atrás
var _esp: Espuma                     # espuma no carro (WAP)
var _ordem := PackedInt32Array()     # pontos da espuma, da frente do carro pra trás
var _agua := false
var _respingo: CPUParticles3D
var _bico: Node3D
var _fim := Callable()
var _prog := Callable()
var _volta := Vector3.ZERO
var _arma: Node3D
var _boina: Node3D
var _jato: CPUParticles3D
var _alvo_mao: Node3D
var _polo: Node3D
var _nos: Array = []
var _ik: BracoIK
var _lado := 1.0
var _ponto := Vector3.ZERO           # onde a ferramenta está na lataria (mundo)
var _normal := Vector3.RIGHT
var _chegou := false
var _dentes: Array = []
var _grade: CamadaTinta
var _base: Array[Image] = []
var _mancha: Array[Image] = []
var _t_tex := 0.0
var _som: AudioStreamPlayer3D
var _golpe := 0.0
var _cam_de := Vector3.ZERO
var _cam_ate := Vector3.ZERO
var _tela: CanvasLayer
var _barra: ProgressBar
var _rot: Label
var _painel: PanelContainer
var _pergunta := ""
var _reabrir := ""                   # estava no menu (M): volta pra ele no fim
var _cores: PanelContainer


func _init(oficina: Oficina) -> void:
	of = oficina
	m = oficina.m
	name = "ServicoRapido"


func _ready() -> void:
	_tela = CanvasLayer.new()
	_tela.layer = 8
	add_child(_tela)


# ---------------------------------------------------------------- a escolha: NA MÃO ou INSTANTÂNEO
func aberto() -> bool:
	return _painel != null or _cores != null


func fechar_escolha() -> void:
	for p in [_painel, _cores]:
		if p != null and is_instance_valid(p):
			p.queue_free()
	_painel = null
	_cores = null


func _caixa(titulo: String) -> Array:
	var pc := PanelContainer.new()
	var e := StyleBoxFlat.new()
	e.bg_color = Color(0.04, 0.04, 0.06, 0.94)
	e.border_color = Oficina.AMARELO
	e.set_border_width_all(2)
	e.set_corner_radius_all(12)
	e.set_content_margin_all(18)
	pc.add_theme_stylebox_override("panel", e)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	pc.add_child(vb)
	var t := Label.new()
	t.text = titulo
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 24)
	t.add_theme_color_override("font_color", Oficina.AMARELO)
	vb.add_child(t)
	_tela.add_child(pc)
	return [pc, vb]


func _centralizar(pc: PanelContainer) -> void:
	pc.reset_size()
	var tela := get_viewport().get_visible_rect().size
	pc.position = ((tela - pc.size) / 2.0 + Vector2(0, tela.y * 0.12)).clamp(Vector2(10, 10), tela - pc.size - Vector2(10, 10))


func _opcao(titulo: String, linhas: String, amarelo: bool, acao: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(270, 104)
	b.text = titulo + "\n" + linhas
	b.add_theme_font_size_override("font_size", 18)
	for est in ["normal", "hover", "pressed"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Oficina.AMARELO if amarelo else Color(0.13, 0.13, 0.16)
		if est == "hover":
			s.bg_color = s.bg_color.lightened(0.15)
		s.border_color = Oficina.AMARELO
		s.set_border_width_all(2)
		s.set_corner_radius_all(10)
		s.set_content_margin_all(10)
		b.add_theme_stylebox_override(est, s)
	for est in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(est, Color.BLACK if amarelo else Color.WHITE)
	b.pressed.connect(acao)
	return b


## 'ferr' = ferramenta na mão ("pistola", "lixa", "martelo", "politriz")
func perguntar(ferr: String) -> void:
	if ativo or m.pessoa == null or m.pessoa.ocupado():
		return
	fechar_escolha()
	if not of.area_certa(ferr):
		return
	if ferr == "politriz" and not of.pode_polir(true):
		return
	if ferr == "martelo" and (m.visual.c.get("amassados", []) as Array).is_empty():
		m.toast("SEM AMASSADO NESSE CARRO", 1.8)
		return
	if ferr == "lixa" and not _tem_o_que_lixar():
		m.toast("NADA PRA LIXAR: a lataria já tá no ponto", 1.8)
		return
	_pergunta = ferr
	var p := _caixa(str(PostoFerramentas.TRABALHO[ferr]))
	_painel = p[0]
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	(p[1] as VBoxContainer).add_child(hb)
	var hist: bool = Dados.modo == "historia"
	var custo := 0
	if ferr != "pistola":
		custo = Dados.custo_servico(str(CHAVE[ferr]))
		if ferr == "politriz" and bool(Dados.cfg().get("polir_pago", false)):
			custo = 0
	hb.add_child(_opcao("1 · NA MÃO", "você faz" + ("  ·  ganha mais XP" if hist else ""), false, func(): _escolheu(false)))
	hb.add_child(_opcao("2 · INSTANTÂNEO", "pronto em 5 segundos" + ("  ·  " + Dados.reais(custo) if hist and custo > 0 else ""), true, func(): _escolheu(true)))
	var d := Label.new()
	d.text = Dados.sem_tecla("Aperte 1 ou 2, ou clique  ·  ESC: agora não")
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.add_theme_font_size_override("font_size", 14)
	d.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8))
	(p[1] as VBoxContainer).add_child(d)
	_centralizar.call_deferred(_painel)


func _tem_o_que_lixar() -> bool:
	var v: CarroVisual = m.visual
	if float(v.c.get("lixado", 0.0)) >= 1.0:
		return false
	var ids: Array = ["carro"]
	ids.append_array(v.pecas.keys())
	for id in ids:
		var dg := v.desgaste(str(id))
		if float(dg["v"]) > 0.01 or float(dg["f"]) > 0.01:
			return true
	return false


func _escolheu(rapido: bool) -> void:
	var f := _pergunta
	fechar_escolha()
	if not rapido:
		of.mao.abrir(f)
	elif f == "pistola":
		_perguntar_cor()
	else:
		of._fazer_servico("carro", str(CHAVE[f]), str(PostoFerramentas.TRABALHO[f]))


## instantâneo na pistola: que cor? (a do pedido do cliente vem primeiro)
func _perguntar_cor() -> void:
	var p := _caixa("PINTAR DE QUE COR?")
	_cores = p[0]
	var vb: VBoxContainer = p[1]
	var pedido: String = m.historia.cor_do_pedido() if m.historia else ""
	if pedido != "":
		var b := _opcao("COR DO PEDIDO", "a que o cliente quer", false, func(): _pintar(pedido))
		b.custom_minimum_size = Vector2(0, 74)
		for est in ["normal", "hover", "pressed"]:
			(b.get_theme_stylebox(est) as StyleBoxFlat).bg_color = Color(pedido)
		var claro := Color(pedido).get_luminance() > 0.5
		for est in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(est, Color.BLACK if claro else Color.WHITE)
		vb.add_child(b)
	var g := GridContainer.new()
	g.columns = 8
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	vb.add_child(g)
	for c in Dados.CORES_TINTA:
		var hx: String = c[1]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = str(c[0])
		b.custom_minimum_size = Vector2(62, 46)
		for est in ["normal", "hover", "pressed"]:
			var s := StyleBoxFlat.new()
			s.bg_color = Color(hx)
			s.border_color = Oficina.AMARELO if est == "hover" else Color(1, 1, 1, 0.35)
			s.set_border_width_all(3 if est == "hover" else 1)
			s.set_corner_radius_all(8)
			b.add_theme_stylebox_override(est, s)
		b.pressed.connect(func(): _pintar(hx))
		g.add_child(b)
	var mais := Button.new()
	mais.focus_mode = Control.FOCUS_NONE
	mais.text = Dados.sem_tecla("QUALQUER COR, PEROLIZADO, FOSCO...  (M)")
	mais.custom_minimum_size = Vector2(0, 44)
	mais.add_theme_font_size_override("font_size", 16)
	mais.pressed.connect(_mais_cores)
	vb.add_child(mais)
	_centralizar.call_deferred(_cores)


func _mais_cores() -> void:
	fechar_escolha()
	of.abrir_pintura()


func _pintar(hx: String) -> void:
	fechar_escolha()
	of._alvo_pintura = ""
	of._mudar("cor", hx)


## do menu (M): NA MÃO = ele pega a ferramenta, vai até o carro e começa
func na_mao(ferr: String) -> void:
	if m.pessoa == null or m.pessoa.ocupado() or not of.area_certa(ferr):
		return
	of.fechar_pintura()
	if of.posto and of.posto.na_mao != ferr:
		of.posto.pegar(ferr)
	var p := of._posto_de_trabalho("carro")
	m.pessoa.trabalhar(p[0], p[1], "Idle", 0.05, func(): of.mao.abrir(ferr))


func _input(e: InputEvent) -> void:
	if not aberto() or not (e is InputEventKey) or not e.pressed or e.echo:
		return
	match (e as InputEventKey).physical_keycode:
		KEY_1, KEY_KP_1:
			if _painel: _escolheu(false)
		KEY_2, KEY_KP_2:
			if _painel: _escolheu(true)
		KEY_M:
			if _cores: _mais_cores()
			else: return
		KEY_ESCAPE:
			fechar_escolha()
		KEY_E:
			pass
		_:
			return
	get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- a ceninha
## 'prog' recebe 0..1 e 'fim' roda no final (é quem muda o carro de verdade). false = não deu (faz do jeito antigo)
func comecar(qual: String, c: Color, prog: Callable, fim: Callable) -> bool:
	if ativo or m.pessoa == null or not m.pe or m.carro == null or m.visual == null or m.visual.corpo == null:
		return false
	fechar_escolha()
	_reabrir = str(of._secao) if of.pintando else ""
	if of.pintando:
		of.fechar_pintura()
	ativo = true
	tipo = qual
	cor = c
	_prog = prog
	_fim = fim
	_t = 0.0
	_tomada = -1
	_golpe = 0.0
	_volta = m.pessoa.global_position
	_dentes = (m.visual.c.get("amassados", []) as Array).duplicate(true) if tipo == "martelo" else []
	var s := _frente()
	_dentes.sort_custom(func(a, b): return float(a[2]) * s > float(b[2]) * s)
	_n = 4 if tipo == "wap" else TOMADAS
	_agua = false
	_esp = null
	of.mao._colisao(true, tipo == "wap")
	m.pessoa.segurar("")
	m.pessoa.corpo_visivel(true)
	m.pessoa.olhar_fixo = false
	m.tela_trabalho(true)
	m.pe_botoes.visible = false
	m.stick.visible = false
	m.partes_box.visible = false
	_montar_grade()
	_montar_arma()
	_montar_barra()
	_trocar_tomada(0)
	return true


## +1 = a frente do carro é +Z no espaço do corpo
func _frente() -> float:
	return signf(float(m.dados["axF"]) - float(m.dados["axR"]))


func _corpo() -> Transform3D:
	return m.visual.corpo.global_transform.orthonormalized()


func _livre(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.2
	cap.height = 1.2
	q.shape = cap
	q.transform = Transform3D(Basis(), p + Vector3.UP * 0.95)
	q.exclude = [m.carro.get_rid(), m.pessoa.get_rid()]
	q.collision_mask = 1
	return m.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## onde ele fica nesta tomada: do lado do carro, na altura do comprimento em que o serviço está passando
func _escolher_lugar(i: int) -> Vector3:
	var cx: AABB = m.visual.caixa_lataria()
	var t := _corpo()
	var s := _frente()
	var f := (i % 2 + 0.5) / 2.0 if tipo == "wap" else (i + 0.5) / TOMADAS
	var z := lerpf(cx.end.z, cx.position.z, f) if s > 0.0 else lerpf(cx.position.z, cx.end.z, f)
	var lados := [1.0, -1.0] if i % 2 == 0 else [-1.0, 1.0]
	if tipo in ["wap", "pistola"] and of.na_cabine(of._centro_carro()):
		# na cabine o lado que dá pro salão é aberto (cabe a câmera); o outro é colado na parede
		var aberto := signf((t.basis * Vector3(1, 0, 0)).dot(of.xf.basis.x))
		lados = [aberto, -aberto] if tipo == "wap" or i != 1 else [-aberto, aberto]
	if tipo == "martelo" and not _dentes.is_empty():
		var d: Array = _dentes[clampi(int(f * _dentes.size()), 0, _dentes.size() - 1)]
		z = float(d[2])
		lados = [signf(float(d[0])) if absf(float(d[0])) > 0.05 else 1.0]
		lados.append(-lados[0])
	var chao: float = m.pessoa.global_position.y
	for dz in [0.0, 0.45, -0.45, 0.9, -0.9]:
		for l in lados:
			var larg := cx.end.x if l > 0.0 else -cx.position.x
			var p := t * Vector3(l * (larg + float(PERTO[tipo]) - 0.06), 0.0, clampf(z + dz, cx.position.z + 0.3, cx.end.z - 0.3))
			p.y = chao
			if _livre(p) and of.dentro(p):
				_lado = l
				return p
	_lado = lados[0]
	var r := t * Vector3(_lado * (cx.size.x / 2.0 + float(PERTO[tipo])), 0.0, z)
	r.y = chao
	return r


func _agachado() -> bool:
	return _tomada == 1 and not tipo in ["martelo", "wap"] and not of.carro_alto


func _trocar_tomada(i: int) -> void:
	_tomada = i
	_chegou = false
	var p := _escolher_lugar(i)
	m.pessoa.global_position = p
	m.pessoa.velocity = Vector3.ZERO
	m.pessoa.avanco = Vector3.ZERO
	_ponto = _na_lataria(0.0)
	var o := _ponto - p
	m.pessoa.modelo.rotation.y = atan2(o.x, o.z)
	m.pessoa._yaw_alvo = m.pessoa.modelo.rotation.y
	var anim := "Crouch_Idle" if _agachado() and m.pessoa.anim.has_animation("drops/Crouch_Idle") else "Idle"
	m.pessoa.atual = ""
	if m.pessoa.ocupado():
		m.pessoa._trab["ponto"] = p
		m.pessoa._trab["olhar"] = _ponto
		m.pessoa._trab["anim"] = anim
	else:
		m.pessoa.trabalhar(p, _ponto, anim, DUR, _acabar, Callable())
	# câmera: na diagonal, mais pra fora e do lado que tiver espaço
	var t := _corpo()
	var fora := (t.basis * Vector3(_lado, 0, 0)).normalized()
	var ao_longo := (t.basis * Vector3(0, 0, _frente())).normalized()
	var foco := _foco()
	var direita: Vector3 = (-fora).cross(Vector3.UP)      # do lado da mão direita: é nela que está a ferramenta
	var melhor := -9.0
	for sz in ([1.0, -1.0] if i % 2 == 0 else [-1.0, 1.0]):
		for par in [[0.4, 2.15], [0.75, 2.1], [1.15, 1.9], [1.7, 1.5]] if tipo != "wap" else [[0.9, 2.5], [1.5, 2.2], [0.5, 2.3]]:
			var quer: Vector3 = p + fora * float(par[0]) + ao_longo * sz * float(par[1]) + Vector3.UP * (1.05 if _agachado() else 1.5)
			var q := PhysicsRayQueryParameters3D.create(foco, quer)
			q.exclude = [m.carro.get_rid(), m.pessoa.get_rid()]
			var hit: Dictionary = m.get_world_3d().direct_space_state.intersect_ray(q)
			var k := 1.0 if hit.is_empty() else foco.distance_to(hit["position"]) / foco.distance_to(quer) - 0.1
			var nota := k + (0.45 if direita.dot(ao_longo * sz) > 0.0 else 0.0)
			if foco.distance_to(quer) * minf(k, 1.0) < 1.5:
				nota -= 0.6                       # colada nele não mostra nada
			if nota > melhor + 0.08:
				melhor = nota
				_cam_de = foco + (quer - foco) * minf(k, 1.0)
	_cam_ate = _cam_de - (_cam_de - foco).normalized() * 0.28 + Vector3.UP * 0.06


func _foco() -> Vector3:
	return m.pessoa.global_position.lerp(Vector3(_ponto.x, m.pessoa.global_position.y, _ponto.z), 0.45) + Vector3.UP * (0.72 if _agachado() else 1.05)


## ponto da lataria onde a ferramenta trabalha no instante t: vai junto com a frente do serviço
func _na_lataria(t: float) -> Vector3:
	var cx: AABB = m.visual.caixa_lataria()
	var c := _corpo()
	var inv := c.affine_inverse()
	var eu: Vector3 = inv * m.pessoa.global_position
	var h := cx.size.y
	var y := 0.0
	var z := eu.z
	if tipo == "martelo" and not _dentes.is_empty():
		var melhor: Array = _dentes[0]
		for d in _dentes:
			if absf(float(d[2]) - eu.z) + (0.0 if float(d[0]) * _lado > -0.1 else 2.0) < absf(float(melhor[2]) - eu.z) + (0.0 if float(melhor[0]) * _lado > -0.1 else 2.0):
				melhor = d
		y = float(melhor[1])
		z = clampf(float(melhor[2]), eu.z - 0.4, eu.z + 0.4)
	else:
		var ff := fmod(minf(t / DUR, 0.999) * 2.0, 1.0) if tipo == "wap" else t / DUR
		var passa := lerpf(cx.end.z, cx.position.z, ff) if _frente() > 0.0 else lerpf(cx.position.z, cx.end.z, ff)
		var braco := 0.9 if tipo == "wap" else 0.38
		z = clampf(passa, eu.z - braco, eu.z + braco)
		var baixo := cx.position.y + h * (0.16 if _agachado() else 0.36)
		var alto := cx.position.y + h * (0.46 if _agachado() else 0.68)
		if tipo in ["pistola", "wap"]:
			y = lerpf(baixo, alto, 0.5 + 0.5 * sin(t * TAU * 1.15))
		else:
			var a := t * TAU * (1.9 if tipo != "politriz" else 1.5)
			y = lerpf(baixo, alto, 0.5 + 0.42 * sin(t * 2.6)) + sin(a) * 0.075
			z += cos(a) * 0.085
	# de fora pra dentro, na altura pedida; não achou (vidro, caixa de roda): procura mais embaixo/em cima
	var esp: PhysicsDirectSpaceState3D = m.get_world_3d().direct_space_state
	for dy in [0.0, -0.08, 0.08, -0.16, 0.16, -0.28]:
		var q := PhysicsRayQueryParameters3D.create(c * Vector3(_lado * (cx.size.x / 2.0 + 0.6), y + dy, z), c * Vector3(0.0, y + dy, z))
		q.collision_mask = PinturaMao.COLISAO
		var hit: Dictionary = esp.intersect_ray(q)
		if not hit.is_empty() and absf((inv * (hit["position"] as Vector3)).x) > cx.size.x * 0.3:
			var n: Vector3 = hit["normal"]
			var fora := (c.basis * Vector3(_lado, 0, 0)).normalized()
			if n.dot(fora) < 0.0:
				n = -n
			_normal = _normal.lerp((n + fora * 0.6).normalized(), 0.35 if _chegou else 1.0).normalized()
			return hit["position"]
	_normal = (c.basis * Vector3(_lado, 0, 0)).normalized()
	return c * Vector3(_lado * cx.size.x * 0.47, y, z)


func _process(dt: float) -> void:
	if aberto() and (m.pessoa == null or not m.pe or m.pessoa.ocupado() or (of.posto and _painel and of.posto.dist_carro() > PostoFerramentas.DIST_CARRO + 0.7)):
		fechar_escolha()
	if not ativo:
		return
	if m.pessoa == null or not m.pessoa.ocupado():
		_acabar()
		return
	_t += dt
	var k := clampf(_t / DUR, 0.0, 1.0)
	var i := mini(int(k * _n), _n - 1)
	if i != _tomada:
		_trocar_tomada(i)
	var quer := _na_lataria(_t)
	_ponto = quer if not _chegou else _ponto.lerp(quer, 1.0 - exp(-dt * 16.0))
	_chegou = true
	_por_ferramenta(dt)
	_corpo_dele(dt)
	_avancar(k, dt)
	if _barra:
		_barra.value = k * 100.0
		_rot.text = "%s  %d%%" % [VERBO[tipo] if tipo != "wap" else ("ÁGUA" if _agua else "ESPUMA"), int(k * 100.0)]


func _por_ferramenta(dt: float) -> void:
	if _arma == null:
		return
	var y := -_normal
	var ref: Vector3 = Vector3.UP if absf(_normal.y) < 0.8 else m.pessoa.modelo.global_basis.z
	if tipo == "martelo":
		# cabo atravessado na frente dele, cabeça batendo de frente na lata
		_golpe += dt * 4.2
		var dir: Vector3 = (Vector3.UP * 0.75 - m.pessoa.modelo.global_basis.x.normalized() * -0.65)
		dir = (dir - _normal * dir.dot(_normal)).normalized()
		var base := Basis(dir.cross(_normal).normalized(), dir, _normal).orthonormalized()
		var f := fmod(_golpe, 1.0)
		var abre := sin(clampf(f / 0.75, 0.0, 1.0) * PI) * 0.75
		var punho := _ponto + _normal * 0.067 - dir * 0.27
		_arma.global_transform = Transform3D(base.rotated(base.x, abre), punho + _normal * abre * 0.05)
		if f < dt * 4.2 and _som:
			_som.global_position = _ponto
			_som.pitch_scale = randf_range(0.92, 1.1)
			_som.play()
	else:
		var x := y.cross(ref).normalized()
		var b := Basis(x, y, x.cross(y)).orthonormalized()
		var folga: float = {"pistola": 0.22 + PistolaHVLP.BICO_Y, "lixa": 0.136, "politriz": 0.143, "wap": Wap.BICO + 0.42}[tipo]
		var treme := Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * (0.004 if tipo in ["lixa", "politriz"] else 0.0)
		_arma.global_transform = Transform3D(b, _ponto + _normal * folga + treme)
		if _boina:
			_boina.rotate_object_local(Vector3.UP, 26.0 * dt)
		if _som:
			_som.global_position = _ponto
	if _jato and tipo == "wap":
		var sai := _bico.global_position
		var ax := (_ponto - sai).normalized()
		var l2 := x_de(ax)
		_jato.global_transform = Transform3D(Basis(ax, l2.cross(ax).normalized(), l2), sai)
		_respingo.global_position = _ponto + _normal * 0.03
		_respingo.emitting = _agua
	elif _jato:
		var longo := x_de(_normal)
		_jato.global_transform = Transform3D(Basis(-_normal, longo.cross(-_normal).normalized(), longo), _ponto + _normal * 0.2)
	# não passa do tamanho do braço: o corpo chega junto
	if _ik and _alvo_mao:
		var d := _alvo_mao.global_position - _ik.ombro_global()
		var sobra := d.length() - _ik.alcance * 0.93
		var av: Vector3 = m.pessoa.avanco
		if sobra > 0.0:
			av += Vector3(d.x, 0, d.z).normalized() * sobra * minf(1.0, dt * 14.0)
		else:
			av = av.lerp(Vector3.ZERO, 1.0 - exp(-dt * 1.2))
		m.pessoa.avanco = av.limit_length(0.3)
		if sobra > 0.02:
			_arma.global_position -= d.normalized() * sobra


func x_de(n: Vector3) -> Vector3:
	var a := n.cross(Vector3.UP)
	return a.normalized() if a.length() > 0.1 else n.cross(Vector3.RIGHT).normalized()


## o corpo acompanha a mão: vira pro ponto, inclina, olha pra onde trabalha
func _corpo_dele(_dt: float) -> void:
	var p: Vector3 = m.pessoa.global_position
	var fora := (_corpo().basis * Vector3(_lado, 0, 0)).normalized()
	var quase := (_ponto - p) * 0.5 - fora * 0.6
	m.pessoa._trab["olhar"] = p + Vector3(quase.x, 0, quase.z)
	var baixo := clampf((1.25 - (_ponto.y - p.y)) / 0.8, 0.0, 1.0)
	m.pessoa.gesto = {"ponto": _ponto, "tomba": (0.1 if _agachado() else lerpf(0.1, 0.4, baixo)) + (0.06 if tipo != "pistola" else 0.0), "curva": 0.12}
	if _polo:
		var b: Basis = m.pessoa.modelo.global_basis.orthonormalized()
		_polo.global_position = p + b * Vector3(-0.75, 0.75, -0.15)


# ---------------------------------------------------------------- o serviço aparecendo no carro
func _montar_grade() -> void:
	_grade = null
	_base.clear()
	_mancha.clear()
	var v: CarroVisual = m.visual
	var c := Color.WHITE
	match tipo:
		"pistola":
			_grade = v.camada_tinta()
			c = cor
		"lixa":
			_grade = v.camada_lixa()
		"politriz":
			_grade = v.camada_polir()
		"wap":
			_grade = v.camada_lavada()
	if _grade == null:
		return
	_base = _grade._fatias()
	var ru := FastNoiseLite.new()
	ru.seed = 7
	ru.frequency = 0.09
	var nx := _grade.n.x
	var ny := _grade.n.y
	var val := PackedFloat32Array()
	for y in ny:
		for x in nx:
			val.append(clampf(0.5 + ru.get_noise_2d(x, y) * 0.9, 0.0, 1.0))
	for k in NIVEIS:
		var lim := float(k + 1) / NIVEIS
		var b := PackedByteArray()
		b.resize(nx * ny * 4)
		for j in nx * ny:
			b[j * 4] = c.r8
			b[j * 4 + 1] = c.g8
			b[j * 4 + 2] = c.b8
			b[j * 4 + 3] = 255 if k == NIVEIS - 1 else int(255.0 * clampf((lim - val[j]) * 5.0 + 0.5, 0.0, 1.0))
		_mancha.append(Image.create_from_data(nx, ny, false, Image.FORMAT_RGBA8, b))


func _avancar(k: float, dt: float) -> void:
	if _prog.is_valid():
		_prog.call(k)
	if _grade == null:
		return
	if tipo == "wap":
		_molhar(k)
		k = clampf(k * 2.0 - 1.0, 0.0, 1.0)   # a sujeira só sai com a água
		if k <= 0.0:
			return
	_t_tex += dt
	if _t_tex < 1.0 / 20.0 and k < 1.0:
		return
	_t_tex = 0.0
	var nz := _grade.n.z
	var frente := k * (nz + NIVEIS * 2.0)
	var fat: Array[Image] = []
	for z in nz:
		var d := (nz - 1 - z) if _frente() > 0.0 else z     # quantas fatias a partir da frente do carro
		var nivel := int((frente - d) / 2.0)
		fat.append(_base[z] if nivel <= 0 else _mancha[mini(nivel, NIVEIS) - 1])
	_grade.tex.update(fat)


## WAP: na primeira metade a espuma cresce da frente pra trás; na segunda a água leva embora
var _passou := [0, 0, 0, 0]
func _molhar(k: float) -> void:
	if _esp == null:
		if _t < 0.06:
			return                            # a colisão nova só vale no próximo quadro da física
		_esp = m.visual.espuma_no_carro(PinturaMao.COLISAO)
		_ordem = PackedInt32Array(range(_esp.pos.size()))
		var s := _frente()
		var lista := Array(_ordem)
		lista.sort_custom(func(a, b): return _esp.pos[a].z * s > _esp.pos[b].z * s)
		_ordem = PackedInt32Array(lista)
		_passou = [0, 0, 0, 0]
	var agua := k >= 0.5
	if agua != _agua:
		_agua = agua
		Wap.ajustar_jato(_jato, true)
		_som.stream = Wap.som("agua")
		_som.play()
	var n := _ordem.size()
	# [fila, atraso, quanto]: cada ponto cresce em dois tempos (e some em dois tempos), não de uma vez
	for f in ([[0, 0.0, 0.55], [1, 0.05, 1.0]] if not agua else [[1, -1.0, 1.0], [2, 0.0, 0.45], [3, 0.05, 0.0]]):
		var kk := k * 2.0 - (1.0 if agua else 0.0)
		var ate := clampi(int((kk * 1.12 - float(f[1])) * n), 0, n)
		for j in range(int(_passou[f[0]]), ate):
			var i := _ordem[j]
			if agua and float(f[2]) < 1.0:
				_esp.limpo[i] = 0.5
			_esp.por(i, float(f[2]))
		_passou[f[0]] = maxi(int(_passou[f[0]]), ate)


# ---------------------------------------------------------------- ferramenta, braço, som, barra
func _montar_arma() -> void:
	_arma = Node3D.new()
	_arma.name = "ferramenta_rapida"
	m.add_child(_arma)
	var punho: Node3D = null
	var pega := Transform3D()
	_boina = null
	_som = AudioStreamPlayer3D.new()
	_som.bus = &"Efeitos"
	_som.unit_size = 4.0
	add_child(_som)
	match tipo:
		"pistola":
			var f := Ferramenta.criar("pistola", cor, false)
			_arma.add_child(f)
			f.position = Vector3.ZERO
			var pt := f.find_child("particulas", true, false)
			if pt: pt.queue_free()
			punho = f.find_child("punho", true, false) as Node3D
			pega = PinturaMao.PEGADA["pistola"]
			var sup := Node3D.new()
			sup.top_level = true
			_arma.add_child(sup)
			_jato = of.mao._nevoa(sup)
			var r := Gradient.new()
			r.set_color(0, Color(cor.r, cor.g, cor.b, 0.0))
			r.add_point(0.12, Color(cor.r, cor.g, cor.b, 0.5))
			r.set_color(r.get_point_count() - 1, Color(cor.r, cor.g, cor.b, 0.0))
			_jato.color_ramp = r
			_jato.emitting = true
			_som.stream = PinturaMao._som_limpo()
			_som.volume_db = -11.0
		"martelo":
			punho = Ferramenta.martelo()
			_arma.add_child(punho)
			pega = PinturaMao.PEGADA["martelo"]
			_som.stream = of.mao._som_martelo()
			_som.volume_db = -7.0
		"wap":
			var la := Wap.lanca()
			_arma.add_child(la)
			punho = la.get_node("punho") as Node3D
			_bico = la.get_node("bico") as Node3D
			pega = PinturaMao.PEGADA["wap"]
			var sj := Node3D.new()
			sj.top_level = true
			_arma.add_child(sj)
			_jato = of.mao._nevoa(sj)
			Wap.ajustar_jato(_jato, false)
			_jato.emitting = true
			_respingo = Wap.gotas(sj, false)
			if of.posto and of.posto.saida_wap:
				Mangueira.criar(_arma, of.posto.saida_wap, punho, m.pessoa.global_position.y)
			_som.stream = Wap.som("espuma")
			_som.volume_db = -9.0
		_:
			punho = Ferramenta.politriz_tela() if tipo == "politriz" else Ferramenta.lixadeira_tela()
			_arma.add_child(punho)
			_boina = punho.find_child("boina", true, false) as Node3D
			var po := punho.find_child("po", true, false) as CPUParticles3D
			if po: po.emitting = true
			pega = PinturaMao.PEGADA[tipo]
			_som.stream = Ferramenta.som("politriz" if tipo == "politriz" else "lixadeira")
			_som.volume_db = -9.0
	if tipo != "martelo":
		_som.play()
	if punho == null:
		return
	_alvo_mao = Node3D.new()
	punho.add_child(_alvo_mao)
	_alvo_mao.transform = pega
	_polo = Node3D.new()
	m.add_child(_polo)
	_nos = BracoIK.montar(m.pessoa.modelo, _alvo_mao, _polo)
	for n in _nos:
		if n is BracoIK:
			_ik = n
			_ik.esconder_cabeca = false
		elif n is BoneAttachment3D:      # a "cabeça de sombra" é só da primeira pessoa
			(n as Node3D).visible = false


func _montar_barra() -> void:
	var tela := get_viewport().get_visible_rect().size
	_rot = Label.new()
	_rot.add_theme_font_size_override("font_size", 26)
	_rot.add_theme_color_override("font_color", Oficina.AMARELO)
	_rot.add_theme_color_override("font_outline_color", Color.BLACK)
	_rot.add_theme_constant_override("outline_size", 8)
	_rot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rot.size = Vector2(420, 36)
	_rot.position = Vector2(tela.x / 2.0 - 210, tela.y - 104)
	_tela.add_child(_rot)
	_barra = ProgressBar.new()
	_barra.show_percentage = false
	_barra.size = Vector2(420, 16)
	_barra.position = Vector2(tela.x / 2.0 - 210, tela.y - 60)
	var f := StyleBoxFlat.new()
	f.bg_color = Color(0.05, 0.05, 0.07, 0.85)
	f.set_corner_radius_all(8)
	var c := StyleBoxFlat.new()
	c.bg_color = Oficina.AMARELO
	c.set_corner_radius_all(8)
	_barra.add_theme_stylebox_override("background", f)
	_barra.add_theme_stylebox_override("fill", c)
	_tela.add_child(_barra)


## câmera da ceninha (a Oficina chama antes das outras)
func camera(_dt: float) -> bool:
	if not ativo or m.pessoa == null:
		return false
	var k := fmod(clampf(_t / DUR, 0.0, 0.9999) * TOMADAS, 1.0)
	var p := _cam_de.lerp(_cam_ate, smoothstep(0.0, 1.0, k))
	m.cam_pos = p
	m.cam.global_position = p
	m.cam.look_at(_foco(), Vector3.UP)
	return true


## acabou (ou foi interrompido): some a ferramenta, volta a tela e o serviço vale de verdade
func _acabar() -> void:
	if not ativo:
		return
	ativo = false
	for n in _nos:
		if is_instance_valid(n):
			n.queue_free()
	_nos.clear()
	_ik = null
	_jato = null
	_bico = null
	_respingo = null
	_alvo_mao = null
	if tipo == "wap" and m.visual:
		m.visual.tirar_espuma(0.5)
	_esp = null
	for n in [_arma, _polo, _som, _rot, _barra]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_arma = null
	_polo = null
	_som = null
	_rot = null
	_barra = null
	_grade = null
	_base.clear()
	_mancha.clear()
	of.mao._colisao(false)
	if m.pessoa:
		m.pessoa.gesto = {}
		m.pessoa.avanco = Vector3.ZERO
		m.pessoa.global_position = _volta
		m._em_1p = false                  # o main decide de novo se continua em primeira pessoa
	m.tela_trabalho(false)
	m._estilo_ar()
	var f := _fim
	_fim = Callable()
	_prog = Callable()
	if f.is_valid():
		f.call()
	if _reabrir != "":
		of.abrir_pintura(_reabrir)
		_reabrir = ""
	else:
		OficinaLuz.atualizar_reflexo()
