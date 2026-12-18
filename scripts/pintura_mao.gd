class_name PinturaMao
extends Node
## (18/12) SIMULADOR DE PINTURA — etapa 1: PISTOLA NA MÃO.
## Na cabine, PINTAR põe a pistola na mão do boneco e a câmera por cima do ombro (estilo GTA). O mouse mira, o
## botão esquerdo pinta: a tinta sai em cone e cobre onde bate (CamadaTinta). Longe demais ou passada rápida =
## tinta fina (falha); parado ou perto demais = tinta grossa (escorre). A mira fica verde na distância certa.
## C abre as cores (paleta + misturador), M abre o menu de serviços/acabamento, ESC sai.
## Ao sair: se o carro ficou todo coberto de uma cor só, vira a cor do carro; senão a tinta fica guardada.

const COLISAO := 1 << 19             # camada de física só da lataria fina (raios da pistola)
const DIST_BOA := Vector2(0.15, 0.32)  # m entre o bico e a lataria
const ALCANCE := 0.9                 # m: mais longe que isso a tinta não chega
const BRACO := 0.75                  # m: braço esticado + pistola; a distância do bico = ombro até a lataria - isso
const OMBRO_EM_PE := 1.42
const OMBRO_AGACHADO := 0.92
const RAIOS := 8                     # raios por quadro (gotas do leque)
# LEQUE como numa pistola de verdade (HVLP): faixa achatada, ~22 cm de comprimento a 22 cm da lataria, mais carregada
# no meio e mais fraca nas pontas (as passadas se sobrepõem pela metade pra ficar igual). Calibrado (18/12):
# uma passada a 40 cm/s na distância certa = ~meia demão no meio da faixa; duas passadas = demão certa;
# parado 1 s = escorre; a 45 cm = falha; a 10 cm = quase escorre numa passada só.
const LEQUE_LONGO := 0.50            # tangente do meio-ângulo no comprimento do leque (~27°)
const LEQUE_CURTO := 0.07            # na espessura (~4°)
const TAXA := 0.65                   # duas passadas sobrepostas = demão certa; a terceira já escorre
const AMOSTRAS := 1600               # pontos da lataria pra medir a cobertura
const ARQ_CORES := "user://cores_salvas.json"

var of: Oficina
var m: Node
var ativo := false
var cor := Color("#b5121b")
var pitch := -0.12
var leque_em_pe := true              # R deita/levanta o leque (passada de lado ou de cima pra baixo)
var camada: CamadaTinta
var cobertura := 0.0                 # 0..1 da lataria (vista de fora) com a demão certa
var fina := 0.0                      # com tinta, mas fina (falha)
var escorrido := 0.0
var _corpos: Array[StaticBody3D] = []
var _amostras := PackedVector3Array()
var _medir := false
var _t_tex := 0.0
var _t_cob := 0.0
var _alvo := Vector3.ZERO
var _tem_alvo := false
var _dist := 99.0
var _spray := false
var _cobrou := false
var _limpar_conf := 0.0
var _cores_salvas: Array = []
var _cam := Vector3.ZERO
var _ponta := Vector3.ZERO           # onde está o bico da pistola (braço esticado até a lataria)
var _jato: CPUParticles3D            # névoa de tinta em leque, sai do bico
var teste_spray := false             # (testes automáticos) pinta sem o mouse
var _rng := RandomNumberGenerator.new()
# tela
var hud: Control
var mira: Panel
var mira_txt: Label
var info: Label
var barra_cob: ProgressBar
var painel_cor: PanelContainer
var _preview: Panel
var _sl: Array[HSlider] = []
var _grade_salvas: GridContainer


func _init(oficina: Oficina) -> void:
	of = oficina
	m = oficina.m
	name = "PinturaMao"


# ---------------------------------------------------------------- abrir / fechar
func abrir() -> void:
	if ativo or m.carro == null or m.visual == null:
		return
	if m.pessoa == null or m.pessoa.ocupado():
		return
	if m.pessoa.global_position.distance_to(m.carro.global_position) > 30.0:
		m.toast("TRAZ O CARRO PRA OFICINA PRA PINTAR", 2.2)
		return
	ativo = true
	_cobrou = false
	camada = m.visual.camada_tinta()
	camada.mudou = false
	var de: Vector3 = m.pessoa.global_position - m.carro.global_position
	m.ape_yaw = atan2(de.x, de.z)       # começa de costas pra fora, olhando pro carro
	pitch = -0.12
	_cam = m.cam.global_position
	m.pessoa.mirando = true
	m.pessoa.mira_yaw = m.ape_yaw + PI
	_pegar_pistola()
	_colisao(true)
	_carregar_cores()
	_montar_tela()
	hud.visible = true
	m.pe_botoes.visible = false
	m.stick.visible = false
	m.partes_box.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_medir = false
	_preparar_amostras.call_deferred()
	m.toast("PINTURA NA MÃO · botão esquerdo pinta · C cores · ESC sai", 3.0)


func fechar() -> void:
	if not ativo:
		return
	ativo = false
	_soltar_spray(false)
	m.pessoa.mirando = false
	m.pessoa.agachado = false
	m.pessoa.segurar("")
	_colisao(false)
	if hud:
		hud.visible = false
	if painel_cor:
		painel_cor.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_terminar()
	m._estilo_ar()


## terminou: carro todo de uma cor só vira a cor do carro; senão guarda a tinta como ficou
func _terminar() -> void:
	if camada == null:
		return
	camada.enviar()
	_medir_cobertura()
	var unica := _cor_unica()
	if cobertura >= 0.96 and escorrido < 0.02 and unica.a > 0.0:
		var hexa := "#" + unica.to_html(false)
		m.visual.camada = camada   # (ainda é a mesma; o atualizar abaixo descarta ela porque a cor mudou)
		Dados.mudar("cores_pecas", {})
		Dados.mudar("cor", hexa)
		m.cfg = Dados.cfg()
		m.visual.atualizar(m.cfg)
		m.toast("PINTURA COMPLETA! Cobertura %d%%" % roundi(cobertura * 100.0), 2.6)
	elif camada.vazia():
		m.visual.descartar_camada()
	elif camada.mudou:
		camada.salvar(str(m.visual.d["id"]))
		m.toast("Tinta guardada · cobertura %d%% · falha %d%% · escorrido %d%%" % [roundi(cobertura * 100.0), roundi(fina * 100.0), roundi(escorrido * 100.0)], 3.0)
	camada = null


## cor média se a lataria toda está de uma cor só (alfa 0 = não)
func _cor_unica() -> Color:
	var soma := Vector3.ZERO
	var cores: Array[Color] = []
	for p in _amostras:
		var l := camada.ler(p)
		if float(l[0]) >= 0.6:
			var c: Color = l[1]
			cores.append(c)
			soma += Vector3(c.r, c.g, c.b)
	if cores.is_empty():
		return Color(0, 0, 0, 0)
	var med := soma / cores.size()
	for c in cores:
		if Vector3(c.r, c.g, c.b).distance_to(med) > 0.08:
			return Color(0, 0, 0, 0)
	return Color(med.x, med.y, med.z, 1.0)


# ---------------------------------------------------------------- colisão fina da lataria (só enquanto pinta)
static var _formas := {}   # malha -> ConcavePolygonShape3D (calcular de novo é lento em carro pesado)

func _colisao(sim: bool) -> void:
	for b in _corpos:
		if is_instance_valid(b):
			b.queue_free()
	_corpos.clear()
	if not sim:
		return
	for mm in m.visual.malhas_pintadas():
		if mm.mesh == null:
			continue
		var forma: Shape3D = _formas.get(mm.mesh)
		if forma == null:
			forma = mm.mesh.create_trimesh_shape()
			# modelo espelhado (escala negativa) ou com as faces viradas: sem isso o raio atravessa a lataria
			(forma as ConcavePolygonShape3D).backface_collision = true
			_formas[mm.mesh] = forma
		var b := StaticBody3D.new()
		b.collision_layer = COLISAO
		b.collision_mask = 0
		b.set_meta("malha", mm)
		var cs := CollisionShape3D.new()
		cs.shape = forma
		b.add_child(cs)
		mm.add_child(b)
		_corpos.append(b)


## pontos da lataria vistos de fora (raios de fora pra dentro): é com eles que mede a cobertura
func _preparar_amostras() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not ativo:
		return
	_amostras = PackedVector3Array()
	var cx: AABB = m.visual.caixa_lataria()
	var corpo: Node3D = m.visual.corpo
	var esp := get_viewport().get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = COLISAO
	_rng.seed = 7
	var tent := 0
	while _amostras.size() < AMOSTRAS and tent < AMOSTRAS * 4:
		tent += 1
		# de um ponto em volta do carro (nunca de baixo) até um ponto lá dentro
		var de_loc := cx.get_center() + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.1, 1), _rng.randf_range(-1, 1)).normalized() * cx.size.length()
		var ate_loc := cx.get_center() + (Vector3(_rng.randf(), _rng.randf(), _rng.randf()) - Vector3(0.5, 0.5, 0.5)) * cx.size * 0.6
		q.from = corpo.global_transform * de_loc
		q.to = corpo.global_transform * ate_loc
		var hit: Dictionary = esp.intersect_ray(q)
		if hit.is_empty():
			continue
		var b := hit["collider"] as Node
		if b == null or not b.has_meta("malha"):
			continue
		_amostras.append(m.visual.ponto_no_carro(b.get_meta("malha"), hit["position"]))
	_medir = true
	_medir_cobertura()


func _medir_cobertura() -> void:
	if camada == null or _amostras.is_empty():
		return
	var ok := 0
	var fin := 0
	var esc := 0
	for p in _amostras:
		var e := float(camada.ler(p)[0])
		if e > 1.4:
			esc += 1
		if e >= 0.75:
			ok += 1
		elif e > 0.08:
			fin += 1
	var t := float(_amostras.size())
	cobertura = ok / t
	fina = fin / t
	escorrido = esc / t


# ---------------------------------------------------------------- todo quadro
func _process(dt: float) -> void:
	if not ativo:
		return
	if m.carro == null or not m.pe:
		fechar()
		return
	m.pessoa.mira_yaw = m.ape_yaw + PI
	_movimento()
	_mirar()
	var quer := (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or teste_spray) and not (painel_cor and painel_cor.visible)
	_soltar_spray(quer)
	if quer and _tem_alvo and _dist < ALCANCE:
		if not _cobrou and Dados.modo == "historia" and m.historia:
			if not m.historia.anotar_pintura(""):
				_soltar_spray(false)
				return
			_cobrou = true
		_pintar(dt)
	_t_tex += dt
	if _t_tex > 1.0 / 15.0:
		_t_tex = 0.0
		camada.enviar()
	_t_cob += dt
	if _t_cob > 0.4 and _medir:
		_t_cob = 0.0
		_medir_cobertura()
	_atualizar_tela()
	if _limpar_conf > 0.0:
		_limpar_conf -= dt


## andar com WASD: pra frente = pra onde a câmera olha (o boneco continua virado pra mira)
func _movimento() -> void:
	pass   # o main.gd (_a_pe) já anda pela câmera (ape_yaw); aqui só travamos a corrida (Pessoa.mirando)


## câmera por cima do ombro direito + mira no meio da tela
func camera(dt: float) -> bool:
	if not ativo:
		return false
	var yaw: float = m.ape_yaw
	var dir := Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
	var plano := Vector3(-sin(yaw), 0, -cos(yaw))
	var direita := plano.cross(Vector3.UP).normalized()
	var ombro: Vector3 = m.pessoa.lisa() + Vector3.UP * ((OMBRO_AGACHADO if m.pessoa.agachado else OMBRO_EM_PE) + 0.1) + direita * 0.42
	# olhando pra baixo a câmera quase não sobe (senão vira vista de cima e fica difícil mirar na porta)
	var alvo := ombro - Vector3(dir.x, dir.y * 0.35, dir.z) * 1.1 + Vector3.UP * 0.05
	var q := PhysicsRayQueryParameters3D.create(ombro, alvo)
	q.exclude = [m.pessoa.get_rid(), m.carro.get_rid()]
	var hit: Dictionary = m.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		alvo = ombro + (Vector3(hit["position"]) - ombro) * 0.85
	_cam = _cam.lerp(alvo, 1.0 - exp(-dt * 14.0))
	m.cam_pos = _cam
	m.cam.global_position = _cam
	m.cam.look_at(_cam + dir, Vector3.UP)
	return true


func _bico() -> Node3D:
	var f: Node3D = m.pessoa._ferr
	if f == null:
		return null
	var p := f.find_child("particulas", true, false) as Node3D
	return p.get_parent() as Node3D if p else null


func _mirar() -> void:
	var cam: Camera3D = m.cam
	var centro := get_viewport().get_visible_rect().size / 2.0
	var de := cam.project_ray_origin(centro)
	var dir := cam.project_ray_normal(centro)
	var q := PhysicsRayQueryParameters3D.create(de, de + dir * 6.0)
	q.collision_mask = COLISAO
	var hit: Dictionary = m.get_world_3d().direct_space_state.intersect_ray(q)
	_tem_alvo = not hit.is_empty()
	_alvo = hit["position"] if _tem_alvo else de + dir * 3.0
	# o bico fica entre o ombro (da mão da pistola) e o ponto mirado, com o braço esticado até onde alcança
	var ombro := _ombro()
	var ate := _alvo - ombro
	_dist = maxf(ate.length() - BRACO, 0.05) if _tem_alvo else 99.0
	_ponta = _alvo - ate.normalized() * minf(_dist, ate.length()) if _tem_alvo else ombro + dir * BRACO
	# a névoa em leque sai do bico na direção da mira (partículas: X = jato, Z = comprimento do leque)
	if _jato:
		var eixos := _eixos(_ponta)
		var ax: Vector3 = eixos[0]
		var longo: Vector3 = eixos[1]
		_jato.global_transform = Transform3D(Basis(ax, longo.cross(ax).normalized(), longo), _ponta)


## ombro do braço da pistola (mão esquerda)
func _ombro() -> Vector3:
	var yaw: float = m.ape_yaw
	var plano := Vector3(-sin(yaw), 0, -cos(yaw))
	var direita := plano.cross(Vector3.UP).normalized()
	return m.pessoa.lisa() + Vector3.UP * (OMBRO_AGACHADO if m.pessoa.agachado else OMBRO_EM_PE) - direita * 0.18


## [direção do jato, comprimento do leque, espessura do leque]
func _eixos(ponta: Vector3) -> Array:
	var ax := (_alvo - ponta).normalized()
	var lado := ax.cross(Vector3.UP)
	if lado.length() < 0.05:
		lado = ax.cross(Vector3.RIGHT)
	lado = lado.normalized()
	var cima := lado.cross(ax).normalized()
	return [ax, cima, lado] if leque_em_pe else [ax, lado, cima]


## as gotas: RAIOS raios num cone a partir do bico; cada um que bate deixa tinta em volta do ponto
func _pintar(dt: float) -> void:
	var ponta := _ponta
	var eixos := _eixos(ponta)
	var eixo: Vector3 = eixos[0]
	var longo: Vector3 = eixos[1]
	var curto: Vector3 = eixos[2]
	var esp: PhysicsDirectSpaceState3D = m.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = COLISAO
	for k in RAIOS:
		# soma de dois sorteios = mais gota no meio do leque, menos nas pontas (borda "esfumada")
		var a := (_rng.randf() + _rng.randf() - 1.0) * LEQUE_LONGO
		var c := (_rng.randf() + _rng.randf() - 1.0) * LEQUE_CURTO
		var d := (eixo + longo * a + curto * c).normalized()
		q.from = ponta
		q.to = ponta + d * ALCANCE
		var hit: Dictionary = esp.intersect_ray(q)
		if hit.is_empty():
			continue
		var corpo := hit["collider"] as Node
		if corpo == null or not corpo.has_meta("malha"):
			continue
		var dist := ponta.distance_to(hit["position"])
		# perto demais concentra (escorre fácil); longe espalha e afina
		var forca := clampf(pow(0.24 / maxf(dist, 0.05), 2.0), 0.08, 2.5)
		# bolinha de pelo menos ~2 células: a tinta fica numa "casca" grossa o bastante pra leitura suave do
		# shader não misturar com as células vazias de dentro/fora da lataria (senão fica manchado)
		var raio := maxf(0.065, 0.03 + dist * 0.12)
		camada.pintar(m.visual.ponto_no_carro(corpo.get_meta("malha"), hit["position"]), cor, TAXA * dt * forca, raio)


## pistola na mão + névoa em LEQUE (faixa achatada da cor da tinta) saindo do bico
func _pegar_pistola() -> void:
	m.pessoa.segurar("pistola", cor)
	if _jato == null:
		var suporte := Node3D.new()
		suporte.top_level = true
		add_child(suporte)
		_jato = Ferramenta._particulas(suporte, "tinta", cor)
	var p := _jato
	p.direction = Vector3(1, 0, 0)
	p.spread = 26.0
	p.flatness = 0.92            # leque achatado (plano do jato com o comprimento do leque)
	p.amount = 160
	p.lifetime = 0.32
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 3.0
	p.damping_min = 3.0
	p.damping_max = 5.0
	p.scale_amount_min = 0.35
	p.scale_amount_max = 1.2
	p.color = Color(cor.r, cor.g, cor.b, 0.3)
	var sm := p.mesh as SphereMesh
	if sm:
		sm.radius = 0.012
		sm.height = 0.024


func _soltar_spray(sim: bool) -> void:
	if sim == _spray:
		return
	_spray = sim
	var f: Node3D = m.pessoa._ferr if m.pessoa else null
	Ferramenta.soltar(f, sim)     # som do ar
	for pp in (f.find_children("particulas", "CPUParticles3D", true, false) if f else []):
		(pp as CPUParticles3D).emitting = false   # a névoa é a do leque (_jato), não a da ferramenta
	if _jato:
		_jato.emitting = sim


# ---------------------------------------------------------------- mouse e teclas
func _input(e: InputEvent) -> void:
	if not ativo:
		return
	var cores_abertas := painel_cor != null and painel_cor.visible
	if e is InputEventMouseMotion and not cores_abertas and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var r := (e as InputEventMouseMotion).relative
		m.ape_yaw = wrapf(m.ape_yaw - r.x * 0.0035, -PI, PI)
		pitch = clampf(pitch - r.y * 0.0035, -1.15, 0.9)
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo:
		match (e as InputEventKey).physical_keycode:
			KEY_C:
				_mostrar_cores(not cores_abertas)
				get_viewport().set_input_as_handled()
			KEY_CTRL:
				m.pessoa.agachado = not m.pessoa.agachado
				get_viewport().set_input_as_handled()
			KEY_R:
				leque_em_pe = not leque_em_pe
				m.toast("LEQUE " + ("EM PÉ: passe de lado" if leque_em_pe else "DEITADO: passe de cima pra baixo"), 1.6)
				get_viewport().set_input_as_handled()
			KEY_M:
				fechar()
				of.abrir_pintura()
				get_viewport().set_input_as_handled()
			KEY_ESCAPE:
				if cores_abertas:
					_mostrar_cores(false)
				else:
					fechar()
				get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- tela: mira, cobertura, painel de cores
func _montar_tela() -> void:
	if hud:
		return
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.hud.add_child(hud)
	mira = Panel.new()
	mira.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mira.size = Vector2(18, 18)
	mira.set_anchors_preset(Control.PRESET_CENTER)
	mira.position = -mira.size / 2.0
	hud.add_child(mira)
	mira_txt = Label.new()
	mira_txt.set_anchors_preset(Control.PRESET_CENTER)
	mira_txt.position = Vector2(-60, 16)
	mira_txt.size = Vector2(120, 24)
	mira_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mira_txt.add_theme_font_size_override("font_size", 16)
	mira_txt.add_theme_color_override("font_outline_color", Color.BLACK)
	mira_txt.add_theme_constant_override("outline_size", 5)
	hud.add_child(mira_txt)
	var caixa := PanelContainer.new()
	caixa.add_theme_stylebox_override("panel", _fundo())
	caixa.position = Vector2(24, 96)
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(caixa)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	caixa.add_child(vb)
	var tit := Label.new()
	tit.text = "PINTURA NA MÃO"
	tit.add_theme_font_size_override("font_size", 22)
	tit.add_theme_color_override("font_color", Oficina.AMARELO)
	vb.add_child(tit)
	barra_cob = ProgressBar.new()
	barra_cob.custom_minimum_size = Vector2(260, 18)
	barra_cob.max_value = 100
	barra_cob.show_percentage = false
	vb.add_child(barra_cob)
	info = Label.new()
	info.add_theme_font_size_override("font_size", 15)
	vb.add_child(info)
	var ajuda := Label.new()
	ajuda.text = "Mouse: mirar · Botão esquerdo: pintar\nR: leque em pé/deitado · Ctrl: agachar\nC: cores · WASD: andar · M: serviços · ESC: terminar"
	ajuda.add_theme_font_size_override("font_size", 13)
	ajuda.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	vb.add_child(ajuda)


func _fundo() -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.bg_color = Color(0.04, 0.04, 0.06, 0.82)
	e.border_color = Oficina.AMARELO
	e.set_border_width_all(2)
	e.set_corner_radius_all(12)
	e.content_margin_left = 14
	e.content_margin_right = 14
	e.content_margin_top = 10
	e.content_margin_bottom = 10
	return e


func _atualizar_tela() -> void:
	var cor_m := Color(1, 1, 1, 0.5)
	var txt := ""
	if _tem_alvo:
		if _dist < DIST_BOA.x:
			cor_m = Color(1, 0.3, 0.25)
			txt = "%d cm · PERTO DEMAIS" % roundi(_dist * 100.0)
		elif _dist <= DIST_BOA.y:
			cor_m = Color(0.3, 1, 0.4)
			txt = "%d cm" % roundi(_dist * 100.0)
		elif _dist < ALCANCE:
			cor_m = Color(1, 0.85, 0.25)
			txt = "%d cm · CHEGA MAIS PERTO" % roundi(_dist * 100.0)
		else:
			txt = "LONGE"
	var s := StyleBoxFlat.new()
	s.bg_color = Color(cor_m.r, cor_m.g, cor_m.b, 0.25)
	s.border_color = cor_m
	s.set_border_width_all(2)
	s.set_corner_radius_all(9)
	mira.add_theme_stylebox_override("panel", s)
	mira_txt.text = txt
	mira_txt.add_theme_color_override("font_color", cor_m)
	barra_cob.value = cobertura * 100.0
	info.text = ("Cobertura %d%%   Falha %d%%   Escorrido %d%%" % [roundi(cobertura * 100.0), roundi(fina * 100.0), roundi(escorrido * 100.0)]) if _medir else "Medindo a lataria..."


func _mostrar_cores(sim: bool) -> void:
	if painel_cor == null:
		_montar_cores()
	painel_cor.visible = sim
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if sim else Input.MOUSE_MODE_CAPTURED
	if sim:
		_sl[0].set_value_no_signal(cor.h)
		_sl[1].set_value_no_signal(cor.s)
		_sl[2].set_value_no_signal(cor.v)
		_mostrar_preview()


func _montar_cores() -> void:
	painel_cor = PanelContainer.new()
	painel_cor.add_theme_stylebox_override("panel", _fundo())
	painel_cor.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	painel_cor.position = Vector2(-430, -260)
	hud.add_child(painel_cor)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.custom_minimum_size = Vector2(380, 0)
	painel_cor.add_child(vb)
	var tit := Label.new()
	tit.text = "MISTURADOR DE TINTA"
	tit.add_theme_font_size_override("font_size", 22)
	tit.add_theme_color_override("font_color", Oficina.AMARELO)
	vb.add_child(tit)
	_preview = Panel.new()
	_preview.custom_minimum_size = Vector2(0, 54)
	vb.add_child(_preview)
	for nome in ["Cor (matiz)", "Saturação", "Claro / escuro"]:
		var l := Label.new()
		l.text = nome
		l.add_theme_font_size_override("font_size", 14)
		vb.add_child(l)
		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.001
		sl.custom_minimum_size = Vector2(0, 26)
		sl.value_changed.connect(func(_v): _do_misturador())
		vb.add_child(sl)
		_sl.append(sl)
	var lp := Label.new()
	lp.text = "Paleta"
	lp.add_theme_font_size_override("font_size", 14)
	vb.add_child(lp)
	var g := GridContainer.new()
	g.columns = 6
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	vb.add_child(g)
	for c in Dados.CORES:
		g.add_child(_botao_cor(Color(str(c[1])), str(c[0])))
	var ls := Label.new()
	ls.text = "Suas cores"
	ls.add_theme_font_size_override("font_size", 14)
	vb.add_child(ls)
	_grade_salvas = GridContainer.new()
	_grade_salvas.columns = 6
	_grade_salvas.add_theme_constant_override("h_separation", 6)
	vb.add_child(_grade_salvas)
	_encher_salvas()
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	vb.add_child(hb)
	var salvar := _botao("SALVAR COR")
	salvar.pressed.connect(_salvar_cor)
	hb.add_child(salvar)
	var limpar := _botao("LIMPAR TINTA")
	limpar.pressed.connect(_limpar)
	hb.add_child(limpar)
	var pronto := _botao("PINTAR")
	pronto.pressed.connect(_mostrar_cores.bind(false))
	vb.add_child(pronto)


func _botao(t: String) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 42)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 15)
	return b


func _botao_cor(c: Color, dica: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(52, 36)
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = dica
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(6)
	s.border_color = Color(1, 1, 1, 0.35)
	s.set_border_width_all(1)
	b.add_theme_stylebox_override("normal", s)
	b.add_theme_stylebox_override("hover", s)
	b.add_theme_stylebox_override("pressed", s)
	b.pressed.connect(func(): _usar_cor(c))
	return b


func _usar_cor(c: Color) -> void:
	cor = c
	_sl[0].set_value_no_signal(c.h)
	_sl[1].set_value_no_signal(c.s)
	_sl[2].set_value_no_signal(c.v)
	_mostrar_preview()


func _do_misturador() -> void:
	cor = Color.from_hsv(_sl[0].value, _sl[1].value, _sl[2].value)
	_mostrar_preview()


func _mostrar_preview() -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.set_corner_radius_all(8)
	_preview.add_theme_stylebox_override("panel", s)
	_pegar_pistola()   # a tinta na caneca muda de cor
	_spray = false


func _carregar_cores() -> void:
	_cores_salvas = []
	if FileAccess.file_exists(ARQ_CORES):
		var v = JSON.parse_string(FileAccess.get_file_as_string(ARQ_CORES))
		if v is Array:
			_cores_salvas = v


func _encher_salvas() -> void:
	for f in _grade_salvas.get_children():
		f.queue_free()
	for h in _cores_salvas:
		_grade_salvas.add_child(_botao_cor(Color(str(h)), str(h)))


func _salvar_cor() -> void:
	var h := "#" + cor.to_html(false)
	_cores_salvas.erase(h)
	_cores_salvas.push_front(h)
	_cores_salvas = _cores_salvas.slice(0, 12)
	var f := FileAccess.open(ARQ_CORES, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_cores_salvas))
	_encher_salvas()
	m.toast("COR SALVA", 1.0)


func _limpar() -> void:
	if _limpar_conf <= 0.0:
		_limpar_conf = 2.5
		m.toast("Aperta LIMPAR TINTA de novo pra tirar toda a tinta da pistola", 2.4)
		return
	_limpar_conf = 0.0
	camada.limpar()
	m.toast("TINTA TIRADA", 1.2)
