class_name PinturaMao
extends Node
## (18/12) SIMULADOR DE PINTURA — PISTOLA NA MÃO, em PRIMEIRA PESSOA.
## Na cabine, PINTAR abre primeiro o misturador (escolhe a cor) e depois põe a pistola na mão: você vê pelos olhos
## do pintor, com a pistola na tela. O mouse mira, o botão esquerdo pinta: a tinta sai em LEQUE (faixa achatada)
## e cobre onde bate (CamadaTinta). Longe ou rápido = tinta fina (falha). (23/12) Não escorre mais: só conta a
## COBERTURA, e a tinta sai com casca de laranja — fica lisa depois do POLIMENTO (politriz, ferramenta "politriz").
## A mira fica verde na distância certa. Z desfaz a última passada, R deita o leque, Q agacha, C cores, ESC sai.
## Ao sair: se o carro ficou todo coberto de uma cor só, vira a cor do carro; senão a tinta fica guardada.

const COLISAO := 1 << 19             # camada de física só da lataria fina (raios da pistola)
const DIST_BOA := Vector2(0.15, 0.32)  # m entre o bico e a lataria
const ALCANCE := 0.9                 # m: mais longe que isso a tinta não chega
const OLHO_EM_PE := 1.62
const OLHO_AGACHADO := 1.02
const PISTOLA_TELA := Vector3(0.21, -0.2, -0.52)   # onde a pistola fica na frente da câmera (direita, embaixo)
const BRACO := 0.68                  # m: o pintor estica o braço; distância do bico = olho até a lataria - isso
const RAIOS := 24                    # raios por quadro (gotas do leque). (18/12) era 8: espessura irregular = manchas
# LEQUE como numa pistola de verdade (HVLP): faixa achatada, ~22 cm de comprimento a 22 cm da lataria, mais carregada
# no meio e mais fraca nas pontas (as passadas se sobrepõem pela metade pra ficar igual). Calibrado (18/12):
# duas passadas sobrepostas a ~40 cm/s na distância certa = demão certa; parado 1 s = escorre; a 45 cm = falha.
const LEQUE_LONGO := 0.50            # tangente do meio-ângulo no comprimento do leque (~27°)
const LEQUE_CURTO := 0.07            # na espessura (~4°)
const TAXA := 2.2                    # (18/12) era 0.65: precisava de mais de 6 demãos pra cobrir
const AMOSTRAS := 1600               # pontos da lataria pra medir a cobertura
const DESFAZER_MAX := 20             # quantas passadas dá pra desfazer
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
const META := 0.94                   # (23/12) cobriu isso da lataria que dá pra ver: conta como 100%
const COBERTO := 0.5                 # demãos num ponto pra contar como pintado (é o que o shader mostra fechado)
var _falta := ""                     # em que parte do carro mais falta
var _marcas: MultiMeshInstance3D     # tecla T: pontinhos amarelos onde ainda falta
var _ver_falta := false
static var _amostras_de := {}        # id do carro -> pontos da lataria vistos de fora (medir de novo é lento)
var teste_spray := false             # (testes automáticos) pinta sem o mouse
var _corpos: Array[StaticBody3D] = []
var _amostras := PackedVector3Array()
var _medir := false
var _t_tex := 0.0
var _t_cob := 0.0
var _alvo := Vector3.ZERO
var _tem_alvo := false
var _dist := 99.0
var _spray := false
var _pintou_nesta := false           # a passada atual já jogou tinta (pra guardar o "antes" só uma vez)
var _cobrou := false
var _limpar_conf := 0.0
var _cores_salvas: Array = []
var _desfazer: Array[PackedByteArray] = []
var _ponta := Vector3.ZERO           # bico da pistola (no mundo)
var _arma: Node3D                    # a pistola na frente da câmera
var _bico: Node3D
var _jato: CPUParticles3D            # névoa de tinta em leque
var _som: AudioStreamPlayer3D
var _vol := 0.0
var _rng := RandomNumberGenerator.new()
# (20/12) braço do pintor (luva + manga) e escadinha pra alcançar teto e capô
var _dedos: Node3D                   # indicador e médio no gatilho
var _gat: Node3D                     # a pistola inteira (pra apertar o gatilho)
var _pulso: Node3D
var _manga: Node3D
var _aperto := 0.0                   # 0..1 do gatilho puxado
var _t_anim := 0.0
const OMBRO_TELA := Vector3(0.36, -0.52, 0.14)   # de onde vem o braço (fora da tela, embaixo à direita)
# (22/12) DEBRUÇAR: o olho e o corpo avançam NA LINHA DA MIRA até a ferramenta ficar na distância certa. Andar reto
# pra frente não servia: a mira escorregava junto pro outro lado do teto e a distância quase não mudava.
#  - pistola: só em parte deitada (teto, capô, tampa); na lateral quem acerta a distância é o jogador
#  - martelinho e lixa: em tudo, pra ferramenta encostar de verdade na lata
const AVANCO_MAX := 1.15             # m em cima de parte deitada
const AVANCO_LADO := 0.5             # m na lateral (martelinho e lixa)
const OLHO_PISTOLA := 0.92           # do olho à lataria: braço (0,68) + 24 cm do bico
const OLHO_FERRAMENTA := {"martelo": 0.6, "lixa": 0.64, "politriz": 0.7}
var _avanco := 0.0                   # m, suave
var _comp := 99.0                    # do olho (sem avançar) até a lataria
var _deitada := false
var _t_sem_alvo := 0.0
# (20/12) o braço é o DO PRÓPRIO BONECO (IK); a luva+manga acima só se o esqueleto não servir
var _ik: BracoIK
var _ik_nos: Array = []
var _alvo_mao: Node3D
# tela
var ferramenta := "pistola"          # "pistola" | "martelo" (tirar amassado) | "lixa" (lixadeira) | "politriz" (23/12)
var lixa_c: CamadaTinta              # grade do que já foi lixado (A = quanto); com a politriz, do que já foi polido
var lixado := 0.0                    # 0..1 da lataria (vista de fora) já lixada
var pedir_cor := true                # (23/12) abre o misturador só na primeira vez depois de pegar a pistola
var _t_ajuda := 0.0
var _giro_boina := 0.0
var _golpe := 0.0                    # martelinho: tempo do golpe (>0 = no meio da batida)
var _bateu := false
var _som_bate: AudioStreamPlayer3D
var _no_dente := -1                  # índice do amassado na mira (-1 = nenhum)
var _tit: Label
var _caixa_info: PanelContainer
var _ajuda: Label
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
func abrir(qual := "pistola") -> void:
	if ativo or m.carro == null or m.visual == null:
		return
	ferramenta = qual
	if m.pessoa == null or m.pessoa.ocupado():
		return
	if of.banco and of.banco.na_mao and not of.banco.colocar():
		of.banco.voltar_canto()
	if m.pessoa.global_position.distance_to(m.carro.global_position) > 30.0:
		m.toast("TRAZ O CARRO PRA OFICINA PRA PINTAR", 2.2)
		return
	if ferramenta == "politriz" and not of.pode_polir(true):
		return
	ativo = true
	_cobrou = false
	_desfazer.clear()
	if ferramenta != "wap":
		camada = m.visual.camada_tinta()
		camada.mudou = false
	else:
		camada = null
		jato = "espuma"
		_lavou = false
	lixa_c = m.visual.camada_lixa() if ferramenta == "lixa" else (m.visual.camada_polir() if ferramenta == "politriz" else null)
	if ferramenta == "politriz" and camada != null and camada.vazia():
		camada = null
		m.visual.descartar_camada()     # só olhando: não deixa uma grade vazia contando como tinta nova
	if lixa_c:
		lixa_c.mudou = false
	m.visual.mostrar_dentes(ferramenta == "martelo")
	var de: Vector3 = m.pessoa.global_position - m.carro.global_position
	m.ape_yaw = atan2(de.x, de.z)       # olhando pro carro
	pitch = -0.15
	m.pessoa.mirando = true
	m.pessoa.mira_yaw = m.ape_yaw + PI
	m.pessoa.segurar("")
	m.pessoa.corpo_visivel(false)       # primeira pessoa: o corpo some (a sombra fica)
	var t0 := Time.get_ticks_msec()
	_colisao(true, ferramenta == "wap")
	if OS.has_environment("DROPS_TESTE"):
		print("pintura: colisao em ", Time.get_ticks_msec() - t0, " ms")
	_carregar_cores()
	_montar_tela()
	_montar_pistola()
	hud.visible = true
	m.tela_trabalho(true)
	m.pe_botoes.visible = false
	m.stick.visible = false
	m.partes_box.visible = false
	_medir = false
	if ferramenta == "wap":
		_preparar_espuma.call_deferred()
	else:
		_preparar_amostras.call_deferred()
	_textos_ferramenta()
	_t_ajuda = 9.0                      # as teclas aparecem um pouco e somem (H mostra de novo)
	if ferramenta == "pistola":
		if pedir_cor and m.historia and m.historia.cor_do_pedido() != "":   # (23/12) já vem na cor que o cliente quer
			cor = Color(m.historia.cor_do_pedido())
			m.toast("Cor do pedido já no misturador", 2.4)
		_mostrar_cores(pedir_cor)           # primeiro escolhe a cor, depois pinta
		pedir_cor = false
	else:
		_prender_mira(true)


func fechar() -> void:
	if not ativo:
		return
	ativo = false
	_soltar_spray(false)
	if _som:
		_som.stop()
	m.pessoa.mirando = false
	m.pessoa.agachado = false
	m.pessoa.corpo_visivel(true)
	if "_em_1p" in m:
		m._em_1p = false                 # o main decide de novo se continua em primeira pessoa
	if "ape_pitch" in m:
		m.ape_pitch = pitch
	if _arma:
		_arma.queue_free()
		_arma = null
		_bico = null
	_manga = null
	_pulso = null
	_dedos = null
	_gat = null
	_tirar_ik()
	_avanco = 0.0
	_comp = 99.0
	if m.pessoa:
		m.pessoa.avanco = Vector3.ZERO
	_colisao(false)
	if hud:
		hud.visible = false
	_mostrar_falta(false)
	m.tela_trabalho(false)
	if painel_cor:
		painel_cor.visible = false
	_prender_mira(false)
	if _toque:
		_toque.soltar_tudo()
	m.visual.mostrar_dentes(false)
	if ferramenta != "pistola":
		_terminar_ferramenta()
		if camada and camada.vazia() and m.visual.camada == camada and not FileAccess.file_exists(CamadaTinta._arq(str(m.visual.d["id"]))):
			m.visual.descartar_camada()
		camada = null
		m._estilo_ar()
		return
	_terminar()
	m._estilo_ar()


## terminou: carro todo de uma cor só vira a cor do carro; senão guarda a tinta como ficou
func _terminar() -> void:
	if camada == null:
		return
	camada.enviar()
	_medir_cobertura()
	var unica := _cor_unica()
	if cobertura >= META and unica.a > 0.0:
		var hexa := _cor_certa(unica)
		m.visual.camada = camada   # (ainda é a mesma; o atualizar abaixo descarta ela porque a cor mudou)
		Dados.mudar("cores_pecas", {})
		of.pintura_nova()   # (19/12) carro todo pintado: a tinta velha, a ferrugem e a lixa somem
		Dados.mudar("cor", hexa)
		var polir_depois: bool = of.tinta_fresca()
		m.cfg = Dados.cfg()
		m.visual.atualizar(m.cfg)
		m.toast("PINTURA COMPLETA! Pra ficar lisa, leva pro quadrado do POLIMENTO" if polir_depois else "PINTURA COMPLETA, LISINHA! Nem precisa polir", 4.0)
		Dados.ganhar_xp(60, "pintou na mão")
	elif camada.vazia():
		m.visual.descartar_camada()
	elif camada.mudou:
		camada.salvar(str(m.visual.d["id"]))
		of.tinta_fresca(false)
		if cobertura >= META:
			m.toast("Carro todo coberto, em mais de uma cor. Tinta guardada.", 3.0)
		else:
			m.toast("Tinta guardada · cobertura %d%%%s" % [roundi(_pct(cobertura)), "" if _falta == "" else " · falta " + _falta], 3.0)
	camada = null


## cor média se a lataria toda está de uma cor só (alfa 0 = não)
## (23/12) a grade guarda a cor arredondada (saía #b4121b no lugar de #b5121b e o serviço do cliente não fechava):
## usa a cor certinha da pistola ou a que o cliente pediu, se for praticamente a mesma
func _cor_certa(c: Color) -> String:
	var opcoes: Array = [cor]
	if m.historia and m.historia.cor_do_pedido() != "":
		opcoes.push_front(Color(m.historia.cor_do_pedido()))
	for o in opcoes:
		if Vector3(o.r, o.g, o.b).distance_to(Vector3(c.r, c.g, c.b)) < 0.1:
			return "#" + (o as Color).to_html(false)
	return "#" + c.to_html(false)


func _pct(v: float) -> float:
	return minf(100.0, v / META * 100.0)


func _cor_unica() -> Color:
	var soma := Vector3.ZERO
	var cores: Array[Color] = []
	for p in _amostras:
		var l := camada.ler(p)
		if float(l[0]) >= COBERTO:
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

## 'inteiro' = com vidro, plástico e rodas (a WAP molha tudo, não só a lataria)
func _colisao(sim: bool, inteiro := false) -> void:
	for b in _corpos:
		if is_instance_valid(b):
			b.queue_free()
	_corpos.clear()
	if not sim:
		return
	var alvos: Array[MeshInstance3D] = m.visual.malhas_pintadas()
	if inteiro:
		alvos = Espuma.malhas(m.visual, m.rodas_vis if "rodas_vis" in m else [])
	for mm in alvos:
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


## pontos da lataria vistos de fora (raios de fora pra dentro): é com eles que mede a cobertura.
## (23/12) antes o raio entrava pelo vidro e pela caixa de roda e contava lataria de DENTRO, onde a pistola não chega:
## o carro inteiro pintado dava 80%. Agora só vale ponto que aparece de fora, sem vidro, plástico ou roda na frente,
## e que não olha pro chão. Fica guardado por carro.
func _preparar_amostras() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not ativo:
		return
	_amostras = PackedVector3Array()
	var chave := str(m.visual.d["id"]) + str(m.visual.c.get("sem_pecas", []))
	if _amostras_de.has(chave):
		_amostras = _amostras_de[chave]
		_medir = true
		_medir_agora()
		return
	var visual: CarroVisual = m.visual
	var cx: AABB = m.visual.caixa_lataria()
	var corpo: Node3D = m.visual.corpo
	var esp := get_viewport().get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = COLISAO
	_rng.seed = 7
	var tent := 0
	var t0 := Time.get_ticks_msec()
	var t_ini := t0
	while _amostras.size() < AMOSTRAS and tent < AMOSTRAS * 6:
		tent += 1
		if Time.get_ticks_msec() - t0 > 6:      # aos poucos, pra não dar tranco ao pegar a ferramenta
			await get_tree().process_frame
			if not ativo or m.visual != visual:
				visual.soltar_malhas()
				return
			t0 = Time.get_ticks_msec()
		# do OLHO de quem pinta: em pé ou agachado em volta do carro, ou em cima do banco, mirando num ponto dele
		var no_banco := tent % 3 == 0
		var chao := -visual.base_y
		var fora := _rng.randf_range(0.45, 1.0)
		var de_loc := Vector3(0, chao + (OLHO_EM_PE + 0.45 if no_banco else _rng.randf_range(OLHO_AGACHADO, OLHO_EM_PE)), 0)
		if _rng.randf() < cx.size.z / (cx.size.z + cx.size.x):          # num dos lados
			de_loc.x = cx.get_center().x + (cx.size.x * 0.5 + fora) * (1.0 if _rng.randf() < 0.5 else -1.0)
			de_loc.z = _rng.randf_range(cx.position.z, cx.end.z)
		else:                                                             # na frente ou atrás
			de_loc.x = _rng.randf_range(cx.position.x, cx.end.x)
			de_loc.z = cx.get_center().z + (cx.size.z * 0.5 + fora) * (1.0 if _rng.randf() < 0.5 else -1.0)
		var ate_loc := Vector3(clampf(de_loc.x, cx.position.x, cx.end.x), cx.position.y + _rng.randf() * cx.size.y * 0.8, clampf(de_loc.z, cx.position.z, cx.end.z))
		ate_loc += Vector3(_rng.randf_range(-0.7, 0.7), 0, _rng.randf_range(-0.7, 0.7))
		if no_banco:                                                      # teto e capô, até o meio do carro
			ate_loc = Vector3(_rng.randf_range(cx.position.x, cx.end.x), cx.position.y + cx.size.y * 0.55, clampf(de_loc.z + _rng.randf_range(-0.9, 0.9), cx.position.z, cx.end.z))
		ate_loc = de_loc + (ate_loc - de_loc).normalized() * 3.0
		q.from = corpo.global_transform * de_loc
		q.to = corpo.global_transform * ate_loc
		var hit: Dictionary = esp.intersect_ray(q)
		if hit.is_empty():
			continue
		var b := hit["collider"] as Node
		if b == null or not b.has_meta("malha"):
			continue
		if (corpo.global_basis.inverse() * (hit["normal"] as Vector3)).normalized().y * signf((hit["normal"] as Vector3).dot(q.from - q.to)) < -0.35:
			continue                             # olhando pro chão: ninguém pinta por baixo
		var ate_olho: float = q.from.distance_to(hit["position"])
		if ate_olho > (BRACO + 0.8 + (AVANCO_MAX if no_banco else 0.0)):
			continue                             # longe demais do braço
		var pc: Vector3 = m.visual.ponto_no_carro(b.get_meta("malha"), hit["position"])
		if not visual.aparece(pc, (de_loc - pc).normalized()):
			continue
		_amostras.append(pc)
	visual.soltar_malhas()
	if OS.has_environment("DROPS_TESTE"):
		print("pintura: ", _amostras.size(), " pontos medidos em ", tent, " tentativas, ", Time.get_ticks_msec() - t_ini, " ms")
	_amostras_de[chave] = _amostras
	_medir = true
	_medir_agora()


func _medir_agora() -> void:
	if ferramenta in ["lixa", "politriz"]:
		_medir_lixa()
	elif ferramenta == "pistola":
		_medir_cobertura()


func _medir_cobertura() -> void:
	if camada == null or _amostras.is_empty():
		return
	var ok := 0
	var fin := 0
	var faltam: Array[Vector3] = []
	for p in _amostras:
		var e := float(camada.ler(p)[0])
		if e >= COBERTO:
			ok += 1
		else:
			faltam.append(p)
			if e > 0.08:
				fin += 1
	var t := float(_amostras.size())
	cobertura = ok / t
	fina = fin / t
	_achar_falta(faltam)


## em que parte do carro mais falta (e os pontinhos da tecla T)
func _achar_falta(faltam: Array[Vector3]) -> void:
	_falta = ""
	var conta := {}
	for p in faltam:
		var l: String = m.visual.lugar(p)
		conta[l] = int(conta.get(l, 0)) + 1
		if int(conta[l]) > int(conta.get(_falta, 0)):
			_falta = l
	if not _ver_falta or _marcas == null:
		return
	var n := mini(faltam.size(), _marcas.multimesh.instance_count)
	for i in n:
		_marcas.multimesh.set_instance_transform(i, Transform3D(Basis(), faltam[i]))
	_marcas.multimesh.visible_instance_count = n


## (23/12) tecla T: mostra em cima do carro onde ainda falta (pintar, lixar ou polir)
func _mostrar_falta(sim: bool) -> void:
	_ver_falta = sim
	if not sim:
		if _marcas and is_instance_valid(_marcas):
			_marcas.queue_free()
		_marcas = null
		return
	_marcas = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var e := SphereMesh.new()
	e.radius = 0.011
	e.height = 0.022
	e.radial_segments = 8
	e.rings = 4
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = Oficina.AMARELO
	e.material = mt
	mm.mesh = e
	mm.instance_count = AMOSTRAS
	mm.visible_instance_count = 0
	_marcas.multimesh = mm
	_marcas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visual.corpo.add_child(_marcas)
	_medir_agora()


# ---------------------------------------------------------------- todo quadro
func _process(dt: float) -> void:
	if not ativo:
		return
	if m.carro == null or not m.pe:
		fechar()
		return
	m.pessoa.mira_yaw = m.ape_yaw + PI
	_t_ajuda = maxf(_t_ajuda - dt, 0.0)
	if _ajuda and _ajuda.visible != (_t_ajuda > 0.0):
		_ajuda.visible = _t_ajuda > 0.0
		_caixa_info.reset_size()
	_mirar()
	_animar_braco(dt)
	if ferramenta == "wap":
		_processar_wap(dt)
		return
	if ferramenta != "pistola":
		_processar_ferramenta(dt)
		return
	var cores_abertas := painel_cor != null and painel_cor.visible
	var quer := (_apertando() or teste_spray) and not cores_abertas
	_soltar_spray(quer)
	if quer and _tem_alvo and _dist < ALCANCE:
		if not _cobrou and Dados.modo == "historia" and m.historia:
			if not m.historia.anotar_pintura(""):
				_soltar_spray(false)
				return
			_cobrou = true
		if not _pintou_nesta:
			_pintou_nesta = true
			_guardar_desfazer()
			if bool(m.visual.c.get("polido", false)):   # tinta nova em cima de carro polido: perde o polimento
				m.visual.c["polido"] = false
				m.visual._usar_reforma()
		_pintar(dt)
	_som_ar(dt)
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


func _dir() -> Vector3:
	var yaw: float = m.ape_yaw
	return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))


## câmera nos olhos do pintor (em pé ou agachado), sem atraso: a mira responde na hora
func camera(_dt: float) -> bool:
	if not ativo:
		return false
	var olho: Vector3 = m.pessoa.lisa() + Vector3.UP * ((OLHO_AGACHADO if m.pessoa.agachado else OLHO_EM_PE)
		+ m.pessoa._degrau_y)            # subindo no banco: o olho sobe suave, sem tranco
	var plano := Vector3(-sin(m.ape_yaw), 0, -cos(m.ape_yaw))
	olho += plano * 0.1
	_avanco = lerpf(_avanco, _avanco_quer(), 1.0 - exp(-_dt * 7.0))
	var av := _dir() * _avanco
	olho += av
	m.pessoa.avanco = av                 # o corpo vai junto: ombro e mão continuam no lugar certo da tela
	m.cam_pos = olho
	m.cam.global_position = olho
	m.cam.look_at(olho + _dir(), Vector3.UP)
	return true


## quanto avançar na linha da mira pra ferramenta ficar na distância certa (0 = fica reto)
func _avanco_quer() -> float:
	if ferramenta == "wap":
		return 0.0                       # a água alcança de longe: não precisa debruçar
	if _comp > 50.0:
		return _avanco if _t_sem_alvo < 0.4 else 0.0   # passou por um vidro: não volta na hora
	var quer: float = _comp - (OLHO_PISTOLA if ferramenta == "pistola" else float(OLHO_FERRAMENTA[ferramenta]))
	var teto := AVANCO_MAX if _deitada else (0.0 if ferramenta == "pistola" else AVANCO_LADO)
	if quer > teto + 0.45:
		return 0.0                       # longe demais: tem que andar até lá
	return clampf(quer, 0.0, teto)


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
	# o braço leva a pistola na direção da mira até onde alcança: o bico fica entre o olho e a lataria
	var ate := _alvo - de
	_dist = maxf(ate.length() - BRACO, 0.05) if _tem_alvo else 99.0
	_ponta = (_alvo - ate.normalized() * minf(_dist, ate.length())) if _tem_alvo else de + dir * BRACO
	_comp = ate.length() + _avanco if _tem_alvo else 99.0
	_t_sem_alvo = 0.0 if _tem_alvo else _t_sem_alvo + get_process_delta_time()
	_deitada = _tem_alvo and absf((hit["normal"] as Vector3).y) > 0.55 and _alvo.y < de.y
	# a pistola aponta pro ponto mirado; a névoa em leque sai do bico (partículas: X = jato, Z = comprimento)
	if _arma:
		var alvo_arma := _alvo if _tem_alvo else de + dir * 2.0
		var y := (alvo_arma - _arma.global_position).normalized()
		var ref: Vector3 = cam.global_basis.y
		var x := y.cross(ref).normalized()
		var giro := _arma.global_basis.orthonormalized().slerp(Basis(x, y, x.cross(y)).orthonormalized(), 0.5)
		_arma.global_basis = giro.scaled(Vector3.ONE * 0.75)   # (global_basis sem escala zeraria o tamanho)
	if _jato:
		var eixos := _eixos(_ponta)
		var ax: Vector3 = eixos[0]
		var longo: Vector3 = eixos[1]
		_jato.global_transform = Transform3D(Basis(ax, longo.cross(ax).normalized(), longo), _ponta)


## (20/12) braço vivo: respira parado, balança andando, treme um pouco com o ar saindo,
## os dois dedos puxam o gatilho quando pinta e a manga liga o pulso ao ombro (fora da tela)
func _animar_braco(dt: float) -> void:
	if _arma == null:
		return
	_t_anim += dt
	_aperto = move_toward(_aperto, 1.0 if _spray else 0.0, dt * 9.0)
	if _gat:
		PistolaHVLP.apertar(_gat, _aperto)
	if _dedos:
		_dedos.rotation.x = -0.24 * _aperto
	var vel := Vector2(m.pessoa.velocity.x, m.pessoa.velocity.z).length() if m.pessoa else 0.0
	var anda := clampf(vel / 1.2, 0.0, 1.0)
	var passo := sin(_t_anim * 8.5) * 0.007 * anda
	var resp := sin(_t_anim * 1.7) * 0.0025 * (1.0 - anda)
	var treme := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), 0) * 0.0009 * _aperto
	var base := PISTOLA_TELA if ferramenta == "pistola" else PISTOLA_TELA + Vector3(0.0, 0.03, 0.04)
	_arma.position = base + Vector3(passo * 0.6, resp + absf(passo), 0.01 * _aperto) + treme
	_ao_alcance()
	if _manga and _pulso:
		var cam: Camera3D = m.cam
		var w := _pulso.global_position
		var s := cam.to_global(OMBRO_TELA)
		var y := (w - s).normalized()
		var x := y.cross(cam.global_basis.y).normalized()
		if x.length() < 0.1:
			x = cam.global_basis.x
		_manga.global_transform = Transform3D(Basis(x, y, x.cross(y)).orthonormalized().scaled(Vector3.ONE * 0.75), w)


## o braço do boneco tem tamanho certo: se a ferramenta ficou longe do ombro, ela vem pra perto (a mão nunca solta)
func _ao_alcance() -> void:
	if _ik == null or _alvo_mao == null:
		return
	var d := _alvo_mao.global_position - _ik.ombro_global()
	var max_d := _ik.alcance * 0.95
	if d.length() > max_d:
		_arma.global_position -= d.normalized() * (d.length() - max_d)


## como a mão pega em cada ferramenta: +Y = pra onde vão os dedos, +Z = lado do indicador, palma = −X
const PEGADA := {
	"pistola": Transform3D(Basis(), Vector3(-0.02, -0.045, -0.035)),   # pulso atrás e um pouco abaixo do cabo
	# cabo em pé dentro da mão fechada, polegar pra cima
	"martelo": Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(0.024, 0.0, 0.092)),
	# palma empurrando o punho de trás contra a lata, dedos por cima
	"lixa": Transform3D(Basis(Vector3(0, -0.8, 0.6), Vector3(0, 0.6, 0.8), Vector3(-1, 0, 0)), Vector3(0.0, -0.075, -0.05)),
	# (29/12) politriz nova: a mão fecha em volta da borracha do motor, que fica em pé embaixo do cabeçote
	"politriz": Transform3D(Basis(), Vector3(0.0, -0.045, -0.225)),
	"wap": Transform3D(Basis(), Vector3(-0.02, -0.045, -0.035)),      # punho igual ao da pistola
}

## põe o braço direito do boneco segurando o punho (IK) e o esquerdo descansando do lado. false = esqueleto não serve
func _braco_do_boneco(punho: Node3D) -> bool:
	var mod: Node3D = m.pessoa.modelo if m.pessoa else null
	if mod == null:
		return false
	_alvo_mao = Node3D.new()
	_alvo_mao.name = "alvo_pulso"
	punho.add_child(_alvo_mao)
	_alvo_mao.transform = PEGADA[ferramenta]
	var extras: Array[Node3D] = []
	for p in [Vector3(0.6, -0.8, 0.1), Vector3(-0.3, -0.95, 0.12), Vector3(-0.6, -0.5, 0.4)]:
		var n := Node3D.new()   # polo do cotovelo direito, mão esquerda e polo do cotovelo esquerdo (na câmera)
		m.cam.add_child(n)
		n.position = p
		extras.append(n)
	_ik_nos = BracoIK.montar(mod, _alvo_mao, extras[0], extras[1], extras[2])
	if _ik_nos.is_empty():
		for n in extras:
			n.queue_free()
		_alvo_mao.queue_free()
		_alvo_mao = null
		return false
	_ik_nos.append_array(extras)
	for n in _ik_nos:
		if n is BracoIK:
			_ik = n
	m.pessoa.corpo_visivel(true)   # o corpo aparece (a cabeça some só pra câmera)
	return true


func _tirar_ik() -> void:
	for n in _ik_nos:
		if is_instance_valid(n):
			n.queue_free()
	_ik_nos.clear()
	if _ik and is_instance_valid(_ik) and _ik._cabeca >= 0 and _ik.get_skeleton():
		var sk := _ik.get_skeleton()
		sk.set_bone_pose_scale(_ik._cabeca, sk.get_bone_rest(_ik._cabeca).basis.get_scale())
	_ik = null
	_alvo_mao = null
	# a cabeça escalada pelo modificador volta sozinha no próximo quadro (a animação reescreve a pose)


## [direção do jato, comprimento do leque, espessura do leque]
func _eixos(ponta: Vector3) -> Array:
	var ax := (_alvo - ponta).normalized()
	var lado := ax.cross(Vector3.UP)
	if lado.length() < 0.05:
		lado = ax.cross(Vector3.RIGHT)
	lado = lado.normalized()
	var cima := lado.cross(ax).normalized()
	return [ax, cima, lado] if leque_em_pe else [ax, lado, cima]


## as gotas: RAIOS raios em leque a partir do bico; cada um que bate deixa tinta em volta do ponto
func _pintar(dt: float) -> void:
	borrifar(m.get_world_3d().direct_space_state, m.visual, camada, _ponta, _eixos(_ponta), dt, cor, _rng)


## uma "rajada" de gotas do leque (o mesmo usado pelo teste de pintura sem o jogo: testes/teste_carro_fotos)
static func borrifar(esp: PhysicsDirectSpaceState3D, visual: CarroVisual, camada: CamadaTinta, ponta: Vector3, eixos: Array,
		dt: float, cor: Color, _rng: RandomNumberGenerator, mask := COLISAO) -> void:
	var eixo: Vector3 = eixos[0]
	var longo: Vector3 = eixos[1]
	var curto: Vector3 = eixos[2]
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = mask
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
		var raio := maxf(0.08, 0.035 + dist * 0.16)
		camada.pintar(visual.ponto_no_carro(corpo.get_meta("malha"), hit["position"]), cor, TAXA * dt * forca * 8.0 / RAIOS, raio)


# ---------------------------------------------------------------- pistola, névoa e som
## pistola de pintura na frente da câmera (como em jogo de primeira pessoa) + névoa em leque + som do ar
func _montar_pistola() -> void:
	_tirar_ik()
	if ferramenta == "wap":
		_montar_wap()
		return
	if ferramenta != "pistola":
		_montar_ferramenta()
		return
	if _arma:
		_arma.queue_free()
	_arma = Node3D.new()
	_arma.name = "pistola_tela"
	m.cam.add_child(_arma)
	_arma.position = PISTOLA_TELA
	_arma.scale = Vector3.ONE * 0.75
	var f := Ferramenta.criar("pistola", cor, false)
	_arma.add_child(f)
	f.position = Vector3.ZERO
	var pt := f.find_child("particulas", true, false) as CPUParticles3D
	if pt:
		_bico = pt.get_parent() as Node3D
		pt.emitting = false
		pt.queue_free()
	# (20/12) a mão do boneco no punho (IK); se não der, a mão de luva e o antebraço com a manga do moletom
	var ph := f.find_child("pistola_hvlp", true, false) as Node3D
	if ph:
		var pn := ph.find_child("punho", true, false) as Node3D
		_gat = ph
		if pn and _braco_do_boneco(pn):
			pass
		elif pn:
			var r := BracoPintor.mao(pn)
			_dedos = r[0]
			_pulso = r[1]
			_manga = BracoPintor.antebraco()
			_manga.top_level = true
			_arma.add_child(_manga)
	for mi in _arma.find_children("*", "GeometryInstance3D", true, false):
		(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _jato == null:
		var suporte := Node3D.new()
		suporte.top_level = true
		add_child(suporte)
		_jato = _nevoa(suporte)
	_cor_da_nevoa()
	if _som == null:
		_som = AudioStreamPlayer3D.new()
		_som.bus = &"Efeitos"
		_som.unit_size = 4.0
		_som.volume_db = -60.0
		add_child(_som)
	if _som.stream == null or _som.stream.get_meta("lixadeira", false):
		_som.stream = _som_limpo()


## névoa: muitas partículas pequenas e suaves (quadradinhos com degradê redondo), rápidas no bico e freando,
## crescendo e sumindo — de perto parece a nuvem fina de uma pistola HVLP, em leque achatado
func _nevoa(pai: Node3D) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.local_coords = false
	p.emitting = false
	p.amount = 420
	p.lifetime = 0.3
	p.explosiveness = 0.0
	p.randomness = 0.4
	p.direction = Vector3(1, 0, 0)
	p.spread = 30.0
	p.flatness = 0.9                 # leque achatado: plano do jato com o comprimento do leque
	p.gravity = Vector3(0, -0.4, 0)
	p.initial_velocity_min = 3.2
	p.initial_velocity_max = 4.6
	p.damping_min = 9.0
	p.damping_max = 13.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	var cres := Curve.new()
	cres.add_point(Vector2(0.0, 0.25))
	cres.add_point(Vector2(0.5, 1.0))
	cres.add_point(Vector2(1.0, 1.8))
	p.scale_amount_curve = cres
	var q := QuadMesh.new()
	q.size = Vector2(0.045, 0.045)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.no_depth_test = false
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 64
	gt.height = 64
	mat.albedo_texture = gt
	q.material = mat
	p.mesh = q
	pai.add_child(p)
	return p


func _cor_da_nevoa() -> void:
	if _jato == null:
		return
	var r := Gradient.new()
	r.set_color(0, Color(cor.r, cor.g, cor.b, 0.0))
	r.add_point(0.12, Color(cor.r, cor.g, cor.b, 0.42))
	r.set_color(r.get_point_count() - 1, Color(cor.r, cor.g, cor.b, 0.0))
	_jato.color_ramp = r
	# a tinta dentro da caneca da pistola
	if _arma:
		_montar_tinta_caneca()


func _montar_tinta_caneca() -> void:
	for mi in _arma.find_children("*", "MeshInstance3D", true, false):
		var mm := mi as MeshInstance3D
		var sm := mm.material_override as StandardMaterial3D
		if sm and mm.name == "tinta_caneca":
			sm.albedo_color = cor
		elif sm and mm.mesh is CylinderMesh and absf((mm.mesh as CylinderMesh).top_radius - 0.026) < 0.001:
			sm.albedo_color = cor


## chiado do ar comprimido, limpo: ruído só nos agudos (sem o "ronco" grave), constante e com a emenda do loop
## sumida (cruza o fim com o começo). Liga e desliga com rampa curta (sem estalo).
static var _som_cache: AudioStreamWAV
static func _som_limpo() -> AudioStreamWAV:
	if _som_cache:
		return _som_cache
	var taxa := 44100
	var n := taxa * 2
	var cruz := int(taxa * 0.25)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var amostra := PackedFloat32Array()
	amostra.resize(n + cruz)
	var hp := 0.0
	var ant := 0.0
	var lp := 0.0
	for i in n + cruz:
		var r := rng.randf_range(-1.0, 1.0)
		hp = 0.92 * (hp + r - ant)        # passa-alta: tira o grave
		ant = r
		lp += (hp - lp) * 0.55             # passa-baixa suave: tira o chiado áspero de cima
		amostra[i] = lp
	var dados := PackedByteArray()
	dados.resize(n * 2)
	for i in n:
		var v := amostra[i]
		if i < cruz:                       # emenda: o começo já vem misturado com o fim
			var t := float(i) / cruz
			v = amostra[i] * t + amostra[n + i] * (1.0 - t)
		dados.encode_s16(i * 2, clampi(int(v * 0.55 * 32767.0), -32768, 32767))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = taxa
	w.data = dados
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	_som_cache = w
	return w


func _som_ar(dt: float) -> void:
	if _som == null:
		return
	_vol = move_toward(_vol, 1.0 if _spray else 0.0, dt / 0.08)
	if _vol > 0.0 and not _som.playing:
		_som.play()
	_som.global_position = _ponta
	_som.volume_db = linear_to_db(maxf(_vol, 0.0001)) - 9.0
	if _vol <= 0.0 and _som.playing:
		_som.stop()


func _soltar_spray(sim: bool) -> void:
	if sim == _spray:
		return
	_spray = sim
	if not sim:
		_pintou_nesta = false
	if _jato:
		_jato.emitting = sim


# ---------------------------------------------------------------- desfazer
func _guardar_desfazer() -> void:
	_desfazer.append(camada.dados.duplicate())
	if _desfazer.size() > DESFAZER_MAX:
		_desfazer.remove_at(0)


func desfazer() -> void:
	if _desfazer.is_empty() or camada == null:
		m.toast("NADA PRA DESFAZER", 1.0)
		return
	camada.dados = _desfazer.pop_back()
	camada.sujo = true
	camada.mudou = true
	camada.enviar()
	_medir_cobertura()
	m.toast("DESFEITO (%d)" % _desfazer.size(), 0.9)


# ---------------------------------------------------------------- mouse e teclas (no celular: ToqueMao)
var _toque: ToqueMao

func _apertando() -> bool:
	return _toque.gatilho if _toque else Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


func _prender_mira(sim: bool) -> void:
	if not Dados.celular():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if sim else Input.MOUSE_MODE_VISIBLE


func mirar_por(r: Vector2) -> void:
	m.ape_yaw = wrapf(m.ape_yaw - r.x, -PI, PI)
	pitch = clampf(pitch - r.y, -1.35, 1.2)


func trocar_leque() -> void:
	leque_em_pe = not leque_em_pe
	m.toast("LEQUE " + ("EM PÉ: passe de lado" if leque_em_pe else "DEITADO: passe de cima pra baixo"), 1.6)


func _input(e: InputEvent) -> void:
	if not ativo:
		return
	var cores_abertas := painel_cor != null and painel_cor.visible
	if e is InputEventMouseMotion and not cores_abertas and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		mirar_por((e as InputEventMouseMotion).relative * 0.003)
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo and (e as InputEventKey).physical_keycode == KEY_SPACE \
			and not cores_abertas:
		of.banco.puxar()             # (22/12) o banco agora é de verdade: vem pra sua frente se estiver por perto
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT \
			and ferramenta == "martelo" and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		bater()
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT and ferramenta == "wap":
		trocar_jato()
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo and (e as InputEventKey).physical_keycode == KEY_T and not ferramenta in ["martelo", "wap"]:
		_mostrar_falta(not _ver_falta)
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo and (e as InputEventKey).physical_keycode == KEY_H:
		_t_ajuda = 0.0 if _t_ajuda > 0.0 else 9999.0
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo and ferramenta != "pistola":
		match (e as InputEventKey).physical_keycode:
			KEY_Q:
				m.pessoa.agachado = not m.pessoa.agachado
				get_viewport().set_input_as_handled()
			KEY_M:
				fechar()
				of.abrir_pintura("funilaria")
				get_viewport().set_input_as_handled()
			KEY_R:
				if ferramenta == "wap":
					trocar_jato()
					get_viewport().set_input_as_handled()
			KEY_ESCAPE:
				fechar()
				get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo:
		match (e as InputEventKey).physical_keycode:
			KEY_C:
				_mostrar_cores(not cores_abertas)
				get_viewport().set_input_as_handled()
			KEY_Z:
				desfazer()
				get_viewport().set_input_as_handled()
			KEY_Q:
				m.pessoa.agachado = not m.pessoa.agachado
				get_viewport().set_input_as_handled()
			KEY_R:
				trocar_leque()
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
	caixa.position = Vector2(26, 26)     # (23/12) no lugar do mapa, que some enquanto trabalha (antes ficava por cima dele)
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(caixa)
	_caixa_info = caixa
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	caixa.add_child(vb)
	var tit := Label.new()
	tit.text = "PINTURA NA MÃO"
	tit.add_theme_font_size_override("font_size", 22)
	tit.add_theme_color_override("font_color", Oficina.AMARELO)
	vb.add_child(tit)
	_tit = tit
	barra_cob = ProgressBar.new()
	barra_cob.custom_minimum_size = Vector2(260, 18)
	barra_cob.max_value = 100
	barra_cob.show_percentage = false
	vb.add_child(barra_cob)
	info = Label.new()
	info.add_theme_font_size_override("font_size", 15)
	vb.add_child(info)
	var ajuda := Label.new()
	ajuda.text = "Mouse: mirar · Botão esquerdo: pintar · Z: desfazer\nR: leque em pé/deitado · Q: agachar · ESPAÇO: puxar o banco · C: cores\nWASD: andar · M: serviços · ESC: terminar"
	ajuda.add_theme_font_size_override("font_size", 13)
	ajuda.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	vb.add_child(ajuda)
	_ajuda = ajuda
	if Dados.celular():
		_toque = ToqueMao.new()
		_toque.dono = self
		hud.add_child(_toque)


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
	_texto_progresso("Cobertura", cobertura, "CARRO TODO COBERTO! ESC pra terminar")


## (23/12) só o que interessa: quanto falta e onde falta
func _texto_progresso(nome: String, v: float, pronto: String) -> void:
	barra_cob.value = _pct(v)
	if not _medir:
		info.text = "Medindo a lataria..."
	elif v >= META:
		info.text = Dados.sem_tecla(pronto)
	else:
		info.text = "%s %d%%" % [nome, floori(_pct(v))]
		if v > 0.55 and _falta != "":
			info.text += Dados.sem_tecla("  ·  falta " + _falta + "  (T mostra)")


func _mostrar_cores(sim: bool) -> void:
	if painel_cor == null:
		_montar_cores()
	painel_cor.visible = sim
	_prender_mira(not sim)
	if sim:
		_sl[0].set_value_no_signal(cor.h)
		_sl[1].set_value_no_signal(cor.s)
		_sl[2].set_value_no_signal(cor.v)
		_mostrar_preview()


func _montar_cores() -> void:
	painel_cor = PanelContainer.new()
	painel_cor.add_theme_stylebox_override("panel", _fundo())
	painel_cor.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	painel_cor.position = Vector2(-820, -300)
	hud.add_child(painel_cor)
	var colunas := HBoxContainer.new()   # (18/12) duas colunas: misturador + paleta | acabamento + suas cores
	colunas.add_theme_constant_override("separation", 18)
	painel_cor.add_child(colunas)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.custom_minimum_size = Vector2(380, 0)
	colunas.add_child(vb)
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
	for c in Dados.CORES_TINTA:
		g.add_child(_botao_cor(Color(str(c[1])), str(c[0])))
	# (18/12) acabamento (vale pro carro todo, na hora) e cor do reflexo do perolizado / camaleão
	vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.custom_minimum_size = Vector2(380, 0)
	colunas.add_child(vb)
	var la := Label.new()
	la.text = "Acabamento"
	la.add_theme_font_size_override("font_size", 14)
	vb.add_child(la)
	var ga := GridContainer.new()
	ga.columns = 3
	ga.add_theme_constant_override("h_separation", 6)
	ga.add_theme_constant_override("v_separation", 6)
	vb.add_child(ga)
	_botoes_acab.clear()
	for o in Dados.ACABAMENTOS_TINTA:
		var b := _botao(str(o[1]))
		b.custom_minimum_size = Vector2(0, 36)
		b.add_theme_font_size_override("font_size", 13)
		var id: String = o[0]
		b.pressed.connect(func(): _acabamento(id))
		ga.add_child(b)
		_botoes_acab[id] = b
	_rot_reflexo = Label.new()
	_rot_reflexo.text = "Cor do reflexo (perolizado / camaleão)"
	_rot_reflexo.add_theme_font_size_override("font_size", 14)
	vb.add_child(_rot_reflexo)
	_grade_reflexo = GridContainer.new()
	_grade_reflexo.columns = 6
	_grade_reflexo.add_theme_constant_override("h_separation", 6)
	_grade_reflexo.add_theme_constant_override("v_separation", 6)
	vb.add_child(_grade_reflexo)
	for c2 in Dados.CORES2:
		var b2 := _botao_cor(Color(str(c2[1])), str(c2[0]))
		b2.custom_minimum_size = Vector2(52, 28)
		var hx: String = c2[1]
		for cn in b2.pressed.get_connections():
			b2.pressed.disconnect(cn["callable"])
		b2.pressed.connect(func(): _reflexo(hx))
		_grade_reflexo.add_child(b2)
	_marcar_acab()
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
	var volta := _botao("DESFAZER (Z)")
	volta.pressed.connect(desfazer)
	hb.add_child(volta)
	var limpar := _botao("LIMPAR TINTA")
	limpar.pressed.connect(_limpar)
	hb.add_child(limpar)
	var pronto := _botao("PINTAR COM ESSA COR")
	pronto.pressed.connect(_mostrar_cores.bind(false))
	vb.add_child(pronto)


var _botoes_acab := {}
var _rot_reflexo: Label
var _grade_reflexo: GridContainer

func _acabamento(id: String) -> void:
	if Dados.modo == "historia" and m.historia and not _cobrou:
		if not m.historia.anotar_pintura(""):
			return
		_cobrou = true
	Dados.mudar("acabamento", id)
	m.cfg = Dados.cfg()
	m.visual.atualizar(m.cfg)
	if m.visual.camada != camada and camada:
		m.visual.camada = camada   # a tinta da pistola continua no carro
		m.visual._usar_camada()
	_marcar_acab()


func _reflexo(hx: String) -> void:
	Dados.mudar("cor2", hx)
	m.cfg = Dados.cfg()
	m.visual.atualizar(m.cfg)
	if m.visual.camada != camada and camada:
		m.visual.camada = camada
		m.visual._usar_camada()


func _marcar_acab() -> void:
	var atual := str(Dados.cfg().get("acabamento", "metal"))
	for id in _botoes_acab:
		var b: Button = _botoes_acab[id]
		var s := StyleBoxFlat.new()
		s.bg_color = Oficina.AMARELO if id == atual else Color(0.12, 0.12, 0.14, 0.95)
		s.set_corner_radius_all(6)
		b.add_theme_stylebox_override("normal", s)
		b.add_theme_stylebox_override("hover", s)
		b.add_theme_color_override("font_color", Color.BLACK if id == atual else Color.WHITE)
	var com_reflexo := atual in ["perola", "camaleao"]
	if _rot_reflexo:
		_rot_reflexo.visible = com_reflexo
		_grade_reflexo.visible = com_reflexo


func _botao(t: String) -> Button:
	var b := Button.new()
	b.text = Dados.sem_tecla(t)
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
	_cor_da_nevoa()   # a névoa e a tinta na caneca mudam de cor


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
	_guardar_desfazer()
	camada.limpar()
	m.toast("TINTA TIRADA", 1.2)


# ================================================================ (19/12) FUNILARIA NA MÃO: martelinho e lixa
## Mesmo esquema da pistola (primeira pessoa, mira no meio da tela), com outra ferramenta na mão:
##  - MARTELINHO: os amassados aparecem com contorno amarelo; mira em um e clica pra bater. Cada batida
##    levanta a lata um pouco; uns 3-4 golpes e ele some.
##  - LIXA (lixadeira orbital): segura o botão e passa na lataria. Onde passa a tinta velha e a ferrugem
##    saem (fica fosco / no metal); a barra mostra quanto do carro já foi lixado.
const MARTELO_ALCANCE := 0.85
# (22/12) mesma medida da pintura: a faixa pronta de uma passada da lixa tem a mesma largura da faixa da pistola em
# qualquer velocidade da mão (22 cm devagar, 18 cm a 60 cm/s). Antes era 7 cm e só contava passando bem devagar
const LIXA_RAIO := 0.135
const LIXA_TAXA := 4.75

func _textos_ferramenta() -> void:
	_textos_da_ferramenta()
	if _tit and Dados.celular():
		_tit.text = Dados.sem_tecla(_tit.text)
		_ajuda.text = "Dedo esquerdo: andar · Dedo direito: mirar\nSegura o botão amarelo pra trabalhar (dá pra mirar com ele também)"


func _textos_da_ferramenta() -> void:
	if _tit == null:
		return
	match ferramenta:
		"wap":
			_tit.text = "LAVAGEM  ·  jato: " + ("ESPUMA" if jato == "espuma" else "ÁGUA") + "  ·  H: teclas"
			_ajuda.text = "Mouse: mirar · Segura o botão esquerdo: jato\nR ou botão direito: troca ESPUMA / ÁGUA · Q: agachar\nESPAÇO: puxar o banco · WASD: andar · ESC: terminar"
		"martelo":
			_tit.text = "MARTELINHO  ·  H: teclas"
			_ajuda.text = "Mouse: mirar no contorno amarelo · Clique: bater\nQ: agachar · ESPAÇO: puxar o banco · WASD: andar · M: serviços · ESC: terminar"
		"lixa":
			_tit.text = "LIXADEIRA  ·  H: teclas"
			_ajuda.text = "Mouse: mirar · Segura o botão esquerdo: lixar · T: onde falta\nQ: agachar · ESPAÇO: puxar o banco · WASD: andar · M: serviços · ESC: terminar"
		"politriz":
			_tit.text = "POLIMENTO  ·  H: teclas"
			_ajuda.text = "Mouse: mirar · Segura o botão esquerdo: polir · T: onde falta\nQ: agachar · ESPAÇO: puxar o banco · WASD: andar · M: serviços · ESC: terminar"
		_:
			_tit.text = "PINTURA  ·  H: teclas"
			_ajuda.text = "Mouse: mirar · Botão esquerdo: pintar · Z: desfazer · T: onde falta\nR: leque em pé/deitado · Q: agachar · ESPAÇO: puxar o banco · C: cores\nWASD: andar · M: serviços · ESC: terminar"


## onde a mira bate na lataria: [ponto no mundo, ponto no espaço do corpo] ou [] se não bate
func _alvo_lataria() -> Array:
	var cam: Camera3D = m.cam
	var centro := get_viewport().get_visible_rect().size / 2.0
	var de := cam.project_ray_origin(centro)
	var q := PhysicsRayQueryParameters3D.create(de, de + cam.project_ray_normal(centro) * 6.0)
	q.collision_mask = COLISAO
	var hit: Dictionary = m.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return []
	var b := hit["collider"] as Node
	if b == null or not b.has_meta("malha"):
		return []
	return [hit["position"], m.visual.ponto_no_carro(b.get_meta("malha"), hit["position"])]


## o amassado mais perto de você (pra dizer em que parte do carro ele está)
func _mais_perto() -> Array:
	var eu: Vector3 = m.visual.corpo.global_transform.affine_inverse() * (m.cam as Camera3D).global_position
	var melhor: Array = []
	var dist := INF
	for a in m.visual.c.get("amassados", []):
		var d := eu.distance_to(Vector3(float(a[0]), float(a[1]), float(a[2])))
		if d < dist:
			dist = d
			melhor = a
	return melhor


func _dente_perto(p: Vector3) -> int:
	var lista: Array = m.visual.c.get("amassados", [])
	var melhor := -1
	var dist := INF
	for i in lista.size():
		var a: Array = lista[i]
		var d := p.distance_to(Vector3(float(a[0]), float(a[1]), float(a[2]))) / float(a[3])
		if d < 1.15 and d < dist:
			dist = d
			melhor = i
	return melhor


func _processar_ferramenta(dt: float) -> void:
	var alvo := _alvo_lataria()
	var perto := not alvo.is_empty() and _dist < (MARTELO_ALCANCE if ferramenta == "martelo" else ALCANCE)
	var cor_m := Color(1, 1, 1, 0.5)
	var txt := ""
	if ferramenta == "martelo":
		_no_dente = _dente_perto(alvo[1]) if perto else -1
		if not alvo.is_empty() and not perto:
			txt = "CHEGA MAIS PERTO"
		elif _no_dente >= 0:
			cor_m = Color(0.3, 1, 0.4)
			txt = "BATE AQUI"
		elif perto:
			cor_m = Color(1, 0.85, 0.25)
			txt = "SEM AMASSADO AQUI"
		# golpe: o martelo sobe e desce rápido; a batida conta no meio do caminho
		if _golpe > 0.0:
			_golpe -= dt
			if not _bateu and _golpe < 0.09:
				_bateu = true
				_impacto(alvo, perto)
		if _arma:
			var k := 0.0
			if _golpe > 0.0:
				var f := 1.0 - _golpe / 0.18
				k = sin(f * PI)
			_arma.rotation = Vector3(-0.35 - k * 0.9, 0.2, 0.0)
			_ao_alcance()
		var n := (m.visual.c.get("amassados", []) as Array).size()
		info.text = ("Amassados: %d" % n) if n > 0 else "SEM AMASSADO! Agora é lixar e pintar."
		if n > 0 and n <= 3:   # (23/12) nos últimos, fala onde está
			info.text += "  ·  " + m.visual.lugar_do_dente(_mais_perto())
		barra_cob.value = 100.0 * (1.0 - minf(n / 8.0, 1.0))
	else:
		var quer := _apertando() or teste_spray
		var lixando := quer and perto
		if lixando and ferramenta == "politriz" and not of.pagar_polimento():
			lixando = false
		if lixando:
			cor_m = Color(0.3, 1, 0.4)
			# (23/12) politriz: pintor com mais nível deixa a tinta mais lisa e o polimento rende mais
			var rende: float = Dados.vel_polir(float(m.visual.c.get("fosca", 1.0))) if ferramenta == "politriz" else 1.0
			lixa_c.pintar(alvo[1], Color.WHITE, LIXA_TAXA * rende * dt, LIXA_RAIO * lerpf(1.0, 1.25, clampf((rende - 1.0) / 2.0, 0.0, 1.0)))
		elif not alvo.is_empty() and not perto:
			txt = "CHEGA MAIS PERTO"
		elif perto:
			cor_m = Color(0.3, 1, 0.4)
		_spray = lixando
		if _arma:
			# a lixadeira treme quando liga e encosta na lataria
			var tremor := Vector3(randf() - 0.5, randf() - 0.5, 0.0) * (0.006 if lixando else 0.0)
			_arma.position = PISTOLA_TELA + Vector3(0.0, 0.03, 0.04) + tremor
			_ao_alcance()
		if _bico:
			var pt := _bico.get_node_or_null("po") as CPUParticles3D
			if pt:
				pt.emitting = lixando
			if ferramenta == "politriz":      # a boina gira (e continua um pouco depois de soltar)
				_giro_boina = lerpf(_giro_boina, 26.0 if lixando else 0.0, 1.0 - exp(-dt * 5.0))
				var bo := _arma.find_child("boina", true, false) as Node3D
				if bo:
					bo.rotate_object_local(Vector3.UP, _giro_boina * dt)
		_som_ar(dt)
		_t_tex += dt
		if _t_tex > 1.0 / 15.0:
			_t_tex = 0.0
			lixa_c.enviar()
		_t_cob += dt
		if _t_cob > 0.5 and _medir:
			_t_cob = 0.0
			_medir_lixa()
		if ferramenta == "politriz":
			_texto_progresso("Polido", lixado, "TUDO POLIDO, LISINHO! ESC pra terminar")
		else:
			_texto_progresso("Lixado", lixado, "TUDO LIXADO! ESC pra terminar")
	var s := StyleBoxFlat.new()
	s.bg_color = Color(cor_m.r, cor_m.g, cor_m.b, 0.25)
	s.border_color = cor_m
	s.set_border_width_all(2)
	s.set_corner_radius_all(9)
	mira.add_theme_stylebox_override("panel", s)
	mira_txt.text = txt
	mira_txt.add_theme_color_override("font_color", cor_m)


func bater() -> void:
	if ferramenta != "martelo" or _golpe > 0.0:
		return
	_golpe = 0.18
	_bateu = false


func _impacto(alvo: Array, perto: bool) -> void:
	if alvo.is_empty() or not perto:
		return
	if _som_bate:
		_som_bate.global_position = alvo[0]
		_som_bate.pitch_scale = randf_range(0.92, 1.1)
		_som_bate.play()
	var i := _dente_perto(alvo[1])
	if i < 0:
		return
	var lista: Array = (m.visual.c.get("amassados", []) as Array).duplicate(true)
	var a: Array = lista[i]
	# bater perto do meio levanta mais; na beirada levanta pouco
	var d := (alvo[1] as Vector3).distance_to(Vector3(float(a[0]), float(a[1]), float(a[2]))) / float(a[3])
	a[4] = float(a[4]) * lerpf(0.5, 0.8, clampf(d, 0.0, 1.0)) - 0.001
	if float(a[4]) < 0.0025:
		lista.remove_at(i)
		m.toast("AMASSADO TIRADO! Faltam %d" % lista.size() if lista.size() > 0 else "TODOS OS AMASSADOS TIRADOS!", 1.6)
		Dados.ganhar_xp(5, "martelinho")
	else:
		lista[i] = a
	m.visual.c["amassados"] = lista
	m.visual._usar_reforma()
	Dados.mudar("amassados", lista)
	if Dados.modo == "historia" and m.historia and lista.is_empty():
		Dados.salvar()


func _medir_lixa() -> void:
	if lixa_c == null or _amostras.is_empty():
		return
	var ok := 0
	var faltam: Array[Vector3] = []
	for p in _amostras:
		if float(lixa_c.ler(p)[0]) >= COBERTO:
			ok += 1
		else:
			faltam.append(p)
	lixado = ok / float(_amostras.size())
	_achar_falta(faltam)


# ================================================================ (23/12) LAVAGEM: WAP com espuma e água
var jato := "espuma"                 # "espuma" | "agua"
var espuma: Espuma
var _lavou := false
var _respingo: CPUParticles3D
var _flocos: CPUParticles3D
var _bico_wap: Node3D
var _mang: Mangueira

const WAP_ALCANCE := 3.2
const WAP_RAIOS := 7

func _preparar_espuma() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not ativo or ferramenta != "wap" or m.visual == null:
		return
	var t0 := Time.get_ticks_msec()
	espuma = m.visual.espuma_no_carro(COLISAO)
	m.visual.camada_lavada()
	if OS.has_environment("DROPS_TESTE"):
		print("wap: ", espuma.pos.size(), " pontos em ", Time.get_ticks_msec() - t0, " ms")
	_medir = true


func trocar_jato() -> void:
	jato = "agua" if jato == "espuma" else "espuma"
	_som.stop()
	_som.stream = Wap.som(jato)
	Wap.ajustar_jato(_jato, jato == "agua")
	_textos_ferramenta()
	_caixa_info.reset_size()
	m.toast("ÁGUA" if jato == "agua" else "ESPUMA", 0.9)


func _processar_wap(dt: float) -> void:
	var perto := _tem_alvo and _alvo.distance_to((m.cam as Camera3D).global_position) < WAP_ALCANCE + BRACO
	var quer := (_apertando() or teste_spray) and _medir and not _lavou
	_soltar_spray(quer)
	if _arma:
		_arma.position += Vector3(randf() - 0.5, randf() - 0.5, 0.6) * (0.004 if quer else 0.0)    # tranco da pressão
	var sai: Vector3 = _bico_wap.global_position if _bico_wap else _ponta
	if _jato:
		var ax := (_alvo - sai).normalized()
		var lado := ax.cross(Vector3.UP).normalized()
		_jato.global_transform = Transform3D(Basis(ax, lado.cross(ax).normalized(), lado), sai)
	var bateu := false
	var saiu := 0.0
	if quer and espuma:
		var ax := (_alvo - sai).normalized()
		var l := ax.cross(Vector3.UP).normalized()
		var c := l.cross(ax).normalized()
		var q := PhysicsRayQueryParameters3D.new()
		q.collision_mask = COLISAO
		q.from = sai
		var inv: Transform3D = (m.visual.corpo as Node3D).global_transform.affine_inverse()
		var esp: PhysicsDirectSpaceState3D = m.get_world_3d().direct_space_state
		for i in WAP_RAIOS:
			var a := _rng.randf() * TAU
			var r := sqrt(_rng.randf())
			# espuma: cone cheio; água: leque deitado, como o bico de verdade
			var desvio := (l * cos(a) + c * sin(a)) * r * 0.2 if jato == "espuma" else l * (_rng.randf() - 0.5) * 0.62 + c * (_rng.randf() - 0.5) * 0.1
			q.to = sai + (ax + desvio).normalized() * WAP_ALCANCE
			var hit := esp.intersect_ray(q)
			if hit.is_empty():
				continue
			bateu = true
			var p: Vector3 = inv * (hit["position"] as Vector3)
			if jato == "espuma":
				espuma.jogar(p, 0.2, dt * 26.0 / WAP_RAIOS)
			else:
				saiu += espuma.enxaguar(p, 0.19, dt * 30.0 / WAP_RAIOS, m.visual.lavada)
			if i == 0 and _respingo:
				var n: Vector3 = hit["normal"]
				if n.dot(ax) > 0.0: n = -n
				var b := Basis(n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized(), n, Vector3.ZERO)
				b.z = b.x.cross(b.y)
				_respingo.global_transform = Transform3D(b, hit["position"])
				_flocos.global_transform = Transform3D(b, hit["position"])
	if _respingo:
		_respingo.emitting = quer and bateu and jato == "agua"
		_flocos.emitting = quer and bateu and (saiu > 0.02 or jato == "espuma" and randf() < 0.5)
	_som_ar(dt)
	_t_tex += dt
	if _t_tex > 1.0 / 12.0 and m.visual.lavada:
		_t_tex = 0.0
		m.visual.lavada.enviar()
	var pe := espuma.pct_espuma() if espuma else 0.0
	var pa := espuma.pct_agua() if espuma else 0.0
	if jato == "espuma" and pe >= WAP_META and _medir:
		trocar_jato()
		m.toast("CARRO TODO NA ESPUMA! Agora joga ÁGUA", 2.4)
	if not _medir:
		info.text = "Enchendo o reservatório..."
		barra_cob.value = 0.0
	elif _lavou:
		info.text = Dados.sem_tecla("LIMPINHO! ESC pra terminar")
		barra_cob.value = 100.0
	elif jato == "espuma":
		info.text = "Espuma %d%%" % mini(100, int(pe / WAP_META * 100.0))
		barra_cob.value = pe / WAP_META * 100.0
	else:
		info.text = "Enxágue %d%%" % mini(100, int(pa / WAP_META * 100.0)) + ("  ·  sem espuma a água limpa mal%s" % ("" if Dados.celular() else " (R)") if pe < 0.2 else "")
		barra_cob.value = pa / WAP_META * 100.0
	if pa >= WAP_META and not _lavou:
		_lavou = true
		_soltar_spray(false)
		of.lavou_tudo()
	var cor_m := Color(0.3, 1, 0.4) if perto else Color(1, 1, 1, 0.5)
	var s := StyleBoxFlat.new()
	s.bg_color = Color(cor_m.r, cor_m.g, cor_m.b, 0.25)
	s.border_color = cor_m
	s.set_border_width_all(2)
	s.set_corner_radius_all(9)
	mira.add_theme_stylebox_override("panel", s)
	mira_txt.text = ""

const WAP_META := 0.86               # dos pontos do carro inteiro (o resto é canto que a mira não alcança)


func _montar_wap() -> void:
	if _arma:
		_arma.queue_free()
	_arma = Node3D.new()
	_arma.name = "wap_tela"
	m.cam.add_child(_arma)
	_arma.position = PISTOLA_TELA
	_arma.scale = Vector3.ONE * 0.75
	var l := Wap.lanca()
	_arma.add_child(l)
	_bico_wap = l.get_node("bico") as Node3D
	_braco_do_boneco(l.get_node("punho") as Node3D)
	if of.posto and of.posto.saida_wap:
		_mang = Mangueira.criar(self, of.posto.saida_wap, l.get_node("punho") as Node3D, m.pessoa.global_position.y)
	for mi in _arma.find_children("*", "GeometryInstance3D", true, false):
		(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _jato:
		_jato.get_parent().queue_free()
	var sup := Node3D.new()
	sup.top_level = true
	add_child(sup)
	_jato = _nevoa(sup)
	Wap.ajustar_jato(_jato, false)
	if _respingo == null:
		_respingo = Wap.gotas(sup, false)
		_flocos = Wap.gotas(sup, true)
	if _som == null:
		_som = AudioStreamPlayer3D.new()
		_som.bus = &"Efeitos"
		_som.unit_size = 4.0
		_som.volume_db = -60.0
		add_child(_som)
	_som.pitch_scale = 1.0
	_som.stream = Wap.som("espuma")


## guardou a lança: a névoa volta a ser a da pistola, e a espuma que sobrou escorre sozinha
func _desmontar_wap() -> void:
	if _jato:
		_jato.get_parent().queue_free()
	_jato = null
	_respingo = null
	_flocos = null
	_bico_wap = null
	if _mang and is_instance_valid(_mang):
		_mang.queue_free()
	_mang = null
	if m.visual:
		if _lavou:
			m.visual.tirar_espuma(0.6)
			m.visual.descartar_lavada()
		elif espuma and espuma.tem_espuma():
			m.toast("Falta enxaguar: pega a WAP de novo e joga ÁGUA", 2.6)
	espuma = null


func _terminar_ferramenta() -> void:
	if ferramenta == "wap":
		_desmontar_wap()
		return
	if ferramenta == "lixa" and lixa_c:
		lixa_c.enviar()
		_medir_lixa()
		if lixa_c.mudou:
			if lixado >= META:
				lixado = 1.0
				of.lixou_tudo()                   # (23/12) o serviço do cliente conta a ferrugem como lixada
			m.visual.salvar_lixa()
			m.visual.c["lixado"] = lixado
			Dados.mudar("lixado", lixado)
			m.toast("Lixado %d%% da lataria. Agora é pintar." % roundi(_pct(lixado)), 2.4)
	elif ferramenta == "politriz" and lixa_c:
		lixa_c.enviar()
		_medir_lixa()
		if lixado >= META:
			of.polimento_pronto()
			m.toast("POLIDA! Pintura lisinha, igual espelho", 3.0)
			Dados.ganhar_xp(40, "poliu na mão")
		elif lixa_c.mudou:
			m.visual.salvar_polir()
			m.toast("Polido %d%%%s" % [roundi(_pct(lixado)), "" if _falta == "" else " · falta " + _falta], 2.6)
	elif ferramenta == "martelo":
		Dados.salvar()
	lixa_c = null


## martelinho de funileiro ou lixadeira orbital na frente da câmera (no lugar da pistola)
func _montar_ferramenta() -> void:
	if _arma:
		_arma.queue_free()
	_bico = null
	_arma = Node3D.new()
	_arma.name = "ferramenta_tela"
	m.cam.add_child(_arma)
	_arma.position = PISTOLA_TELA + Vector3(0.0, 0.03, 0.04)
	if ferramenta == "martelo":
		var mt := Ferramenta.martelo()
		_arma.add_child(mt)
		_braco_do_boneco(mt)             # (22/12) a mão do boneco segura o cabo
		if _som_bate == null:
			_som_bate = AudioStreamPlayer3D.new()
			_som_bate.bus = &"Efeitos"
			_som_bate.stream = _som_martelo()
			_som_bate.unit_size = 4.0
			_som_bate.volume_db = -4.0
			add_child(_som_bate)
	else:
		var lx := Ferramenta.politriz_tela() if ferramenta == "politriz" else Ferramenta.lixadeira_tela()
		_arma.add_child(lx)
		_braco_do_boneco(lx)
		_bico = lx.get_node("ponta") as Node3D
		if _som == null:
			_som = AudioStreamPlayer3D.new()
			_som.bus = &"Efeitos"
			_som.unit_size = 4.0
			_som.volume_db = -60.0
			add_child(_som)
		_som.stream = _som_lixadeira()
		_som.stream.set_meta("lixadeira", true)
		_som.pitch_scale = 0.62 if ferramenta == "politriz" else 1.0   # politriz: giro baixo, som mais grave
	for mi in _arma.find_children("*", "GeometryInstance3D", true, false):
		(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## "tóc" de martelo na lata: duas notas metálicas que somem rápido + estalo
func _som_martelo() -> AudioStreamWAV:
	var hz := 22050
	var n := int(hz * 0.32)
	var b := PackedByteArray()
	b.resize(n * 2)
	for i in n:
		var t := float(i) / hz
		var env := exp(-t * 26.0)
		var v := sin(t * TAU * 1180.0) * 0.45 + sin(t * TAU * 2710.0) * 0.25 + sin(t * TAU * 430.0) * 0.3 * exp(-t * 12.0)
		v = v * env + randf_range(-1, 1) * exp(-t * 160.0) * 0.6
		b.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 24000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = hz
	w.data = b
	return w


## zumbido da lixadeira orbital (motor + chiado da lixa), em loop
func _som_lixadeira() -> AudioStreamWAV:
	var hz := 22050
	var n := hz   # 1 s
	var b := PackedByteArray()
	b.resize(n * 2)
	var r := 0.0
	for i in n:
		var t := float(i) / hz
		r += (randf_range(-1, 1) - r) * 0.35
		var v := sin(t * TAU * 200.0) * 0.25 + sin(t * TAU * 400.0) * 0.12 + r * 0.45
		v *= 0.85 + 0.15 * sin(t * TAU * 10.0)
		b.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 16000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = hz
	w.data = b
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	return w
