class_name Rua
extends Node3D
## Drops Garage Racha — o rolê na cidade
## Sai da Drops, volante na tela, suspensão a ar, lombadas que raspam, drift com fumaça e câmera livre.
## Teclado: W/S ou setas acelera/freia, A/D vira, Espaço drift (parado, Espaço + W = burnout), Q/E sobe/desce a suspensão, C troca de carro, V volta a câmera.

const AMARELO := Color("ffd400")
## mapa novo: Cidade Industrial de Curitiba (OpenStreetMap). As posições antigas abaixo
## (delegacia, posto, hangar) são do mapa velho e são "levadas" pro lugar real.
const SAIDA_LOCAL := Vector3(2.9, 0.6, 25.5)           # dentro da oficina, atrás do quadrado do POLIMENTO (23/12: era em cima dele), saída reta
const CARRO_PARADO_LOCAL := Vector3(0.1, 0.0, 18.6)    # o outro carro estacionado do lado (igual na foto)
const CAM_SAIDA_LOCAL := Vector3(1.2, 1.5, 19.3)       # câmera começa de frente pro carro
const CAM_SAIDA_FIM := Vector3(3.8, 2.3, 16.1)
const DEL_LOMBADA_VELHA := Vector3(-60, 0, 0)          # lombada na frente da delegacia (mapa velho)
const POLICIAL := Vector3(-56.4, 0.0, -9.3)   # ao lado da lombada da Rua da Oficina (u = -60), na frente da delegacia
const LOMB_H := 0.095     # altura da lombada (m)
const LOMB_L := 0.95      # meio-comprimento (m)
const AR_MIN := -8.0      # suspensão: 8 cm acima do original
var AR_MAX := 18.0        # até onde o carro baixa (aterrado) — muda por carro: CarroVisual.rebaixo_max

var dados: Dictionary
var cfg: Dictionary
var carro: VehicleBody3D
var visual: CarroVisual
var rodas: Array[VehicleWheel3D] = []
var cam: Camera3D
var musica: AudioStreamPlayer
var hud: CanvasLayer
var botoes := {}
var virado_t := 0.0
var cam_pos := Vector3.ZERO
var cam_yaw := 0.0          # câmera girada pelo dedo: fica onde você deixou
var intro := 0.0            # saindo da oficina
var lombadas: Array = []    # [cx, cz, dx, dz, meia_largura]
var mapa: MapaCIC
var rede := RedeCIC.new()
var del_xf := Transform3D.IDENTITY   # mapa velho -> lugar real da delegacia
var minimapa: Control
var rua_label: Label
var rua_atual := ""
var rua_t := 0.0
var _intro_freio := false
var mapa_aberto := false
var mapa_ui: Control
var mapa_tela: Control
var mapa_zoom := 0.8          # pixels de tela por metro
var mapa_centro := Vector2.ZERO
var gps = null                # Vector3 do destino marcado no mapa (ou null)
var gps_feixe: MeshInstance3D
var _mt := {}                 # toques no mapa grande
var _mt_dist := 0.0
var _mt_mexeu := 0.0
var vel_label: Label
var rebaixo := 10.0         # cm (suspensão a ar)
var ar_alvo := 10.0
var rebaixo_t := 10.0       # traseira (a dianteira é o "rebaixo")
var ar_alvo_t := 10.0
var eixo := 0               # 0 = as duas, 1 = só a dianteira, 2 = só a traseira
var rodas_vis: Array[Node3D] = []   # roda que aparece (separada da roda da física)
var giro_roda := 0.0
var ar_dir := 0
var ar_painel: Control
var cel_topo: VBoxContainer
var cel_mao: Control
var ar_label: Label
var toast_l: Label
var toast_t := 0.0
var raspa_msg_t := -99.0
var faisca: Node3D                   # (30/12) scripts/faiscas.gd: ferro no chão (faísca, clarão e rangido)
var direcao: RefCounted = load("res://scripts/direcao.gd").new()      # (31/12) volante, aderência e estabilidade
var queima: Node3D                   # (31/12) scripts/burnout.gd: freio de mão + acelerador parado = burnout
var fumaca: Array[CPUParticles3D] = []
var som_ar: AudioStreamPlayer
var som_raspa: AudioStreamPlayer3D
var som_motor: AudioStreamPlayer3D    # (22/11) ronco do motor (sobe com a "rotação" simulada pelas marchas)
var som_pneu: AudioStreamPlayer3D     # pneu cantando (drift, freada forte, curva escorregando)
var som_partida: AudioStreamPlayer3D
var _rpm := 0.0
var ronco: RoncoMotor                # (23/12) ronco esportivo em camadas (gravações de verdade); o som_motor antigo só se faltar
var _motor_ligado := true
var raspa_som_t := 0.0
var ar_som_t := 0.0
var tremor := 0.0
var volante: TextureRect
var vol_id := -1
var vol_ang := 0.0
var vol_ultimo := 0.0
var arrasto_id := -1
var tempo := 0.0
var pe := false             # andando a pé
var congelado := false      # contagem de desafio
var sonda: ReflectionProbe
var _na_oficina := false
var foto := false           # modo foto
var foto_ui: Control
var foto_yaw := 0.0
var foto_pitch := 0.15
var foto_dist := 5.5
var foto_previa: TextureRect
var foto_aviso: Label
var role: Node
var policia: Policia
var pessoa: Pessoa
var motorista: Motorista       # (29/12) o dono sentado dirigindo e a animação de entrar e sair
var oficina: Oficina
var historia: Historia
var concessionaria: Concessionaria   # Drafael Motors (loja com um de cada carro)
var barracao: Barracao         # (v34) evento dos carros novos no barracão do lado da Drops
var sol_luz: DirectionalLight3D
var ambiente: Environment       # (18/12) o Environment da cidade (muda com a qualidade do gráfico)
var rolo_vel := 0.0                  # (24/12) dinamômetro: velocidade da roda com o carro parado em cima do rolo (m/s)
var rolo_y := 0.0                    # quanto o carro afunda entre os rolos
var rolo_gas := 0.0                  # força empurrando (a traseira agacha)
var elev_y := 0.0
# v32: movimento liso — a física roda em passos fixos; o que aparece (lataria/rodas/câmera) é interpolado entre os passos
var corpo_vis: Node3D
var _xf_ant := Transform3D()
var _xf_cur := Transform3D()
var _tem_xf := false
var xf_liso := Transform3D()
var usar_cam_teste := false
var sem_areas := OS.has_environment("DROPS_TESTE") and OS.get_environment("DROPS_TESTE") != "areas"   # testes antigos trabalham no elevador
var cam_teste := Transform3D()                  # quanto o elevador da oficina levantou o carro
var ape_yaw := 0.0
var ape_pitch := -0.1       # (18/12) primeira pessoa: olhar pra cima/baixo
var primeira_pessoa := false # (18/12) a pé: terceira pessoa; V troca pra primeira (pintando é sempre primeira). (30/12) dirigindo também
var dentro                      # (30/12) scripts/camera_dentro.gd: os olhos do motorista
var painel_som: Control
var painel_cam: Control
var _em_1p := false
var stick: Control
var stick_bola: TextureRect
var stick_id := -1
var stick_v := Vector2.ZERO
var pe_botoes: HBoxContainer
var partes_box: HBoxContainer
var carro_hud: Array = []
var _teste := OS.has_environment("DROPS_TESTE")
var _f := 0


func _ready() -> void:
	Dados.usar_nivel_anotado()
	var _t_ini := Time.get_ticks_msec()
	CarroVisual.detalhe_total = false
	var so := Dados.so_oficina()   # (19/12) pré-teste: só a oficina, sem a cidade
	_ambiente()
	_cidade()
	if OS.has_environment("DROPS_TEMPO"):
		print("tempo cidade: ", Time.get_ticks_msec() - _t_ini, " ms")
	longe = AosPoucos.new(self)
	add_child(longe)
	if not so:
		_predios()
		_lombadas()
	cam = Camera3D.new()
	dentro = load("res://scripts/camera_dentro.gd").new(self)
	primeira_pessoa = Dados.primeira_pessoa and not _teste
	cam.fov = 62.0
	cam.far = 700.0
	add_child(cam)
	cam.current = true
	musica = Dados.musica
	som_ar = AudioStreamPlayer.new()
	som_ar.bus = &"Efeitos"
	som_ar.stream = _som("res://audio/suspensao.mp3", true)
	if som_ar.stream == null:
		som_ar.stream = _ruido(0.55, 0.9, 5200.0)
	som_ar.volume_db = -4.0
	add_child(som_ar)
	_efeitos()
	_hud()
	var fs := mapa.drops_xf.basis * Vector3(0, 0, -1)
	if so:
		# já em cima do elevador da cabine, de frente
		var meio := (float(Dados.carro()["axF"]) + float(Dados.carro()["axR"])) / 2.0
		var ez: Vector3 = mapa.drops_xf.basis * Oficina.ELEV_EIXO
		_criar_carro(mapa.no_chao(mapa.drops_ponto(Oficina.ELEV) - ez * meio, 0.6), atan2(ez.x, ez.z))
	else:
		# carro comprido (picape) fica um pouco mais pra frente: a traseira não encosta na parede do fundo
		var folga := maxf(0.0, -float(Dados.carro()["axR"]) - 1.45)
		_criar_carro(mapa.drops_ponto(SAIDA_LOCAL - Vector3(0, 0, folga)), atan2(fs.x, fs.z))
	mapa.alvo = carro
	intro = 0.0 if so else 2.5
	oficina = Oficina.new()
	oficina.name = "Oficina"
	oficina.m = self
	add_child(oficina)
	_aliviar.call_deferred()
	if OS.has_environment("DROPS_PRINT"):   # (19/12) foto da tela depois de uns segundos (testes do pré-teste)
		get_tree().create_timer(float(OS.get_environment("DROPS_PRINT_T")) if OS.has_environment("DROPS_PRINT_T") else 12.0).timeout.connect(func():
			print("print: quadros ", Engine.get_process_frames(), " fps ", Engine.get_frames_per_second(), " pe ", pe)
			var img := get_viewport().get_texture().get_image()
			if img:
				img.save_png(OS.get_environment("DROPS_PRINT"))
			get_tree().quit())
	if so:
		_montar_so_oficina()
		return
	if Dados.modo == "historia":   # (modo história) o Drafael, os serviços e a entrega na loja
		historia = Historia.new()
		historia.name = "Historia"
		historia.m = self
		add_child(historia)
	if OS.has_environment("DROPS_TUTORIAL"):   # (v37) as dicas gerais não abrem mais sozinhas; ficam só as da oficina
		hud.add_child(Tutorial.new())
	barracao = Barracao.new()
	barracao.name = "Barracao"
	barracao.m = self
	add_child(barracao)
	# (carro parado na oficina tirado a pedido: a oficina fica livre pra manobrar)
	_hud_mapa()
	policia = Policia.new()
	policia.name = "Policia"
	add_child(policia)
	policia.montar(self)
	role = load("res://scripts/role.gd").new()
	add_child(role)
	role.iniciar(self)
	var leve: Node3D = load("res://scripts/sombra_leve.gd").new()
	leve.name = "SombraLeve"
	add_child(leve)
	leve.iniciar(self)
	_farois_da_hora()
	get_viewport().size_changed.connect(_posicionar_botoes)


## (24/12) mais leve sem mudar o visual: as paredes tapam o que está atrás delas e o que já está na sombra do prédio não
## faz sombra de sol de novo (scripts/leveza.gd)
func _aliviar() -> void:
	if mapa == null or mapa.drops == null or OS.has_environment("DROPS_SEM_ALIVIO"):
		return
	var predio: Array = []
	for mi in mapa.drops.find_children("*", "MeshInstance3D", true, false):
		var solta := false                       # os portões mexem: não contam como parede
		for p in [mapa.portao_e, mapa.portao_d]:
			if p and (p == mi or (p as Node).is_ancestor_of(mi)):
				solta = true
		if not solta and (mi as MeshInstance3D).mesh is ArrayMesh:
			predio.append(mi)
	Leveza.oclusores(mapa.drops, predio)      # (28/12) no celular também: a versão 4.8 já faz isso lá
	if barracao and mapa.tem("barracao"):
		Leveza.oclusores(barracao, barracao.paredes, 0.3)
	if concessionaria:
		Leveza.oclusores(concessionaria, concessionaria.paredes, 0.3)
	get_viewport().use_occlusion_culling = true
	if Dados.grafico_alto():
		var de_cima: Array = [oficina.cima, oficina.dina]
		var raizes: Array = oficina.raiz.get_children().filter(func(n): return not (n in de_cima) and n != oficina.elev and n != oficina.laje)
		Leveza.sombra_de_dentro(sol_luz, predio, raizes, de_cima)
		mapa.camada_fora = Leveza.FORA
		var fora: Array = mapa._carregados.values() + mapa.find_children("Rua_*", "Node3D", false, false) + [barracao, concessionaria]
		Leveza.sombras_da_oficina(mapa.drops, oficina.raiz, fora)
	Leveza.juntas.clear()
	var r: Array = Leveza.juntar([oficina.raiz, mapa.drops] + ([concessionaria] if concessionaria else []) + ([barracao] if barracao else []) + find_children("Galpao", "Node3D", false, false), [self])
	if _teste:
		print("juntou ", r[0], " peças em ", r[1])


# ---------------------------------------------------------------- (19/12) PRÉ-TESTE: SÓ A OFICINA
## link do navegador pra galera testar a reforma: carro no elevador da cabine, você a pé do lado, portão
## fechado (uma parede invisível na entrada da oficina) e um botão pra trocar de carro (3 carros).
func _montar_so_oficina() -> void:
	mapa.auto_portao = false
	mapa.abrir_portao(false)
	var parede := StaticBody3D.new()
	parede.name = "FechaOficina"
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(13.6, 5.0, 0.4)
	cs.shape = bx
	parede.add_child(cs)
	add_child(parede)
	parede.global_transform = Transform3D(mapa.drops_xf.basis, mapa.drops_ponto(Vector3(1.48, 2.5, 13.3)))
	descer.call_deferred()
	toast("PRÉ-TESTE DA OFICINA: pega a pistola no canto da cabine (E) e leva até o carro", 5.0)


# ---------------------------------------------------------------- fim de tarde
func _ambiente() -> void:
	CarroVisual.usar_reflexo(Hora.reflexo(), Hora.forca_reflexo())   # o carro reflete o céu de fim de tarde e as casas
	var env := Environment.new()
	# fim de tarde: céu alaranjado no horizonte, azul em cima, sol baixo
	var ceu := ProceduralSkyMaterial.new()
	ceu.sky_top_color = Color("3d5f9e")
	ceu.sky_horizon_color = Color("f2a56b")
	ceu.sky_curve = 0.12
	ceu.ground_horizon_color = Color("b8826a")
	ceu.ground_bottom_color = Color("3a3036")
	ceu.sun_angle_max = 12.0
	ceu.sun_curve = 0.08
	var sky := Sky.new()
	sky.sky_material = ceu
	_ceu_real = Graficos.ceu_real(env)
	if not _ceu_real:   # (22/12) no PC o céu é uma foto HDR de fim de tarde
		env.background_mode = Environment.BG_SKY
		env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a8a097")     # neutro/quente: o azul do céu deixava asfalto e calçada azulados
	env.ambient_light_energy = 0.72
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.88
	env.glow_enabled = true
	env.glow_intensity = 0.32
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.3
	env.ssr_enabled = false         # sem reflexo das luzes no asfalto
	env.ssao_enabled = true
	env.ssao_intensity = 1.2
	env.fog_enabled = true
	env.fog_light_color = Color("c9a58e")
	env.fog_sun_scatter = 0.25
	env.fog_density = 0.0009
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	env.adjustment_saturation = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	ambiente = env
	# reflexo da rua na lataria do seu carro (vai junto com ele)
	sonda = ReflectionProbe.new()
	sonda.size = Vector3(60, 20, 60)
	# (17/12) DESEMPENHO: antes era UPDATE_ALWAYS colado no carro = a cidade desenhada mais 6 vezes POR QUADRO
	# (o que mais pesava). Agora tira a "foto" do reflexo só quando o carro anda uns 25 m (espalhada em 6 quadros).
	sonda.update_mode = ReflectionProbe.UPDATE_ONCE
	sonda.intensity = 0.9
	sonda.max_distance = 80.0
	if (RenderingServer.call("get_rendering_device") if RenderingServer.has_method("get_rendering_device") else null) != null:  # reflexo só no Forward+ (no modo compatível fica preto)
		add_child(sonda)
	var sol := DirectionalLight3D.new()   # sol de fim de tarde, baixo e alaranjado
	sol.light_color = Color("ffb27a")
	sol.light_energy = 1.15
	# a cidade não faz sombra (bem mais leve e sem travada); quem faz sombra é o carro e as pessoas,
	# então a sombra fica curta e bem nítida. No celular continua sem sombra (tem a sombra de contato).
	sol.shadow_enabled = false   # sem sombra do sol (pesava); o carro tem a sombra de contato embaixo dele
	sol.directional_shadow_max_distance = 45.0
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.shadow_blur = 1.5
	sol.rotation_degrees = Vector3(-16, -62, 0)
	sol.light_cull_mask = 0xFFFFF & ~(1 << (Barracao.CAMADA_DENTRO - 1))   # o sol não ilumina o lado de dentro do barracão
	add_child(sol)
	sol_luz = sol
	sol.shadow_enabled = Dados.grafico_alto()


## (v33) qualidade do gráfico: ALTO (padrão) = 3D na resolução cheia da tela, antisserrilhado 4x de verdade,
## sombra dos carros e das pessoas, carros com mais detalhe. LEVE = o modo antigo do celular (75%, sem sombra).
func aplicar_graficos() -> void:
	var vp := get_viewport()
	var alto := Dados.grafico_alto()
	if alto and Dados.celular():
		# (28/12) tela de celular tem ponto demais: desenha o 3D menor e estica (os botões continuam na resolução cheia).
		# O vigia do FPS baixa um degrau se ficar abaixo de 27
		var alvo: float = [800.0, 680.0, 560.0, 480.0][clampi(Dados.nivel_ultra, 0, 3)]
		vp.scaling_3d_scale = clampf(alvo / maxf(float(DisplayServer.window_get_size().y), 1.0), 0.3, 1.0)
		vp.msaa_3d = Viewport.MSAA_2X if Dados.nivel_ultra < 2 else Viewport.MSAA_DISABLED
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if Dados.nivel_ultra < 2 else Viewport.SCREEN_SPACE_AA_FXAA
	elif alto:
		vp.scaling_3d_scale = 1.0
		if Dados.forward():
			Graficos.borda(vp)
		else:
			vp.msaa_3d = Viewport.MSAA_4X
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED   # o FXAA borrava as texturas; o MSAA já tira o serrilhado
	elif Dados.leve():
		vp.scaling_3d_scale = 0.75
		vp.msaa_3d = Viewport.MSAA_DISABLED
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	else:
		vp.scaling_3d_scale = 1.0
		vp.msaa_3d = Viewport.MSAA_2X
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	Dados.ajustar_msaa(vp)
	if sol_luz:
		sol_luz.shadow_enabled = alto    # só carro, gente e árvore fazem sombra (a cidade não), até 45 m
	CarroVisual.lod_extra = 2.5 if alto else 1.0
	Graficos.ajustar(ambiente, sol_luz, false)
	if is_instance_valid(mapa) and mapa.is_inside_tree():
		_por_hora()


## (30/12) o jogador trocou tarde/noite no painel (scripts/hora.gd): postes, farol, reflexo da lataria
var _hora_posta := ""
func _por_hora() -> void:
	Hora.postes(mapa)
	if _hora_posta == Dados.hora:
		return
	_hora_posta = Dados.hora
	CarroVisual.usar_reflexo(Hora.reflexo(), Hora.forca_reflexo())
	for cv: CarroVisual in find_children("*", "CarroVisual", true, false):
		cv.trocar_reflexo()
	_farois_da_hora()
	if sonda and sonda.is_inside_tree() and carro:      # mudou de lugar = tira a foto do reflexo de novo
		sonda.global_position = carro.global_position + Vector3.UP * (1.6 if is_equal_approx(sonda.global_position.y, carro.global_position.y + 1.5) else 1.5)


func _farois_da_hora() -> void:
	if not Hora.noite():
		return
	if visual and visual.luzes and not visual.luzes.acesa():
		visual.luzes.farol = true
		_cor_botao_luz()
	if role:
		for t in role.transito:
			Hora.farois(t.cv)


# ---------------------------------------------------------------- cidade + colisão
func _cidade() -> void:
	mapa = MapaCIC.new()
	mapa.name = "MapaCIC"
	mapa.sombras_cidade = Dados.grafico_alto() and not Dados.leve()   # (22/12) prédio, muro e árvore fazem sombra no PC
	mapa.luzes_dos_postes = false   # fim de tarde: as lâmpadas acendem (brilho), sem luz extra pesada no modo compatível
	if Dados.so_oficina():   # pré-teste da oficina: só o quarteirão da Drops em volta (a casa e a rua da frente)
		mapa.raio_carregar = 130.0    # (blocos de 300 m: só o da Drops, a 112 m do centro dele)
		mapa.so_blocos = ["bloco_6_7"]
		mapa.raio_descarregar = 200.0
		mapa.distancia_arvores = 120.0
	elif Dados.leve():   # celular: carrega menos em volta
		mapa.raio_carregar = 480.0
		mapa.raio_descarregar = 640.0
		if not Dados.grafico_alto():   # gráfico leve: árvores e postes somem mais perto
			mapa.distancia_arvores = 260.0
			mapa.distancia_postes = 180.0
			mapa.max_luzes = 5
	aplicar_graficos()
	add_child(mapa)
	Hora.postes(mapa)
	_hora_posta = Dados.hora
	rede.carregar("res://mapa_cic/ruas.json")
	mapa.carregar_perto(mapa.posicao_spawn())


func _tem_pintura(m: MeshInstance3D) -> bool:
	if str(m.name).begins_with("PAINT") or str(m.get_parent().name).begins_with("PAINT"):
		return true
	for i in m.mesh.get_surface_count():
		var mat := m.mesh.surface_get_material(i)
		if mat and mat.resource_name.get_slice("__", 0) == "PAINT":
			return true
	return false


func _caixa_de(n: Node) -> AABB:
	var cx := AABB()
	var primeira := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var b: AABB = m.global_transform * m.get_aabb()
		cx = b if primeira else cx.merge(b)
		primeira = false
	return cx


# ---------------------------------------------------------------- posto, hangar, delegacia e o policial
var longe: AosPoucos               # (24/12) o que está longe carrega aos poucos
var policial: Node3D
var balao: Label3D
var balao_t := 0.0
var piazada_t := -99.0


func _predio(arq: String, pos: Vector3, giro: float, escala: float, esconder: Array = [], sem_colisao: Array = [], chao_colide := false, alcance := 0.0, caixa_so := false) -> Node3D:
	if not ResourceLoader.exists(Dados.modelo(arq)):
		return null
	var n: Node3D = load(Dados.modelo(arq)).instantiate()
	add_child(n)
	n.position = pos
	n.rotation.y = giro
	n.scale = Vector3.ONE * escala
	if alcance > 0.0 and not Dados.leve():   # longe da câmera não desenha
		for gi in n.find_children("*", "GeometryInstance3D", true, false):
			(gi as GeometryInstance3D).visibility_range_end = alcance
			(gi as GeometryInstance3D).visibility_range_end_margin = 15.0
	# (24/12) colisão já pronta num arquivo (ferramentas/colisao_predios.gd): montar na hora travava o jogo
	var pronta := arq.replace(".glb", "_colisao.res")
	if caixa_so or ResourceLoader.exists(pronta):
		var corpo := StaticBody3D.new()
		var col := CollisionShape3D.new()
		if caixa_so:
			var cx := _caixa_de(n)
			var bx := BoxShape3D.new()
			bx.size = Vector3(1.8, 1.3, 4.5)
			col.shape = bx
			col.position = Vector3(0, 0.65, 0)
			corpo.position = Vector3(cx.get_center().x, pos.y, cx.get_center().z)
			corpo.rotation.y = giro
		else:
			col.shape = load(pronta)
			corpo.position = pos
			corpo.rotation.y = giro
		corpo.add_child(col)
		add_child(corpo)
		return n
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var nome := str(m.name) + " " + str(m.get_parent().name)
		var some := false
		for e in esconder:
			if nome.contains(e):
				some = true
		if some:
			m.visible = false
			continue
		if m.mesh == null:
			continue
		var b: AABB = m.global_transform * m.get_aabb()
		if b.size.length() < 0.5 or (b.size.y < 0.12 and b.position.y < 0.2 and not chao_colide):
			continue
		var pula := false
		for e in sem_colisao:
			if nome.contains(e):
				pula = true
		if pula:
			continue   # chão: a física usa o chão reto da cidade (sem degrau)
		var corpo := StaticBody3D.new()
		var col := CollisionShape3D.new()
		col.shape = m.mesh.create_trimesh_shape()
		corpo.add_child(col)
		add_child(corpo)
		corpo.global_transform = m.global_transform
	if Dados.leve():
		Dados.juntar(n, 0.0, true)
		if alcance > 0.0:
			for gi in n.find_children("*", "GeometryInstance3D", true, false):
				(gi as GeometryInstance3D).visibility_range_end = alcance
	return n


func _predios() -> void:
	# posto (no lugar do posto de verdade do mapa)
	if mapa.tem("posto"):
		var px := mapa.xf("posto")
		longe.por(px.origin, [Dados.modelo("res://modelos/cenario/posto.glb"), "res://modelos/cenario/posto_colisao.res"], func():
			if _predio("res://modelos/cenario/posto.glb", px.origin + Vector3(0, 0.035, 0), px.basis.get_euler().y, 0.65, [], [], true, 260.0) != null:
				for lx in [-3.5, 3.5]:   # luz da cobertura das bombas
					var lp := OmniLight3D.new()
					lp.light_color = Color("f4f7ff")
					lp.light_energy = 2.4
					lp.omni_range = 15.0
					lp.position = px * Vector3(lx, 3.6, -0.7)
					add_child(lp)
					var ls := Hora._spot(Color("f4f8ff"), 9.0, 9.0, 66.0, 140.0)      # (30/12) à noite o posto é o lugar mais claro da rua
					ls.position = px * Vector3(lx, 4.0, -0.7)
					ls.rotation.x = -PI / 2.0
					add_child(ls)
					Hora.so_noite(ls))
	# encontro: galpão aberto num terrenão de verdade, de frente pra rua
	if mapa.tem("hangar"):
		_galpao(mapa.xf("hangar"))
	# (v37) concessionária DRAFAEL MOTORS (antes DROPS CAR) feita no próprio jogo (o modelo antigo vinha bugado e com logos de montadoras)
	if mapa.tem("concessionaria"):
		var cc := Concessionaria.new()
		cc.name = "Concessionaria"
		cc.m = self
		add_child(cc)
		concessionaria = cc
	# delegacia "É o Frank": no lugar da PMPR do mapa, com a lombada e o policial na frente
	del_xf = _xf_delegacia()
	var esc := float(mapa.dados["delegacia"].get("escala", 1.0)) if mapa.tem("delegacia") else 1.0
	var dl := del_xf * Vector3(-60, -1.2 * esc, -6.4)   # o pátio do prédio fica 1,2 m acima da base do modelo
	longe.por(dl, [Dados.modelo("res://modelos/cenario/delegacia_frank.glb")], func():
		if _predio("res://modelos/cenario/delegacia_frank.glb", dl, del_xf.basis.get_euler().y, esc, [], [], false, 300.0) != null:
			_placa_delegacia(Transform3D(del_xf.basis.scaled(Vector3.ONE * esc), dl))
		_chao_do_policial.call_deferred())
	longe.por(dl, [Dados.modelo("res://modelos/cenario/viatura.glb")], func():
		_predio("res://modelos/cenario/viatura.glb", del_xf * Vector3(-74.0, 0.02, -15.0), 0.25 + del_xf.basis.get_euler().y, 1.0, [], [], false, 120.0, true))
	# o policial
	policial = Node3D.new()
	add_child(policial)
	policial.position = del_xf * POLICIAL
	policial.rotation.y = del_xf.basis.get_euler().y   # olhando pra rua
	var mod := Pessoa.criar(Policia.ARQ_POLICIAL, 1.8)
	policial.add_child(mod)
	var ap := mod.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap and ap.has_animation("drops/parado"):
		ap.play("drops/parado")
	longe.gente(policial, 200.0)
	balao = Label3D.new()
	balao.text = "PIAZADA DO DIABO!"
	balao.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	balao.font_size = 72
	balao.outline_size = 18
	balao.modulate = Color("ffd400")
	balao.outline_modulate = Color(0, 0, 0)
	balao.pixel_size = 0.006
	balao.position = Vector3(0, 2.45, 0)
	balao.no_depth_test = true
	balao.visible = false
	policial.add_child(balao)
	_chao_do_policial.call_deferred()


## leva o "mapa velho" da delegacia (lombada em x = -60 na rua z = 0) pro lugar real
## nome da delegacia: no lugar do letreiro do prédio e numa placa azul na grade da frente
func _placa_delegacia(x: Transform3D) -> void:
	var fachada := Label3D.new()
	fachada.text = "DELEGACIA É O FRANK"
	fachada.font_size = 160
	fachada.outline_size = 18
	fachada.pixel_size = 0.0065 * x.basis.get_scale().x
	fachada.modulate = Color(0.12, 0.25, 0.62)
	fachada.outline_modulate = Color(1, 1, 1)
	fachada.position = x * Vector3(-5.6, 1.2 + 9.6, -19.75)
	fachada.rotation.y = x.basis.orthonormalized().get_euler().y
	add_child(fachada)
	var placa := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(7.0, 1.3, 0.08)
	placa.mesh = bx
	var mp := StandardMaterial3D.new()
	mp.albedo_color = Color(0.08, 0.2, 0.55)
	mp.roughness = 0.5
	placa.material_override = mp
	placa.position = x * Vector3(-9.0, 1.2 + 3.4, 0.25)
	placa.rotation.y = x.basis.orthonormalized().get_euler().y
	add_child(placa)
	var t := Label3D.new()
	t.text = "POLÍCIA CIVIL\nDELEGACIA É O FRANK"
	t.font_size = 72
	t.outline_size = 0
	t.pixel_size = 0.007
	t.modulate = Color(1, 1, 1)
	t.position = Vector3(0, 0, 0.05)
	placa.add_child(t)


## galpão aberto do encontro: piso de concreto, pilares de aço e telhado de duas águas (sem parede)
const GALPAO_X := 26.0
const GALPAO_Z := 33.0
var galpao_xf := Transform3D.IDENTITY
var som_galpao: AudioStreamPlayer3D
func _galpao(hx: Transform3D) -> void:
	galpao_xf = hx
	var raiz := Node3D.new()
	raiz.name = "Galpao"
	add_child(raiz)
	raiz.transform = hx
	var aco := StandardMaterial3D.new()
	aco.albedo_color = Color(0.2, 0.21, 0.23)
	aco.metallic = 0.6
	aco.roughness = 0.45
	var telha := StandardMaterial3D.new()
	telha.albedo_color = Color(0.62, 0.64, 0.66)
	telha.metallic = 0.5
	telha.roughness = 0.5
	telha.cull_mode = BaseMaterial3D.CULL_DISABLED
	var conc := Texturas.material("garage_floor", 2.5, Color(1.05, 1.05, 1.05), 0.9)
	var faixa := StandardMaterial3D.new()
	faixa.albedo_color = Color(1.0, 0.82, 0.1)
	faixa.roughness = 0.6
	var luz := StandardMaterial3D.new()
	luz.albedo_color = Color(1, 1, 1)
	luz.emission_enabled = true
	luz.emission = Color(1.0, 0.95, 0.85)
	luz.emission_energy_multiplier = 3.0
	var caixa := func(tam: Vector3, pos: Vector3, mat: Material, giro := Vector3.ZERO, colide := false) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = tam
		mi.mesh = bm
		mi.material_override = mat
		mi.position = pos
		mi.rotation = giro
		mi.visibility_range_end = 400.0
		raiz.add_child(mi)
		if colide:
			var sb := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			sh.size = tam
			cs.shape = sh
			sb.add_child(cs)
			sb.position = pos
			sb.rotation = giro
			raiz.add_child(sb)
	var BEIRAL := 8.5
	var CUMEEIRA := 11.5
	# piso (um pouco acima do chão) com faixa amarela na borda
	var hmin := 1e9
	var hmax := -1e9
	for ix in range(-8, 9):
		for iz in range(-10, 11):
			var pg := hx * Vector3(ix * (GALPAO_X + 0.5) / 8.0, 0, iz * (GALPAO_Z + 0.5) / 10.0)
			var hh := mapa.altura(pg.x, pg.z) - hx.origin.y
			hmin = minf(hmin, hh)
			hmax = maxf(hmax, hh)
	# v32: piso sólido (com colisão), rente ao terreno: antes ele ficava 10 cm acima do chão de verdade
	# e o carro/pessoa afundava nele (o chão que segurava era o terreno lá embaixo)
	var topo_piso := hmax + 0.025
	caixa.call(Vector3(GALPAO_X * 2.0 + 1.0, 0.5, GALPAO_Z * 2.0 + 1.0), Vector3(0, topo_piso - 0.25, 0), conc, Vector3.ZERO, true)
	for s in [-1.0, 1.0]:
		caixa.call(Vector3(0.25, 0.01, GALPAO_Z * 2.0), Vector3(s * (GALPAO_X - 1.2), topo_piso + 0.004, 0), faixa)
	# paredes: laterais com as fotos dos projetos (até 4,5 m, em cima fica aberto) e o fundo com a logo da Drops
	var reboco := Texturas.material("painted_concrete_02", 3.0, Color(0.5, 0.5, 0.54), 1.0)
	var ALT_PAREDE := 4.5
	var painel := func(tex: String, tam: Vector2, pos: Vector3, giro_y: float) -> void:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = tam
		q.mesh = qm
		var mt := StandardMaterial3D.new()
		mt.albedo_texture = load(tex)
		mt.roughness = 0.85
		mt.emission_enabled = true          # grafite aparece mesmo à noite (tinta "viva")
		mt.emission_texture = mt.albedo_texture
		mt.emission_energy_multiplier = 0.22
		mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		q.material_override = mt
		q.position = pos
		q.rotation.y = giro_y
		q.visibility_range_end = 260.0
		raiz.add_child(q)
	for s in [-1.0, 1.0]:
		caixa.call(Vector3(0.3, ALT_PAREDE, GALPAO_Z * 2.0 + 0.6), Vector3(s * (GALPAO_X + 0.4), topo_piso + ALT_PAREDE / 2.0, 0), reboco, Vector3.ZERO, true)
	# (v38) paredes laterais só com as fotos dos projetos da Drops (sem grafite atrás), cada foto uma vez
	# (v40) painéis gigantes (7,2 m), cada um no meio de um vão entre pilares
	var fotos := [[-1.0, -20.62, 1], [-1.0, -4.12, 2], [-1.0, 12.38, 3], [1.0, -12.38, 4], [1.0, 4.12, 5]]   # lado, z, foto
	var alt_foto := 7.2
	for fq in fotos:
		var sx: float = fq[0]
		var qd := Barracao.quadro_foto("res://modelos/cenario/projeto_%d.jpg" % fq[2], alt_foto)
		raiz.add_child(qd)
		qd.position = Vector3(sx * (GALPAO_X + 0.18), topo_piso + 0.45 + alt_foto / 2.0, fq[1])
		qd.rotation.y = -sx * PI / 2.0
	caixa.call(Vector3(GALPAO_X * 2.0 + 1.1, BEIRAL, 0.3), Vector3(0, topo_piso + BEIRAL / 2.0, -GALPAO_Z - 0.4), reboco, Vector3.ZERO, true)
	painel.call("res://modelos/cenario/mural_drops.jpg", Vector2(GALPAO_X * 2.0, GALPAO_X * 2.0 * 340.0 / 2048.0), Vector3(0, topo_piso + GALPAO_X * 340.0 / 2048.0 + 0.1, -GALPAO_Z - 0.24), 0.0)
	# pilares e tesouras (pórticos a cada ~8 m)
	var n_port := 9
	for i in n_port:
		var z := -GALPAO_Z + i * (GALPAO_Z * 2.0) / (n_port - 1)
		for s in [-1.0, 1.0]:
			caixa.call(Vector3(0.45, BEIRAL, 0.45), Vector3(s * GALPAO_X, BEIRAL / 2.0, z), aco, Vector3.ZERO, true)
			var meio: Vector3 = Vector3(s * GALPAO_X / 2.0, (BEIRAL + CUMEEIRA) / 2.0, z)
			var incl: float = atan2(CUMEEIRA - BEIRAL, GALPAO_X)
			caixa.call(Vector3(GALPAO_X + 0.6, 0.45, 0.3), meio, aco, Vector3(0, 0, -s * incl))
			caixa.call(Vector3(GALPAO_X, 0.18, 0.2), Vector3(s * GALPAO_X / 2.0, BEIRAL + 0.2, z), aco)   # banzo de baixo
			for k in 4:   # diagonais da tesoura
				var xx: float = s * (k + 0.5) * GALPAO_X / 4.0
				var ytop: float = BEIRAL + (CUMEEIRA - BEIRAL) * (1.0 - absf(xx) / GALPAO_X)
				caixa.call(Vector3(0.12, ytop - BEIRAL, 0.12), Vector3(xx, (ytop + BEIRAL) / 2.0 + 0.1, z), aco)
	# telhado de duas águas
	var incl2 := atan2(CUMEEIRA - BEIRAL, GALPAO_X)
	var largura := sqrt(GALPAO_X * GALPAO_X + (CUMEEIRA - BEIRAL) * (CUMEEIRA - BEIRAL)) + 1.5
	for s in [-1.0, 1.0]:
		caixa.call(Vector3(largura, 0.06, GALPAO_Z * 2.0 + 3.0), Vector3(s * (GALPAO_X / 2.0 + 0.5), (BEIRAL + CUMEEIRA) / 2.0 + 0.35, 0), telha, Vector3(0, 0, -s * incl2))
	# calhas laterais (vigas ao longo do galpão)
	for s in [-1.0, 1.0]:
		caixa.call(Vector3(0.35, 0.5, GALPAO_Z * 2.0 + 1.0), Vector3(s * GALPAO_X, BEIRAL, 0), aco)
	# luminárias (sem luz de verdade pra não pesar: só 2 luzes no meio)
	for i in 6:
		var z := -GALPAO_Z + 6.0 + i * (GALPAO_Z * 2.0 - 12.0) / 5.0
		for x in [-9.0, 9.0]:
			caixa.call(Vector3(0.35, 0.08, 3.2), Vector3(x, BEIRAL - 0.1, z), luz)
	for z in [-12.0, 12.0]:
		var l := OmniLight3D.new()
		l.light_color = Color("ffe6c4")
		l.light_energy = 2.0
		l.omni_range = 28.0
		l.omni_attenuation = 0.8
		l.position = Vector3(0, BEIRAL - 0.6, z)
		raiz.add_child(l)
	Hora.festa(raiz, GALPAO_X, GALPAO_Z, BEIRAL, topo_piso)
	# letreiro na frente
	var nome := Label3D.new()
	nome.text = "ENCONTRO DROPS GARAGE"
	nome.font_size = 200
	nome.outline_size = 24
	nome.pixel_size = 0.008
	nome.modulate = Color(1.0, 0.85, 0.15)
	nome.outline_modulate = Color(0, 0, 0)
	nome.position = Vector3(0, BEIRAL + 1.3, GALPAO_Z + 0.3)
	raiz.add_child(nome)
	# o som do encontro: música tocando dentro do galpão (chegando perto você escuta)
	som_galpao = AudioStreamPlayer3D.new()
	som_galpao.stream = Dados.som_festa()
	som_galpao.unit_size = 14.0
	som_galpao.max_distance = 110.0
	som_galpao.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	som_galpao.volume_db = 4.0
	som_galpao.position = Vector3(0, 3.0, 0)
	raiz.add_child(som_galpao)
	Dados.caixa_de_som(som_galpao)


## música do jogo abaixa quando você chega no galpão (pra ouvir o som do encontro)
func _mixar_galpao() -> void:
	if som_galpao == null or Dados.musica == null:
		return
	var alvo: Node3D = pessoa if pe and pessoa else carro
	if alvo == null:
		return
	var d := alvo.global_position.distance_to(galpao_xf.origin)
	var f := clampf((d - 45.0) / 60.0, 0.0, 1.0)   # 0 dentro do galpão, 1 a mais de ~105 m
	var vol := lerpf(-40.0, 0.0, f)
	if oficina and oficina.dentro(alvo.global_position):
		vol = minf(vol, -14.0)   # na oficina: a música do jogo abaixa e dá pra ouvir a caixa de som
	if barracao and barracao.dentro(alvo.global_position):
		vol = minf(vol, -30.0)   # no barracão: o som do evento manda
	Dados.musica.volume_db = lerpf(Dados.musica.volume_db, vol + Dados.volume_db_extra(), 0.08)   # respeita a barra de volume


## carros na vitrine da concessionária (os mais novos)
func _xf_delegacia() -> Transform3D:
	if not mapa.tem("delegacia"):
		return Transform3D.IDENTITY
	var d: Dictionary = mapa.dados["delegacia"]
	var q := Vector3(d["rua"][0], float(d.get("nivel", 0.0)), d["rua"][2])
	var dir := Vector3(d["dir"][0], 0, d["dir"][2]).normalized()
	var lado := (Vector3(d["pos"][0], 0, d["pos"][2]) - q).normalized()
	var phi := atan2(-dir.z, dir.x)
	if (Basis(Vector3.UP, phi) * Vector3(0, 0, -1)).dot(lado) < 0.0:
		dir = -dir
		phi = atan2(-dir.z, dir.x)
	return Transform3D(Basis(Vector3.UP, phi), q) * Transform3D(Basis.IDENTITY, -DEL_LOMBADA_VELHA)


func _chao_do_policial() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var pp := del_xf * POLICIAL
	var q := PhysicsRayQueryParameters3D.create(pp + Vector3.UP * 3.0, pp + Vector3.DOWN * 1.0)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if not r.is_empty():
		policial.global_position.y = r["position"].y


## farda azul-marinho: pinta o corpo do modelo (do pescoço pra baixo) e põe um quepe
func _farda(mod: Node3D) -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float pescoco = 0.8;
varying float yy;
void vertex() { yy = VERTEX.y; }
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 farda = vec3(0.07, 0.11, 0.24) * (0.7 + l * 1.4);
	ALBEDO = yy < pescoco ? farda : c;
	ROUGHNESS = 0.85;
}
"""
	for mi in mod.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var a := m.get_aabb()
		for i in m.mesh.get_surface_count():
			var orig := m.mesh.surface_get_material(i) as BaseMaterial3D
			var sm := ShaderMaterial.new()
			sm.shader = sh
			if orig:
				sm.set_shader_parameter("tex", orig.albedo_texture)
			sm.set_shader_parameter("pescoco", a.position.y + a.size.y * 0.83)
			m.set_surface_override_material(i, sm)
	# quepe na cabeça (preso no osso da cabeça pra acompanhar)
	var esq := mod.find_child("*", true, false) as Node
	for n in mod.find_children("*", "Skeleton3D", true, false):
		esq = n
	if esq is Skeleton3D:
		var sk := esq as Skeleton3D
		var osso := -1
		for b in sk.get_bone_count():
			if sk.get_bone_name(b).to_lower().contains("headtop"):
				osso = b
		if osso >= 0:
			var preso := BoneAttachment3D.new()
			sk.add_child(preso)
			preso.bone_idx = osso
			var quepe := Node3D.new()
			preso.add_child(quepe)
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color("0d1630")
			mat.roughness = 0.6
			var copa := MeshInstance3D.new()
			var cil := CylinderMesh.new()
			cil.top_radius = 0.115
			cil.bottom_radius = 0.105
			cil.height = 0.09
			copa.mesh = cil
			copa.material_override = mat
			quepe.add_child(copa)
			var aba := MeshInstance3D.new()
			var cx := CylinderMesh.new()
			cx.top_radius = 0.075
			cx.bottom_radius = 0.075
			cx.height = 0.012
			aba.mesh = cx
			aba.material_override = mat
			aba.position = Vector3(0, -0.04, 0.08)
			aba.scale = Vector3(1.3, 1, 1)
			quepe.add_child(aba)
			_por_quepe.call_deferred(quepe, sk, osso)


func _por_quepe(quepe: Node3D, sk: Skeleton3D, osso: int) -> void:
	await get_tree().process_frame
	var topo: Vector3 = sk.global_transform * sk.get_bone_global_pose(osso).origin
	quepe.global_transform = Transform3D(policial.global_basis, topo + Vector3(0, -0.035, 0))


## passou na lombada da delegacia: o policial grita
func _policial(dt: float, vel: float) -> void:
	if policial == null:
		return
	if balao.visible:
		balao_t -= dt
		if balao_t <= 0.0:
			balao.visible = false
	var p := carro.global_position
	var l := del_xf.affine_inverse() * p
	if absf(l.x - (POLICIAL.x - 3.6)) < 1.6 and absf(l.z) < 7.5 and absf(vel) > 1.0 and tempo - piazada_t > 4.0:
		piazada_t = tempo
		balao.visible = true
		balao_t = 2.8
		# vira pro carro
		var d := p - policial.global_position
		policial.rotation.y = atan2(d.x, d.z)


# ---------------------------------------------------------------- lombadas
static func perfil_lombada(d: float) -> float:
	var t := d / LOMB_L
	if absf(t) >= 1.0:
		return 0.0
	return LOMB_H * (1.0 - t * t) * (1.0 - t * t * 0.15)


func altura_lombada(x: float, z: float) -> float:
	var h := 0.0
	for b in lombadas:
		var rx: float = x - float(b[0])
		var rz: float = z - float(b[1])
		if absf(rx) > 15.0 or absf(rz) > 15.0:
			continue
		var d: float = rx * float(b[2]) + rz * float(b[3])
		if absf(d) >= LOMB_L:
			continue
		if absf(-rx * float(b[3]) + rz * float(b[2])) > float(b[4]):
			continue
		h = maxf(h, perfil_lombada(d) + 0.02 * minf(1.0, (1.0 - absf(d) / LOMB_L) * 6.0))     # a lombada desenhada fica 2 cm acima do chão
	return h


func _lombadas() -> void:
	var img := Image.create(256, 64, false, Image.FORMAT_RGB8)
	img.fill(Color("e8c200"))
	for x in 256:
		for y in 64:
			if int(x + y) % 48 < 24:
				img.set_pixel(x, y, Color("151515"))
	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.7
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var lista: Array = mapa.dados.get("lombadas", []).duplicate()
	if mapa.tem("delegacia"):   # a lombada do policial
		var dl := del_xf * DEL_LOMBADA_VELHA
		var dd := del_xf.basis * Vector3(1, 0, 0)
		lista.append([dl.x, dl.z, dd.x, dd.z, float(mapa.dados["delegacia"]["hw"])])
	for l in lista:
		var hw: float = float(l[4])
		var largura := hw * 2.0 - 0.3
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var S := 12
		for i in S:
			var d0 := -LOMB_L + 2.0 * LOMB_L * i / S
			var d1 := -LOMB_L + 2.0 * LOMB_L * (i + 1) / S
			var a := Vector3(d0, perfil_lombada(d0) + 0.02, -largura / 2.0)
			var b := Vector3(d1, perfil_lombada(d1) + 0.02, -largura / 2.0)
			var c := Vector3(d1, perfil_lombada(d1) + 0.02, largura / 2.0)
			var e := Vector3(d0, perfil_lombada(d0) + 0.02, largura / 2.0)
			var ua := Vector2(0, float(i) / S)
			var ub := Vector2(0, float(i + 1) / S)
			var uc := Vector2(largura / 3.2, float(i + 1) / S)
			var ue := Vector2(largura / 3.2, float(i) / S)
			for p in [[a, ua], [b, ub], [c, uc], [a, ua], [c, uc], [e, ue]]:   # sentido horário visto de cima (senão some)
				st.set_uv(p[1])
				st.add_vertex(p[0])
		st.generate_normals()
		st.set_material(mat)
		# a lombada não é parede pra física: o carro passa por cima e a gente sobe as rodas e a lataria na mão
		var corpo := MeshInstance3D.new()
		var malha := st.commit()
		corpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(corpo)
		corpo.position = Vector3(float(l[0]), mapa.altura(float(l[0]), float(l[1])), float(l[1]))
		corpo.rotation.y = atan2(-float(l[3]), float(l[2]))
		# deita a lombada no chão (rua em subida/descida)
		var arr := malha.surface_get_arrays(0)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for vi in vs.size():
			var w := corpo.transform * Vector3(vs[vi].x, 0, vs[vi].z)
			vs[vi].y += mapa.altura(w.x, w.z) - corpo.position.y
		arr[Mesh.ARRAY_VERTEX] = vs
		var m2 := ArrayMesh.new()
		m2.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m2.surface_set_material(0, mat)
		corpo.mesh = m2
		lombadas.append([float(l[0]), float(l[1]), float(l[2]), float(l[3]), hw])


# ---------------------------------------------------------------- faísca, fumaça e sons
func _efeitos() -> void:
	faisca = load("res://scripts/faiscas.gd").new()
	faisca.name = "Faiscas"
	add_child(faisca)
	faisca.iniciar(self)
	direcao.iniciar(self)
	queima = load("res://scripts/burnout.gd").new()
	queima.name = "Burnout"
	add_child(queima)
	queima.iniciar(self)
	som_raspa = AudioStreamPlayer3D.new()
	som_raspa.bus = &"Efeitos"
	som_raspa.stream = _som("res://audio/raspada.mp3", true)
	if som_raspa.stream == null:
		som_raspa.stream = _ruido(0.35, 0.35, 2600.0, true)
	som_raspa.volume_db = 2.0
	som_raspa.unit_size = 8.0
	add_child(som_raspa)
	if RoncoMotor.existe():
		ronco = RoncoMotor.new()
		add_child(ronco)
	som_motor = AudioStreamPlayer3D.new()
	som_motor.bus = &"VolMotor"
	som_motor.stream = _som("res://audio/motor.ogg", true)
	som_motor.unit_size = 10.0
	som_motor.volume_db = -12.0
	add_child(som_motor)
	som_pneu = AudioStreamPlayer3D.new()
	som_pneu.bus = &"Efeitos"
	som_pneu.stream = RoncoMotor._laco("pneu.wav") if RoncoMotor.existe() else _som("res://audio/pneu.ogg", true)
	som_pneu.unit_size = 10.0
	som_pneu.volume_db = -60.0
	add_child(som_pneu)
	som_partida = AudioStreamPlayer3D.new()
	som_partida.bus = &"VolMotor"
	som_partida.stream = _som("res://audio/partida.ogg", false)
	som_partida.unit_size = 10.0
	som_partida.volume_db = -4.0
	add_child(som_partida)


## textura redonda e macia pra faísca (sem quadradinho)
func _bolinha() -> ImageTexture:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for x in 32:
		for y in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 15.5
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	return ImageTexture.create_from_image(img)


func _nova_fumaca() -> CPUParticles3D:
	var f := CPUParticles3D.new()
	f.emitting = false
	f.amount = 40
	f.lifetime = 1.4
	f.direction = Vector3(0, 1, 0)
	f.spread = 35.0
	f.initial_velocity_min = 0.4
	f.initial_velocity_max = 1.2
	f.gravity = Vector3(0, 0.5, 0)
	f.scale_amount_min = 1.0
	f.scale_amount_max = 2.6
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.3))
	curva.add_point(Vector2(1, 1.0))
	f.scale_amount_curve = curva
	var g := Gradient.new()
	g.set_color(0, Color(0.85, 0.85, 0.9, 0.35))
	g.set_color(1, Color(0.85, 0.85, 0.9, 0.0))
	f.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(0.6, 0.6)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = CarroVisual._brilho()
	q.material = m
	f.mesh = q
	return f


## efeito de som de arquivo (laço = repete enquanto estiver tocando)
func _som(arq: String, laco: bool) -> AudioStream:
	if not ResourceLoader.exists(arq):
		return null
	var st: AudioStream = load(arq)
	if st is AudioStreamMP3:
		(st as AudioStreamMP3).loop = laco
	elif st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = laco
	return st


## som de ar / raspada feito na hora (chiado)
func _ruido(dur: float, decai: float, corte: float, laco := false) -> AudioStreamWAV:
	var hz := 22050
	var n := int(dur * hz)
	var dados_b := PackedByteArray()
	dados_b.resize(n * 2)
	var y := 0.0
	var a := clampf(corte / hz * 6.28, 0.0, 1.0)
	for i in n:
		var t := float(i) / n
		y += (randf_range(-1.0, 1.0) - y) * a
		var env := pow(1.0 - t, decai) if not laco else 1.0
		var v := int(clampf(y * env * 1.6, -1.0, 1.0) * 30000)
		dados_b.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = hz
	w.data = dados_b
	if laco:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = n
	return w


# ---------------------------------------------------------------- carro
func _criar_carro(pos: Vector3, giro: float) -> void:
	if dentro:
		dentro.sair()                    # o carro velho vai embora: solta o vidro e a cabeça antes
	if oficina:
		oficina.rodas_no_lugar()   # (30/12) roda tirada fica no chão da oficina: carro novo vem com as dele
	if carro:
		for sp in [som_raspa, som_motor, som_pneu, som_partida, ronco]:
			if sp and sp.get_parent() == carro:
				sp.reparent(self, false)
		carro.queue_free()
	rodas.clear()
	fumaca.clear()
	dados = Dados.carro()
	cfg = Dados.cfg()
	AR_MAX = CarroVisual.rebaixo_max(dados, cfg)
	rebaixo = float(cfg.get("rebaixo", 10.0))
	ar_alvo = rebaixo
	rebaixo_t = float(cfg.get("rebaixo_tras", rebaixo))
	ar_alvo_t = rebaixo_t
	rodas_vis.clear()
	var axF := float(dados["axF"])
	var axR := float(dados["axR"])
	carro = VehicleBody3D.new()
	if mapa:
		mapa.alvo = carro   # (conserto) trocou de carro: a cidade continua carregando em volta do carro novo
	carro.mass = 1150.0
	carro.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	carro.center_of_mass = Vector3(0, 0.0, (axF + axR) / 2.0)
	carro.angular_damp = 0.6
	add_child(carro)
	carro.global_position = pos
	carro.rotation.y = giro
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(float(dados["W"]) + 0.1, 0.45, axF - axR + 1.5)
	col.shape = box
	col.position = Vector3(0, 0.42, (axF + axR) / 2.0)
	carro.add_child(col)
	visual = CarroVisual.new()
	corpo_vis = Node3D.new()
	corpo_vis.name = "CorpoVis"
	_susp["ok"] = false
	carro.add_child(corpo_vis)
	_tem_xf = false
	corpo_vis.add_child(visual)
	visual.montar(dados, cfg, false)
	visual.garantir_sucata()   # (19/12) carro na sua mão chega acabado pra reformar
	cfg = visual.c
	for i in 4:
		var frente := i < 2
		var lado := -1.0 if i % 2 == 0 else 1.0
		var w := VehicleWheel3D.new()
		w.position = Vector3(lado * visual.x_roda_eixo(frente), 0.0, axF if frente else axR)
		w.use_as_steering = frente
		w.use_as_traction = not frente
		w.wheel_radius = visual.raio()
		w.wheel_rest_length = 0.12
		w.suspension_travel = 0.1
		w.suspension_stiffness = 45.0
		w.suspension_max_force = 9000.0
		w.damping_compression = 0.9
		w.damping_relaxation = 1.3
		w.wheel_friction_slip = 2.4 if frente else 2.1
		w.wheel_roll_influence = 0.2
		carro.add_child(w)
		rodas.append(w)
		var rv := visual.nova_roda(lado, i)
		corpo_vis.add_child(rv)
		rv.position = w.position
		rodas_vis.append(rv)
		# (fumaça de roda: só no burnout e no drift de freio de mão, scripts/burnout.gd)
	visual.suspensao = SuspensaoCarro.montar(visual, rodas_vis)
	_farois_da_hora()
	som_raspa.reparent(carro, false)
	som_raspa.position = Vector3.ZERO
	for sp in [som_motor, som_pneu, som_partida, ronco]:
		if sp:
			sp.reparent(carro, false)
			sp.position = Vector3(0, 0.6, float(dados["axF"]) * 0.8) if sp != som_pneu else Vector3(0, 0.3, 0)
	if ronco:
		ronco.position = Vector3(0, 0.35, float(dados["axR"]) - 0.7)   # quem ronca é o escape, atrás
	cam_pos = carro.global_position - carro.global_basis.z * 7.0 + Vector3.UP * 2.5
	_ar_texto()
	if motorista == null:
		motorista = Motorista.new(self)
		add_child(motorista)
	motorista.carro_novo()
	_cor_botao_luz()      # carro novo chega de luz apagada


# ---------------------------------------------------------------- física / direção
## (24/12) trava o carro no lugar (elevador de carro, dinamômetro). A tecla chega ENTRE dois passos da física, e o carro
## ainda faz uma conta com o passo anterior: se travar ali (massa zero), o giro dele vira "infinito" e, ao soltar, o jogo
## congelava. Então fora do passo da física só anota, e trava no começo do próximo passo.
var _prender := false
func prender_carro() -> void:
	if carro == null:
		return
	carro.linear_velocity = Vector3.ZERO
	carro.angular_velocity = Vector3.ZERO
	if Engine.is_in_physics_frame():
		carro.freeze = true
		_prender = false
	else:
		_prender = true


func soltar_carro() -> void:
	_prender = false
	if carro == null:
		return
	carro.freeze = false
	carro.linear_velocity = Vector3.ZERO
	carro.angular_velocity = Vector3.ZERO      # os dois: sem zerar o giro, sobrava o "infinito"
	carro.sleeping = false


## proteção: se um dia a física do carro der número inválido, ele volta pro último lugar bom em vez de travar o jogo
var _xf_bom := Transform3D.IDENTITY
var _t_bom := 0.0
func _conferir_fisica(dt: float) -> bool:
	var x := carro.global_transform
	var ok := x.origin.is_finite() and x.basis.x.is_finite() and x.basis.y.is_finite() and x.basis.z.is_finite()
	if ok and carro.linear_velocity.is_finite() and carro.angular_velocity.is_finite():
		_t_bom -= dt
		if _t_bom <= 0.0:
			_t_bom = 0.5
			_xf_bom = x
		return true
	push_warning("carro com número inválido na física: voltou pro último lugar bom")
	if ok:
		carro.linear_velocity = Vector3.ZERO
		carro.angular_velocity = Vector3.ZERO
	else:
		_criar_carro(_xf_bom.origin + Vector3.UP * 0.3, _xf_bom.basis.get_euler().y)
	return false


func _physics_process(dt: float) -> void:
	if _teste and OS.has_environment("DROPS_VIGIA"):
		Leveza.vigiar()
	if carro == null:
		return
	if _prender:
		_prender = false
		carro.linear_velocity = Vector3.ZERO
		carro.angular_velocity = Vector3.ZERO
		carro.freeze = true
	if not _conferir_fisica(dt):
		return
	var xf_agora := carro.global_transform
	if not _tem_xf or xf_agora.origin.distance_to(_xf_cur.origin) > 6.0:   # teleporte: não "voa" até lá
		_xf_cur = xf_agora
		_t_batida = 1.0          # (e a parada do teleporte não conta como batida)
		_vel_ant = carro.linear_velocity
	_xf_ant = _xf_cur
	_xf_cur = xf_agora
	_tem_xf = true
	tempo += dt
	if _teste:
		_roteiro_teste()
	if not pe and not (congelado or foto or mapa_aberto):
		_ancora_ok = false
	if (congelado or foto or mapa_aberto) and not pe:
		_vel_ant = carro.linear_velocity
		carro.engine_force = 0.0
		carro.brake = 60.0
		carro.steering = 0.0
		_freio_de_mao()
		_suspensao(dt)
		return
	if oficina and oficina.elev:                             # (24/12) plataforma do segundo andar (com ou sem carro em cima)
		oficina.elev.passo(dt)
		if oficina.elev.ativo or (oficina.elev.levando() and not pe):
			_vel_ant = Vector3.ZERO
			carro.engine_force = 0.0
			carro.steering = 0.0
			_suspensao(dt)
			return
	if oficina and oficina.dina and oficina.dina.ativo:      # (24/12) no dinamômetro o carro não anda: só a roda gira
		_vel_ant = Vector3.ZERO
		carro.engine_force = 0.0
		carro.steering = 0.0
		oficina.dina.passo(dt)
		_suspensao(dt)
		return
	if pe:
		_vel_ant = carro.linear_velocity
		carro.engine_force = 0.0
		carro.brake = 40.0
		carro.steering = 0.0
		_freio_de_mao()
		for f in fumaca:
			f.emitting = false
		_suspensao(dt)
		_a_pe(dt)
		return
	_desgaste_rodando(dt)
	var frente := carro.global_basis.z
	var vel := carro.linear_velocity.dot(frente)
	var acel := maxf(Input.get_action_strength("acelerar"), _acel_teste)
	var freio := Input.get_action_strength("frear")
	if visual:
		visual.frear(freio > 0.0)   # luz de freio
	var mt: Array = Dados.MOTOR[clampi(int(cfg.get("motor", 0)), 0, Dados.MOTOR.size() - 1)]   # preparação do motor
	var forca := 3400.0 * float(dados.get("acc", 8.5)) / 8.5 * float(mt[2])
	var vmax := float(dados.get("vmax", 50)) * 0.9 * float(mt[3])
	carro.brake = 0.0
	carro.engine_force = 0.0
	if acel > 0.0 or freio > 0.0:
		carro.sleeping = false             # (31/12) carro parado há tempo "dorme" na física e às vezes não sentia o acelerador
	if acel > 0.0:
		carro.engine_force = forca * acel if vel < vmax else 0.0
	elif freio > 0.0:
		if vel > 1.0:
			# (22/11) freio mais forte: freio nas rodas + ajuda que segura o carro (~0,9 g no talo),
			# aliviando bem no fim pra não dar tranco; só com as rodas no chão
			carro.brake = 45.0 * freio
			var no_chao := false
			for w in rodas:
				if w.is_in_contact():
					no_chao = true
					break
			if no_chao:
				var vh := Vector3(carro.linear_velocity.x, 0.0, carro.linear_velocity.z)
				var desac := 8.5 * freio * clampf(vh.length() / 3.0, 0.0, 1.0)
				carro.apply_central_force(-vh.normalized() * carro.mass * desac)
		else:
			carro.engine_force = -forca * 0.55 * freio
	else:
		carro.brake = 1.5
	# drift: freio de mão solta a traseira, dá um empurrão no giro e solta fumaça
	var mao := Input.is_action_pressed("freio_mao")
	var curva := Input.get_action_strength("esquerda") - Input.get_action_strength("direita")
	if _vira_teste != 0.0:
		curva = _vira_teste
	direcao.passo(dt, vel, acel, mao, curva)                          # (31/12) volante, aderência e ajuda: scripts/direcao.gd
	carro.engine_force *= direcao.divide()
	if ronco and vel > 1.0:
		carro.engine_force *= 1.07 * ronco.embreagem()                  # trocando de marcha o carro para de empurrar um instante
	carro.engine_force *= queima.passo(dt, vel, acel, mao, curva)      # (31/12) parado, de freio de mão e pé embaixo: burnout
	if mao and absf(vel) > 6.0:
		carro.apply_torque(Vector3.UP * curva * 2600.0)
	# caiu fora do mapa (bloco ainda carregando): volta pro chão
	if carro.global_position.y < mapa.altura(carro.global_position.x, carro.global_position.z) - 4.0:
		mapa.carregar_perto(carro.global_position)
		teletransportar(carro.global_position, carro.rotation.y)
		return
	# desvira sozinho
	if carro.global_basis.y.y < 0.35:
		virado_t += dt
		if virado_t > 1.5:
			_desvirar()
	else:
		virado_t = 0.0
	_suspensao(dt)
	_raspar(dt, vel)
	_sons_carro(dt, vel, acel, freio, mao)
	_policial(dt, vel)


## partida e depois o motor em marcha lenta
## (29/12) "a gente sai pra olhar o carro e ele continua andando na descida": o freio da física só segura a RODA, e o carro
## escorrega devagarinho na ladeira. Com o freio de mão puxado ele guarda o lugar onde parou e fica nele. Só no plano do
## chão: a suspensão (o app do celular a pé, o elevador) continua subindo e descendo normal
var _ancora := Vector3.ZERO
var _ancora_giro := 0.0
var _ancora_ok := false
func _freio_de_mao() -> void:
	if carro.freeze:
		_ancora_ok = false
		return
	var p := carro.global_position
	var giro := carro.global_basis.get_euler().y
	var v := carro.linear_velocity
	if not _ancora_ok or Vector2(p.x - _ancora.x, p.z - _ancora.z).length() > 0.5:   # acabou de parar, ou alguém levou o carro
		_ancora_ok = Vector2(v.x, v.z).length() < 0.6 and carro.global_basis.y.y > 0.5 and rodas.any(func(w): return w.is_in_contact())
		_ancora = p
		_ancora_giro = giro
		return
	var falta := Vector2(_ancora.x - p.x, _ancora.z - p.z) * 6.0
	falta = falta.limit_length(0.5)
	# SÓ EMPURRÃO de lado, nunca escrever a velocidade: escrever apaga o empurrão da suspensão daquele passo, e o carro
	# caía até a barriga encostar no chão, com as rodas enterradas (foto do dono, 29/12)
	carro.apply_central_impulse(Vector3(falta.x - v.x, 0.0, falta.y - v.z) * carro.mass * 0.6)
	var quer_w := clampf(wrapf(_ancora_giro - giro, -PI, PI) * 6.0, -0.5, 0.5)
	carro.apply_torque_impulse(Vector3.UP * (quer_w - carro.angular_velocity.y) * carro.mass * 0.9)


func _ligar_motor() -> void:
	_motor_ligado = true
	if ronco:
		ronco.ligar()
		return
	if som_partida and som_partida.stream:
		som_partida.play()
	if som_motor and som_motor.stream:
		som_motor.volume_db = -40.0
		get_tree().create_timer(0.7).timeout.connect(func():
			if som_motor and not pe:
				som_motor.play())


## (19/12) desceu do carro: o motor desliga (o ronco e o pneu paravam só quando o carro estava sendo
## atualizado, e a pé ele não é: ficava roncando com você andando pela oficina)
func _desligar_motor() -> void:
	_motor_ligado = false
	if ronco:
		ronco.desligar()
	for sp: AudioStreamPlayer3D in [som_motor, som_pneu]:
		if sp and sp.playing:
			var tw := create_tween()
			tw.tween_property(sp, "volume_db", -60.0, 0.35)
			tw.tween_callback(func(): if pe: sp.stop())


## ronco do motor: 5 marchas simuladas (a rotação sobe e cai a cada troca) + pneu cantando quando escorrega
func _sons_carro(dt: float, vel: float, acel: float, freio: float, mao: bool) -> void:
	if ronco:
		if not pe and _motor_ligado and not ronco.ligado:
			ronco.ligar()
		var prep: Array = Dados.MOTOR[clampi(int(cfg.get("motor", 0)), 0, Dados.MOTOR.size() - 1)]
		ronco.do_carro(dados, int(cfg.get("motor", 0)))
		if visual.painel:
			visual.painel.ligar(ronco.ligado)
		ronco.atualizar(dt, vel, maxf(10.0, float(dados.get("vmax", 50)) * 0.9 * float(prep[3])), 0.0 if pe else acel, mao, 0.0 if pe else queima.forca)
		_som_pneu(dt, vel, freio, mao)
		return
	if som_motor == null or som_motor.stream == null:
		return
	if pe:
		som_motor.volume_db = move_toward(som_motor.volume_db, -60.0, dt * 60.0)
		if som_motor.playing and som_motor.volume_db <= -59.0:
			som_motor.stop()
		som_pneu.volume_db = -60.0
		return
	if not som_motor.playing and _motor_ligado and not som_partida.playing:
		som_motor.play()
	var vmax := maxf(10.0, float(dados.get("vmax", 50)) * 0.9)
	var v := absf(vel)
	var alvo: float
	if v < 1.5:
		alvo = 0.12 + 0.55 * acel                       # parado: acelerou, sobe o giro
	else:
		var f := clampf(v / vmax, 0.0, 1.0) * 5.0
		var marcha := minf(floorf(f), 4.0)
		var dentro := f - marcha
		alvo = 0.3 + 0.65 * dentro * (0.75 if marcha == 0.0 else 1.0)
		alvo += 0.1 * acel
	_rpm = move_toward(_rpm, alvo, dt * (3.5 if alvo > _rpm else 2.2))
	som_motor.pitch_scale = 0.6 + _rpm * 1.4   # motor.ogg: 4 cilindros a ~1800 rpm (feito no computador, ver LEIA-ME)
	som_motor.volume_db = move_toward(som_motor.volume_db, -15.0 + 7.0 * acel + 4.0 * _rpm, dt * 40.0)
	_som_pneu(dt, vel, freio, mao)


## pneu: de lado (drift/curva escorregando), freio de mão ou freada forte
func _som_pneu(dt: float, vel: float, freio: float, mao: bool) -> void:
	if pe:
		som_pneu.volume_db = -60.0
		som_pneu.stop()
		return
	var v := absf(vel)
	var lado := absf(carro.linear_velocity.dot(carro.global_basis.x))
	var canta := 0.0
	if v > 5.0:
		canta = clampf((lado - 2.0) / 4.0, 0.0, 1.0)
		if mao:
			canta = maxf(canta, 0.8)
		if freio > 0.7 and v > 9.0:
			canta = maxf(canta, 0.6)
	var qf: float = queima.forca                    # (31/12) burnout: mais grosso que o drift, subindo e descendo um pouquinho
	var vol := lerpf(-50.0, -10.0, canta)
	if qf > 0.05:
		vol = maxf(vol, lerpf(-24.0, -8.0, sqrt(qf)))
		som_pneu.position.z = float(dados["axF"] if queima.tracao == "D" else dados["axR"])
	som_pneu.volume_db = move_toward(som_pneu.volume_db, vol, dt * 90.0)
	som_pneu.pitch_scale = 0.9 + canta * 0.2 if qf <= 0.05 or canta > 0.3 else 0.70 + 0.16 * qf + 0.025 * sin(tempo * 7.3) + 0.015 * sin(tempo * 17.0)
	if som_pneu.volume_db > -45.0 and not som_pneu.playing:
		som_pneu.play()
	elif som_pneu.volume_db <= -49.0 and som_pneu.playing:
		som_pneu.stop()


## (29/12, "a roda entra dentro da rua") o que aparece da suspensão neste passo e no anterior: a tela mostra o meio do caminho
var _susp := {"ok": false, "y": [0.0, 0.0, 0.0, 0.0], "vira": [0.0, 0.0, 0.0, 0.0], "giro": 0.0, "extra": [0.0, 0.0], "corpo": Vector3.ZERO}
var _susp_ant := {}
var _y_solta: Array[float] = [0.0, 0.0, 0.0, 0.0]


## altura do centro de cada roda (no espaço do carro) pra ela encostar certinho no chão que aparece. A física do Godot informa a
## roda uns 4 cm mais baixa do que ela está, e era isso que enfiava o pneu no asfalto. Aqui o chão é medido em três pontos
## embaixo do pneu (meio, frente e trás): em guia e rampa a roda sobe rolando, em vez de atravessar
func _altura_das_rodas() -> Array[float]:
	if carro.freeze:                             # preso no elevador de carro ou no rolo: fica como estava quando prendeu
		return _y_solta
	var res: Array[float] = []
	var t := carro.global_transform
	var esp := get_world_3d().direct_space_state
	var R := visual.raio()
	var cima := t.basis.y.normalized()
	for i in rodas.size():
		var w := rodas[i]
		var melhor := w.position.y               # no ar: pendurada na mola
		var pra_frente := t.basis.z.normalized().rotated(cima, carro.steering if i < 2 else 0.0)
		var base := t * Vector3(w.position.x, 0.35, w.position.z)
		for dz: float in [0.0, 0.5, -0.5]:
			var o := base + pra_frente * dz * R
			var q := PhysicsRayQueryParameters3D.create(o, o - cima * (0.7 + R), 1, [carro.get_rid()])
			var hit := esp.intersect_ray(q)
			if not hit.is_empty() and not hit["collider"] is CharacterBody3D:
				melhor = maxf(melhor, 0.35 - o.distance_to(hit["position"]) + R * sqrt(1.0 - dz * dz) - 0.004)
		res.append(minf(melhor, 0.2))
	_y_solta = res
	return res


## põe rodas e lataria entre o passo anterior (0) e o atual (1)
func _por_suspensao(f: float) -> void:
	if not _susp["ok"] or _susp_ant.is_empty() or visual == null:
		return
	for i in mini(4, rodas_vis.size()):
		var r := rodas_vis[i]
		if not is_instance_valid(r):
			continue
		r.position.y = lerpf(_susp_ant["y"][i], _susp["y"][i], f)
		r.rotation = Vector3(0, lerpf(_susp_ant["vira"][i], _susp["vira"][i], f), 0)
		var gn := r.find_child("gira", true, false) as Node3D
		if gn:
			gn.rotation.x = fmod(lerpf(_susp_ant["giro"], _susp["giro"], f) + lerpf(_susp_ant["extra"][i >> 1], _susp["extra"][i >> 1], f), TAU)
	var a: Vector3 = _susp_ant["corpo"]
	var b: Vector3 = _susp["corpo"]
	visual.corpo.rotation.x = lerpf(a.x, b.x, f)
	visual.corpo.rotation.z = lerpf(a.z, b.z, f)
	visual.corpo.position.y = lerpf(a.y, b.y, f)


func _suspensao(dt: float) -> void:
	if ar_dir != 0:
		AR_MAX = CarroVisual.rebaixo_max(dados, visual.c)
		if eixo != 2:
			ar_alvo = clampf(ar_alvo + ar_dir * dt * 14.0, AR_MIN, AR_MAX)
		if eixo != 1:
			ar_alvo_t = clampf(ar_alvo_t + ar_dir * dt * 14.0, AR_MIN, AR_MAX)
	var antes := rebaixo + rebaixo_t * 1000.0
	rebaixo = move_toward(rebaixo, ar_alvo, dt * 16.0)
	rebaixo_t = move_toward(rebaixo_t, ar_alvo_t, dt * 16.0)
	if absf(rebaixo + rebaixo_t * 1000.0 - antes) > 0.001:
		ar_som_t = 0.35   # segura o chiado um pouquinho depois que para
		if not som_ar.playing:
			som_ar.volume_db = -4.0
			som_ar.play()
		_ar_texto()
	else:
		ar_som_t -= dt
		if som_ar.playing and ar_som_t <= 0.0:
			som_ar.volume_db -= dt * 60.0   # some aos poucos (sem corte seco)
			if som_ar.volume_db < -40.0:
				som_ar.stop()
	var chao_r := _altura_das_rodas()
	var media := (chao_r[0] + chao_r[1] + chao_r[2] + chao_r[3]) / 4.0
	_susp_ant = _susp.duplicate(true)
	# em cima da lombada: cada roda sobe o tanto da lombada e a lataria acompanha (inclina)
	var hs: Array[float] = []
	var t := carro.global_transform
	# giro da roda pela velocidade (a roda que aparece não fica pendurada na roda da física: sem balanço)
	if absf(giro_roda) > 6000.0:
		giro_roda = fmod(giro_roda, TAU)
		_susp_ant["giro"] = giro_roda
	giro_roda += (carro.linear_velocity.dot(carro.global_basis.z) if rolo_vel == 0.0 else rolo_vel) / maxf(0.1, visual.raio()) * dt
	_susp["giro"] = giro_roda
	for e in 2:                                              # (31/12) burnout: a roda que puxa gira a mais que o chão
		if absf(queima.extra[e]) > 6000.0:
			queima.extra[e] = fmod(queima.extra[e], TAU)
			_susp_ant["extra"][e] = queima.extra[e]
		_susp["extra"][e] = queima.extra[e]
	var off_elev := elev_y - 0.07 * clampf(elev_y / 0.3, 0.0, 1.0)
	for i in rodas.size():
		var w := rodas[i]
		var g: Vector3 = t * w.position
		var h := altura_lombada(g.x, g.z)
		hs.append(h)
		if i < rodas_vis.size():
			var r := rodas_vis[i]
			var xr := signf(w.position.x) * visual.x_roda_eixo(i < 2, rebaixo if i < 2 else rebaixo_t)   # baixou muito: roda pra dentro do para-lama
			var quer := chao_r[i] + h + off_elev + rolo_y
			_susp["y"][i] = lerpf(_susp["y"][i], quer, 0.85 if quer > _susp["y"][i] else 0.5) if _susp["ok"] else quer   # sobe na hora (não entra na guia), desce macio
			_susp["vira"][i] = carro.steering if i < 2 else 0.0
			r.position = Vector3(xr, _susp["y"][i], w.position.z)
	# dianteira e traseira: cada eixo desce o seu tanto
	var hf := (hs[0] + hs[1]) / 2.0 - visual.rebaixo_eixo(true, rebaixo)
	var hr := (hs[2] + hs[3]) / 2.0 - visual.rebaixo_eixo(false, rebaixo_t)
	if rolo_gas > 0.001:                                     # no rolo: a força agacha a traseira e o motor faz tremer
		hf += 0.012 * rolo_gas + randf_range(-1.0, 1.0) * 0.0015 * rolo_gas
		hr -= 0.022 * rolo_gas
	if queima.forca > 0.02:                                  # (31/12) burnout: levanta o bico, senta a traseira e pula na mola
		var qf: float = queima.forca
		var pula := (sin(tempo * 61.0) * 0.6 + randf_range(-1.0, 1.0)) * 0.0045 * qf
		hf += 0.013 * qf + (pula if queima.tracao != "T" else pula * 0.35)
		hr -= 0.018 * qf - (pula if queima.tracao != "D" else pula * 0.35)
	var sobe := (hf + hr) / 2.0
	var cr: Vector3 = _susp["corpo"]            # inclinação (x, z) e altura da lataria
	cr.x = lerpf(cr.x, -atan((hf - hr) / (float(dados["axF"]) - float(dados["axR"]))), 0.5)
	cr.z = lerpf(cr.z, atan(((hs[1] + hs[3]) - (hs[0] + hs[2])) / 2.0 / (visual.x_roda() * 2.0)), 0.5)
	_bater_som()
	var alt_c := media - float(dados["wy"]) + sobe
	cr.y = lerpf(cr.y, alt_c, 0.3) if _susp["ok"] else alt_c
	_susp["corpo"] = cr
	if not _susp["ok"]:
		_susp["ok"] = true
		_susp_ant = _susp.duplicate(true)
	_por_suspensao(1.0)
	visual.neon_luz.position.y = media - visual.raio() + 0.12
	visual.neon_chao.position.y = media - visual.raio() + 0.015
	# elevador da oficina: a lataria e as rodas sobem (as rodas ficam um pouco penduradas, suspensão esticada)
	visual.position.y = elev_y + rolo_y


## (fase 2) desgaste de verdade: batida forte amassa (no lado que bateu), rodar suja, e carro sujo e amassado
## enferruja devagar. Tudo sai na oficina (cabine: LAVAR / LIXAR / DESAMASSAR).
var _vel_ant := Vector3.ZERO
var _rodado := 0.0
var _t_batida := 0.0

func _desgaste_rodando(dt: float) -> void:
	var v := carro.linear_velocity
	var dv := _vel_ant - v
	_vel_ant = v
	_t_batida = maxf(0.0, _t_batida - dt)
	dv.y = 0.0   # (21/11) lombada, meio-fio e pulo não contam como batida: só o tranco pro lado/pra frente
	var choque := dv.length()
	if choque > 7.5 and _t_batida <= 0.0:   # antes 4 m/s (~15 km/h): qualquer tranco amassava
		_t_batida = 0.6
		var loc: Vector3 = carro.global_basis.inverse() * dv.normalized()   # pra onde a batida empurrou (no carro)
		var peca := "carro"
		if loc.z > 0.6:
			peca = "PCA"    # bateu de frente (a velocidade pra frente sumiu)
		elif loc.z < -0.6:
			peca = "PTR"    # bateram atrás
		else:
			var lado := "L" if loc.x > 0.0 else "R"
			peca = "PF" + lado
		var quanto := clampf((choque - 7.5) * 0.045, 0.03, 0.28)
		if not visual.pecas.has(peca):
			quanto *= 0.45   # carro sem peças separadas (G3...): a batida ia pro carro inteiro; amassa bem menos
		_amassar(peca, quanto)
	_rodado += v.length() * dt
	if _rodado > 500.0:   # a cada meio quilômetro
		_rodado = 0.0
		var dg: Dictionary = (Dados.cfg().get("desgaste", {}) as Dictionary).duplicate(true)
		var c: Dictionary = dg.get("carro", {})
		c["s"] = minf(0.85, float(c.get("s", 0.0)) + 0.012)
		dg["carro"] = c
		for id in dg:
			var p: Dictionary = dg[id]
			if float(p.get("a", 0.0)) > 0.2 and float(c["s"]) > 0.4:
				p["f"] = minf(0.6, float(p.get("f", 0.0)) + 0.005)   # amassado + sujeira = ferrugem aparecendo
		_salvar_desgaste(dg)


func _amassar(peca: String, quanto: float) -> void:
	var dg: Dictionary = (Dados.cfg().get("desgaste", {}) as Dictionary).duplicate(true)
	if not visual.pecas.has(peca):
		peca = "carro"
	var p: Dictionary = dg.get(peca, visual.desgaste(peca) if peca != "carro" else {})
	p["a"] = minf(1.0, float(p.get("a", 0.0)) + quanto)
	dg[peca] = p
	_salvar_desgaste(dg)
	if quanto > 0.1:
		toast("BATEU! " + ("AMASSOU O CARRO" if peca == "carro" else "AMASSOU: " + visual.nome_peca(peca)), 1.4)


func _salvar_desgaste(dg: Dictionary) -> void:
	Dados.mudar("desgaste", dg)
	cfg = Dados.cfg()
	visual.c["desgaste"] = dg
	visual._aplicar_cores_pecas()


## pula no grave quando o som tá ligado e a música tocando
func _bater_som() -> void:
	Dados.timbre_do_som(str(cfg.get("som", "off")))
	var g: float = Dados.grave if musica.playing else 0.0
	visual.bater(g)   # só o cone do sub bate (30j: o carro não pula mais com a música)
	visual.pulsar_neon(g)


## o assoalho encostou na lombada? (a raspada por estar baixo, na guia e na freada é conta do faiscas.gd)
func _raspar(dt: float, vel: float) -> void:
	var pior := 0.0
	var onde_z := 0.0
	var c0 := carro.global_position
	if lombadas.any(func(b): return absf(c0.x - float(b[0])) < 15.0 and absf(c0.z - float(b[1])) < 15.0):      # sem lombada perto não precisa olhar os 21 pontos
		var meia := float(dados["W"]) / 2.0 - 0.3
		for lx in [-meia, 0.0, meia]:
			for k in 7:
				var lz := lerpf(visual.tras_z + 0.4, visual.frente_z - 0.4, k / 6.0)
				var p: Vector3 = visual.corpo.global_transform * Vector3(lx, visual.piso, lz)
				var h := altura_lombada(p.x, p.z)
				if h <= 0.0:
					continue
				var entra: float = mapa.altura(p.x, p.z) + h - p.y + 0.03      # o escapamento fica uns 3 cm abaixo do assoalho
				if entra > pior:
					pior = entra
					onde_z = lz
	if pior > 0.004 and absf(vel) > 0.6:
		carro.brake = maxf(carro.brake, 2.0 + pior * 40.0)  # segura um pouquinho, sem parar o carro
		tremor = maxf(tremor, minf(0.22, pior * 2.5 + 0.05))
	faisca.passo(dt, vel, pior, onde_z)
	var f: float = faisca.forca
	if faisca.emitting:
		tremor = maxf(tremor, 0.035 * f)
		raspa_som_t = 0.12   # toca pelo menos um pedacinho mesmo na lombada rápida
		som_raspa.volume_db = move_toward(som_raspa.volume_db, lerpf(-26.0, -5.0, sqrt(f)), dt * 220.0)
		if not som_raspa.playing:
			som_raspa.volume_db = -30.0
			som_raspa.play(randf_range(0.6, 2.6))
	elif som_raspa.playing:
		raspa_som_t -= dt
		if raspa_som_t <= 0.0:
			som_raspa.volume_db -= dt * 110.0
			if som_raspa.volume_db < -40.0:
				som_raspa.stop()


func _desvirar() -> void:
	virado_t = 0.0
	var p := carro.global_position + Vector3.UP * 1.0
	var giro := carro.rotation.y
	carro.linear_velocity = Vector3.ZERO
	carro.angular_velocity = Vector3.ZERO
	carro.global_transform = Transform3D(Basis(Vector3.UP, giro), p)


# ---------------------------------------------------------------- câmera
var _memf := 0
## DROPS_TEMPOS=1: imprime a cada 2 s quanto tempo os scripts e a física gastam por quadro (pra achar o que pesa)
var _tp := [0.0, 0.0, 0.0, 0]
func _tempos(dt: float) -> void:
	_tp[0] += Performance.get_monitor(Performance.TIME_PROCESS)
	_tp[1] += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	_tp[2] += dt
	_tp[3] += 1
	if _tp[2] >= 2.0:
		print("TEMPOS process=%.2fms fisica=%.2fms nos=%d objetos=%d corpos=%d" % [_tp[0] / _tp[3] * 1000.0, _tp[1] / _tp[3] * 1000.0,
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT),
			Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)])
		_tp = [0.0, 0.0, 0.0, 0]


## (22/12) o "olho" se acostuma: dentro da oficina/barracão a imagem fecha um pouco, na rua abre (leva ~1,5 s)
var _ceu_real := false
func _adaptar_olho(dt: float) -> void:
	if ambiente == null or cam == null or (not _ceu_real and (not Dados.leve() or Dados.grafico_alto())):
		return
	var p := cam.global_position
	var dentro: bool = (oficina != null and oficina.dentro(p, 6.0)) or (barracao != null and barracao.dentro(p))
	var alvo := Hora.expo_dentro() if dentro else Hora.expo_rua()
	if not _ceu_real and not Hora.noite():   # (28/12) navegador e celular no gráfico LEVE: sem sombra, o sol atravessava o telhado e estourava a cabine
		alvo = 0.62 if dentro else 0.88
		if sol_luz != null:
			sol_luz.light_energy = lerpf(sol_luz.light_energy, 0.12 if dentro else 1.15, 1.0 - exp(-dt * 1.8))
	if Hora.noite() and sol_luz:       # a lua não faz sombra: dentro de casa ela apaga
		sol_luz.light_energy = lerpf(sol_luz.light_energy, 0.0 if dentro else 0.10, 1.0 - exp(-dt * 1.8))
	ambiente.tonemap_exposure = lerpf(ambiente.tonemap_exposure, alvo, 1.0 - exp(-dt * 1.8))


func _process(dt: float) -> void:
	_mixar_galpao()
	_adaptar_olho(dt)
	if OS.has_environment("DROPS_MEM"):   # medição de desempenho (só no teste)
		_memf += 1
		if _memf == 120:
			print("MEM video=", Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6, " prims=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " draws=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			var grupos := {}
			for mi in find_children("*", "MeshInstance3D", true, false):
				var m := mi as MeshInstance3D
				if not (m.mesh is ArrayMesh) or not m.is_visible_in_tree():
					continue
				var d := cam.global_position.distance_to(m.global_position)
				if m.visibility_range_end > 0.0 and d > m.visibility_range_end:
					continue
				var t := 0
				for s2 in m.mesh.get_surface_count():
					t += m.mesh.surface_get_array_index_len(s2) / 3
				var top: Node = m
				var guard := 0
				while top.get_parent() != null and top.get_parent() != self and guard < 60:
					top = top.get_parent()
					guard += 1
				var k := str(top.name) + ":" + str(top.get_class())
				grupos[k] = grupos.get(k, 0) + t
			var ks := grupos.keys()
			ks.sort_custom(func(a, b): return grupos[a] > grupos[b])
			for k in ks.slice(0, 15):
				print("MEMG ", k, " ", grupos[k])
			get_tree().quit()
	if carro == null:
		return
	if Input.is_action_just_pressed("trocar_carro") and not (motorista and motorista.ocupado()) and not (oficina and (oficina.dina.ativo or oficina.elev.ativo or oficina.elev.andando)) and not (oficina and oficina.mao and oficina.mao.ativo) and not Carregando.ativo():
		Carregando.durante(_proximo_carro, "Trazendo o carro")
		return
	_interpolar_carro()
	if motorista:
		motorista.quadro(dt)
	var quer_dentro: bool = primeira_pessoa and not pe and not foto and intro <= 0.0 and not usar_cam_teste and motorista != null and motorista.fase == "dirige" \
			and not (oficina and (oficina.dina.ativo or oficina.elev.ativo or oficina.elev.andando))
	if dentro.ligada and not quer_dentro:
		dentro.sair()
		cam.fov = 62.0
	if usar_cam_teste:
		cam.global_transform = cam_teste
		return
	if oficina and oficina.dina and (oficina.dina.camera(dt) or oficina.elev.camera(dt)):
		if toast_t > 0.0:
			toast_t -= dt
			toast_l.modulate.a = clampf(toast_t / 0.4, 0.0, 1.0)
		return
	if Input.is_physical_key_pressed(KEY_Q):
		ar_dir = -1
	elif Input.is_physical_key_pressed(KEY_E) and not pe:
		ar_dir = 1
	elif not (botoes["ar_sobe"] as Button).button_pressed and not (botoes["ar_desce"] as Button).button_pressed:
		ar_dir = 0
	if Input.is_physical_key_pressed(KEY_V):
		cam_yaw = 0.0
	_volante(dt)
	if toast_t > 0.0:
		toast_t -= dt
		toast_l.modulate.a = clampf(toast_t / 0.4, 0.0, 1.0)
	if sonda and carro and sonda.is_inside_tree() and sonda.global_position.distance_to(carro.global_position) > 25.0:
		sonda.global_position = carro.global_position + Vector3.UP * 1.5
	if OS.has_environment("DROPS_TEMPOS"):
		_tempos(dt)
	# a oficina agora é de andar dentro (de carro ou a pé); o menu do carro só abre pelo botão GARAGEM
	_atualizar_hud_mapa(dt)
	if foto:
		_camera_foto()
		return
	if pe:
		if motorista and motorista.camera(dt):
			return
		if oficina and oficina.camera(dt):
			return
		var quer_1p: bool = primeira_pessoa and pessoa != null
		if quer_1p != _em_1p:
			_em_1p = quer_1p
			pessoa.olhar_fixo = quer_1p
			pessoa.corpo_visivel(not quer_1p)
		if _em_1p:
			pessoa.mira_yaw = ape_yaw + PI
			_camera_1p()
			return
		_camera_pe(dt)
		return
	var foco := xf_liso.origin + Vector3.UP * 0.9
	# saindo da oficina: câmera de frente, do lado aberto do pátio
	if intro > 0.0:
		# começo: câmera mostrando o carro dentro da oficina (sem andar sozinho)
		intro -= dt
		var tt := smoothstep(0.0, 1.0, clampf(1.0 - intro / 2.5, 0.0, 1.0))
		var cp := mapa.drops_ponto(CAM_SAIDA_LOCAL.lerp(CAM_SAIDA_FIM, tt))
		cam.global_position = cp
		cam.look_at(foco, Vector3.UP)
		cam_pos = cp
		if Input.get_action_strength("acelerar") > 0.0 or Input.get_action_strength("frear") > 0.0:
			intro = 0.0
		return
		if false:
			Input.action_release("acelerar")
			# freia na rua pra não atravessar até a casa da frente
			if carro.linear_velocity.dot(carro.global_basis.z) > 1.2 and intro > 0.0:
				Input.action_press("frear", 0.7)
				_intro_freio = true
			else:
				Input.action_release("frear")
		return
	if _intro_freio:
		_intro_freio = false
		Input.action_release("frear")
	if quer_dentro:
		dentro.quadro(dt)
		return
	var frente := xf_liso.basis.z
	frente.y = 0.0
	frente = frente.normalized().rotated(Vector3.UP, cam_yaw)
	var alvo := xf_liso.origin - frente * 6.8 + Vector3.UP * 2.4
	# não deixa a câmera atravessar parede: puxa pra perto do carro
	var ray := PhysicsRayQueryParameters3D.create(foco, alvo)
	ray.exclude = [carro.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		alvo = foco + (Vector3(hit["position"]) - foco) * 0.85
	cam_pos = cam_pos.lerp(alvo, 1.0 - exp(-dt * 6.0))
	var sacode := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * tremor * 0.12
	tremor = maxf(0.0, tremor - dt * 1.5)
	cam.global_position = cam_pos + sacode
	cam.look_at(foco + frente * 2.5, Vector3.UP)


## coloca a parte que aparece do carro na posição "entre dois passos da física" (tira a tremedeira/travadinha)
func _interpolar_carro() -> void:
	if carro == null or corpo_vis == null:
		return
	if not _tem_xf:
		xf_liso = carro.global_transform
		corpo_vis.transform = Transform3D()
		return
	var f := clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
	if OS.get_environment("DROPS_LISO") == "0":
		f = 1.0
		_xf_ant = carro.global_transform
		_xf_cur = carro.global_transform
	if carro.freeze and _xf_ant == _xf_cur and _xf_cur == carro.global_transform:      # (30h) preso e parado: a conta de baixo treme no arredondamento, e a sombra era refeita todo quadro
		xf_liso = _xf_cur
		corpo_vis.transform = Transform3D()
	else:
		xf_liso = _xf_ant.interpolate_with(_xf_cur, f)
		corpo_vis.transform = carro.global_transform.affine_inverse() * xf_liso
	_por_suspensao(f)


func _unhandled_input(e: InputEvent) -> void:
	if oficina and oficina.mao and oficina.mao.ativo:
		return   # (18/12) pintando com a pistola: o mouse é a mira
	# arrastar na parte de cima da tela gira a câmera (e ela fica ali)
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed and (foto or t.position.y < get_viewport().get_visible_rect().size.y * 0.62) and arrasto_id < 0:
			arrasto_id = t.index
		elif not t.pressed and t.index == arrasto_id:
			arrasto_id = -1
	elif e is InputEventScreenDrag:
		var d := e as InputEventScreenDrag
		if foto and d.index == arrasto_id:
			foto_yaw -= d.relative.x * 0.008
			foto_pitch = clampf(foto_pitch + d.relative.y * 0.005, -0.05, 1.2)
		elif d.index == arrasto_id:
			if pe:
				ape_yaw = wrapf(ape_yaw - d.relative.x * 0.008, -PI, PI)
				if _em_1p:
					ape_pitch = clampf(ape_pitch - d.relative.y * 0.006, -1.3, 1.2)
			else:
				cam_yaw = wrapf(cam_yaw - d.relative.x * 0.008, -PI, PI)
				if dentro.ligada:
					dentro.olhar(d.relative.y * 0.005)


func teletransportar(pos: Vector3, giro: float, ao_chao := true) -> void:
	if pe:
		entrar_carro_ja()
	intro = 0.0
	Input.action_release("acelerar")
	Input.action_release("frear")
	mapa.carregar_perto(pos)
	if longe:
		longe.ja(pos)
	if ao_chao:
		pos = mapa.no_chao(pos, 0.6)
	_tem_xf = false
	carro.linear_velocity = Vector3.ZERO
	carro.angular_velocity = Vector3.ZERO
	carro.global_transform = Transform3D(Basis(Vector3.UP, giro), pos)
	cam_yaw = 0.0
	cam_pos = pos - Vector3(sin(giro), 0, cos(giro)) * 7.0 + Vector3.UP * 2.5


func entrar_carro_ja() -> void:
	if motorista and motorista.ocupado():
		motorista.pular()
	if not pe:
		return
	if pessoa:
		pessoa.global_position = carro.global_position
	entrar_carro(true)


# ---------------------------------------------------------------- modo foto
func entrar_foto() -> void:
	foto = true
	var alvo: Node3D = pessoa if pe else carro
	foto_yaw = alvo.global_rotation.y + 2.4
	foto_pitch = 0.15
	foto_dist = 5.5 if not pe else 3.2
	hud.visible = false
	if foto_ui == null:
		_montar_foto_ui()
	foto_ui.visible = true
	foto_previa.visible = false


func sair_foto() -> void:
	foto = false
	hud.visible = true
	foto_ui.visible = false
	cam.fov = 62.0
	if carro:
		cam_pos = cam.global_position


func _camera_foto() -> void:
	var alvo: Vector3 = (pessoa.global_position + Vector3.UP * 1.0) if pe else (carro.global_position + Vector3.UP * 0.6)
	var cp := cos(foto_pitch)
	var p := alvo + Vector3(sin(foto_yaw) * cp, sin(foto_pitch), cos(foto_yaw) * cp) * foto_dist
	p.y = maxf(p.y, 0.25)
	cam.global_position = p
	cam.look_at(alvo, Vector3.UP)
	cam.fov = 50.0


func _montar_foto_ui() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 5
	add_child(camada)
	foto_ui = Control.new()
	foto_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	foto_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(foto_ui)
	var topo := HBoxContainer.new()
	topo.position = Vector2(26, 20)
	topo.add_theme_constant_override("separation", 12)
	foto_ui.add_child(topo)
	var sair := Button.new()
	sair.text = "SAIR"
	sair.focus_mode = Control.FOCUS_NONE
	sair.add_theme_font_size_override("font_size", 22)
	sair.pressed.connect(sair_foto)
	topo.add_child(sair)
	var tit := Label.new()
	tit.text = "MODO FOTO · arraste pra girar"
	tit.add_theme_font_size_override("font_size", 22)
	tit.add_theme_color_override("font_outline_color", Color.BLACK)
	tit.add_theme_constant_override("outline_size", 6)
	topo.add_child(tit)
	for par in [["−", 0.8], ["+", -0.8]]:
		var b := Button.new()
		b.text = par[0]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(56, 48)
		b.add_theme_font_size_override("font_size", 26)
		var passo: float = par[1]
		b.pressed.connect(func(): foto_dist = clampf(foto_dist + passo, 2.0, 14.0))
		topo.add_child(b)
	var tirar := Button.new()
	tirar.focus_mode = Control.FOCUS_NONE
	tirar.custom_minimum_size = Vector2(90, 90)
	var st := StyleBoxFlat.new()
	st.bg_color = Color.WHITE
	st.set_corner_radius_all(45)
	st.border_color = Color(1, 1, 1, 0.4)
	st.set_border_width_all(6)
	tirar.add_theme_stylebox_override("normal", st)
	tirar.add_theme_stylebox_override("hover", st)
	tirar.add_theme_stylebox_override("pressed", st)
	tirar.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	tirar.position = Vector2(-130, -45)
	tirar.pressed.connect(tirar_foto)
	foto_ui.add_child(tirar)
	foto_previa = TextureRect.new()
	foto_previa.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto_previa.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	foto_previa.set_anchors_preset(Control.PRESET_CENTER)
	foto_previa.size = Vector2(560, 320)
	foto_previa.position = Vector2(-280, -160)
	foto_previa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foto_ui.add_child(foto_previa)
	foto_aviso = Label.new()
	foto_aviso.add_theme_font_size_override("font_size", 20)
	foto_aviso.add_theme_color_override("font_color", AMARELO)
	foto_aviso.add_theme_color_override("font_outline_color", Color.BLACK)
	foto_aviso.add_theme_constant_override("outline_size", 6)
	foto_aviso.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	foto_aviso.position = Vector2(-400, -110)
	foto_aviso.size = Vector2(800, 80)
	foto_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foto_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foto_ui.add_child(foto_aviso)


## tira a foto da tela sem os botões, põe a marca da Drops no canto e salva em Imagens
func tirar_foto() -> void:
	foto_ui.visible = false
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	foto_ui.visible = true
	var logo: Image = (load("res://imagens/logo_drops_limpa.png") as Texture2D).get_image()
	if logo:
		if logo.is_compressed():
			logo.decompress()
		logo.convert(Image.FORMAT_RGBA8)
		img.convert(Image.FORMAT_RGBA8)
		var lw := int(img.get_width() * 0.16)
		logo.resize(lw, int(lw * float(logo.get_height()) / logo.get_width()), Image.INTERPOLATE_LANCZOS)
		var margem := int(img.get_width() * 0.02)
		img.blend_rect(logo, Rect2i(Vector2i.ZERO, logo.get_size()), Vector2i(img.get_width() - logo.get_width() - margem, img.get_height() - logo.get_height() - margem))
	var pasta := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if pasta == "" or not DirAccess.dir_exists_absolute(pasta):
		pasta = OS.get_user_data_dir()
	var nome := "DropsGarage_%s.png" % Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	var caminho := pasta.path_join(nome)
	var ok := img.save_png(caminho) == OK
	foto_previa.texture = ImageTexture.create_from_image(img)
	foto_previa.visible = true
	get_tree().create_timer(2.5).timeout.connect(func(): if foto_previa: foto_previa.visible = false)
	foto_aviso.text = ("FOTO SALVA EM:\n" + caminho) if ok else "NÃO CONSEGUI SALVAR A FOTO"
	get_tree().create_timer(3.0).timeout.connect(func(): if foto_aviso: foto_aviso.text = "")


# ---------------------------------------------------------------- a pé
## 'ja' = sem animação (testes e teleporte)
func descer(ja := _teste and not animar_porta) -> void:
	if pe or carro == null:
		return
	if carro.linear_velocity.length() > 1.5:
		toast("PARA O CARRO PRIMEIRO")
		return
	pe = true
	Input.action_release("acelerar")
	_desligar_motor()
	if not ja and motorista.sair(_desceu):
		_modo_hud()
		return
	motorista.levantar_ja()
	# desce do lado que tem espaço (dentro da oficina um lado é parede); sem espaço nos lados, desce atrás do carro
	var meio := carro.global_position + Vector3.UP * 0.9
	var ok := false
	# (24/12) na plataforma do elevador, com guarda-corpo dos lados: tenta mais colado no carro, e por último na frente
	var meia_l := float(dados["W"]) / 2.0
	for op in [[carro.global_basis.x, meia_l + 0.8], [-carro.global_basis.x, meia_l + 0.8], [-carro.global_basis.z, 3.2],
			[carro.global_basis.x, meia_l + 0.38], [-carro.global_basis.x, meia_l + 0.38], [carro.global_basis.z, 3.4]]:
		var dir: Vector3 = op[0]
		var dist: float = op[1]
		var alvo := meio + dir * dist
		var q := PhysicsRayQueryParameters3D.create(meio, alvo + dir * (0.4 if dist > meia_l + 0.5 else 0.28))
		q.exclude = [carro.get_rid(), pessoa.get_rid()]
		if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			pessoa.global_position = alvo - Vector3.UP * 0.6
			ok = true
			break
	if not ok:
		pessoa.global_position = carro.global_position + carro.global_basis.x * (float(dados["W"]) / 2.0 + 0.8) + Vector3.UP * 0.3
	pessoa.velocity = Vector3.ZERO
	ape_yaw = atan2(-carro.global_basis.z.x, -carro.global_basis.z.z)
	if visual.partes.has("portas"):
		visual.abrir("portas")
		get_tree().create_timer(1.1).timeout.connect(func(): if visual and visual.aberto("portas"): visual.abrir("portas"))
	_modo_hud()
	_montar_partes_ui()


var animar_porta := false      # (teste) DROPS_TESTE=porta mostra a animação; os outros testes descem e entram na hora

## acabou de sair do carro: a câmera continua de onde estava filmando
func _desceu() -> void:
	var c := cam.global_position - pessoa.global_position
	if Vector2(c.x, c.z).length() > 0.3:
		ape_yaw = atan2(c.x, c.z)
	_modo_hud()
	_montar_partes_ui()


func entrar_carro(ja := _teste and not animar_porta) -> void:
	if not pe:
		return
	if motorista.ocupado():
		motorista.pular()
		if not ja or not pe:
			return
	if oficina and not oficina.pode_entrar_no_carro():
		return
	if oficina and oficina.pintando:
		oficina.fechar_pintura()
	if oficina and oficina.mao and oficina.mao.ativo:
		oficina.mao.fechar()
	var trocou := false
	if historia and historia.perto_do_parado():   # (23/12) o seu carro parado: passa a usar ele
		if oficina and oficina.carro_alto:
			toast("DESCE O ELEVADOR ANTES DE TROCAR DE CARRO")
			return
		historia.trocar_pro_parado()
		trocou = true
	if not trocou and pessoa.global_position.distance_to(carro.global_position) > 4.0:
		toast("CHEGA PERTO DO CARRO")
		return
	if oficina and oficina.desm:
		oficina.desm.guardar_ja()   # peça na mão vai pro cavalete
	pessoa.dancar(false)
	if _em_1p:                      # em primeira pessoa o corpo estava escondido
		_em_1p = false
		pessoa.olhar_fixo = false
		pessoa.corpo_visivel(true)
	if not ja and motorista.entrar(_entrou):
		_modo_hud()
		return
	motorista.sentar()
	cam_pos = carro.global_position - carro.global_basis.z * 7.0 + Vector3.UP * 2.5
	_entrou()


## sentou e fechou a porta: liga o motor e devolve o volante
func _entrou() -> void:
	pe = false
	_ligar_motor()
	visual.fechar_tudo()
	cam_yaw = 0.0
	_modo_hud()


func _desenhar_mao() -> void:
	var s := cel_mao.size
	var pele := Color("c68a62")
	var sombra := Color("9c6744")
	# palma embaixo, polegar na esquerda, dedos na direita
	cel_mao.draw_rect(Rect2(Vector2(-30, s.y * 0.62), Vector2(s.x + 60, s.y * 0.5)), pele)
	cel_mao.draw_circle(Vector2(s.x * 0.5, s.y * 0.66), s.x * 0.62, pele)
	cel_mao.draw_set_transform(Vector2(-6, s.y * 0.5), -0.5, Vector2.ONE)
	cel_mao.draw_rect(Rect2(Vector2(-22, -18), Vector2(48, 120)), pele)
	cel_mao.draw_circle(Vector2(2, -18), 24, pele)
	cel_mao.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	for k in 4:
		var y := s.y * (0.34 + k * 0.1)
		cel_mao.draw_rect(Rect2(Vector2(s.x - 14, y), Vector2(34, 30)), pele)
		cel_mao.draw_circle(Vector2(s.x + 18, y + 15), 15, pele)
		cel_mao.draw_line(Vector2(s.x - 12, y + 30), Vector2(s.x + 26, y + 30), sombra, 2.0)


func _modo_hud() -> void:
	for n in carro_hud:
		(n as CanvasItem).visible = not pe
	ar_painel.visible = false
	_estilo_ar()


# ---------------------------------------------------------------- farol e barra limpa
var _luz_t := -9.0             # hora do último clique
var _luz_antes := false        # como o farol estava antes do primeiro clique
var _luz_efeito := 0

## um clique: farol e milha (na hora, sem esperar o segundo). Dois cliques seguidos: liga ou desliga a barra limpa.
## Com a barra limpa ligada, um clique troca o efeito
func clique_luz() -> void:
	var l: LuzesCarro = visual.luzes if visual else null
	if l == null or carro == null:
		return
	if pe and pessoa and pessoa.global_position.distance_to(carro.global_position) > 30.0:
		toast("CHEGA MAIS PERTO DO CARRO")
		return
	var agora := Time.get_ticks_msec() / 1000.0
	var dois := agora - _luz_t < 0.38
	_luz_t = -9.0 if dois else agora
	if dois:
		l.farol = _luz_antes
		l.efeito = _luz_efeito
		l.alternar_barra()
		toast(("BARRA LIMPA LIGADA · " + LuzesCarro.EFEITOS[l.efeito]) if l.barra else "BARRA LIMPA DESLIGADA", 1.8)
	else:
		_luz_antes = l.farol
		_luz_efeito = l.efeito
		if l.barra:
			toast(l.proximo_efeito(), 1.4)
		else:
			l.alternar_farol()
			toast((("FAROL E MILHA" if l.tem_milha else "FAROL") + (" LIGADO" if l.farol else " DESLIGADO")) + ("  ·  2 cliques: barra limpa" if l.farol else ""), 1.6)
	_cor_botao_luz()


func _cor_botao_luz() -> void:
	if not botoes.has("luz"):
		return
	var b: Button = botoes["luz"]
	var l: LuzesCarro = visual.luzes if visual else null
	var fundo := Color(0.05, 0.05, 0.07, 0.6)
	var borda := Color(1, 1, 1, 0.35)
	if l and l.barra:
		fundo = Color(0.45, 0.17, 0.02, 0.85)
		borda = Color(1.0, 0.5, 0.1, 1.0)
	elif l and l.farol:
		fundo = Color(0.30, 0.25, 0.02, 0.85)
		borda = AMARELO
	var e := _estilo(fundo, borda, 14)
	e.set_content_margin_all(8)
	for n in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(n, e)
	b.modulate = Color(1, 1, 1, 1.0 if l and l.acesa() else 0.8)


## suspensão a ar: no carro é o painel; a pé vira o app "DROPS AIR" no celular na mão do personagem
func _abrir_ar() -> void:
	if pe and pessoa and carro and pessoa.global_position.distance_to(carro.global_position) > 25.0:
		toast("CHEGA PERTO DO CARRO PRA USAR O APP", 2.0)
		return
	ar_painel.visible = not ar_painel.visible
	_estilo_ar()


func _estilo_ar() -> void:
	if ar_painel == null:
		return
	var cel := pe and ar_painel.visible
	cel_topo.visible = pe
	if pe:
		var e := StyleBoxFlat.new()
		e.bg_color = Color("10131a")
		e.border_color = Color("050506")
		e.set_border_width_all(11)
		e.border_width_top = 26
		e.border_width_bottom = 22
		e.set_corner_radius_all(34)
		e.content_margin_left = 22
		e.content_margin_right = 22
		e.content_margin_top = 38
		e.content_margin_bottom = 34
		e.shadow_color = Color(0, 0, 0, 0.5)
		e.shadow_size = 12
		ar_painel.add_theme_stylebox_override("panel", e)
		(cel_topo.get_node("conectado") as Label).text = "● conectado: " + str(dados["nome"])
		var tm := Time.get_time_dict_from_system()
		(cel_topo.get_node("hora") as Label).text = "%02d:%02d" % [tm["hour"], tm["minute"]]
	else:
		ar_painel.add_theme_stylebox_override("panel", _estilo(Color(0.04, 0.04, 0.06, 0.85), AMARELO, 12))
	if cel_mao:
		cel_mao.visible = false   # sem mão desenhada: só o celular
	if pe_botoes:
		pe_botoes.visible = pe and not cel   # celular na frente: esconde os botões de baixo enquanto mexe no app
	if minimapa:
		minimapa.visible = not cel           # o celular fica no lugar do minimapa (lateral direita)
	if pessoa:
		pessoa.segurar_celular(cel)
	_posicionar_botoes.call_deferred()
	stick.visible = pe and _com_toque()   # (23/12) no PC anda no WASD: o direcional de dedo só ocupava a tela
	pe_botoes.visible = pe
	partes_box.visible = pe and not visual.partes.is_empty()


func _com_toque() -> bool:
	# (o is_touchscreen_available() responde "sim" no PC, porque o projeto finge toque com o mouse)
	return Dados.celular() or OS.has_feature("web_android") or OS.has_feature("web_ios")


func _montar_partes_ui() -> void:
	for n in partes_box.get_children():
		n.queue_free()
	# (18/12) peça tirada na oficina: botão COLOCAR (o boneco busca no cavalete e monta sozinho)
	if oficina and oficina.desm:
		for id in visual.pecas:
			if visual.tem_peca(id) or not oficina.desm.tem_fora(id):
				continue
			var bc := Button.new()
			bc.text = "COLOCAR " + visual.nome_peca(id)
			bc.focus_mode = Control.FOCUS_NONE
			bc.custom_minimum_size = Vector2(0, 44)
			bc.add_theme_font_size_override("font_size", 17)
			var nc := _estilo(Color(0.1, 0.32, 0.12, 0.75), Color(0.6, 1, 0.6, 0.6))
			bc.add_theme_stylebox_override("normal", nc)
			bc.add_theme_stylebox_override("hover", nc)
			var pid: String = id
			bc.pressed.connect(func(): oficina.desm.colocar_direto(pid))
			partes_box.add_child(bc)
	for k in visual.partes:
		if visual.parte_fora(k):
			continue   # (fase 2) peça tirada na oficina: não tem o que abrir
		var b := Button.new()
		b.text = "ABRIR " + str(visual.partes[k]["nome"]).to_upper()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 44)
		b.add_theme_font_size_override("font_size", 17)
		var n := _estilo(Color(0.05, 0.05, 0.07, 0.6), Color(1, 1, 1, 0.35))
		b.add_theme_stylebox_override("normal", n)
		b.add_theme_stylebox_override("hover", n)
		var chave: String = k
		b.pressed.connect(func(): visual.abrir(chave))
		partes_box.add_child(b)


func _a_pe(_dt: float) -> void:
	var v := stick_v
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): v.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): v.y += 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): v.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): v.x += 1.0
	v = v.limit_length(1.0)
	var frente := Vector3(sin(ape_yaw + PI), 0, cos(ape_yaw + PI))
	var direita := Vector3(-frente.z, 0, frente.x)
	pessoa.olha = true                              # (23/12) a cabeça acompanha a câmera
	pessoa.olha_yaw = atan2(frente.x, frente.z)
	if motorista and motorista.ocupado():      # entrando ou saindo do carro: mexeu no direcional na hora de fechar a porta, já anda
		if v.length() > 0.3 and motorista.fase == "afasta" and motorista.t > 0.35:
			motorista.pular()
	elif not pessoa.ocupado():   # trabalhando na oficina: o boneco anda sozinho até a peça
		pessoa.desejo = frente * -v.y + direita * v.x
		pessoa.correndo = stick_v.length() > 0.92 or Input.is_physical_key_pressed(KEY_SHIFT)
	var perto := pessoa.global_position.distance_to(carro.global_position) < 4.0
	var no_meu: bool = historia != null and historia.perto_do_parado()
	(botoes["entrar"] as Button).text = "ENTRAR NO SEU CARRO" if no_meu and historia._parado_id in Dados.historia.get("garagem", []) \
		else ("ENTRAR NO CARRO DO CLIENTE" if no_meu else "ENTRAR NO CARRO")
	# (23/12) tela limpa: ENTRAR NO CARRO e ABRIR PORTAS só perto do carro e de mão vazia
	var maos: bool = oficina != null and oficina.posto != null and (oficina.posto.na_mao != "" or oficina.banco.na_mao or oficina.mao.ativo)
	maos = maos or (oficina != null and (oficina.pintando or oficina.rapido.ativo or oficina.rapido.aberto()))   # menu, escolha ou ceninha: tela limpa
	maos = maos or (motorista != null and motorista.ocupado())
	(botoes["entrar"] as Button).visible = (perto or no_meu) and not maos
	partes_box.visible = perto and not maos and not visual.partes.is_empty() and not (oficina and oficina.barra_aberta)
	(botoes["dancar"] as Button).button_pressed = pessoa.dancando


## (18/12) primeira pessoa na oficina: câmera nos olhos, pra mexer nas peças, rodas e no carro de perto
## troca pro próximo carro (pesado: monta o modelo novo; a tela de carregamento cobre)
func _proximo_carro() -> void:
	if carro == null:
		return
	Dados.proximo_carro(1)
	_criar_carro(carro.global_position + Vector3.UP * 0.8, carro.rotation.y)


func _camera_1p() -> void:
	var olho := pessoa.lisa() + Vector3.UP * (1.02 if pessoa.agachado else 1.62)
	olho += Vector3(-sin(ape_yaw), 0, -cos(ape_yaw)) * 0.1
	var dir := Vector3(-sin(ape_yaw) * cos(ape_pitch), sin(ape_pitch), -cos(ape_yaw) * cos(ape_pitch))
	cam_pos = olho
	cam.global_position = olho
	cam.look_at(olho + dir, Vector3.UP)


func _camera_pe(dt: float) -> void:
	var foco := pessoa.lisa() + Vector3.UP * 1.45
	var tras := Vector3(sin(ape_yaw), 0, cos(ape_yaw))
	var alvo := foco + tras * 3.6 + Vector3.UP * 0.7
	var ray := PhysicsRayQueryParameters3D.create(foco, alvo)
	ray.exclude = [pessoa.get_rid(), carro.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		alvo = foco + (Vector3(hit["position"]) - foco) * 0.85
	cam_pos = cam_pos.lerp(alvo, 1.0 - exp(-dt * 10.0))
	cam.global_position = cam_pos
	cam.look_at(foco, Vector3.UP)
	if Input.is_physical_key_pressed(KEY_LEFT) and Input.is_physical_key_pressed(KEY_SHIFT):
		ape_yaw += dt * 2.0


func _stick_input(e: InputEvent) -> void:
	var centro := stick.size / 2.0
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed and stick_id < 0:
			stick_id = t.index
		elif not t.pressed and t.index == stick_id:
			stick_id = -1
			stick_v = Vector2.ZERO
		if t.pressed and t.index == stick_id:
			stick_v = ((t.position - centro) / 80.0).limit_length(1.0)
	elif e is InputEventScreenDrag:
		var d := e as InputEventScreenDrag
		if d.index == stick_id:
			stick_v = ((d.position - centro) / 80.0).limit_length(1.0)
	stick_bola.position = centro - stick_bola.size / 2.0 + stick_v * 70.0
	stick.accept_event()


func _input(e: InputEvent) -> void:
	# (18/12 noite) PC: segurando o botão direito do mouse a câmera gira (qualquer lugar da tela)
	if e is InputEventMouseMotion and ((e as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_RIGHT) \
			and not foto and not (oficina and (oficina.pintando or (oficina.mao and oficina.mao.ativo))):
		var rel := (e as InputEventMouseMotion).relative
		if pe:
			ape_yaw = wrapf(ape_yaw - rel.x * 0.006, -PI, PI)
			if _em_1p:
				ape_pitch = clampf(ape_pitch - rel.y * 0.005, -1.3, 1.2)
		else:
			cam_yaw = wrapf(cam_yaw - rel.x * 0.006, -PI, PI)
			if dentro.ligada:
				dentro.olhar(rel.y * 0.004)
	if e is InputEventKey and e.pressed and not e.echo:
		var k := (e as InputEventKey).physical_keycode
		if oficina and oficina.dina and (oficina.dina.tecla(k) or oficina.elev.tecla(k)):
			return
		if k == KEY_F:
			if pe: entrar_carro()
			else: descer()
		elif k == KEY_E and pe and oficina:
			oficina.interagir()
		elif k == KEY_M and pe and oficina and not (oficina.mao and oficina.mao.ativo):
			oficina.alternar_barra()
		elif k == KEY_B and pe and oficina and oficina.banco:
			oficina.banco.tecla()
		elif k == KEY_F9 and OS.is_debug_build() and Dados.modo == "historia":   # (23/12) SÓ NO TESTE: sobe um nível
			Dados.ganhar_xp(Dados.xp_do_nivel(Dados.nivel() + 1) - int(Dados.historia.get("xp", 0)), "teste")
			if visual: visual._usar_reforma()
		elif k == KEY_L:   # (29/12) farol (um toque) e barra limpa (dois toques)
			clique_luz()
		elif k == KEY_N:   # (22/12) liga/desliga toda a música, em qualquer lugar
			Dados.tocar_musica(not Dados.som_ligado())
			toast("MÚSICA LIGADA (N desliga)" if Dados.musica_ligada else "MÚSICA DESLIGADA (N liga)", 1.4)
		elif k == KEY_V and not (oficina and oficina.mao and oficina.mao.ativo):
			mudar_camera(not primeira_pessoa)
			toast("PRIMEIRA PESSOA (V volta)" if primeira_pessoa else "CÂMERA NORMAL (V troca)", 1.2)
		elif k == KEY_ESCAPE and oficina and oficina.pintando:
			oficina.fechar_pintura()
		elif false and k == KEY_G and pe and pessoa:
			pessoa.dancar(not pessoa.dancando)


# ---------------------------------------------------------------- volante
func _volante(dt: float) -> void:
	if vol_id < 0:
		vol_ang *= exp(-dt * 9.0)
		if absf(vol_ang) < 0.002:
			vol_ang = 0.0
	volante.rotation = vol_ang
	if pe:
		return
	var v := clampf(vol_ang / 1.57, -1.0, 1.0)
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_RIGHT):
		return
	if v < -0.01:
		Input.action_press("esquerda", -v)
		Input.action_release("direita")
	elif v > 0.01:
		Input.action_press("direita", v)
		Input.action_release("esquerda")
	else:
		Input.action_release("esquerda")
		Input.action_release("direita")


func _volante_input(e: InputEvent) -> void:
	var centro := volante.size / 2.0
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed and vol_id < 0:
			vol_id = t.index
			vol_ultimo = (t.position - centro).angle()
		elif not t.pressed and t.index == vol_id:
			vol_id = -1
		volante.accept_event()
	elif e is InputEventScreenDrag:
		var d := e as InputEventScreenDrag
		if d.index != vol_id:
			return
		# a posição chega no espaço do volante já girado: desfaz o giro
		var p := (d.position - centro).rotated(vol_ang)
		var a := p.angle()
		var delta := wrapf(a - vol_ultimo, -PI, PI)
		vol_ultimo = a
		vol_ang = clampf(vol_ang + delta, -2.36, 2.36)
		vol_ultimo = (d.position - centro).rotated(vol_ang).angle()
		volante.accept_event()


# ---------------------------------------------------------------- botões na tela
func _circulo(r: int, cor: Color) -> ImageTexture:
	var img := Image.create(r * 2, r * 2, false, Image.FORMAT_RGBA8)
	for y in r * 2:
		for x in r * 2:
			var d := Vector2(x - r + 0.5, y - r + 0.5).length()
			if d < r - 4:
				img.set_pixel(x, y, cor)
			elif d < r:
				img.set_pixel(x, y, Color(1, 1, 1, 0.55))
	return ImageTexture.create_from_image(img)


func _botao(acao: String, texto: String, r: int, cor: Color) -> TouchScreenButton:
	var b := TouchScreenButton.new()
	b.texture_normal = _circulo(r, cor)
	b.texture_pressed = _circulo(r, Color(1.0, 0.83, 0.0, 0.85))
	var sh := CircleShape2D.new()
	sh.radius = r
	b.shape = sh
	b.shape_centered = true
	b.action = acao
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", int(r * 0.42))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = Vector2(r * 2, r * 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	hud.add_child(b)
	botoes[acao] = b
	return b


func _estilo(cor: Color, borda: Color, raio := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.border_color = borda
	s.set_border_width_all(1 if borda.a < 0.5 else 2)
	s.border_width_bottom = 3
	s.set_corner_radius_all(raio)
	s.shadow_color = Color(0, 0, 0, 0.4)
	s.shadow_size = 5
	s.shadow_offset = Vector2(0, 2)
	s.anti_aliasing = true
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s


## (18/12 noite) botões com ícone e o estilo do tema (tema/tema_jogo.tres): vidro escuro, sombra, amarelo no mouse
const ICONES_UI := {"garagem": "garagem", "carro": "carro", "musica": "musica", "foto": "foto", "camera": "camera",
	"entrar": "entrar", "descer": "ape", "dancar": "danca"}
## abre (ou fecha) o painel embaixo do botão dele; 'direita' = onde fica a beirada direita, a partir do botão
func _abrir_painel(p: Control, outro: Control, direita: float) -> void:
	outro.visible = false
	p.visible = not p.visible
	p.size = p.get_combined_minimum_size()
	p.position = Vector2(direita - p.size.x, 54.0)


## (30/12) câmera normal (de fora) ou primeira pessoa, a pé e dirigindo. Fica salvo
func mudar_camera(dentro_: bool) -> void:
	primeira_pessoa = dentro_
	Dados.primeira_pessoa = dentro_
	Dados.salvar()
	cam_yaw = 0.0
	if painel_cam:
		painel_cam.atualiza()


func _botao_ui(texto: String, nome: String) -> Button:
	var b := Button.new()
	b.text = Dados.sem_tecla(texto.trim_prefix("♫ ").trim_prefix("◎ "))
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 19)
	if ICONES_UI.has(nome):
		b.icon = load("res://imagens/icones/%s.svg" % ICONES_UI[nome])
		b.add_theme_constant_override("icon_max_width", 22)
	hud.add_child(b)
	botoes[nome] = b
	return b


func _hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	if Dados.celular():
		add_child(Dedos.new())        # (28/12) o segundo dedo também aperta botão
	var escuro := Color(0.05, 0.05, 0.07, 0.55)
	volante = TextureRect.new()
	volante.texture = load("res://imagens/volante.svg")
	volante.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	volante.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	volante.size = Vector2(190, 190)
	volante.pivot_offset = volante.size / 2.0
	volante.modulate = Color(1, 1, 1, 0.92)
	volante.gui_input.connect(_volante_input)
	var marca := Label.new()
	marca.text = "DROPS"
	marca.add_theme_font_size_override("font_size", 12)
	marca.add_theme_color_override("font_color", AMARELO)
	marca.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marca.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	marca.size = volante.size
	marca.mouse_filter = Control.MOUSE_FILTER_IGNORE
	volante.add_child(marca)
	hud.add_child(volante)
	_botao("frear", "FREIO", 56, escuro)
	_botao("acelerar", "ACELERA", 70, Color(0.1, 0.1, 0.1, 0.6))
	_botao("freio_mao", "DRIFT", 44, escuro)
	_botao_ui("GARAGEM", "garagem").pressed.connect(func():
		_salvar_ar()
		Carregando.ir("res://cenas/oficina_demo.tscn" if Dados.so_oficina() else "res://cenas/garagem.tscn"))
	_botao_ui("CARRO", "carro").pressed.connect(func():
		if Dados.so_oficina():   # pré-teste: escolhe entre os 3 carros na tela de entrada
			Carregando.ir("res://cenas/oficina_demo.tscn")
		else:
			Carregando.durante(_proximo_carro, "Trazendo o carro"))
	# (30/12) SOM: música, efeitos e motor. CÂMERA: normal ou primeira pessoa, gráfico e hora. Um painel fecha o outro
	var bm := _botao_ui("♫ SOM", "musica")
	painel_som = Dados.painel_musica()
	bm.add_child(painel_som)
	bm.pressed.connect(func(): _abrir_painel(painel_som, painel_cam, 118.0))
	_botao_ui("FOTO", "foto").pressed.connect(entrar_foto)
	# (29/12) botãozinho do farol: um clique liga farol e milha, dois cliques ligam a barra limpa (tecla L faz igual)
	var bl := _botao_ui("", "luz")
	bl.icon = load("res://imagens/icones/farol.svg")
	bl.expand_icon = true
	bl.add_theme_constant_override("icon_max_width", 34)
	bl.custom_minimum_size = Vector2(56, 56)
	bl.pressed.connect(clique_luz)
	_cor_botao_luz()
	var bc := _botao_ui("◎ CÂMERA", "camera")
	painel_cam = load("res://scripts/painel_camera.gd").new(self)
	bc.add_child(painel_cam)
	bc.pressed.connect(func():
		cam_yaw = 0.0
		_abrir_painel(painel_cam, painel_som, -8.0))      # do lado esquerdo do GARAGEM / CARRO / A PÉ, sem cobrir nenhum
	if OS.has_environment("DROPS_PAINEL"):
		(bc if OS.get_environment("DROPS_PAINEL") == "camera" else bm).pressed.emit()
	# botão da mola: suspensão a ar (no carro abre o painel; a pé abre o app no celular)
	var bmola := _botao_ui("", "ar")
	bmola.custom_minimum_size = Vector2(78, 78)
	bmola.size = Vector2(78, 78)
	var icm := IconeMenu.new("medidas", Color.WHITE)
	icm.size = Vector2(52, 52)
	icm.position = Vector2(13, 13)
	bmola.add_child(icm)
	bmola.pressed.connect(_abrir_ar)
	# mão que segura o celular (aparece a pé)
	cel_mao = Control.new()
	cel_mao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cel_mao.visible = false
	cel_mao.draw.connect(_desenhar_mao)
	hud.add_child(cel_mao)
	# painel da suspensão a ar
	ar_painel = PanelContainer.new()
	ar_painel.add_theme_stylebox_override("panel", _estilo(Color(0.04, 0.04, 0.06, 0.85), AMARELO, 12))
	ar_painel.visible = false
	hud.add_child(ar_painel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	ar_painel.add_child(col)
	# cabeçalho do app (só aparece no modo celular)
	cel_topo = VBoxContainer.new()
	cel_topo.visible = false
	col.add_child(cel_topo)
	var hora := Label.new()
	hora.name = "hora"
	hora.add_theme_font_size_override("font_size", 13)
	hora.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	cel_topo.add_child(hora)
	var app := Label.new()
	app.text = "DROPS AIR"
	app.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	app.add_theme_font_size_override("font_size", 26)
	app.add_theme_color_override("font_color", AMARELO)
	cel_topo.add_child(app)
	var con := Label.new()
	con.name = "conectado"
	con.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	con.add_theme_font_size_override("font_size", 14)
	con.add_theme_color_override("font_color", Color("7dff9a"))
	cel_topo.add_child(con)
	ar_label = Label.new()
	ar_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ar_label.add_theme_font_size_override("font_size", 20)
	ar_label.add_theme_color_override("font_color", AMARELO)
	col.add_child(ar_label)
	var eixos := HBoxContainer.new()
	eixos.add_theme_constant_override("separation", 6)
	col.add_child(eixos)
	var bts_eixo: Array[Button] = []
	for par in [["AS DUAS", 0], ["FRENTE", 1], ["TRÁS", 2]]:
		var be := Button.new()
		be.text = par[0]
		be.toggle_mode = true
		be.button_pressed = int(par[1]) == eixo
		be.focus_mode = Control.FOCUS_NONE
		be.custom_minimum_size = Vector2(72, 44)
		be.add_theme_font_size_override("font_size", 16)
		eixos.add_child(be)
		bts_eixo.append(be)
	for k in bts_eixo.size():
		bts_eixo[k].pressed.connect(func():
			eixo = k
			for q in bts_eixo.size():
				bts_eixo[q].set_pressed_no_signal(q == k))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	col.add_child(linha)
	for par in [["▲ SOBE", "ar_sobe", -1], ["▼ DESCE", "ar_desce", 1]]:
		var b := Button.new()
		b.text = par[0]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(110, 64)
		b.add_theme_font_size_override("font_size", 20)
		b.button_down.connect(func(): ar_dir = int(par[2]))
		b.button_up.connect(func(): ar_dir = 0)
		linha.add_child(b)
		botoes[par[1]] = b
	var aterrar := Button.new()
	aterrar.text = "ATERRAR"
	aterrar.focus_mode = Control.FOCUS_NONE
	aterrar.custom_minimum_size = Vector2(0, 52)
	aterrar.add_theme_font_size_override("font_size", 20)
	aterrar.pressed.connect(_aterrar)
	col.add_child(aterrar)
	var subir := Button.new()
	subir.text = "ALTURA DE RUA"
	subir.focus_mode = Control.FOCUS_NONE
	subir.custom_minimum_size = Vector2(0, 52)
	subir.add_theme_font_size_override("font_size", 20)
	subir.pressed.connect(func(): _ar_para(0.0))
	col.add_child(subir)
	var bpe := _botao_ui("A PÉ", "descer")
	bpe.pressed.connect(descer)
	carro_hud = [volante, botoes["acelerar"], botoes["frear"], botoes["freio_mao"], botoes["carro"], bpe]
	# a pé: joystick, entrar no carro, dançar e portas
	stick = Control.new()
	stick.size = Vector2(200, 200)
	var fundo := TextureRect.new()
	fundo.texture = _circulo(100, Color(0.05, 0.05, 0.07, 0.45))
	fundo.size = Vector2(200, 200)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stick.add_child(fundo)
	stick_bola = TextureRect.new()
	stick_bola.texture = _circulo(40, Color(1.0, 0.83, 0.0, 0.8))
	stick_bola.size = Vector2(80, 80)
	stick_bola.position = Vector2(60, 60)
	stick_bola.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stick.add_child(stick_bola)
	stick.gui_input.connect(_stick_input)
	stick.visible = false
	hud.add_child(stick)
	pe_botoes = HBoxContainer.new()
	pe_botoes.add_theme_constant_override("separation", 12)
	pe_botoes.visible = false
	pe_botoes.grow_horizontal = Control.GROW_DIRECTION_BEGIN   # (23/12) cresceu? cresce pra esquerda, nunca pra fora da tela
	hud.add_child(pe_botoes)
	pe_botoes.minimum_size_changed.connect(func(): _alinhar_pe.call_deferred())   # botão apareceu/mudou de texto
	var dancar := _botao_ui("DANÇAR", "dancar")
	dancar.reparent(pe_botoes)
	dancar.custom_minimum_size = Vector2(150, 70)
	dancar.pressed.connect(func(): if pessoa: pessoa.dancar(not pessoa.dancando))
	dancar.visible = false  # dança desligada por enquanto
	# botão de ação da oficina (PINTAR, PEGAR RODA, INSTALAR, SUBIR ELEVADOR...): muda conforme onde você está
	var acao := _botao_ui("", "acao")
	acao.reparent(pe_botoes)
	acao.custom_minimum_size = Vector2(260, 70)
	acao.add_theme_stylebox_override("normal", _estilo(Color(1.0, 0.83, 0.0, 0.92), AMARELO))
	acao.add_theme_stylebox_override("hover", _estilo(Color(1.0, 0.83, 0.0, 0.92), AMARELO))
	acao.add_theme_color_override("font_color", Color.BLACK)
	acao.add_theme_color_override("font_hover_color", Color.BLACK)
	acao.visible = false
	acao.pressed.connect(func(): if oficina: oficina.interagir())
	var b_banco := _botao_ui("PEGAR BANCO (B)", "banco")
	b_banco.reparent(pe_botoes)
	b_banco.custom_minimum_size = Vector2(210, 70)
	b_banco.visible = false
	b_banco.pressed.connect(func(): if oficina and oficina.banco: oficina.banco.tecla())
	var b_serv := _botao_ui("SERVIÇOS (M)", "servicos")   # (23/12) a barra de serviços agora só abre quando chama
	b_serv.reparent(pe_botoes)
	b_serv.custom_minimum_size = Vector2(170, 70)
	b_serv.visible = false
	b_serv.pressed.connect(func(): if oficina: oficina.alternar_barra())
	var b_linha := _botao_ui("▲▼", "acao_linha")
	b_linha.reparent(pe_botoes)
	b_linha.custom_minimum_size = Vector2(80, 70)
	b_linha.visible = false
	b_linha.pressed.connect(func(): if oficina: oficina.trocar_linha())
	var entrar := _botao_ui("ENTRAR NO CARRO", "entrar")
	entrar.reparent(pe_botoes)
	entrar.custom_minimum_size = Vector2(230, 70)
	entrar.pressed.connect(entrar_carro)
	partes_box = HBoxContainer.new()
	partes_box.add_theme_constant_override("separation", 10)
	partes_box.visible = false
	partes_box.minimum_size_changed.connect(func(): _alinhar_pe.call_deferred())
	partes_box.visibility_changed.connect(func(): _alinhar_pe.call_deferred())
	hud.add_child(partes_box)
	for p: Control in [painel_som, painel_cam]:               # abriu o painel: a fileira sai da frente dele
		p.visibility_changed.connect(func(): _alinhar_pe.call_deferred())
	if not _com_toque():                                      # no PC os botões a pé são menores e ficam em cima
		for b: Button in [dancar, acao, b_banco, b_serv, b_linha, entrar]:
			b.custom_minimum_size = Vector2(0, 44)
			b.add_theme_font_size_override("font_size", 17)
		pe_botoes.add_theme_constant_override("separation", 10)
	# aviso no meio da tela
	toast_l = Label.new()
	toast_l.add_theme_font_size_override("font_size", 34)
	toast_l.add_theme_color_override("font_color", AMARELO)
	toast_l.add_theme_color_override("font_outline_color", Color.BLACK)
	toast_l.add_theme_constant_override("outline_size", 10)
	toast_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_l.modulate.a = 0.0
	toast_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(toast_l)
	_posicionar_botoes()


func toast(t: String, dur := 1.6) -> void:
	t = Dados.sem_tecla(t)
	toast_l.text = t
	toast_l.add_theme_font_size_override("font_size", 34 if t.length() < 60 else 24)   # dica longa: letra menor
	toast_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_t = dur
	toast_l.modulate.a = 1.0


func _ar_texto() -> void:
	if ar_label == null or visual == null:
		return
	# assoalho = centro da roda (no chão fica a 'raio' do asfalto) + quanto a lataria desce
	var fundo: float = float(dados.get("estribo", visual.piso)) + visual.raio() - float(dados["wy"])
	var cf := maxf(0.0, (fundo - (visual.rebaixo_eixo(true, ar_alvo) if dados.has("estribo") else ar_alvo / 100.0)) * 100.0)
	var ct := maxf(0.0, (fundo - (visual.rebaixo_eixo(false, ar_alvo_t) if dados.has("estribo") else ar_alvo_t / 100.0)) * 100.0)
	ar_label.text = "FRENTE %d cm · TRÁS %d cm" % [roundi(cf), roundi(ct)]


func _aterrar() -> void:
	AR_MAX = CarroVisual.rebaixo_max(dados, visual.c)      # o limite muda com a roda (caminhonete)
	_ar_para(AR_MAX)


func _ar_para(v: float) -> void:
	if eixo != 2:
		ar_alvo = v
	if eixo != 1:
		ar_alvo_t = v


func _salvar_ar() -> void:
	Dados.mudar("rebaixo", roundf(rebaixo))
	Dados.mudar("rebaixo_tras", roundf(rebaixo_t))


## (31/12e) no PC os botões de quem está a pé (entrar, abrir tampa, pegar...) ficam em cima, embaixo da fileira do FOTO: embaixo eles
## cobriam o carro. No celular os de ação continuam no canto de baixo, na mão do polegar; só os de abrir porta subiram
const FILEIRA := 58.0            # quanto a 2ª fileira fica abaixo da primeira
const LINHA := 50.0
func y_fileira(linha := 0) -> float:
	return 26.0 + _margem_segura() + FILEIRA + LINHA * linha


## beirada direita da 2ª fileira: do lado do GARAGEM, ou do lado do painel SOM / CÂMERA aberto
func x_fileira() -> float:
	var x := get_viewport().get_visible_rect().size.x - 26.0 - _margem_segura() - 162.0
	for p in [painel_som, painel_cam]:
		if p and (p as Control).is_visible_in_tree():
			x = minf(x, (p as Control).get_global_rect().position.x - 12.0)
	return x


## primeira linha livre pra outro botão (o da história)
func linha_livre() -> int:
	if not pe or _com_toque():
		return 0
	if partes_box.visible and partes_box.position.y > y_fileira() + 1.0:
		return 2
	return 1


func _alinhar_pe() -> void:
	if pe_botoes == null or partes_box == null or not pe_botoes.is_inside_tree():
		return
	var t := get_viewport().get_visible_rect().size
	var m := 26.0 + _margem_segura()
	pe_botoes.reset_size()
	partes_box.reset_size()
	var x := x_fileira()
	if _com_toque():
		pe_botoes.position = Vector2(t.x - m - pe_botoes.size.x, t.y - m - 80)
		partes_box.position = Vector2(x - partes_box.size.x, y_fileira())
		return
	pe_botoes.position = Vector2(x - pe_botoes.size.x, y_fileira())
	var usa := pe_botoes.size.x + 10.0 if pe_botoes.get_children().any(func(b): return (b as Control).visible) else 0.0
	if usa + partes_box.size.x > x - m - 214.0 - 190.0:      # não cabe do lado (o mapa e o dinheiro ficam à esquerda): vai pra linha de baixo
		partes_box.position = Vector2(x - partes_box.size.x, y_fileira(1))
	else:
		partes_box.position = Vector2(x - usa - partes_box.size.x, y_fileira())


## (23/12) ferramenta na mão: some o que não dá pra clicar com o mouse preso na mira (mapa, garagem, foto...);
## volta tudo igual quando termina
var _escondidos: Array = []
func tela_trabalho(sim: bool) -> void:
	for c in _escondidos:
		if is_instance_valid(c):
			(c as CanvasItem).visible = true
	_escondidos.clear()
	toast_l.position.y = get_viewport().get_visible_rect().size.y * (0.28 if sim else 0.27)   # embaixo do painel da ferramenta
	if not sim:
		return
	toast_t = minf(toast_t, 0.3)
	var lista: Array = [minimapa, rua_label]
	for k in ["garagem", "foto", "musica", "camera", "ar", "luz"]:
		lista.append(botoes.get(k))
	if role and role.dinheiro_l:
		lista.append(role.dinheiro_l)
	for c in lista:
		if c != null and (c as CanvasItem).visible:
			(c as CanvasItem).visible = false
			_escondidos.append(c)


func _posicionar_botoes() -> void:
	if hud == null:
		return
	var t := get_viewport().get_visible_rect().size
	var m := 26.0 + _margem_segura()
	volante.position = Vector2(m, t.y - m - 190)
	botoes["acelerar"].position = Vector2(t.x - m - 140, t.y - m - 140)
	botoes["frear"].position = Vector2(t.x - m - 140 - 130, t.y - m - 112)
	botoes["freio_mao"].position = Vector2(t.x - m - 100, t.y - m - 140 - 110)
	# (v36) GARAGEM / CARRO / A PÉ na direita, embaixo da fileira de cima (onde ficava o minimapa)
	var bw := 150.0
	for k in ["garagem", "carro", "descer"]:
		(botoes[k] as Button).custom_minimum_size = Vector2(bw, 52)
		(botoes[k] as Button).reset_size()
	botoes["garagem"].position = Vector2(t.x - m - bw, m + 70)
	botoes["carro"].position = Vector2(t.x - m - bw, m + 134)
	botoes["musica"].position = Vector2(t.x - m - 276, m)
	botoes["foto"].position = Vector2(t.x - m - 600, m)
	if foto_ui:
		foto_ui.size = t
	botoes["camera"].position = Vector2(t.x - m - 150, m)
	botoes["ar"].position = Vector2(m, m + 250)
	botoes["luz"].size = Vector2(56, 56)
	botoes["luz"].position = Vector2(m + 11, m + 340)
	if pe:
		var tam := ar_painel.get_combined_minimum_size()
		# celular na lateral direita (não cobre o personagem no meio da tela)
		ar_painel.position = Vector2(t.x - m - tam.x - 10.0, (t.y - tam.y) / 2.0 + 20.0)
		if cel_mao:
			cel_mao.position = ar_painel.position
			cel_mao.size = tam
			cel_mao.queue_redraw()
	else:
		ar_painel.position = Vector2(m + 96, m + 230)
	botoes["descer"].position = Vector2(t.x - m - bw, m + 198)
	stick.position = Vector2(m + 10, t.y - m - 210)
	_alinhar_pe()
	toast_l.size = Vector2(t.x, 60)
	toast_l.position = Vector2(0, t.y * 0.27)      # embaixo da 2ª fileira de botões
	if minimapa:
		minimapa.position = Vector2(m, m)          # (v36) mapa no canto de cima, à esquerda
		rua_label.size = Vector2(520, 30)
		rua_label.position = Vector2(m, m + minimapa.size.y + 4)
		vel_label.position = Vector2(t.x - m - 150, t.y - m - 140 - 160)


# ---------------------------------------------------------------- teste automático (só com DROPS_TESTE)
var _cam_t: Camera3D
func _teste2() -> void:
	var ft := OS.get_environment("DROPS_FOTO")
	if _f == 10:
		intro = 0.0
		var l: Array = lombadas[0]
		var d := Vector3(l[2], 0, l[3])
		teletransportar(Vector3(l[0], 0.6, l[1]) - d * 9.0 + Vector3(-d.z, 0, d.x) * 1.4, atan2(d.x, d.z))
		ar_alvo = AR_MAX; rebaixo = AR_MAX; ar_alvo_t = AR_MAX; rebaixo_t = AR_MAX
	if _f == 40:
		carro.linear_velocity = carro.global_basis.z * 7.0
	if _f > 40 and _f < 140 and faisca.emitting and _f % 5 == 0:
		print("RASPOU f=", _f)
	if _f in [95, 112] and ft != "": get_viewport().get_texture().get_image().save_png(ft % _f)
	if _f == 125:
		_cam_t = Camera3D.new(); add_child(_cam_t); _cam_t.current = true
		var hx := mapa.xf("hangar")
		_cam_t.global_position = hx * Vector3(30, 25, 95)
		_cam_t.look_at(hx * Vector3(0, 5, 0))
		mapa.carregar_perto(hx.origin)
	if _f == 132 and ft != "": get_viewport().get_texture().get_image().save_png(ft % 132)
	if _f == 140:
		_cam_t.global_position = mapa.drops_ponto(Vector3(-6, 1.7, -10))
		_cam_t.look_at(mapa.drops_ponto(Vector3(2.3, 1.6, 2)))
		mapa.carregar_perto(_cam_t.global_position)
		var fwd := mapa.drops_xf.basis * Vector3(0, 0, 1)
		teletransportar(mapa.drops_ponto(Vector3(2.3, 0.6, -6.0)), atan2(fwd.x, fwd.z))
	if _f == 160: carro.linear_velocity = (mapa.drops_xf.basis * Vector3(0, 0, 1)) * 4.0
	if _f == 175 and ft != "": get_viewport().get_texture().get_image().save_png(ft % 175)
	if _f == 290 and ft != "": get_viewport().get_texture().get_image().save_png(ft % 290)
	if _f % 15 == 0 and _f > 140:
		print("f=%d local=%s oficina=%s portao=%.2f" % [_f, mapa.drops_local(carro.global_position).round(), _na_oficina, mapa.portao_aberto])
	if _f == 420: get_tree().quit()


func _teste3() -> void:
	var ft := OS.get_environment("DROPS_FOTO")
	var vistas := [[Vector3(-850, 0, -100), 10.0, 45.0], [Vector3(-700, 0, 300), 70.0, 260.0], [Vector3(250, 0, 250), 35.0, 90.0], [Vector3(-500, 0, -900), 6.0, 60.0]]
	for k in vistas.size():
		var f0: int = 20 + k * 60
		if _f == f0:
			intro = 0.0
			var mp := rede.mais_perto(vistas[k][0], 120.0)
			var q := Vector3(mp["ponto"].x, 0, mp["ponto"].y)
			var d := Vector3(mp["dir"].x, 0, mp["dir"].y)
			teletransportar(q + Vector3(-d.z, 0, d.x) * 1.8, atan2(d.x, d.z))
			if _cam_t == null:
				_cam_t = Camera3D.new(); _cam_t.far = 1500.0; add_child(_cam_t)
			_cam_t.current = true
			var c := q - d * 14.0
			_cam_t.global_position = mapa.no_chao(c, float(vistas[k][1]))
			_cam_t.look_at(mapa.no_chao(q + d * float(vistas[k][2]), 1.0))
			print("vista ", k, " em ", q.round(), " alt ", mapa.altura(q.x, q.z))
		if _f == f0 + 45 and ft != "":
			get_viewport().get_texture().get_image().save_png(ft % _f)
	if _f == 300: get_tree().quit()


## teste da oficina RP: elevador, parede das rodas, instalar as 4 e cabine de pintura
## teste 9: close na roda dianteira de cada aro (DROPS_RODAS="id1,id2" ou todos), com DROPS_COR_RODA opcional
var _t9_lista := []
func _teste9() -> void:
	var ft := OS.get_environment("DROPS_FOTO")
	if _f == 10:
		intro = 0.0
		_t9_lista = OS.get_environment("DROPS_RODAS").split(",") if OS.has_environment("DROPS_RODAS") else Dados.rodas().map(func(r): return r[0])
		var fz := mapa.drops_xf.basis.z
		var mid := (float(dados["axF"]) + float(dados["axR"])) / 2.0
		teletransportar(mapa.drops_ponto(Oficina.ELEV) - mapa.drops_xf.basis * Oficina.ELEV_EIXO * mid, atan2((mapa.drops_xf.basis * Oficina.ELEV_EIXO).x, (mapa.drops_xf.basis * Oficina.ELEV_EIXO).z))
		if OS.has_environment("DROPS_COR_RODA"):
			Dados.mudar("cor_roda", OS.get_environment("DROPS_COR_RODA"))
	var k := (_f - 60) / 30
	var fase := (_f - 60) % 30
	if _f < 60:
		return
	if k >= _t9_lista.size():
		get_tree().quit()
		return
	if fase == 0:
		Dados.mudar("roda", _t9_lista[k])
		cfg = Dados.cfg()
		_criar_carro(carro.global_position, carro.rotation.y)
	if fase == 20 and rodas_vis.size() > 0:
		var w: Vector3 = rodas_vis[0].global_position
		var lado := carro.global_basis.x * (1.0 if carro.to_local(w).x > 0 else -1.0)
		var pos := w + lado * 1.25 + carro.global_basis.z * 0.35 + Vector3.UP * 0.15
		cam_teste = Transform3D(Basis(), pos).looking_at(w, Vector3.UP)
		usar_cam_teste = true
	if fase == 28 and ft != "":
		get_viewport().get_texture().get_image().save_png(ft % _t9_lista[k])


## teste 10: barracão do evento (entra de carro pelo portão e tira fotos lá dentro)
func _teste10() -> void:
	var ft := OS.get_environment("DROPS_FOTO")
	var foto := func(n: String) -> void:
		if ft != "":
			get_viewport().get_texture().get_image().save_png(ft % n)
	var bx := barracao.xf
	match _f:
		10:
			intro = 0.0
			var fz := bx.basis.z
			teletransportar(bx * Vector3(0, 0.4, 9.0), atan2(-fz.x, -fz.z))
		40:
			cam_teste = Transform3D(Basis(), bx * Vector3(-14, 9, 22)).looking_at(bx * Vector3(0, 3, -8), Vector3.UP)
			usar_cam_teste = true
		50:
			foto.call("0_fachada")
			usar_cam_teste = false
			Input.action_press("acelerar")
		150:
			Input.action_release("acelerar")
			Input.action_press("frear")
		200:
			Input.action_release("frear")
			print("t10 dentro: ", barracao.dentro_agora, " carro local ", (bx.affine_inverse() * carro.global_position).round())
			foto.call("1_dirigindo")
			cam_teste = Transform3D(Basis(), bx * Vector3(0, 3.0, -2.0)).looking_at(bx * Vector3(0, 1.0, -22), Vector3.UP)
			usar_cam_teste = true
		220:
			foto.call("2_corredor")
			cam_teste = Transform3D(Basis(), bx * Vector3(-1.5, 1.8, -6.0)).looking_at(bx * Vector3(-5.4, 0.7, -12.0), Vector3.UP)
		240:
			foto.call("3_carros")
			cam_teste = Transform3D(Basis(), bx * Vector3(1.5, 1.8, -20.0)).looking_at(bx * Vector3(5.4, 0.7, -12.0), Vector3.UP)
		260:
			foto.call("4_carros_b")
			cam_teste = Transform3D(Basis(), bx * Vector3(0, 2.0, -12.0)).looking_at(bx * Vector3(0, 2.0, -29), Vector3.UP)
		280:
			foto.call("5_fundo")
			cam_teste = Transform3D(Basis(), bx * Vector3(2.5, 2.6, -12.7)).looking_at(bx * Vector3(-8.0, 2.8, -12.7), Vector3.UP)
		300:
			foto.call("6_fotos_esq")
			cam_teste = Transform3D(Basis(), bx * Vector3(-2.5, 2.6, -9.0)).looking_at(bx * Vector3(8.0, 2.8, -9.0), Vector3.UP)
		320:
			foto.call("7_fotos_dir")
		330:
			get_tree().quit()


## (v40) laje: sobe a escada, joga sinuca, desce
func _teste14() -> void:
	var peca := OS.get_environment("DROPS_T14_PECA") if OS.has_environment("DROPS_T14_PECA") else "PFL"   # (19/12) PCA = capô
	# (fase 2) desmontagem com as mãos: tira a porta, carrega, guarda no cavalete, pega de volta e põe
	var ft := OS.get_environment("DROPS_FOTO")
	var foto := func(n: String) -> void:
		if ft != "":
			get_viewport().get_texture().get_image().save_png(ft % n)
	var cam := func(de: Vector3, para: Vector3) -> void:
		if _cam_t == null:
			_cam_t = Camera3D.new(); _cam_t.far = 300.0; _cam_t.fov = 70.0; add_child(_cam_t)
		_cam_t.current = true
		_cam_t.global_position = mapa.drops_ponto(de)
		_cam_t.look_at(mapa.drops_ponto(para))
	var ir := func(local: Vector3) -> void:
		pessoa.global_position = mapa.drops_ponto(local) + Vector3.UP * 0.1
	if OS.has_environment("DROPS_T14_BOTAO") and _f > 400:
		match _f:
			401:
				print("t14b barra: visivel ", oficina.barra_elev.visible if oficina.barra_elev else null, " no elevador ", oficina.carro_no_elevador(), " dist ", pessoa.global_position.distance_to(oficina._centro_carro()))
				oficina.desm.guardar_ja()
				oficina._barra_clique("interior")
				print("t14b interior: painel ", oficina.painel_pintura.visible, " titulo ", oficina._tit_painel.text, " itens ", oficina._conteudo.get_child_count())
				oficina._mudar("cor_interior", "#a3161d")
				print("t14b interior: superficies ", visual.superficies_interior().size(), " cfg ", Dados.cfg().get("cor_interior"))
				for sec in ["rodas", "funilaria", "pecas", "pintura"]:
					oficina.abrir_pintura(sec)
					await get_tree().process_frame
					print("t14b secao ", sec, ": ", oficina._tit_painel.text, " itens ", oficina._conteudo.get_child_count(), " pistola ", oficina._btn_pistola.visible)
				oficina.fechar_pintura()
				oficina._mudar("cor_interior", "")
			405:
				oficina.desm.guardar_ja()
				_montar_partes_ui()
				print("t14b botoes ", partes_box.get_children().map(func(b): return b.text), " holders ", oficina.desm._holders.keys())
			410:
				oficina._mudar("cor_roda", "#d12a2a")
				var tt := []
				for mi in (rodas_vis[0] as Node).find_children("*", "MeshInstance3D", true, false):
					for si in (mi as MeshInstance3D).mesh.get_surface_count():
						var o = (mi as MeshInstance3D).get_surface_override_material(si)
						if o is ShaderMaterial and o.get_shader_parameter("tinta") != null:
							tt.append(str(o.get_shader_parameter("tinta")))
				print("t14b roda tinta ", tt.slice(0, 2))
			420:
				oficina.desm.colocar_direto("PFL")
			440, 520, 600, 680, 760:
				print("t14b ", _f, " carreg '", oficina.desm.carregando, "' ocupado ", pessoa.ocupado(), " porta ", visual.tem_peca(peca), " sem ", Dados.cfg().get("sem_pecas"))
			780:
				get_tree().quit()
		return
	match _f:
		5:
			intro = 0.0
			for i in Dados.carros.size():
				if Dados.carros[i]["id"] == (OS.get_environment("DROPS_T14_CARRO") if OS.has_environment("DROPS_T14_CARRO") else "saveirog5"):
					Dados.idx = i
			Dados.mudar("sem_pecas", [])
			_criar_carro(carro.global_position + Vector3.UP * 0.8, carro.rotation.y)
		20:
			var mid := (float(dados["axF"]) + float(dados["axR"])) / 2.0
			var c := mapa.drops_ponto(Oficina.ELEV)
			var ez: Vector3 = mapa.drops_xf.basis * Oficina.ELEV_EIXO
			teletransportar(c - ez * mid, atan2(ez.x, ez.z))
		70:
			descer()
		80:
			cam.call(Vector3(3.5, 2.3, 13.0), Vector3(-2.5, 0.8, 19.0))
		95:
			foto.call("0_cabine")
			var c: Vector3 = visual.centro_peca(peca)
			var lado: Vector3 = (c - carro.global_position)
			lado.y = 0.0
			pessoa.global_position = c + lado.normalized() * 0.6
			pessoa.global_position.y = mapa.drops_ponto(Vector3.ZERO).y + 0.1
		105:
			print("t14 acao: ", oficina._acao)
			oficina.interagir()
		200:
			cam.call(mapa.drops_local(pessoa.global_position) + Vector3(1.6, 1.2, -1.2), mapa.drops_local(pessoa.global_position) + Vector3(0, 0.9, 0.6))
		230:
			foto.call("0b_parafusos")
			print("t14 parafusando: anim ", pessoa.atual, " parafusos ", oficina.desm.find_children("Parafuso", "Node3D", false, false).size())
		385:
			cam.call(mapa.drops_local(pessoa.global_position) + Vector3(2.4, 1.7, -2.0), mapa.drops_local(pessoa.global_position) + Vector3(0, 1.0, 0))
		350:
			pessoa.desejo = Vector3(0, 0, 0)
		400:
			foto.call("1_segurando")
			var h: Node3D = oficina.desm._na_mao
			print("t14 carregando ", oficina.desm.carregando, " anim ", pessoa.atual, " sem ", Dados.cfg().get("sem_pecas"),
				" peça ", (h.global_position - pessoa.global_position) if h else Vector3.INF, " pai ", h.get_parent().name if h else "-", " vis ", h.is_visible_in_tree() if h else false)
			if OS.has_environment("DROPS_T14_DIRETO"):   # põe de volta direto, sem passar no cavalete
				var c: Vector3 = visual.centro_peca(peca)
				var lado: Vector3 = (c - carro.global_position)
				lado.y = 0.0
				pessoa.global_position = c + lado.normalized() * 0.7
				pessoa.global_position.y = mapa.drops_ponto(Vector3.ZERO).y + 0.1
			else:
				ir.call(Oficina.ELEV * 0.0 + Desmontagem.CAVALETE + Vector3(0.3, 0, -1.1))
		405, 410, 414:
			if OS.has_environment("DROPS_T14_DIRETO"):
				print("t14d acao ", oficina._acao, " dist ", oficina.desm._dist_peca(pessoa.global_position, peca), " pode ", oficina.desm._pode(),
					" ocupado ", pessoa.ocupado(), " of.seg '", oficina.segurando, "' alvo ", oficina.desm._alvo, " carreg ", oficina.desm.carregando,
					" tem ", visual.tem_peca(peca), " pessoa ", pessoa.global_position, " centro ", visual.centro_peca(peca))
		415:
			print("t14 acao cavalete: ", oficina._acao)
			oficina.interagir()
		440:
			cam.call(Desmontagem.CAVALETE + Vector3(1.8, 1.7, -2.6), Desmontagem.CAVALETE + Vector3(0, 0.7, 0))
		485:
			foto.call("2_cavalete")
			print("t14 holders ", oficina.desm._holders.keys(), " carregando '", oficina.desm.carregando, "'")
		495:
			print("t14 acao pegar: ", oficina._acao, " ocupado ", pessoa.ocupado(), " rack ", oficina._alvo_rack, " desm alvo ", oficina.desm._alvo)
			oficina.interagir()
		560:
			print("t14 carregando de novo ", oficina.desm.carregando)
			var c: Vector3 = visual.centro_peca(peca)
			var lado: Vector3 = (c - carro.global_position)
			lado.y = 0.0
			pessoa.global_position = c + lado.normalized() * 0.6
			pessoa.global_position.y = mapa.drops_ponto(Vector3.ZERO).y + 0.1
		580:
			print("t14 acao colocar: ", oficina._acao)
			oficina.interagir()
		660:
			if OS.has_environment("DROPS_T14_BOTAO"):   # tira de novo, guarda e usa o botão COLOCAR
				print("t14b tirando de novo: ", oficina._acao)
		600, 615, 630, 700:
			print("t14 depois ", _f, ": porta ", visual.tem_peca(peca), " voando ", oficina.desm._voando.size(), " ocupado ", pessoa.ocupado(), " anim ", pessoa.atual, " vis pivo ", (visual.pecas[peca] as Node3D).visible)
		650:
			print("t14 fim: sem ", Dados.cfg().get("sem_pecas"), " porta ", visual.tem_peca(peca), " carregando '", oficina.desm.carregando, "'")
			oficina._alvo_pintura = ""
			oficina._mudar("cor", "#d12a6b")
		760:
			cam.call(mapa.drops_local(pessoa.global_position) + Vector3(2.0, 1.7, -2.2), mapa.drops_local(pessoa.global_position) + Vector3(0, 1.0, 0))
		775:
			foto.call("3_pintando")
			cam.call(Vector3(2.5, 1.7, 12.6), Oficina.BOTOEIRA + Vector3(0, 1.2, 0))
		790:
			foto.call("4_botoeira")
			Dados.mudar("cor", "#f4f4f1")
			get_tree().quit()


## (19/12) REFORMA: carro chega acabado (amassados + tinta velha), martelinho na mão tira os amassados,
## lixa na mão lixa um pedaço, boneco lixa o resto, pintura nova limpa tudo; modo livre "deixar novo"
## (22/12) banco de pintor (pegar no canto, levar, colocar, subir andando), ferramenta na mão e música desligando tudo
func _teste_banco() -> void:
	var b: BancoPintor = oficina.banco if oficina else null
	match _f:
		5:
			intro = 0.0
			for i in Dados.carros.size():
				if Dados.carros[i]["id"] == "saveirog3":
					Dados.idx = i
			_criar_carro(carro.global_position + Vector3.UP * 0.8, carro.rotation.y)
		20:
			var mid := (float(dados["axF"]) + float(dados["axR"])) / 2.0
			var ez: Vector3 = mapa.drops_xf.basis * Oficina.ELEV_EIXO
			teletransportar(mapa.drops_ponto(Oficina.ELEV) - ez * mid, atan2(ez.x, ez.z))
		60:
			descer()
		70:
			pessoa.global_position = mapa.drops_ponto(BancoPintor.CANTO + Vector3(1.0, 0.05, 0.2))
		85:
			print("tb no canto: perto ", b.perto(), " botão ", botoes["banco"].visible, " lugar ", b.position)
			b.tecla()
			print("tb pegou: ", b.na_mao)
		90:
			print("tb ação com ele na mão: ", oficina._acao)
			var cc: Vector3 = visual.corpo.global_transform * visual.caixa_lataria().get_center()
			var pp: Vector3 = cc + carro.global_basis.x * (float(dados["W"]) / 2.0 + 0.55)
			pp.y = mapa.drops_ponto(Vector3.ZERO).y + 0.05
			pessoa.global_position = pp
			var fr: Vector3 = -carro.global_basis.x
			pessoa.modelo.global_rotation.y = atan2(fr.x, fr.z)
			ape_yaw = atan2(-fr.x, -fr.z)
			pessoa._yaw_alvo = pessoa.modelo.rotation.y
		96:
			oficina.interagir()
			print("tb colocou: na mão ", b.na_mao, " distância do carro ", snappedf((b.global_position - carro.global_position).dot(carro.global_basis.x) - float(dados["W"]) / 2.0, 0.01),
				" pessoa ", snappedf(pessoa.global_position.y - mapa.drops_ponto(Vector3.ZERO).y, 0.01))
		99:
			print("tb perto dele o E faz: ", oficina._acao, " e o B: ", botoes["banco"].visible)
		170:
			print("tb andou pra cima: altura ", snappedf(pessoa.global_position.y - mapa.drops_ponto(Vector3.ZERO).y, 0.01), " no chão ", pessoa.is_on_floor())
			oficina.mao.abrir("martelo")
		185:
			var mo: PinturaMao = oficina.mao
			print("tb martelo no banco: olho ", snappedf(cam.global_position.y - mapa.drops_ponto(Vector3.ZERO).y, 0.01), " braço do boneco ", mo._ik != null,
				" mão→cabo ", snappedf(mo._ik.mao_global.distance_to(mo._alvo_mao.global_position) if mo._ik else -1.0, 0.001), " corpo visível ", pessoa.modelo.visible)
			mo.fechar()
			mo.abrir("lixa")
		200:
			var mo2: PinturaMao = oficina.mao
			print("tb lixa: braço ", mo2._ik != null, " mão→punho ", snappedf(mo2._ik.mao_global.distance_to(mo2._alvo_mao.global_position) if mo2._ik else -1.0, 0.001))
			mo2.fechar()
			Dados.tocar_musica(true)
		205:
			var toca := func() -> int: return Dados._caixas.filter(func(c): return not (c[0] as AudioStreamPlayer3D).stream_paused).size()
			print("tb música ligada: jogo ", Dados.musica.playing, " caixas ", toca.call(), " de ", Dados._caixas.size())
			Dados.tocar_musica(false)
			print("tb música desligada: jogo ", Dados.musica.playing, " caixas ", toca.call(), " botão diz ", "PARAR" if Dados.som_ligado() else "TOCAR")
			Dados.tocar_musica(true)
			get_tree().quit()
	if _f >= 100 and _f < 170 and _f % 10 == 0:
		print("tb   ", _f, " pessoa no banco ", b.to_local(pessoa.global_position).snapped(Vector3.ONE * 0.01), " desejo ", pessoa.desejo.snapped(Vector3.ONE * 0.01), " mask ", pessoa.collision_mask)
	if _f >= 100 and _f < 165:
		stick_v = Vector2(0, -1.0)   # anda pra frente
	elif _f == 165:
		stick_v = Vector2.ZERO


## (23/12) ferramentas nos cantos: pega a pistola, pinta, guarda, pega a lixadeira/martelinho; e o ronco novo
## testes: algum botão/texto/painel passa da borda da tela?
func _conferir_tela(onde: String) -> void:
	var tela := get_viewport().get_visible_rect()
	for c in hud.find_children("*", "Control", true, false):
		if not (c is Button or c is Label or c is PanelContainer) or not (c as Control).is_visible_in_tree():
			continue
		var r := (c as Control).get_global_rect()
		if r.position.x < -1 or r.position.y < -1 or r.end.x > tela.size.x + 1 or r.end.y > tela.size.y + 1:
			print("FORA DA TELA [", onde, "] ", c.get_class(), " '", c.get("text") if c.get("text") != null else c.name, "' ", r)


## (23/12) as três áreas e o serviço INSTANTÂNEO: pega a ferramenta no lugar dela, chega no carro, E, escolhe 2 e confere
## se o serviço ficou pronto. DROPS_FOTO=/tmp/x/%s.png tira as fotos. Rodar com --fixed-fps 30
var _ta := {"i": 0, "t": 0}
func m_teste_agua() -> void:
	if oficina.mao.jato != "agua": oficina.mao.trocar_jato()
	oficina.mao.teste_spray = true


## (23/12) INTERIOR pelo menu de serviços, com a G5 toda rebaixada: a câmera tem que ficar embaixo do teto
func _teste_interior() -> void:
	match _f:
		60:
			intro = 0.0
			for i in Dados.carros.size():
				if Dados.carros[i]["id"] == "saveirog5":
					Dados.idx = i
			_criar_carro(carro.global_position + Vector3.UP * 0.8, carro.rotation.y)
			teletransportar(mapa.drops_ponto(Oficina.ELEV), 0.0)
		200:
			descer()
		320:
			oficina.abrir_pintura("interior")
		400, 460, 520:
			var t: Vector3 = visual.corpo.global_transform * Vector3(0, visual.teto_em(visual.olhos_interior().z), visual.olhos_interior().z)
			print("ti câmera ", cam.global_position.snapped(Vector3.ONE * 0.01), " teto ", snappedf(t.y, 0.01), " corpo ", snappedf(visual.corpo.position.y, 0.01), " -> ", "DENTRO" if cam.global_position.y < t.y - 0.15 else "FORA DO CARRO")
			if OS.has_environment("DROPS_FOTO"):
				get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % str(_f))
			oficina._int_yaw = 0.0 if _f == 460 else 2.4
			if _f == 400:
				oficina._mudar("cor_interior", "#a3161d")
				oficina._int_yaw = 0.0
		530:
			oficina.fechar_pintura()
			print("ti fechou: menu ", oficina.pintando)
			get_tree().quit()


func _teste_areas() -> void:
	var ft := OS.get_environment("DROPS_FOTO")
	var foto := func(n: String) -> void:
		if ft != "":
			get_viewport().get_texture().get_image().save_png(ft % n)
	var dx: Transform3D = mapa.drops_xf
	var olhar := func(de: Vector3, ate: Vector3) -> void:      # câmera parada, em coordenadas da oficina
		cam_teste = Transform3D(Basis(), mapa.drops_ponto(de)).looking_at(mapa.drops_ponto(ate), Vector3.UP)
		usar_cam_teste = true
	var por_carro := func(c: Vector3) -> void:
		var mid := (float(dados["axF"]) + float(dados["axR"])) / 2.0
		var ez: Vector3 = dx.basis * Vector3(0, 0, 1)
		if not pe:
			teletransportar(mapa.drops_ponto(c) - ez * mid, atan2(ez.x, ez.z))
			return
		_tem_xf = false                    # (a pé: o teletransportar entraria no carro)
		carro.linear_velocity = Vector3.ZERO
		carro.angular_velocity = Vector3.ZERO
		carro.global_transform = Transform3D(Basis(Vector3.UP, atan2(ez.x, ez.z)), mapa.drops_ponto(c) - ez * mid + Vector3.UP * 0.5)
	var po: PostoFerramentas = oficina.posto if oficina else null
	var ra: ServicoRapido = oficina.rapido if oficina else null
	var usar := func(ferr: String, lugar: Vector3) -> void:      # pega no lugar e leva pro lado do carro
		pessoa.global_position = mapa.drops_ponto(lugar)
		cam.look_at((po._pecas[ferr] as Node3D).global_position)
		var ac := po.acao(oficina.local(pessoa.global_position))
		po.fazer(ac)
		print("ta no lugar da ", ferr, ": ", ac, " -> na mão '", po.na_mao, "'")
		pessoa.global_position = oficina._centro_carro() + dx.basis * Vector3(-1.75, 0.1, 0.2)
	# roteiro: [quadros de espera antes, o que faz]
	var passos := [
		[40, func():
			intro = 0.0
			for i in Dados.carros.size():
				if Dados.carros[i]["id"] == "saveirog5":
					Dados.idx = i
			Dados.configs.erase("saveirog5")
			for s in ["", "_lixa", "_polir"]: CamadaTinta.apagar("saveirog5" + s)
			_criar_carro(carro.global_position + Vector3.UP * 0.8, carro.rotation.y)],
		[20, func(): foto.call("00_carro_no_comeco"); print("ta carro começa em ", oficina.local(carro.global_position).snapped(Vector3.ONE * 0.1), " na área de polimento? ", oficina.carro_na_area("polimento"))],
		[20, func(): por_carro.call(Oficina.ELEV)],
		[40, func(): descer(); print("ta desceu ", pe, " ", toast_l.text)],
		[30, func(): pessoa.global_position = mapa.drops_ponto(Vector3(3.0, 0.1, 2.4)); olhar.call(Vector3(0.9, 1.9, 1.2), Vector3(1.9, 0.6, 9.0))],
		[8, func(): foto.call("01_funilaria"); olhar.call(Vector3(2.7, 1.75, 4.6), Vector3(4.2, 0.9, 5.7))],
		[4, func(): foto.call("02_bancada"); olhar.call(Vector3(3.4, 1.9, 13.6), Vector3(2.6, 0.6, 24.0))],
		[4, func(): foto.call("03_polimento"); olhar.call(Vector3(5.0, 1.7, 25.9), Vector3(5.5, 1.3, 28.4))],
		[4, func(): foto.call("04_politriz"); usar_cam_teste = false; _conferir_tela("áreas")],
		[2, func(): usar.call("martelo", Vector3(3.1, 0.1, 5.3))],
		[10, func(): print("ta carro na cabine, martelo: E = ", oficina._acao, " pe ", pe, " eu ", oficina.local(pessoa.global_position), " carro ", oficina.local(oficina._centro_carro()), " dist ", po.dist_carro(), " livre ", po._livre(), " mao ", po.na_mao); oficina.interagir(); print("ta barrou? painel ", ra.aberto(), " aviso '", toast_l.text, "'"); foto.call("05_aviso_area")],
		[10, func(): por_carro.call(Oficina.AREAS["funilaria"][0])],
		[30, func(): pessoa.global_position = oficina._centro_carro() + dx.basis * Vector3(1.55, 0.1, 0.2)],
		[10, func(): print("ta carro na funilaria: E = ", oficina._acao, " eu ", oficina.local(pessoa.global_position), " carro ", oficina.local(oficina._centro_carro()), " dist ", po.dist_carro(), " mao ", po.na_mao, " amassados ", (visual.c.get("amassados", []) as Array).size()); oficina.interagir()],
		[6, func(): foto.call("06_escolha"); _conferir_tela("escolha"); ra._escolheu(true); print("ta começou ", ra.ativo)],
		[30, func(): foto.call("07_martelo_a")], [50, func(): foto.call("07_martelo_b")], [45, func(): foto.call("07_martelo_c")],
		[60, func(): print("ta DESAMASSOU: sobrou ", (Dados.cfg().get("amassados", []) as Array).size(), " ativo ", ra.ativo, " ocupado ", pessoa.ocupado()); foto.call("08_depois_martelo")],
		[4, func(): usar.call("lixa", Vector3(3.1, 0.1, 5.7))],
		[10, func(): oficina.interagir(); ra._escolheu(true); print("ta lixando ", ra.ativo)],
		[30, func(): foto.call("09_lixa_a")], [50, func(): foto.call("09_lixa_b")], [45, func(): foto.call("09_lixa_c")],
		[60, func(): print("ta LIXOU: lixado ", Dados.cfg().get("lixado"), " ativo ", ra.ativo); foto.call("10_depois_lixa"); por_carro.call(Oficina.ELEV)],
		[30, func(): usar.call("pistola", PostoFerramentas.PINTURA + Vector3(-0.1, 0.1, 0.9))],
		[10, func(): oficina.interagir(); ra._escolheu(true)],
		[6, func(): foto.call("11_cor"); _conferir_tela("cores"); ra._pintar("#1f4fd1"); print("ta pintando ", ra.ativo)],
		[30, func(): foto.call("12_pinta_a")], [50, func(): foto.call("12_pinta_b")], [45, func(): foto.call("12_pinta_c")],
		[60, func(): print("ta PINTOU: cor ", Dados.cfg().get("cor"), " polir? ", visual.precisa_polir()); foto.call("13_depois_pintura"); por_carro.call(Oficina.AREAS["polimento"][0])],
		[30, func(): usar.call("politriz", PostoFerramentas.POLIR + Vector3(0.85, 0.1, 0.45))],
		[10, func(): oficina.interagir(); ra._escolheu(true); print("ta polindo ", ra.ativo)],
		[30, func(): foto.call("14_poli_a")], [50, func(): foto.call("14_poli_b")], [45, func(): foto.call("14_poli_c")],
		[60, func(): print("ta POLIU: polido ", Dados.cfg().get("polido"), " fosca ", Dados.cfg().get("fosca")); foto.call("15_depois_polir")],
		[4, func(): po.guardar(); por_carro.call(Oficina.ELEV); Dados.mudar("desgaste", {"carro": {"s": 0.8, "f": 0.0, "a": 0.0, "v": 0.0}}); visual.c["desgaste"] = Dados.cfg()["desgaste"]; visual._aplicar_cores_pecas()],
		[30, func(): pessoa.global_position = mapa.drops_ponto(Vector3(-3.0, 0.1, 15.0)); olhar.call(Vector3(-1.2, 1.7, 19.5), Vector3(-4.6, 0.5, 22.0))],
		[4, func(): foto.call("15b_wap"); usar_cam_teste = false; usar.call("wap", PostoFerramentas.WAP + Vector3(0.6, 0.1, -0.9))],
		[10, func(): print("ta WAP: E = ", oficina._acao); oficina.interagir(); ra._escolheu(false)],
		[30, func(): print("ta lavando na mão ", oficina.mao.ativo, " ", oficina.mao.ferramenta, " pronto ", oficina.mao._medir); oficina.mao.teste_spray = true],
		[60, func(): foto.call("15c_espuma_mao"); _conferir_tela("lavagem"); oficina.mao.teste_spray = false; print("ta espuma ", oficina.mao.espuma.pct_espuma())],
		[2, func():
			var e: Espuma = oficina.mao.espuma          # ensaboa o resto de uma vez (o teste não tem mão)
			for i in e.pos.size(): e.por(i, 1.0)],
		[6, func(): foto.call("15d_tudo_espuma"); print("ta jato virou ", oficina.mao.jato)],
		[4, func(): m_teste_agua()],
		[90, func(): foto.call("15e_agua"); print("ta enxágue ", oficina.mao.espuma.pct_agua()); oficina.mao.teste_spray = false],
		[2, func():
			var e2: Espuma = oficina.mao.espuma
			for i in e2.pos.size(): e2.enxaguar(e2.pos[i], 0.1, 2.0, visual.lavada)],
		[8, func(): print("ta LAVOU NA MÃO: ", oficina.mao._lavou, " desgaste ", Dados.cfg().get("desgaste")); foto.call("15f_limpo"); oficina.mao.fechar(); po.guardar()],
		[10, func(): Dados.mudar("desgaste", {"carro": {"s": 0.8, "f": 0.0, "a": 0.0, "v": 0.0}}); visual.c["desgaste"] = Dados.cfg()["desgaste"]; visual._aplicar_cores_pecas(); oficina.abrir_pintura("funilaria")],
		[10, func(): foto.call("16_menu"); _conferir_tela("menu"); oficina._fazer_servico("carro", "s", "LAVAR"); print("ta lavando pelo menu ", ra.ativo)],
		[45, func(): foto.call("17_lava_a")], [30, func(): foto.call("17_lava_b")], [30, func(): foto.call("17_lava_c")], [30, func(): foto.call("17_lava_d")],
		[60, func(): print("ta LAVOU: ", Dados.cfg().get("desgaste"), " menu voltou ", oficina.pintando); oficina.fechar_pintura()],
		[4, func(): por_carro.call(Oficina.AREAS["funilaria"][0]); Dados.mudar("amassados", [[0.8, 0.7, 0.4, 0.12, 0.03]]); visual.c["amassados"] = [[0.8, 0.7, 0.4, 0.12, 0.03]]; visual._usar_reforma()],
		[20, func(): ra.na_mao("martelo")],
		[130, func(): print("ta NA MÃO pelo menu: martelo aberto ", oficina.mao.ativo, " ", oficina.mao.ferramenta); foto.call("18_na_mao"); oficina.mao.fechar()],
		[10, func(): print("ta fim, em pé ", not pessoa.ocupado(), " gesto ", pessoa.gesto); get_tree().quit()],
	]
	_ta["t"] += 1
	if ft != "" and int(_ta["i"]) < passos.size():              # só desenha a cena perto da hora da foto (o teste roda sem placa de vídeo)
		get_viewport().disable_3d = int(_ta["t"]) < int(passos[_ta["i"]][0]) * 2 - 5
	if int(_ta["i"]) < passos.size() and int(_ta["t"]) >= int(passos[_ta["i"]][0]) * 2:   # (60 por segundo)
		_ta["t"] = 0
		_ta["i"] += 1
		(passos[int(_ta["i"]) - 1][1] as Callable).call()


func _teste_posto() -> void:
	var po: PostoFerramentas = oficina.posto if oficina else null
	if _f > 30 and _f % 4 == 0:
		_conferir_tela("quadro %d" % _f)
	if OS.has_environment("DROPS_FOTO2") and _f in [69, 74, 82, 100, 105, 171, 177, 194]:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO2") % str(_f))
	match _f:
		5:
			intro = 0.0
			for i in Dados.carros.size():
				if Dados.carros[i]["id"] == "saveirog5":
					Dados.idx = i
			Dados.configs.erase("saveirog5")
			for s in ["", "_lixa", "_polir"]: CamadaTinta.apagar("saveirog5" + s)
			_criar_carro(carro.global_position + Vector3.UP * 0.8, carro.rotation.y)
		20:
			var mid := (float(dados["axF"]) + float(dados["axR"])) / 2.0
			var ez: Vector3 = mapa.drops_xf.basis * Oficina.ELEV_EIXO
			teletransportar(mapa.drops_ponto(Oficina.ELEV) - ez * mid, atan2(ez.x, ez.z))
			print("tp ronco: existe ", ronco != null, " ligado ", ronco.ligado if ronco else false)
		60:
			descer()
		70, 150:
			pessoa.global_position = mapa.drops_ponto(PostoFerramentas.PINTURA + Vector3(-0.1, 0.05, 0.9))
		76:
			print("tp canto da pintura: E = ", oficina._acao, " | entrar visível ", botoes["entrar"].visible, " serviços ", botoes["servicos"].visible, " barra ", oficina.barra_elev.visible)
			oficina.interagir()
			print("tp pegou: ", po.na_mao, " pendurada some ", not (po._pecas["pistola"] as Node3D).visible)
		80:
			print("tp na mão do boneco: ", pessoa._ferr != null, " E = ", oficina._acao)
			pessoa.global_position = mapa.drops_ponto(Oficina.ELEV + Vector3(1.75, 0.05, -0.4))
		86:
			print("tp do lado do carro: distância ", snappedf(po.dist_carro(), 0.01), " E = ", oficina._acao, " entrar visível ", botoes["entrar"].visible)
			oficina.interagir()
			print("tp escolha aberta: ", oficina.rapido.aberto())
			oficina.rapido._escolheu(false)
			print("tp pintando: ", oficina.mao.ativo, " ", oficina.mao.ferramenta, " misturador ", oficina.mao.painel_cor.visible)
		96:
			oficina.mao.fechar()
		102:
			print("tp terminou: continua na mão ", po.na_mao, " modelo ", pessoa._ferr != null, " E = ", oficina._acao)
			oficina.interagir()
			oficina.rapido._escolheu(false)
			print("tp de novo: misturador ", oficina.mao.painel_cor.visible)
			oficina.mao.fechar()
		156:
			print("tp voltou no canto: E = ", oficina._acao)
			oficina.interagir()
			print("tp guardou: mão '", po.na_mao, "' pendurada ", (po._pecas["pistola"] as Node3D).visible)
			pessoa.global_position = mapa.drops_ponto(Vector3(PostoFerramentas.BANCADA.x - 0.95, 0.05, PostoFerramentas.BANCADA.z))
		164:
			for alvo in ["martelo", "lixa"]:
				var pz: Vector3 = (po._pecas[alvo] as Node3D).global_position
				cam.look_at(pz)
				var ac := po.acao(oficina.local(pessoa.global_position))
				po.fazer(ac)
				print("tp canto da funilaria olhando pro ", alvo, ": ", ac, " -> ", po.na_mao)
				po.guardar()
			po.pegar(OS.get_environment("DROPS_FERR") if OS.has_environment("DROPS_FERR") else "lixa")
			if OS.get_environment("DROPS_FERR") == "martelo":   # foto dos dois últimos amassados
				visual.c["amassados"] = (visual.c["amassados"] as Array).slice(0, 2)
				visual._usar_reforma()
			oficina.alternar_barra()
		168:
			pessoa.global_position = mapa.drops_ponto(Oficina.ELEV + Vector3(1.75, 0.05, -0.4))
		174:
			print("tp lixa no carro: E = ", oficina._acao)
			oficina.interagir()
			oficina.rapido._escolheu(false)
			print("tp lixando: ", oficina.mao.ativo, " ", oficina.mao.ferramenta)
			if not OS.has_environment("DROPS_FERR"):
				oficina.mao.fechar()
		179:
			oficina.mao.fechar()
			print("tp barra com M: ", oficina.barra_elev.visible, " botões ", oficina.barra_elev.get_child(0).get_child_count())
			_conferir_tela("barra de serviços aberta")
			oficina.alternar_barra()
			pessoa.global_position = carro.global_position + Vector3(0, 0.1, 14.0)   # longe: some tudo
		188:   # (23/12) volta até onde só o SERVIÇOS (M) aparece: antes ele nascia com a barra "zerada" e saía da tela
			pessoa.global_position = oficina._centro_carro() + (pessoa.global_position - oficina._centro_carro()).normalized() * 5.2
		194:
			print("tp só o serviços: visível ", botoes["servicos"].visible, " entrar ", botoes["entrar"].visible, " em ", (botoes["servicos"] as Control).get_global_rect())
			_conferir_tela("só o serviços")
			pessoa.global_position = carro.global_position + carro.global_basis.x * 1.6
			entrar_carro()
		202:
			print("tp entrou no carro: mão '", po.na_mao, "' motor ligado ", ronco.ligado, " partida tocando ", ronco._partida.playing)
			var dtq := 1.0 / 60.0
			var linha := []
			ronco._t_partida = 0.0
			ronco.rpm = 1000.0
			for i in 90:
				ronco.atualizar(dtq, 0.0, 45.0, 1.0)
				if i % 15 == 0: linha.append(int(ronco.rpm))
			print("tp acelerando parado (até uns 4200): ", linha)
			linha.clear()
			var v := 0.0
			for i in 900:
				v = minf(v + dtq * 3.2, 44.0)
				ronco.atualizar(dtq, v, 45.0, 1.0)
				if i % 60 == 0: linha.append("%dª %d" % [ronco.marcha + 1, int(ronco.rpm)])
			print("tp arrancada: ", linha)
			get_tree().quit()


## (23/12) um "pintor" anda em volta do carro e passa a ferramenta em tudo que ele enxerga (em pé, agachado e no
## banco). A cobertura tem que chegar em 100%; depois a politriz; confere cor, custo e o acabamento liso
func _pintor(camada: CamadaTinta, cor_t: Color, taxa: float) -> int:
	var cx := visual.caixa_lataria()
	var esp := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = PinturaMao.COLISAO
	var n := 0
	var chao := -visual.base_y
	for olho in [1.02, 1.62, 2.05]:
		for k in 72:
			var a := TAU * k / 72.0
			var meio := cx.get_center()
			var de := Vector3(meio.x + sin(a) * (cx.size.x * 0.5 + 0.75), chao + olho, meio.z + cos(a) * (cx.size.z * 0.5 + 0.75))
			q.from = visual.corpo.global_transform * de
			for i in 60:
				for j in 16:
					var alvo := cx.position + Vector3(0.5, 0.0, 0.0) * cx.size + Vector3(0, (j + 0.5) / 16.0 * cx.size.y, (i + 0.5) / 60.0 * cx.size.z)
					alvo.x = clampf(de.x, cx.position.x + 0.15, cx.end.x - 0.15)
					if olho > 2.0:                # no banco: teto, capô e tampa
						alvo = Vector3(meio.x + (j / 15.0 - 0.5) * cx.size.x, cx.position.y + cx.size.y * 0.6, alvo.z)
					if Vector2(alvo.x - de.x, alvo.z - de.z).length() > (1.5 if olho < 2.0 else 1.9):
						continue
					q.to = visual.corpo.global_transform * (de + (alvo - de) * 2.5)
					var hit: Dictionary = esp.intersect_ray(q)
					if hit.is_empty() or not (hit["collider"] as Node).has_meta("malha"):
						continue
					camada.pintar(visual.ponto_no_carro((hit["collider"] as Node).get_meta("malha"), hit["position"]), cor_t, taxa, 0.08 if taxa < 1.0 else 0.135)
					n += 1
	return n


## (23/12) nível, prêmio, pintura por nível e pedidos sorteados do PC
func _teste_nivel() -> void:
	if OS.has_environment("DROPS_FOTO2") and _f in [66, 78, 96, 120]:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO2") % str(_f))
	match _f:
		5:
			intro = 0.0
			Dados.entrar_historia()
			Dados.dinheiro = 20000
			Dados.historia = {"etapa": "loja", "garagem": ["saveirog5"], "nivel": 1, "xp": 0, "servicos_feitos": 2}
			Dados.idx = Dados.indice_de("saveirog5")
			_criar_carro(carro.global_position + Vector3.UP * 0.3, carro.rotation.y)
			historia = Historia.new()
			historia.m = self
			add_child(historia)
		50:
			descer()
			if hud.find_child("NivelHud", true, false) == null:   # (modo oficina não tem o mapa nem o nível)
				_hud_mapa()
				_posicionar_botoes()
				var nh := NivelHud.new(self)
				hud.add_child(nh)
			var d0 := Dados.dinheiro
			for q in [[140, "lixou na mão"], [100, "pintou na mão"]]:
				Dados.ganhar_xp(q[0], q[1])
			print("tn 240 XP: nível ", Dados.nivel(), " faixa ", Dados.xp_faixa(), " ganhou ", Dados.reais(Dados.dinheiro - d0), " pele ", Dados.pele_do_pintor())
		70:
			var linha := []
			while Dados.nivel() < 11:
				var d1 := Dados.dinheiro
				Dados.ganhar_xp(Dados.xp_do_nivel(Dados.nivel() + 1) - int(Dados.historia["xp"]), "")
				linha.append("%d: +%d pele %.2f polir x%.1f" % [Dados.nivel(), Dados.dinheiro - d1, Dados.pele_do_pintor(), Dados.vel_polir(Dados.pele_do_pintor())])
			print("tn ", linha)
			var pele10: bool = oficina.tinta_fresca()
			print("tn nível 11 pintou: precisa polir ", pele10, " polido ", Dados.cfg().get("polido"))
			Dados.historia["nivel"] = 1
			Dados.historia["xp"] = 0
			for k in 200:
				Dados.historia.erase("pedido")
				var p: Dictionary = historia._pedido_sorteado()
				Dados.historia["ultimo_pedido"] = p["carro"]
				if k < 4:
					print("tn pedido: ", p["cliente"], " · ", p["nome_carro"], " · ", (p["itens"] as Array).map(func(i): return i["nome"]), " paga ", p["pago"])
				if Dados.indice_de(p["carro"]) < 0 or int(p["pago"]) <= int(p["custo"]) or int(Dados.carros[Dados.indice_de(p["carro"])]["preco"]) > 40000:
					print("tn RUIM ", p)
		80:
			while true:
				Dados.historia.erase("pedido")
				if (historia._pedido_sorteado()["itens"] as Array).size() == 4:   # pintura sem amassado
					break
			var pd: Dictionary = Dados.historia["pedido"]
			historia._aceitar(pd)
			print("tn aceitou ", pd["nome_carro"], ": usando ", Dados.carro()["id"], " amassados ", (visual.c.get("amassados", []) as Array).size(), " tinta velha ", visual.desgaste("carro")["v"], " feitos ", historia.feitos(), " pedido guardado ", Dados.historia.has("pedido"))
			historia.abrir_pc("servico")
		100:
			historia.pc_painel.visible = false
			for q in [["desgaste", {}], ["cor", historia.cor_do_pedido()]]:
				Dados.mudar(q[0], q[1])
			oficina.tinta_fresca()
			print("tn pintou nível 1: fosca ", Dados.cfg().get("fosca"), " feitos ", historia.feitos())
			oficina.polimento_pronto()
			print("tn poliu: ", historia.feitos())
		110:
			entrar_carro_ja()
			carro.global_position = historia._no_chao(Historia.G3_LOCAL, 0.5)
			carro.linear_velocity = Vector3.ZERO
		118:
			print("tn na rua: ação ", historia._acao, " botão ", historia.botao.text)
			historia._entregar()
			Dados.ganhar_xp(400, "")
		124:
			print("tn entregou: xp ", Dados.historia["xp"], " nível ", Dados.nivel(), " texto ", historia._quem.text)
			historia._carona()
			print("tn no meu carro: ", Dados.carro()["id"], " parado ", historia.parado)
			get_tree().quit()


## (23/12) seu carro fica parado onde você deixou enquanto faz o do cliente; dá pra entrar nele; entregou = carona
func _teste_parado() -> void:
	match _f:
		5:
			intro = 0.0
			Dados.entrar_historia()
			Dados.dinheiro = 20000
			Dados.historia = {"etapa": "primeiro_carro", "garagem": ["saveirog5"], "nivel": 1, "xp": 0}
			Dados.idx = Dados.indice_de("saveirog5")
			_criar_carro(carro.global_position + Vector3.UP * 0.3, carro.rotation.y)
			historia = Historia.new()
			historia.m = self
			add_child(historia)
		50:
			descer()
			print("tk antes: carro ", Dados.carro()["id"], " em ", carro.global_position.snapped(Vector3.ONE * 0.1))
			historia._aceitar({})
			print("tk aceitou: usando ", Dados.carro()["id"], " | parado ", historia._parado_id, " em ", historia.parado.global_position.snapped(Vector3.ONE * 0.1),
				" | itens ", historia.servico()["itens"].map(func(i): return i["nome"]), " pago ", historia.servico()["pago"], " dinheiro ", Dados.dinheiro)
		60:
			print("tk salvo: ", Dados.historia.get("parado"), " distância entre os dois ", snappedf(carro.global_position.distance_to(historia.parado.global_position), 0.1))
			pessoa.global_position = historia.parado.global_position + historia.parado.global_basis.x * 1.8 + Vector3.UP * 0.2
		66:
			print("tk do lado do meu: ", historia.perto_do_parado(), " botão '", botoes["entrar"].text, "' visível ", botoes["entrar"].visible)
			entrar_carro()
		72:
			print("tk entrei no meu: usando ", Dados.carro()["id"], " a pé ", pe, " parado ", historia._parado_id, " altura do meu ", snappedf(carro.global_position.y - historia._piso(carro.global_position).y, 0.01))
			descer()
		80:
			pessoa.global_position = historia.parado.global_position + historia.parado.global_basis.x * 1.8 + Vector3.UP * 0.2
		86:
			print("tk do lado do cliente: botão '", botoes["entrar"].text, "'")
			entrar_carro()
		92:
			print("tk voltei pro do cliente: ", Dados.carro()["id"], " parado ", historia._parado_id, " cor do pedido ", historia.cor_do_pedido())
			Dados.mudar("desgaste", {})
			Dados.mudar("cor", "#d40000")
			print("tk pintei de vermelho ferrari: ", historia.feitos())
			oficina.polimento_pronto()
			print("tk poli: ", historia.feitos())
			historia._repor_parado()
		100:
			print("tk recarregou o jogo: parado ", historia._parado_id)
			historia._entregar()
			print("tk entregou: botão da conversa ", historia.dialogo_botoes.get_child_count())
			historia._carona()
		106:
			print("tk carona: usando ", Dados.carro()["id"], " em ", carro.global_position.snapped(Vector3.ONE * 0.1), " parado ", historia.parado, " salvo ", Dados.historia.get("parado"))
			get_tree().quit()


func _teste_polir() -> void:
	var mo: PinturaMao = oficina.mao if oficina else null
	if OS.has_environment("DROPS_FOTO2") and _f in [83, 145, 153, 168, 173, 180]:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO2") % str(_f))
	match _f:
		5:
			intro = 0.0
			var alvo := OS.get_environment("DROPS_CARRO") if OS.has_environment("DROPS_CARRO") else "saveirog3"
			Dados.idx = Dados.indice_de(alvo)
			for k in ["amassados", "polido", "fosca", "cor", "desgaste", "lixado"]:
				if Dados.configs.has(alvo): Dados.configs[alvo].erase(k)
			_criar_carro(carro.global_position + Vector3.UP * 0.8, carro.rotation.y)
		20:
			var mid := (float(dados["axF"]) + float(dados["axR"])) / 2.0
			var ez: Vector3 = mapa.drops_xf.basis * Oficina.ELEV_EIXO
			teletransportar(mapa.drops_ponto(Oficina.ELEV) - ez * mid, atan2(ez.x, ez.z))
		70:
			descer()
			print("tq ", dados["id"], ": tinta velha, dá pra polir? ", oficina.pode_polir())
			if OS.has_environment("DROPS_FOTO2"):   # foto do painel com a pistola e a politriz
				primeira_pessoa = true
				toast_t = 0.0
				pessoa.global_position = mapa.drops_ponto(PostoFerramentas.PINTURA + Vector3(-0.1, 0.05, 1.05))
				var pn := oficina.posto._pecas["politriz"] as Node3D
				var dv: Vector3 = pessoa.global_position - pn.global_position
				ape_yaw = atan2(dv.x, dv.z)
				ape_pitch = -0.08
		84:
			visual.fechar_tudo()
			if OS.has_environment("DROPS_FOTO2"):
				primeira_pessoa = false
				pessoa.global_position = mapa.drops_ponto(Oficina.ELEV + Vector3(1.75, 0.05, -0.4))
		90:
			mo.pedir_cor = false
			mo.cor = Color("#b5121b")
			mo.abrir("pistola")
		150:
			print("tq amostras ", mo._amostras.size(), " mediu ", mo._medir, " cobertura antes ", mo.cobertura)
			var t0 := Time.get_ticks_msec()
			var n := _pintor(mo.camada, mo.cor, 0.6)
			mo._medir_cobertura()
			print("tq pintor: ", n, " gotas em ", Time.get_ticks_msec() - t0, " ms -> cobertura ", snappedf(mo.cobertura, 0.001), " falta '", mo._falta, "' texto ")
			mo._mostrar_falta(true)
			print("tq pontinhos do que falta: ", mo._marcas.multimesh.visible_instance_count)
			if OS.has_environment("DROPS_PONTOS"):
				for p in mo._amostras:
					if float(mo.camada.ler(p)[0]) < PinturaMao.COBERTO:
						print("tqp ", snapped(p, Vector3.ONE * 0.01), " ", visual.lugar(p))
		154:
			print("tq tela: ", mo.info.text)
			mo.fechar()
			print("tq fechou: cor ", Dados.cfg().get("cor"), " fosca ", Dados.cfg().get("fosca"), " polido ", Dados.cfg().get("polido"), " camada ", visual.camada != null, " precisa polir ", visual.precisa_polir(), " dá pra polir ", oficina.pode_polir())
		160:
			mo.abrir("politriz")
			print("tq politriz ativa ", mo.ativo, " ", mo.ferramenta, " grade ", mo.lixa_c != null)
			if OS.has_environment("DROPS_FOTO2"):   # metade polida
				ape_yaw -= 0.25
				mo.pitch = -0.32
				for k in 400:
					var am: Vector3 = mo._amostras[randi() % mo._amostras.size()]
					if am.z > 0.35:
						mo.lixa_c.pintar(am, Color.WHITE, 1.0, 0.16)
				mo.lixa_c.enviar()
		170:
			_pintor(mo.lixa_c, Color.WHITE, 1.0)
			mo._medir_lixa()
			print("tq poliu ", snappedf(mo.lixado, 0.001))
		174:
			print("tq tela: ", mo.info.text)
			mo.fechar()
			print("tq polida: polido ", Dados.cfg().get("polido"), " fosca ", Dados.cfg().get("fosca"), " shader ", visual.mat_pintura.get_shader_parameter("polido"), " dá pra polir de novo ", oficina.pode_polir())
			Dados.mudar("cor", "#1f6fd1")
			print("tq pintou pelo menu: polido ", Dados.cfg().get("polido"))
			get_tree().quit()


func _teste_reforma() -> void:
	match _f:
		5:
			intro = 0.0
			for i in Dados.carros.size():
				if Dados.carros[i]["id"] == "astrag":
					Dados.idx = i
			Dados.mudar("amassados", null)
			Dados.configs[Dados.carro()["id"]].erase("amassados")
			Dados.mudar("desgaste", {})
			_criar_carro(carro.global_position + Vector3.UP * 0.8, carro.rotation.y)
		20:
			print("tr chegou: amassados ", (visual.c.get("amassados", []) as Array).size(), " desgaste ", visual.c.get("desgaste"),
				" salvo ", (Dados.cfg().get("amassados", []) as Array).size())
			var mid := (float(dados["axF"]) + float(dados["axR"])) / 2.0
			var c := mapa.drops_ponto(Oficina.ELEV)
			var ez: Vector3 = mapa.drops_xf.basis * Oficina.ELEV_EIXO
			teletransportar(c - ez * mid, atan2(ez.x, ez.z))
		70:
			descer()
		90:
			oficina.mao.abrir("martelo")
			print("tr martelo ativo ", oficina.mao.ativo, " ferramenta ", oficina.mao.ferramenta, " contorno ", visual.vendo_dentes)
		100:
			# bate em cada amassado até sumir (sem precisar mirar: o mesmo que o clique faz no ponto)
			var golpes := 0
			while not (visual.c.get("amassados", []) as Array).is_empty() and golpes < 80:
				var a: Array = visual.c["amassados"][0]
				var pc := Vector3(float(a[0]), float(a[1]), float(a[2]))
				oficina.mao._impacto([visual.corpo.global_transform * pc, pc], true)
				golpes += 1
			print("tr martelo: ", golpes, " golpes, sobrou ", (visual.c.get("amassados", []) as Array).size(), " salvo ", (Dados.cfg().get("amassados", []) as Array).size())
		110:
			oficina.mao.fechar()
			print("tr fechou martelo: contorno ", visual.vendo_dentes)
		120:
			oficina.mao.abrir("lixa")
		150:
			var lx: CamadaTinta = oficina.mao.lixa_c
			var cx := visual.caixa_lataria()
			var am: PackedVector3Array = oficina.mao._amostras
			print("tr amostras ", am.size(), " caixa ", cx)
			for k in range(0, am.size(), 2):   # metade da lataria
				lx.pintar(am[k], Color.WHITE, 1.2, 0.09)
			oficina.mao._medir_lixa()
			print("tr lixa na mão: lixado ", oficina.mao.lixado)
		160:
			oficina.mao.fechar()
			print("tr fechou lixa: cfg lixado ", Dados.cfg().get("lixado"), " arquivo ", FileAccess.file_exists("user://tinta/astrag_lixa.tinta"))
		170:
			oficina._fazer_servico("carro", "f", "LIXAR")
		760:
			print("tr boneco lixou: lixado ", Dados.cfg().get("lixado"), " desgaste ", Dados.cfg().get("desgaste"), " ocupado ", pessoa.ocupado())
			oficina._pintando_ja = true
			oficina._mudar("cor", "#1f6fd1")
			oficina._pintando_ja = false
			print("tr pintou: desgaste ", Dados.cfg().get("desgaste"), " lixa ", visual.lixa != null, " lixado ", Dados.cfg().get("lixado"))
		770:
			# de novo acabado e o modo livre deixa novo na hora
			Dados.mudar("amassados", [[0.0, 0.5, 0.0, 0.1, 0.02]])
			visual.c["amassados"] = [[0.0, 0.5, 0.0, 0.1, 0.02]]
			oficina.restaurar_carro()
			print("tr restaurado: amassados ", Dados.cfg().get("amassados"), " desgaste ", Dados.cfg().get("desgaste"))
			get_tree().quit()


func _teste13() -> void:
	# (fase 2) boneco trabalhando: G3 velha no elevador, lava a porta, desamassa o carro, pinta
	var ft := OS.get_environment("DROPS_FOTO")
	var foto := func(n: String) -> void:
		if ft != "":
			get_viewport().get_texture().get_image().save_png(ft % n)
	match _f:
		5:
			intro = 0.0
			for i in Dados.carros.size():
				if Dados.carros[i]["id"] == "saveirog3":
					Dados.idx = i
			Dados.mudar("sem_pecas", [])
			Dados.mudar("desgaste", {"carro": {"f": 0.65, "s": 0.45, "a": 0.5}})
			_criar_carro(carro.global_position + Vector3.UP * 0.8, carro.rotation.y)
		20:
			var mid := (float(dados["axF"]) + float(dados["axR"])) / 2.0
			var c := mapa.drops_ponto(Oficina.ELEV)
			var ez: Vector3 = mapa.drops_xf.basis * Oficina.ELEV_EIXO
			teletransportar(c - ez * mid, atan2(ez.x, ez.z))
		70:
			descer()
		80:
			pessoa.global_position = mapa.drops_ponto(Vector3(1.0, 0.1, 16.0))
			if _cam_t == null:
				_cam_t = Camera3D.new(); _cam_t.far = 300.0; _cam_t.fov = 65.0; add_child(_cam_t)
			_cam_t.current = true
			_cam_t.global_position = mapa.drops_ponto(Vector3(2.2, 2.0, 22.6))
			_cam_t.look_at(mapa.drops_ponto(Vector3(-2.4, 0.7, 18.0)))
		90:
			oficina._fazer_servico("PFL", "s", "LAVAR")
		330:
			foto.call("1_lavando")
			print("t13 anim ", pessoa.atual, " ferramenta ", pessoa._ferr != null)
		640:
			print("t13 desgaste depois de lavar: ", Dados.cfg().get("desgaste"), " ocupado ", pessoa.ocupado())
			oficina._fazer_servico("carro", "a", "DESAMASSAR")
		900:
			foto.call("2_desamassando")
			print("t13 anim ", pessoa.atual)
		1200:
			print("t13 desgaste depois: ", Dados.cfg().get("desgaste"), " ocupado ", pessoa.ocupado())
			oficina._alvo_pintura = ""
			oficina._mudar("cor", "#1f6fd1")
		1380:
			foto.call("3_pintando")
			print("t13 anim ", pessoa.atual, " cor ainda ", Dados.cfg().get("cor"))
		1600:
			foto.call("4_pintado")
			print("t13 cor depois ", Dados.cfg().get("cor"))
			Dados.mudar("desgaste", {"carro": {"f": 0.65, "s": 0.45, "a": 0.5}})
			Dados.mudar("cor", "#8d1d1d")
			get_tree().quit()


func _teste20() -> void:
	# (modo história) 2º serviço: aceita o Vambora pelo PC, troca as rodas pra aro 17, põe ar e soca pelo PC
	if _f == 60:
		intro = 0.0
		Dados.entrar_historia()
		Dados.zerar_historia()
		Dados.comprar(Dados.indice_de("corsa"))
		Dados.historia["etapa"] = "volta_oficina"
		Dados.historia["servicos_feitos"] = 1
		Dados.configs.erase("bora")
		_criar_carro(carro.global_position + Vector3.UP * 0.5, carro.rotation.y)
		historia = Historia.new()
		historia.m = self
		add_child(historia)
	elif _f == 120:
		descer()
	elif _f == 160:
		historia._aceitar(historia._pedido_vambora())
		Dados.historia["etapa"] = "servico2"
		print("t20 aceitou: carro=", Dados.carro()["id"], " dinheiro=", Dados.dinheiro, " feitos=", historia.feitos())
	elif _f == 200:
		Dados.pagar(Dados.custo_roda(17))
		historia._mudar_carro("aro", 17)
		Dados.pagar(Dados.CUSTO_SUSPENSAO)
		historia._mudar_carro("ar", true)
		var rmax := CarroVisual.rebaixo_max(Dados.carro())
		historia._mudar_carro("rebaixo", minf(14.0, rmax))
		historia._mudar_carro("rebaixo_tras", minf(14.0, rmax))
	elif _f == 260:
		print("t20 depois: dinheiro=", Dados.dinheiro, " feitos=", historia.feitos(), " estado=", historia.servico().get("estado"), " cfg aro=", Dados.cfg().get("aro"), " ar=", Dados.cfg().get("ar"), " reb=", Dados.cfg().get("rebaixo"), "/", Dados.cfg().get("rebaixo_tras"))
		Dados.sair_historia()
		get_tree().quit()


## (23/12) tudo que está escrito na tela agora (pros testes acharem aviso que devia ter sumido)
func _textos_na_tela() -> Array:
	var r := []
	for l in get_tree().root.find_children("*", "Label", true, false):
		var lb := l as Label
		if lb.is_visible_in_tree() and lb.text.strip_edges() != "" and lb.modulate.a > 0.05 and lb.self_modulate.a > 0.05:
			r.append(lb.text.replace("\n", " / "))
	return r


## sobrou alguma coisa da corrida depois que ela acabou? (tela, mapa, GPS, marcação salva)
func _sobra_da_corrida(quando: String) -> void:
	var cl: Clandestina = historia.clandestina
	var sobra := []
	for t in _textos_na_tela():
		if "Juscelino" in t:
			sobra.append("aviso '" + t + "'")
	if cl.ativa or cl._feixe.visible or cl.rival != null: sobra.append("ponto/rival no mapa")
	if gps != null: sobra.append("GPS")
	if Dados.historia.get("clandestina_marcada", false): sobra.append("marcação salva")
	print("t19 SOBRA ", quando, ": ", sobra if not sobra.is_empty() else "nada (certo)")


## volta como se tivesse ido pra garagem e voltado (a história é montada de novo com o que está salvo)
func _remontar_historia() -> void:
	for n in [historia.clandestina._feixe, historia.clandestina._seta, historia.clandestina.rival]:
		if n: n.queue_free()
	historia.queue_free()
	historia = Historia.new()
	historia.m = self
	add_child(historia)


var _t19 := {}
func _teste19() -> void:
	# (modo história) depois de entregar a G3: PC -> CLANDESTINA -> corre (piloto automático) -> ganha a 1ª;
	# a 2ª perde com motor original, compra o estágio 1 no PC e ganha
	var ft := OS.get_environment("DROPS_FOTO")
	var foto := func(n: String) -> void:
		if ft != "":
			get_viewport().get_texture().get_image().save_png(ft % n)
	var log := func(o: String) -> void:
		print("t19 [", _f, "] ", o, " | dinheiro=", Dados.dinheiro, " clandestina=", Dados.historia.get("clandestina", 0), " motor=", Dados.cfg().get("motor", 0), " etapa=", Dados.historia.get("etapa"))
	if _t19.is_empty():
		_t19 = {"fase": "montar", "t": 0.0, "corridas": 0}
	var dt := get_physics_process_delta_time()
	_t19["t"] += dt
	var cl: Clandestina = historia.clandestina if historia else null
	match _t19["fase"]:
		"montar":
			if _t19["t"] < 1.0:
				return
			intro = 0.0
			Dados.entrar_historia()
			Dados.zerar_historia()
			Dados.comprar(Dados.indice_de("corsa"))
			Dados.historia["etapa"] = "volta_oficina"
			Dados.historia["servicos_feitos"] = 1
			_criar_carro(carro.global_position + Vector3.UP * 0.5, carro.rotation.y)
			historia = Historia.new()
			historia.m = self
			add_child(historia)
			_t19["fase"] = "ao_pc"; _t19["t"] = 0.0
		"ao_pc":
			if _t19["t"] < 1.5:
				return
			descer()
			_t19["fase"] = "no_pc"; _t19["t"] = 0.0
		"no_pc":
			if _t19["t"] < 1.0:
				return
			var fr: Vector3 = historia.pc.global_basis.z
			pessoa.global_position = historia.pc.global_position + fr * 0.9 + Vector3.UP * 0.1
			_t19["fase"] = "abrir"; _t19["t"] = 0.0
		"abrir":
			if _t19["t"] < 1.0:
				return
			log.call("perto do pc=" + str(historia.perto_do_pc()) + " acao=" + historia._acao)
			if _cam_t == null:
				_cam_t = Camera3D.new(); _cam_t.far = 300.0; _cam_t.fov = 60.0; add_child(_cam_t)
			_cam_t.current = true
			_cam_t.global_position = historia.pc.global_position + historia.pc.global_basis.z * 2.6 + historia.pc.global_basis.x * 1.2 + Vector3.UP * 1.6
			_cam_t.look_at(historia.pc.global_position + Vector3.UP * 0.9)
			_t19["fase"] = "foto_pc"; _t19["t"] = 0.0
		"foto_pc":
			if _t19["t"] < 0.5:
				return
			foto.call("1_pc")
			_cam_t.current = false
			historia.abrir_pc("clandestina")
			_t19["fase"] = "tela"; _t19["t"] = 0.0
		"tela":
			if _t19["t"] < 0.6:
				return
			foto.call("2_tela_clandestina")
			historia.abrir_pc("motor")
			_t19["fase"] = "tela2"; _t19["t"] = 0.0
		"tela2":
			if _t19["t"] < 0.6:
				return
			foto.call("3_tela_motor")
			historia.abrir_pc("servico")
			_t19["fase"] = "tela3"; _t19["t"] = 0.0
		"tela3":
			if _t19["t"] < 0.6:
				return
			foto.call("4_tela_servico")
			historia.abrir_pc("clandestina")
			for b in historia._pc_conteudo.get_children():
				if b is Button and (b as Button).text == "MARCAR NO MAPA":
					(b as Button).pressed.emit()
			_t19["fase"] = "ir"; _t19["t"] = 0.0
		"ir":
			if _t19["t"] < 0.5:
				return
			var d := cl.dir3()
			teletransportar(mapa.no_chao(cl.na_pista(0.0, 0.0) - d * 6.0, 0.6), atan2(d.x, d.z))
			_t19["fase"] = "esperar_botao"; _t19["t"] = 0.0
		"esperar_botao":
			if _t19["t"] < 3.0:
				return
			historia._atualizar_botao()
			log.call("na largada: acao=" + historia._acao + " botao=" + historia.botao.text)
			foto.call("5_largada_%d" % _t19["corridas"])
			historia._apertou()
			_t19["fase"] = "correndo"; _t19["t"] = 0.0
		"correndo":
			if cl.contagem <= 0.0 and cl.correndo:
				_acel_teste = 1.0
				var pr := cl.progresso(carro.global_position)
				var alvo := cl.na_pista(pr.x + 18.0, Clandestina.FAIXA)
				var fr := carro.global_basis.z
				var quer := Vector3(alvo.x - carro.global_position.x, 0, alvo.z - carro.global_position.z).normalized()
				_vira_teste = clampf(fr.cross(quer).y * 3.0, -1.0, 1.0)
				if int(_t19["t"] * 60) == 300:
					foto.call("6_correndo_%d" % _t19["corridas"])
			if not cl.correndo and _t19["t"] > 5.0:
				_acel_teste = 0.0
				_vira_teste = 0.0
				_t19["corridas"] += 1
				log.call("fim da corrida " + str(_t19["corridas"]) + ": " + historia.dialogo_l.text.get_slice("\n", 0))
				foto.call("7_resultado_%d" % _t19["corridas"])
				_t19["fase"] = "depois"; _t19["t"] = 0.0
		"depois":
			if _t19["t"] < 1.0:
				return
			var ganhou := int(_t19["corridas"]) != 2
			if not _t19.has("viu"):
				_t19["viu"] = true
				if not ganhou:
					for b in historia.dialogo_botoes.get_children():
						if (b as Button).text == "DEPOIS":
							(b as Button).pressed.emit()
				historia.dialogo.visible = false
				_sobra_da_corrida("ganhou" if ganhou else "perdeu e escolheu DEPOIS")
				_remontar_historia()
				return
			if _t19["t"] < 2.5:
				return
			_sobra_da_corrida("indo na garagem e voltando")
			_t19.erase("viu")
			cl = historia.clandestina
			match int(_t19["corridas"]):
				1:   # ganhou a 1ª: marca a 2ª no PC e corre com motor original
					historia.abrir_pc("clandestina")
					for b in historia._pc_conteudo.get_children():
						if b is Button and (b as Button).text == "MARCAR NO MAPA":
							(b as Button).pressed.emit()
					cl._process(0.0)
					print("t19 marcou a 2ª no carro: ", _textos_na_tela().filter(func(x): return "Juscelino" in x))
					_t19["fase"] = "ir"
				2:   # perdeu a 2ª: compra o estágio 1 e tenta de novo
					Dados.pagar(int(Dados.MOTOR[1][1]))
					Dados.mudar("motor", 1)
					cfg = Dados.cfg()
					cl.ativar()
					_t19["fase"] = "ir"
				_:
					log.call("fim")
					Dados.sair_historia()
					get_tree().quit()
			_t19["t"] = 0.0


var _t18 := {}
var _acel_teste := 0.0   # testes automáticos: acelerador apertado
var _vira_teste := 0.0   # testes automáticos: volante (-1 direita .. 1 esquerda)
var _cl_teste: Clandestina
func _teste18() -> void:
	# mede o tempo dos 500 m da clandestina (Av. Juscelino) de cada carro inicial com cada estágio de motor,
	# com um "piloto" que segue a avenida
	var carros: Array = ["corsa", "golg2", "clio", "astrag", "logan"]
	var niveis := [0, 1, 2, 3]
	if OS.has_environment("DROPS_T18"):          # outros carros, só original e no talo
		carros = Array(OS.get_environment("DROPS_T18").split(","))
		niveis = [0, 3]
	if _t18.is_empty():
		_t18 = {"k": 0, "fase": "largar", "t": 0.0}
		intro = 0.0
		_cl_teste = Clandestina.new()
		_cl_teste.m = self
		add_child(_cl_teste)
	var k: int = _t18["k"]
	if k >= carros.size() * niveis.size():
		get_tree().quit()
		return
	var cid: String = carros[k / niveis.size()]
	var mot: int = niveis[k % niveis.size()]
	var dt := get_physics_process_delta_time()
	match _t18["fase"]:
		"largar":
			Dados.idx = Dados.indice_de(cid)
			Dados.mudar("motor", mot)
			var d := _cl_teste.dir3()
			_criar_carro(mapa.no_chao(_cl_teste.na_pista(0.0, Clandestina.FAIXA), 1.0), atan2(d.x, d.z))
			mapa.carregar_perto(carro.global_position)
			_t18["fase"] = "assentar"
			_t18["t"] = 0.0
		"assentar":
			_t18["t"] += dt
			if _t18["t"] > 3.0:
				_t18["t"] = 0.0
				_t18["fase"] = "correr"
				_acel_teste = 1.0
		"correr":
			_t18["t"] += dt
			_cl_teste.limpar_pista()
			var pr := _cl_teste.progresso(carro.global_position)
			var alvo := _cl_teste.na_pista(pr.x + 18.0, Clandestina.FAIXA)
			var fr := carro.global_basis.z
			var quer := Vector3(alvo.x - carro.global_position.x, 0, alvo.z - carro.global_position.z).normalized()
			_vira_teste = clampf(fr.cross(quer).y * 3.0, -1.0, 1.0)
			if pr.x >= 500.0 or _t18["t"] > 60.0:
				_acel_teste = 0.0
				_vira_teste = 0.0
				print("t18 ", cid, " motor ", mot, " 500m em %.2f s (vel final %.0f km/h, fora da pista %.1f m)" % [_t18["t"], carro.linear_velocity.length() * 3.6, pr.y])
				_t18["k"] = k + 1
				_t18["fase"] = "largar"


func _teste21() -> void:
	# (modo história) loja do Drafael: um de cada carro, comprar à vista, trocar o seu, vender
	var ft := OS.get_environment("DROPS_FOTO")
	var log := func(o: String) -> void:
		print("t21 [", _f, "] ", o, " | carro=", Dados.carro()["id"], " dinheiro=", Dados.dinheiro, " garagem=", Dados.historia.get("garagem"), " acao=", historia._acao if historia else "")
	var F := 60
	if _f % F != 0:
		return
	var cx := mapa.xf("concessionaria")
	var foto := func(n: String) -> void:
		if ft != "":
			get_viewport().get_texture().get_image().save_png(ft % n)
	match int(_f / F):
		8:
			pessoa.global_position = cx * Vector3(4.5, 0.1, 7.5)
			ape_yaw = atan2(cx.basis.z.x, cx.basis.z.z) + 0.25
		10:
			foto.call("1_patio")
		1:
			intro = 0.0
			Dados.entrar_historia()
			Dados.zerar_historia()
			Dados.comprar(Dados.indice_de("corsa"))
			Dados.historia["etapa"] = "loja"
			Dados.dinheiro = 60000
			mapa.carregar_perto(cx.origin)
			teletransportar(cx * Vector3(0, 0.8, 9.0), carro.rotation.y)
			historia = Historia.new()
			historia.m = self
			add_child(historia)
		2:
			descer()
		4, 5, 6:
			var n := 0
			for v in concessionaria.vagas:
				if v["cv"] != null:
					n += 1
			log.call("vagas=%d carregados=%d drafael=%s" % [concessionaria.vagas.size(), n, concessionaria.drafael != null])
		12:
			var n := 0
			for v in concessionaria.vagas:
				if v["cv"] != null:
					n += 1
			log.call("carregados=%d" % n)
			pessoa.global_position = concessionaria.drafael.global_position + cx.basis * Vector3(0.8, 0.1, 0.8)
		13:
			log.call("perto do Drafael (loja)")
			historia._apertou()
			foto.call("2_drafael")
			print("t21 dialogo: ", historia.dialogo_l.text.replace("\n", " / "))
		14:
			var alvo := {}
			for v in concessionaria.vagas:
				if v["id"] == "golg2":
					alvo = v
			pessoa.global_position = cx * ((alvo["pos"] as Vector3) + Vector3(1.6, 0.1, 0))
		15:
			historia.dialogo.visible = false
			historia._atualizar_botao()
			log.call("perto do G2")
			historia._apertou()
			print("t21 dialogo: ", historia.dialogo_l.text.replace("\n", " / "))
			historia._comprar(Dados.indice_de("golg2"), "")
			log.call("comprou G2 à vista")
		16:
			var alvo := {}
			for v in concessionaria.vagas:
				if v["id"] == "saveirog5":
					alvo = v
			pessoa.global_position = cx * ((alvo["pos"] as Vector3) + Vector3(1.6, 0.1, 0))
		17:
			historia.dialogo.visible = false
			foto.call("3_andar2")
			Dados.dinheiro = 52000
			historia._atualizar_botao()
			log.call("perto da G5")
			historia._apertou()
			print("t21 dialogo: ", historia.dialogo_l.text.replace("\n", " / "))
			historia._comprar(Dados.indice_de("saveirog5"), str(Dados.carro()["id"]))
			log.call("trocou o G2 pela G5")
			historia._vender("corsa")
			log.call("vendeu o Corsa")
			historia._comprar(Dados.indice_de("hilux"), str(Dados.carro()["id"]))
			log.call("tentou trocar a G5 na Hilux (sem dinheiro)")
			print("t21 dialogo: ", historia.dialogo_l.text.replace("\n", " / "))
			print("t21 carro no mundo: ", carro.global_position, " pe=", pe)
			get_tree().quit()


func _teste17() -> void:
	# (modo história) Drafael chega, você aceita a G3, faz os 4 serviços, entrega na Drafael Motors
	var ft := OS.get_environment("DROPS_FOTO")
	var foto := func(n: String) -> void:
		if ft != "":
			get_viewport().get_texture().get_image().save_png(ft % n)
	var log := func(o: String) -> void:
		var sv: Dictionary = Dados.historia.get("servico", {})
		print("t17 [", _f, "] ", o, " | carro=", Dados.carro()["id"], " dinheiro=", Dados.dinheiro, " etapa=", Dados.historia.get("etapa"), " estado=", sv.get("estado", "-"), " feitos=", historia.feitos() if historia else [], " xp=", Dados.historia.get("xp"))
	var F := 60
	if _f % F != 0:
		return
	match int(_f / F):
		1:
			intro = 0.0
			Dados.entrar_historia()
			Dados.zerar_historia()
			Dados.comprar(Dados.indice_de("corsa"))
			_criar_carro(carro.global_position + Vector3.UP * 0.5, carro.rotation.y)
			historia = Historia.new()
			historia.m = self
			add_child(historia)
		2:
			descer()
		3:
			pessoa.global_position = historia.drafael.global_position + mapa.drops_xf.basis * Vector3(0.6, 0.1, 1.4)
			log.call("perto do Drafael")
		4:
			log.call("acao=" + historia._acao)
			if _cam_t == null:
				_cam_t = Camera3D.new(); _cam_t.far = 300.0; _cam_t.fov = 60.0; add_child(_cam_t)
			_cam_t.current = true
			_cam_t.global_position = mapa.drops_ponto(Vector3(-3.5, 1.6, 3.5))   # de dentro do portão, olhando pra rua
			_cam_t.look_at(historia.drafael.global_position + Vector3.UP * 1.1)
		5:
			foto.call("1_drafael")
			_cam_t.current = false
			historia._apertou()
		6:
			foto.call("2_pedido")
			for b in historia.dialogo_botoes.get_children():
				if (b as Button).text == "ACEITAR":
					(b as Button).pressed.emit()
		7:
			log.call("aceitou")
			foto.call("3_g3")
			var mid := (float(dados["axF"]) + float(dados["axR"])) / 2.0
			var c := mapa.drops_ponto(Oficina.ELEV)
			var ez: Vector3 = mapa.drops_xf.basis * Oficina.ELEV_EIXO
			teletransportar(c - ez * mid, atan2(ez.x, ez.z))
		8:
			descer()
		9:
			oficina._fazer_servico("carro", "s", "LAVAR")
		16:
			log.call("lavou")
			oficina._fazer_servico("carro", "f", "LIXAR")
		23:
			log.call("lixou")
			oficina._fazer_servico("carro", "d", "DESAMASSAR")
		30:
			log.call("desamassou")
			oficina._alvo_pintura = ""
			oficina._mudar("cor", "#b5121b")
		37:
			log.call("pintou")
			foto.call("4_ficha")
			oficina._fazer_servico("carro", "p", "POLIR")   # (23/12) o pedido agora tem polimento
		45:
			log.call("poliu")
			var cc := mapa.xf("concessionaria")
			entrar_carro_ja()
		46:
			var cc := mapa.xf("concessionaria")
			var fr: Vector3 = cc.basis * Vector3(1, 0, 0)
			teletransportar(cc * Vector3(0, 0.5, 5.0), atan2(fr.x, fr.z))
		48:
			log.call("na loja: acao=" + historia._acao)
			foto.call("5_loja")
			historia._apertou()
		49:
			foto.call("6_entregue")
			log.call("entregou")
			Dados.sair_historia()
			get_tree().quit()


func _teste16() -> void:
	# desmontagem com as mãos, caminho completo: tira 2 peças, guarda no cavalete, recria o carro,
	# pega do cavalete e coloca de volta. DROPS_T16_CARRO = id do carro (padrão f150)
	var ft := OS.get_environment("DROPS_FOTO")
	var foto := func(n: String) -> void:
		if ft != "":
			get_viewport().get_texture().get_image().save_png(ft % n)
	var cid := OS.get_environment("DROPS_T16_CARRO") if OS.has_environment("DROPS_T16_CARRO") else "f150"
	var ids: Array = (OS.get_environment("DROPS_T16_PECAS") if OS.has_environment("DROPS_T16_PECAS") else "PFL,PTR").split(",")
	var perto := func(id: String) -> void:
		var c: Vector3 = visual.centro_peca(id)
		var lc: Vector3 = carro.global_transform.affine_inverse() * c
		var off: Vector3
		if id == "PCA" or id == "PTR":
			off = carro.global_basis.z.normalized() * signf(lc.z) * 0.75
		else:
			off = carro.global_basis.x.normalized() * signf(lc.x) * 0.6
		var k := 0.0
		while k < 4.0 and oficina.desm._dist_peca(c + off.normalized() * k, id) < 0.65:
			k += 0.05
		pessoa.global_position = c + off.normalized() * k
		pessoa.global_position.y = mapa.drops_ponto(Vector3.ZERO).y + 0.1
	var no_cavalete := func() -> void:
		pessoa.global_position = mapa.drops_ponto(Desmontagem.CAVALETE + Vector3(0.0, 0.1, -1.0))
	var log := func(o: String) -> void:
		print("t16 [", _f, "] ", o, " pos=", mapa.drops_local(pessoa.global_position), " | acao='", oficina._acao, "' na_mao='", oficina.desm.carregando, "' holders=", oficina.desm._holders.keys(), " sem=", Dados.cfg().get("sem_pecas"), " pecas_visiveis=", visual.pecas.keys().filter(func(k): return visual.tem_peca(k)))
	var F := 60   # frames por passo (o gesto leva 0,85 s)
	var passo := int(_f / F)
	if _f % F != 0:
		return
	match passo:
		1:
			intro = 0.0
			for i in Dados.carros.size():
				if Dados.carros[i]["id"] == cid:
					Dados.idx = i
			Dados.mudar("sem_pecas", [])
			_criar_carro(carro.global_position + Vector3.UP * 0.8, carro.rotation.y)
		2:
			var mid := (float(dados["axF"]) + float(dados["axR"])) / 2.0
			var c := mapa.drops_ponto(Oficina.ELEV)
			var ez: Vector3 = mapa.drops_xf.basis * Oficina.ELEV_EIXO
			teletransportar(c - ez * mid, atan2(ez.x, ez.z))
		3:
			descer()
		4:
			log.call("desceu; no elevador=" + str(oficina.carro_no_elevador()))
			perto.call(ids[0])
		5:
			log.call("perto da peca " + ids[0])
			for k in visual.pecas:
				print("t16   dist ", k, " = ", oficina.desm._dist_peca(pessoa.global_position, k), " centro=", mapa.drops_local(visual.centro_peca(k)), " caixa=", visual.caixa_peca(k))
			print("t16   ocupado=", pessoa.ocupado(), " pode=", oficina.desm._pode())
			_t16_agir()
		6:
			log.call("tirou " + ids[0])
			no_cavalete.call()
		7:
			log.call("no cavalete")
			_t16_agir()
		8:
			log.call("guardou")
			perto.call(ids[1])
		9:
			log.call("perto da peca " + ids[1])
			_t16_agir()
		10:
			log.call("tirou " + ids[1])
			no_cavalete.call()
		11:
			_t16_agir()
		12:
			log.call("guardou 2")
			if _cam_t == null:
				_cam_t = Camera3D.new(); _cam_t.far = 300.0; _cam_t.fov = 70.0; add_child(_cam_t)
			_cam_t.current = true
			_cam_t.global_position = mapa.drops_ponto(Desmontagem.CAVALETE + Vector3(2.5, 1.8, -3.6))
			_cam_t.look_at(mapa.drops_ponto(Desmontagem.CAVALETE + Vector3(0, 0.6, 0)))
		13:
			foto.call("1_cavalete")
			_cam_t.current = false
			# sai do carro e volta (recria o carro, como trocar de carro / voltar da garagem)
			entrar_carro_ja()
		14:
			log.call("entrou no carro")
			descer()
		15:
			log.call("desceu de novo")
			no_cavalete.call()
		16:
			log.call("no cavalete depois de entrar/sair")
			_t16_agir()
		17:
			log.call("pegou")
			perto.call(oficina.desm.carregando if oficina.desm.carregando != "" else ids[0])
		18:
			log.call("perto do lugar")
			_t16_agir()
		19:
			log.call("colocou")
			no_cavalete.call()
		20:
			_t16_agir()
		21:
			log.call("pegou 2")
			perto.call(oficina.desm.carregando if oficina.desm.carregando != "" else ids[1])
		22:
			log.call("perto do lugar 2")
			_t16_agir()
		23:
			log.call("colocou 2")
			_cam_t.current = true
		24:
			foto.call("2_cavalete_vazio")
			# estado quebrado de propósito: salvo diz que falta a porta, mas o carro mostra; mão "fantasma"
			Dados.mudar("sem_pecas", ["PFL", "PFL", "XYZ"])
			visual.mostrar_peca("PFL", true)
			oficina.desm.carregando = "PRR"
			oficina.desm._na_mao = null
			log.call("quebrado de proposito")
		26:
			log.call("depois de conferir")
			Dados.mudar("sem_pecas", [])
		28:
			log.call("depois de limpar")
			get_tree().quit()


func _t16_agir() -> void:
	if oficina._acao == "PINTAR" or oficina._acao == "":
		print("t16   (nao apertou: acao='", oficina._acao, "')")
		return
	oficina.interagir()


## (18/12) SIMULADOR DE PINTURA (DROPS_TESTE=pintura): carro na cabine, boneco com a pistola, passadas de lado (vai e
## volta, duas alturas), fotos e números de cobertura. Rodar com --fixed-fps 30. DROPS_T21_CARRO (padrão saveirog5)
func _teste_pintura() -> void:
	var ft := OS.get_environment("DROPS_FOTO")
	var foto := func(n: String) -> void:
		if ft != "":
			get_viewport().get_texture().get_image().save_png(ft % n)
	var mao: PinturaMao = oficina.mao if oficina else null
	match _f:
		5:
			intro = 0.0
			var cid := OS.get_environment("DROPS_T21_CARRO") if OS.has_environment("DROPS_T21_CARRO") else "saveirog5"
			for i in Dados.carros.size():
				if Dados.carros[i]["id"] == cid:
					Dados.idx = i
			CamadaTinta.apagar(cid)
			Dados.mudar("cor", "#f1f0ec")
			Dados.mudar("cores_pecas", {})
			Dados.mudar("desgaste", {})
			_criar_carro(carro.global_position + Vector3.UP * 0.8, carro.rotation.y)
		20:
			var mid := (float(dados["axF"]) + float(dados["axR"])) / 2.0
			var c := mapa.drops_ponto(Oficina.ELEV)
			var ez: Vector3 = mapa.drops_xf.basis * Oficina.ELEV_EIXO
			teletransportar(c - ez * mid, atan2(ez.x, ez.z))
		60:
			descer()
		70:
			# do lado do carro, ~1 m da lataria, perto da traseira
			var lado: Vector3 = carro.global_basis.x
			var cc: Vector3 = visual.corpo.global_transform * visual.caixa_lataria().get_center()
			var pos: Vector3 = cc + lado * (float(dados["W"]) / 2.0 + 0.4) - carro.global_basis.z * 1.1
			pos.y = mapa.drops_ponto(Vector3.ZERO).y + 0.1
			pessoa.global_position = pos
		80:
			mao.abrir()
			mao._usar_cor(Color("#1f5fd1"))
			mao._mostrar_cores(false)
		95:
			foto.call("0_mira")
			print("t21 amostras ", mao._amostras.size(), " grade ", mao.camada.n, " celula ", mao.camada.cel)
	# passadas: vai (pra frente do carro) e volta, em duas alturas, sempre pintando
	if mao and mao.ativo and ((_f >= 100 and _f < 460) or (_f >= 470 and _f < 515)):
		mao.teste_spray = true
		var fase := mini(int((_f - 100) / 90), 3)   # 0 vai, 1 volta, 2 vai, 3 volta (3 s cada a 30 fps)
		# mira na lateral, na altura da porta (duas faixas: 85 cm e 60 cm do chão), na frente do boneco
		var h: float = [0.85, 0.85, 0.6, 0.6][fase]
		var lado4: Vector3 = carro.global_basis.x
		var cc4: Vector3 = visual.corpo.global_transform * visual.caixa_lataria().get_center()
		var no_lado: Vector3 = pessoa.global_position - lado4 * (pessoa.global_position - cc4).dot(lado4) + lado4 * (float(dados["W"]) / 2.0 - 0.05)
		no_lado.y = mapa.drops_ponto(Vector3.ZERO).y + h
		var dcam: Vector3 = (no_lado - cam.global_position).normalized()
		mao.pitch = asin(clampf(dcam.y, -0.99, 0.99))
		ape_yaw = atan2(-dcam.x, -dcam.z)   # olha reto pra lateral
		# anda pelo "analógico" (o teclado zera o pessoa.desejo todo quadro)
		var dw: Vector3 = carro.global_basis.z * (1.0 if fase % 2 == 0 else -1.0)
		var fr := Vector3(sin(ape_yaw + PI), 0, cos(ape_yaw + PI))
		var di := Vector3(-fr.z, 0, fr.x)
		stick_v = Vector2(dw.dot(di), -dw.dot(fr)) * (0.62 if _f < 460 else 0.0)
		if _f >= 100 and _f % 15 == 0:
			print("t21 quadro ", _f, " alvo ", mao._tem_alvo, " dist ", snappedf(mao._dist, 0.01), " ponto ", mapa.drops_local(mao._alvo).snapped(Vector3.ONE * 0.01))
	if _f == 190:
		foto.call("1_uma_passada")
		print("t21 depois de 1 passada: cob ", mao.cobertura, " fina ", mao.fina)
	if _f == 460 and mao:
		mao.teste_spray = false
		stick_v = Vector2.ZERO
		print("t21 depois de 4 passadas: cob ", mao.cobertura, " fina ", mao.fina)
		foto.call("2_quatro_passadas")
	if _f == 466 and mao:
		print("t21 braço do boneco (IK): ", mao._ik != null, " alcance ", snappedf(mao._ik.alcance if mao._ik else 0.0, 0.01),
			" mão→alvo ", snappedf(mao._ik.mao_global.distance_to(mao._alvo_mao.global_position) if mao._ik else -1.0, 0.001),
			" ombro→alvo ", snappedf(mao._ik.ombro_global().distance_to(mao._alvo_mao.global_position) if mao._ik else -1.0, 0.001))
		# (22/12) alcance do teto e do capô: no chão e em cima da escadinha
		var cx: AABB = visual.caixa_lataria()
		for alvo_n in ["teto", "capo"]:
			var pl: Vector3 = cx.get_center()
			pl.y = cx.end.y if alvo_n == "teto" else cx.position.y + cx.size.y * 0.62
			if alvo_n == "capo":
				pl.z = cx.end.z - cx.size.z * 0.15 if visual.corpo.global_basis.z.dot(carro.global_basis.z) > 0 else cx.position.z + cx.size.z * 0.15
			var pg: Vector3 = visual.corpo.global_transform * pl
			var qd := PhysicsRayQueryParameters3D.create(pg + Vector3.UP * 1.0, pg + Vector3.DOWN * 1.0, PinturaMao.COLISAO)
			var hd := get_world_3d().direct_space_state.intersect_ray(qd)   # o ponto certo em cima da lata
			if not hd.is_empty():
				pg = hd["position"]
			# o pintor vai pro lado da peça, a 40 cm da lataria
			var pp: Vector3 = pg + carro.global_basis.x * (float(dados["W"]) / 2.0 + 0.4)
			pp.y = pessoa.global_position.y
			pessoa.global_position = pp
			pessoa._p_ant = pp
			pessoa._p_cur = pp
			for esc in [false, true]:
				pessoa.global_position.y = pp.y + (BracoPintor.ALTURA if esc else 0.0)   # em cima do banco
				pessoa._p_ant = pessoa.global_position
				pessoa._p_cur = pessoa.global_position
				pessoa._degrau_y = 0.0
				mao.camera(0.016)
				var dcam2: Vector3 = (pg - cam.global_position).normalized()
				mao.pitch = asin(clampf(dcam2.y, -0.99, 0.99))
				ape_yaw = atan2(-dcam2.x, -dcam2.z)
				for _k in 60:   # ~1 s: dá tempo de debruçar
					mao.camera(0.016)
					dcam2 = (pg - cam.global_position).normalized()
					mao.pitch = asin(clampf(dcam2.y, -0.99, 0.99))
					ape_yaw = atan2(-dcam2.x, -dcam2.z)
					mao.camera(0.0)
					mao._mirar()
				print("t21 ", alvo_n, " banco=", esc, " acertou=", mao._tem_alvo, " dist=", snappedf(mao._dist, 0.01),
					" olho→ponto=", snappedf(cam.global_position.distance_to(pg), 0.01), " avançou ", snappedf(mao._avanco, 0.01))
	if _f == 470:
		# parado 1,5 s no mesmo lugar: tem que escorrer
		mao.teste_spray = true
	if _f == 515:
		mao.teste_spray = false
		var mx := 0
		var cnt := 0
		var d: PackedByteArray = mao.camada.dados
		for i in range(3, d.size(), 4):
			if d[i] > 0:
				cnt += 1
				mx = maxi(mx, d[i])
		print("t21 parado: celulas com tinta ", cnt, " max ", mx / 127.5, " alvo ", mao._tem_alvo, " dist ", mao._dist)
	if _f == 520:
		if _cam_t == null:
			_cam_t = Camera3D.new(); _cam_t.far = 300.0; _cam_t.fov = 60.0; add_child(_cam_t)
		_cam_t.current = true
		var lado: Vector3 = carro.global_basis.x
		var cc: Vector3 = visual.corpo.global_transform * visual.caixa_lataria().get_center()
		_cam_t.global_position = cc + lado * 4.2 + Vector3.UP * 0.6
		_cam_t.look_at(cc, Vector3.UP)
	if _f == 530:
		foto.call("3_lado")
		var lado2: Vector3 = carro.global_basis.x
		var cc2: Vector3 = visual.corpo.global_transform * visual.caixa_lataria().get_center()
		_cam_t.global_position = cc2 + lado2 * 1.6 + carro.global_basis.z * 0.3 + Vector3.UP * 0.4
		_cam_t.look_at(cc2 + lado2 * 0.8 - carro.global_basis.z * 0.4, Vector3.UP)
	if _f == 540:
		foto.call("4_perto")
		_cam_t.current = false
	if _f == 545:
		mao.fechar()
		print("t21 fechou: cor ", Dados.cfg().get("cor"), " arquivo ", FileAccess.file_exists("user://tinta/" + str(dados["id"]) + ".tinta"))
	if _f == 560:
		# montar de novo: a tinta guardada volta?
		_criar_carro(carro.global_position + Vector3.UP * 0.3, carro.rotation.y)
	if _f == 600:
		print("t21 recarregou camada: ", visual.camada != null)
		get_tree().quit()


func _teste12() -> void:
	# (fase 2) desmontagem: Astral no elevador, tira porta e capô, olha o cavalete, põe a porta de volta
	var ft := OS.get_environment("DROPS_FOTO")
	var foto := func(n: String) -> void:
		if ft != "":
			get_viewport().get_texture().get_image().save_png(ft % n)
	var perto := func(id: String) -> void:
		var c: Vector3 = visual.centro_peca(id)
		var lado: Vector3 = (c - carro.global_position)
		lado.y = 0.0
		pessoa.global_position = c + lado.normalized() * 0.55
		pessoa.global_position.y = mapa.drops_ponto(Vector3.ZERO).y + 0.1
	match _f:
		5:
			intro = 0.0
			for i in Dados.carros.size():
				if Dados.carros[i]["id"] == OS.get_environment("DROPS_T12_CARRO") if OS.has_environment("DROPS_T12_CARRO") else Dados.carros[i]["id"] == "astrag":
					Dados.idx = i
			Dados.mudar("sem_pecas", [])
			_criar_carro(carro.global_position + Vector3.UP * 0.8, carro.rotation.y)
		20:
			var mid := (float(dados["axF"]) + float(dados["axR"])) / 2.0
			var c := mapa.drops_ponto(Oficina.ELEV)
			var ez: Vector3 = mapa.drops_xf.basis * Oficina.ELEV_EIXO
			teletransportar(c - ez * mid, atan2(ez.x, ez.z))
		70:
			print("t12 carro ", dados["id"], " no elevador: ", oficina.carro_no_elevador(), " pecas ", visual.pecas.keys())
			descer()
		80:
			perto.call("PFL")
		90:
			print("t12 acao porta: ", oficina._acao)
			oficina.interagir()
		100:
			foto.call("1_tirando")
		104:
			# (19/12) a porta tirada fica na mão: guarda no cavalete antes de ir pro capô
			print("t12 carregando: '", oficina.desm.carregando, "'")
			if oficina.desm.carregando != "":
				pessoa.global_position = (oficina.raiz as Node3D).global_transform * (Desmontagem.CAVALETE + Vector3(0.6, 0.1, -0.6))
		108:
			print("t12 acao cavalete: ", oficina._acao)
			if oficina._acao.begins_with("GUARDAR"):
				oficina.interagir()
		115:
			var c: Vector3 = visual.centro_peca("PCA")
			pessoa.global_position = c + carro.global_basis.x * 1.05
			pessoa.global_position.y = mapa.drops_ponto(Vector3.ZERO).y + 0.1
		125:
			print("t12 acao capo: ", oficina._acao)
			oficina.interagir()
		160:
			print("t12 sem_pecas: ", Dados.cfg().get("sem_pecas"))
			for id in oficina.desm._holders:
				var h: Node3D = oficina.desm._holders[id]
				for mi in h.find_children("*", "MeshInstance3D", true, false):
					var bb: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
					print("t12   malha ", mi.name, " de ", mapa.drops_local(bb.position), " ate ", mapa.drops_local(bb.end), " vis ", (mi as MeshInstance3D).visible, " camadas ", (mi as MeshInstance3D).layers, " vr ", (mi as MeshInstance3D).visibility_range_end)
				print("t12 holder ", id, " local=", mapa.drops_local(h.global_position), " vis=", h.is_visible_in_tree(), " filhos=", h.get_child_count(), " malhas=", h.find_children("*", "MeshInstance3D", true, false).size())
			if _cam_t == null:
				_cam_t = Camera3D.new(); _cam_t.far = 300.0; _cam_t.fov = 70.0; add_child(_cam_t)
			_cam_t.current = true
			_cam_t.global_position = mapa.drops_ponto(Vector3(3.6, 2.1, 19.3))
			_cam_t.look_at(mapa.drops_ponto(Vector3(0.2, 0.6, 21.6)))
		175:
			foto.call("2_cavalete")
			_cam_t.global_position = mapa.drops_ponto(Vector3(1.6, 1.9, 13.6))
			_cam_t.look_at(mapa.drops_ponto(Vector3(-2.2, 0.8, 18.0)))
		190:
			foto.call("3_carro_sem")
			_cam_t.current = false
			perto.call("PFL")
		200:
			print("t12 acao volta: ", oficina._acao)
			oficina.interagir()
		240:
			print("t12 sem_pecas depois: ", Dados.cfg().get("sem_pecas"), " porta visivel ", visual.tem_peca("PFL"))
			_cam_t.current = true
		255:
			foto.call("4_cavalete_depois")
			oficina._mudar("peca:PFL", "#1fa34a")    # porta da frente esquerda verde
			oficina._mudar("peca:PFR", "#f2c21b")    # e a direita amarela
			_cam_t.global_position = mapa.drops_ponto(Vector3(1.8, 1.7, 21.8))
			_cam_t.look_at(mapa.drops_ponto(Vector3(-2.4, 0.8, 18.4)))
		270:
			foto.call("5_portas_coloridas")
			_cam_t.global_position = mapa.drops_ponto(Vector3(1.8, 1.7, 15.0))
			_cam_t.look_at(mapa.drops_ponto(Vector3(-2.4, 0.8, 18.6)))
		285:
			foto.call("5b_outro_lado")
			_cam_t.current = false
			oficina.abrir_pintura()
			oficina._alvo_pintura = "PFL"
			oficina._encher_painel()
		310:
			foto.call("6_painel")
			print("t12 cores: ", Dados.cfg().get("cores_pecas"))
			oficina.fechar_pintura()
			Dados.mudar("sem_pecas", [])
			Dados.mudar("cores_pecas", {})
			get_tree().quit()


func _teste11() -> void:
	var ft := OS.get_environment("DROPS_FOTO")
	var foto := func(n: String) -> void:
		if ft != "":
			get_viewport().get_texture().get_image().save_png(ft % n)
	var lj: Laje = oficina.laje
	var fz := mapa.drops_xf.basis.z
	var mid := (float(dados["axF"]) + float(dados["axR"])) / 2.0
	match _f:
		10:
			intro = 0.0
			Engine.time_scale = 3.0   # escada e bolas andam por tempo: acelera pro teste caber
			Engine.max_physics_steps_per_frame = 24
			var c := mapa.drops_ponto(Oficina.ELEV)
			var ez: Vector3 = mapa.drops_xf.basis * Oficina.ELEV_EIXO
			teletransportar(c - ez * mid, atan2(ez.x, ez.z))
		50:
			descer()
		60:
			pessoa.global_position = mapa.drops_ponto(Laje.ESC_BAIXO + Vector3(0.1, 0.1, 0))
			var bx := mapa.drops_xf.basis.x
			ape_yaw = atan2(bx.x, bx.z)
		80:
			print("t11 acao no pe da escada: ", oficina._acao)
			foto.call("1_escada")
			oficina.interagir()
		120:
			foto.call("2_subindo")
		200:
			print("t11 em cima: y=", snappedf(oficina.local(pessoa.global_position).y, 0.01), " acao=", oficina._acao)
			foto.call("3_laje")
		210:
			pessoa.global_position = mapa.drops_ponto(Laje.MESA + Vector3(0.9, 0.1, -1.7))
			ape_yaw = atan2(-fz.x, -fz.z) + 0.6
		240:
			print("t11 acao na mesa: ", oficina._acao)
			foto.call("4_mesa")
			oficina.interagir()
		280:
			print("t11 sinuca ativa: ", lj.sinuca.ativo)
			foto.call("5_sinuca")
			lj.sinuca._tacar(0.95)
		300:
			foto.call("6_tacada")
		520:
			var n := 0
			for i in range(1, 16):
				if lj.sinuca.dentro[i]: n += 1
			print("t11 depois da tacada: rodando=", lj.sinuca.rodando, " encaçapadas=", n, " tacadas=", lj.sinuca.tacadas, " vez=", lj.sinuca.vez, " grupos=", lj.sinuca.grupo)
			foto.call("7_depois")
			if lj.sinuca.vez == 0 and not lj.sinuca.rodando:
				lj.sinuca._tacar(0.5)   # passa a vez pra máquina jogar
		600, 700, 800, 900, 1000, 1100:
			var n := 0
			for i in range(1, 16):
				if lj.sinuca.dentro[i]: n += 1
			print("t11 jogo: vez=", lj.sinuca.vez, " grupos=", lj.sinuca.grupo, " encaçapadas=", n, " tacadas=", lj.sinuca.tacadas, " ia_t=", snappedf(lj.sinuca._ia_t, 0.1))
			if _f == 700: foto.call("7b_maquina")
			if lj.sinuca.vez == 0 and not lj.sinuca.rodando:
				lj.sinuca.mira = Vector2.from_angle(randf() * TAU)
				lj.sinuca._tacar(0.6)
		1110:
			lj.sinuca.sair()
		1120:
			pessoa.global_position = mapa.drops_ponto(Laje.ESC_TOPO + Vector3(0, 0.1, 0))
		1140:
			print("t11 acao no topo: ", oficina._acao)
			oficina.interagir()
		1290:
			print("t11 desceu: y=", snappedf(oficina.local(pessoa.global_position).y, 0.01))
			foto.call("8_desceu")
		1300:
			get_tree().quit()


func _teste8() -> void:
	var ft := OS.get_environment("DROPS_FOTO")
	var foto := func(n: String) -> void:
		if ft != "":
			get_viewport().get_texture().get_image().save_png(ft % n)
	var fz := mapa.drops_xf.basis.z
	var mid := (float(dados["axF"]) + float(dados["axR"])) / 2.0
	match _f:
		10:
			intro = 0.0
			var c := mapa.drops_ponto(Oficina.ELEV)
			var ez: Vector3 = mapa.drops_xf.basis * Oficina.ELEV_EIXO
			teletransportar(c - ez * mid, atan2(ez.x, ez.z))
		60:
			print("t8 no elevador: ", oficina.carro_no_elevador())
			descer()
		70:
			pessoa.global_position = mapa.drops_ponto(Vector3(Oficina.PAREDE_X - 1.0, 0.1, 17.5))   # (parede das rodas mudou de lugar)
			ape_yaw = atan2(-mapa.drops_xf.basis.x.x, -mapa.drops_xf.basis.x.z)
		90:
			print("t8 acao rack: ", oficina._acao)
			foto.call("1_rack")
			oficina.interagir()
		100:
			print("t8 segurando: ", oficina.segurando)
			pessoa.global_position = mapa.drops_ponto(Vector3(2.9, 0.1, 15.5))
		108:
			foto.call("1b_segurando")
		104:
			pessoa.global_position = mapa.drops_ponto(Oficina.BOTOEIRA + Vector3(0.5, 0.1, 0.3))   # no botão do elevador
		110:
			print("t8 acao no botão: ", oficina._acao)
			oficina.interagir()   # sobe o elevador
		260:
			print("t8 alto: ", oficina.carro_alto, " altura ", oficina.altura)
			foto.call("2_elevador")
		270, 380, 490, 600:
			var i := [270, 380, 490, 600].find(_f)
			var fora := carro.global_basis.x * signf((carro.global_transform.affine_inverse() * rodas_vis[i].global_position).x)
			pessoa.global_position = rodas_vis[i].global_position + fora * 0.75
			pessoa.global_position.y = mapa.drops_ponto(Vector3.ZERO).y + 0.1
		280, 390, 500, 610:
			print("t8 acao roda: ", oficina._acao, " pessoa=", mapa.drops_local(pessoa.global_position), " rodas=", [mapa.drops_local(rodas_vis[0].global_position), mapa.drops_local(rodas_vis[2].global_position)])
			oficina.interagir()
		340:
			foto.call("3_instalando")
		370:
			print("t8 depois da 1a roda: rodas=", Dados.cfg().get("rodas", "-"), " roda=", Dados.cfg()["roda"])
		712:
			pessoa.global_position = mapa.drops_ponto(Oficina.BOTOEIRA + Vector3(0.5, 0.1, 0.3))
		722:
			print("t8 no botão? ", mapa.drops_local(pessoa.global_position), " subindo ", oficina.subindo, " instalando ", oficina._instalando)
		730:
			print("t8 roda salva: ", Dados.cfg()["roda"], " segurando '", oficina.segurando, "' acao ", oficina._acao,)
			foto.call("3b_instalado")
			oficina.interagir()   # desce
		900:
			print("t8 desceu: alto=", oficina.carro_alto, " elev_y=", elev_y, " aros=", rodas_vis.map(func(r): return (r.find_child("gira", true, false) as Node3D).get_child(1).scene_file_path.get_file()))
			oficina._soltar()
			pessoa.global_position = mapa.drops_ponto(Vector3(-3.4, 0.1, 15.0))
		920:
			print("t8 acao cabine: ", oficina._acao)
			oficina.interagir()
		940:
			oficina._mudar("cor", "#2be7ff")
		1000:
			foto.call("4_pintura")
			oficina.fechar_pintura()
		1010:
			get_tree().quit()


## teste de travada: o carro "anda" 25 m/s em linha reta pela cidade e mede o pior quadro da montagem dos blocos
var _t7_dir := Vector3.ZERO
var _t7_pior := 0
var _t7_falta := 0
func _teste7() -> void:
	if _f == 10:
		intro = 0.0
		_t7_dir = Vector3(1, 0, 0.35).normalized()
		if OS.has_environment("DROPS_T7_TEMPO"):   # acelera o tempo (ver o trânsito andando por minutos)
			Engine.time_scale = float(OS.get_environment("DROPS_T7_TEMPO"))
			Engine.max_physics_steps_per_frame = 40
	if _f > 10 and carro:
		var t0 := Time.get_ticks_usec()
		var p := carro.global_position + _t7_dir * float(OS.get_environment("DROPS_T7_VEL") if OS.has_environment("DROPS_T7_VEL") else "0.85")
		carro.global_position = mapa.no_chao(p, 0.6)
		carro.linear_velocity = Vector3.ZERO
		_t7_pior = maxi(_t7_pior, Time.get_ticks_usec() - t0)
	if _f > 30 and carro:
		# bloco em volta do carro (até 200 m do centro) que ainda não apareceu = "rua demorando pra carregar"
		for nome in mapa.dados["blocos"]:
			var c: Array = mapa.dados["blocos"][nome]["centro"]
			if Vector2(carro.global_position.x - c[0], carro.global_position.z - c[1]).length() < 200.0:
				var n: Node = mapa._carregados.get(nome)
				if n == null or not (n as Node3D).visible:
					_t7_falta += 1
	if _f % 60 == 0:
		var tr_par := 0
		for t in role.transito:
			if float(t["sp"]) < 0.5:
				tr_par += 1
		print("t7 f=", _f, " pos=", carro.global_position.round(), " pior_montagem_us=", mapa._perf_max, " fila=", mapa._fila.size(), " quadros_com_bloco_faltando=", _t7_falta, " transito_parado=", tr_par, "/", role.transito.size())
		mapa._perf_max = 0
	if _f == 600: get_tree().quit()


func _teste4() -> void:
	var ft := OS.get_environment("DROPS_FOTO")
	if _f == 30:
		teletransportar(mapa.posicao_spawn(), carro.rotation.y + PI / 2.0)
		abrir_mapa()
		mapa_zoom = 0.9
	if _f == 60 and ft != "": get_viewport().get_texture().get_image().save_png(ft % 60)
	if _f == 70:
		marcar_gps(mapa.no_chao(mapa.xf("hangar").origin + Vector3(0, 0, 40)))
		mapa_zoom = 0.35
	if _f == 100 and ft != "": get_viewport().get_texture().get_image().save_png(ft % 100)
	if _f == 110: fechar_mapa()
	if _f == 150 and ft != "": get_viewport().get_texture().get_image().save_png(ft % 150)
	if _f == 160: get_tree().quit()


func _teste5() -> void:
	var ft := OS.get_environment("DROPS_FOTO")
	var vistas := [
		[mapa.drops_ponto(Vector3(2.3, 1.6, 1.0)), mapa.drops_ponto(Vector3(1.6, 1.4, 23.0))],     # do portão olhando pra dentro (foto 1)
		[mapa.drops_ponto(Vector3(1.2, 1.6, 14.0)), mapa.drops_ponto(Vector3(1.0, 1.7, 23.5))],    # oficina, logo no fundo (foto 2)
		[mapa.drops_ponto(Vector3(3.5, 1.6, 15.0)), mapa.drops_ponto(Vector3(-3.5, 1.2, 19.0))],   # vão pra cabine branca (foto 3)
		[Vector3(662.7, 0, 571.4), Vector3(720.0, 0, 571.0)],                                       # rua, igual ao vídeo do Street View
		[Vector3(640.0, 0, 571.0), Vector3(560.0, 0, 572.0)],
		[mapa.drops_ponto(Vector3(-1.0, 1.7, -8.6)), mapa.drops_ponto(Vector3(1.0, 2.6, 3.0))],   # frente da Drops
		[Vector3(600.0, 0, 568.0), Vector3(620.0, 0, 585.0)],   # casas do lado, de perto
		[Vector3(470.0, 0, 572.0), Vector3(505.0, 0, 590.0)]]   # lado sul da Gastão, a oeste da Drops
	if OS.has_environment("DROPS_VISTAS"):   # "ax,az,bx,bz;..." câmera a 1,6 m olhando pra b
		vistas = []
		for v in OS.get_environment("DROPS_VISTAS").split(";"):
			var n := v.split(",")
			vistas.append([Vector3(float(n[0]), 0, float(n[1])), Vector3(float(n[2]), 0, float(n[3]))])
	if OS.has_environment("DROPS_POLICIA"):   # vistas da polícia: posto, delegacia e as blitz
		vistas = []
		if mapa.tem("posto"):
			var px := mapa.xf("posto")
			vistas.append([px * Vector3(15.0, 0, 17.0), px * Vector3(7.5, 0, 8.5)])
		vistas.append([del_xf * Vector3(-60.0, 0, 0.5), del_xf * Vector3(-66.0, 0, -11.0)])
		for i in policia.blitz.size():
			var b: Vector3 = policia.blitz[i]
			var dd: Vector3 = policia._blitz_dir[i]
			vistas.append([b - dd * 16.0 + Vector3(dd.z, 0, -dd.x) * -1.5, b + Vector3(dd.z, 0, -dd.x) * 2.0])
	if OS.has_environment("DROPS_CIMA"):   # vista de cima da região da Drops (pra escolher lugar)
		vistas = [[mapa.drops_ponto(Vector3(0, 60, 10.01)), mapa.drops_ponto(Vector3(0, 0, 10))],
			[mapa.drops_ponto(Vector3(0, 30, -30)), mapa.drops_ponto(Vector3(0, 0, 12))]]
	if OS.has_environment("DROPS_CONC") and mapa.tem("concessionaria"):   # vistas da concessionária
		var cc := mapa.xf("concessionaria")
		vistas = [[cc * Vector3(0, 6, 26), cc * Vector3(0, 3, 0)], [cc * Vector3(-18, 8, 18), cc * Vector3(0, 2, -4)],
			[cc * Vector3(16, 4, 12), cc * Vector3(-4, 2, -6)], [cc * Vector3(0, 2.2, 4), cc * Vector3(0, 1.5, -12)]]
	if OS.has_environment("DROPS_OFICINA"):   # vistas de dentro da oficina (coordenadas da Drops, já com altura)
		vistas = [[mapa.drops_ponto(Vector3(2.5, 1.7, 19.0)), mapa.drops_ponto(Vector3(-2.0, 1.0, 26.5))],
			[mapa.drops_ponto(Vector3(0.8, 1.6, 23.0)), mapa.drops_ponto(Vector3(-3.0, 0.9, 27.5))],
			[mapa.drops_ponto(Vector3(-1.0, 1.6, 24.5)), mapa.drops_ponto(Vector3(3.5, 1.2, 27.5))],
			[mapa.drops_ponto(Vector3(-4.5, 1.6, 24.0)), mapa.drops_ponto(Vector3(-1.0, 1.0, 28.0))],
			[mapa.drops_ponto(Vector3(3.6, 2.3, 13.6)), mapa.drops_ponto(Vector3(-2.55, 0.4, 18.0))]]
	if OS.has_environment("DROPS_OF_VISTAS"):   # "ax,ay,az,bx,by,bz;..." em coordenadas da Drops (pra testar a oficina)
		vistas = []
		for v in OS.get_environment("DROPS_OF_VISTAS").split(";"):
			var n := v.split(",")
			vistas.append([mapa.drops_ponto(Vector3(float(n[0]), float(n[1]), float(n[2]))), mapa.drops_ponto(Vector3(float(n[3]), float(n[4]), float(n[5])))])
	if OS.has_environment("DROPS_GALPAO"):   # vistas do galpão do encontro
		var gx := galpao_xf
		vistas = [[gx * Vector3(6, 0, GALPAO_Z + 14), gx * Vector3(0, 0, 0)], [gx * Vector3(-15, 0, 6), gx * Vector3(-8, 0, 15)],
			[gx * Vector3(8, 0, -6), gx * Vector3(-GALPAO_X, 0, -2)], [gx * Vector3(-6, 0, 4), gx * Vector3(GALPAO_X, 0, 10)],
			[gx * Vector3(0, 0, 8), gx * Vector3(0, 0, -GALPAO_Z)],
			[gx * Vector3(-11, 0, -4.12), gx * Vector3(-GALPAO_X, 2.5, -4.12)], [gx * Vector3(11, 0, 4.12), gx * Vector3(GALPAO_X, 2.5, 4.12)]]
	if _f == 15 and ft != "": get_viewport().get_texture().get_image().save_png(ft % 15)
	for k in vistas.size():
		var f0: int = 30 + k * 30
		if _f == f0:
			intro = 0.0
			if _cam_t == null:
				_cam_t = Camera3D.new(); _cam_t.far = 900.0; _cam_t.fov = 72.0; add_child(_cam_t)
			_cam_t.current = true
			var a: Vector3 = vistas[k][0]
			var b: Vector3 = vistas[k][1]
			if OS.has_environment("DROPS_VISTAS"):
				a = mapa.no_chao(a, 1.6); b = mapa.no_chao(b, 1.2)
			elif OS.has_environment("DROPS_OFICINA") or OS.has_environment("DROPS_CIMA") or OS.has_environment("DROPS_CONC") or OS.has_environment("DROPS_OF_VISTAS"):
				pass
			elif OS.has_environment("DROPS_POLICIA") or OS.has_environment("DROPS_GALPAO"):
				a = mapa.no_chao(a, 2.4); b = mapa.no_chao(b, 0.9)
			elif k == 3 or k == 4 or k >= 6:
				a = mapa.no_chao(a, 2.4); b = mapa.no_chao(b, 1.8)
			_cam_t.global_position = a
			_cam_t.look_at(b)
			mapa.carregar_perto(a)
		if _f == f0 + 25 and ft != "":
			get_viewport().get_texture().get_image().save_png(ft % _f)
	if _f % 30 == 0:
		print("f=%d fps=%d prims=%d draws=%d" % [_f, Engine.get_frames_per_second(), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	if _f == 45 and OS.has_environment("DROPS_PERF"):
		var ns := 0
		var vis := 0
		var luzes := 0
		for mi in visual.find_children("*", "MeshInstance3D", true, false):
			ns += (mi as MeshInstance3D).mesh.get_surface_count() if (mi as MeshInstance3D).mesh else 0
			if (mi as MeshInstance3D).is_visible_in_tree():
				vis += (mi as MeshInstance3D).mesh.get_surface_count() if (mi as MeshInstance3D).mesh else 0
		for l in get_tree().root.find_children("*", "Light3D", true, false):
			if (l as Light3D).is_visible_in_tree(): luzes += 1
		print("CARRO superficies=", ns, " visiveis=", vis, " luzes_visiveis=", luzes)
	if _f == 30 + vistas.size() * 30: get_tree().quit()


func _roteiro_teste() -> void:
	_f += 1
	if OS.get_environment("DROPS_TESTE") == "5":
		_teste5()
		return
	if OS.get_environment("DROPS_TESTE") == "6":   # a pé: desce do carro e anda
		var ft6 := OS.get_environment("DROPS_FOTO")
		if _f == 20:
			intro = 0.0
			descer()
		if _f == 45 and OS.has_environment("DROPS_CELULAR"):
			_abrir_ar()
		if _f > 40 and _f < 140 and pessoa:
			pessoa.desejo = -(pessoa.global_position - carro.global_position).normalized() * 0.0 + Vector3(sin(ape_yaw + PI), 0, cos(ape_yaw + PI)) * 0.6
		if _f in [60, 100, 160] and ft6 != "":
			get_viewport().get_texture().get_image().save_png(ft6 % _f)
		if _f == 170: get_tree().quit()
		return
	if OS.get_environment("DROPS_TESTE") == "8":
		_teste8()
		return
	if OS.get_environment("DROPS_TESTE") == "9":
		_teste9()
		return
	if OS.get_environment("DROPS_TESTE") == "10":
		_teste10()
		return
	if OS.get_environment("DROPS_TESTE") == "11":
		_teste11()
		return
	if OS.get_environment("DROPS_TESTE") == "15":   # batida: frente, lado e traseira
		if _f == 30:
			intro = 0.0
			Dados.mudar("desgaste", {})
		if _f in [60, 90, 120] and not pe:
			var dirs := {60: carro.global_basis.z, 90: carro.global_basis.x, 120: -carro.global_basis.z}
			_vel_ant = carro.linear_velocity + dirs[_f] * 12.0
		if _f in [62, 92, 122]:
			print("t15 ", _f, " desgaste ", Dados.cfg().get("desgaste"))
		if _f == 130:
			Dados.mudar("desgaste", {})
			get_tree().quit()
		return
	if OS.get_environment("DROPS_TESTE") == "14":
		_teste14()
		return
	if OS.get_environment("DROPS_TESTE") == "13":
		_teste13()
		return
	if OS.get_environment("DROPS_TESTE") == "20":
		_teste20()
		return
	if OS.get_environment("DROPS_TESTE") == "21":
		_teste21()
		return
	if OS.get_environment("DROPS_TESTE") == "19":
		_teste19()
		return
	if OS.get_environment("DROPS_TESTE") == "18":
		_teste18()
		return
	if OS.get_environment("DROPS_TESTE") == "17":
		_teste17()
		return
	if OS.get_environment("DROPS_TESTE") == "16":
		_teste16()
		return
	if OS.get_environment("DROPS_TESTE") == "12":
		_teste12()
		return
	if OS.get_environment("DROPS_TESTE") == "pintura":
		_teste_pintura()
		return
	if OS.get_environment("DROPS_TESTE") == "interior":
		_teste_interior()
		return
	if OS.get_environment("DROPS_TESTE") == "areas":
		_teste_areas()
		return
	if OS.get_environment("DROPS_TESTE") in ["dina", "andar", "macaco", "peso", "rolo", "alivio", "cpu", "perto", "sombra", "celular", "guia", "passeio", "conta", "chao", "chapa", "olho", "desce", "ladeira", "porta", "luz", "afunda", "revisao", "roda", "hora", "sombras", "faisca", "dentro", "turbina", "burnout", "estrada", "tela"]:      # (24/12) roteiros em testes/passos_dina.gd e passos_andar.gd
		if not _ta.has("obj"):
			_ta["obj"] = load("res://testes/passos_%s.gd" % OS.get_environment("DROPS_TESTE")).new(self)
		_ta["obj"].passo()
		return
	if OS.get_environment("DROPS_TESTE") == "posto":
		_teste_posto()
		return
	if OS.get_environment("DROPS_TESTE") == "banco":
		_teste_banco()
		return
	if OS.get_environment("DROPS_TESTE") == "nivel":
		_teste_nivel()
		return
	if OS.get_environment("DROPS_TESTE") == "parado":
		_teste_parado()
		return
	if OS.get_environment("DROPS_TESTE") == "polir":
		_teste_polir()
		return
	if OS.get_environment("DROPS_TESTE") == "reforma":
		_teste_reforma()
		return
	if OS.get_environment("DROPS_TESTE") == "7":
		_teste7()
		return
	if OS.get_environment("DROPS_TESTE") == "4":
		_teste4()
		return
	if OS.get_environment("DROPS_TESTE") == "3":
		_teste3()
		return
	if OS.get_environment("DROPS_TESTE") == "2":
		_teste2()
		return
	var ft := OS.get_environment("DROPS_FOTO")
	var foto_em := func(f: int): if ft != "" and _f == f: get_viewport().get_texture().get_image().save_png(ft % f)
	foto_em.call(40)
	foto_em.call(120)
	if _f == 20: Input.action_press("acelerar", 0.45)
	if _f == 200:
		# lombada perto da Drops, aterrado
		var l: Array = lombadas[0]
		var d := Vector3(l[2], 0, l[3])
		teletransportar(Vector3(l[0], 0.6, l[1]) - d * 14.0 + Vector3(-d.z, 0, d.x) * 1.5, atan2(d.x, d.z))
		ar_alvo = AR_MAX; rebaixo = AR_MAX; ar_alvo_t = AR_MAX; rebaixo_t = AR_MAX
		Input.action_press("acelerar", 0.35)
	foto_em.call(262)
	if _f == 290:
		Input.action_release("acelerar")
		var l2 := del_xf * Vector3(-75, 0.6, 2.0)
		var d2 := del_xf.basis * Vector3(1, 0, 0)
		teletransportar(l2, atan2(d2.x, d2.z))
		carro.linear_velocity = d2 * 6.0
		Input.action_press("acelerar", 0.25)
	foto_em.call(345)
	if _f == 360:
		Input.action_release("acelerar")
		var hx := mapa.xf("hangar")
		teletransportar(hx * Vector3(6, 0.6, 50), hx.basis.get_euler().y + PI)
	if _f == 380: cam_yaw = PI
	foto_em.call(430)
	if _f == 440:
		var px := mapa.xf("posto")
		teletransportar(px * Vector3(-30, 0.6, 30), px.basis.get_euler().y + PI * 0.8)
	foto_em.call(500)
	if _f == 510:
		teletransportar(mapa.drops_ponto(Vector3(2.3, 0.6, -9.0)), atan2((mapa.drops_xf.basis * Vector3(0, 0, 1)).x, (mapa.drops_xf.basis * Vector3(0, 0, 1)).z))
		Input.action_press("acelerar", 0.3)
	foto_em.call(600)
	if _f % 30 == 0:
		print("f=%d pos=%s vel=%.1f fps=%d rua=%s raspa=%s prims=%d draws=%d transito=%d" % [_f, carro.global_position.round(), carro.linear_velocity.length(), Engine.get_frames_per_second(), rua_atual, faisca.emitting,
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), role.transito.size()])
	if _f == 640:
		print("na_oficina=", _na_oficina)
		get_tree().quit()


## o outro carro parado dentro da oficina (decoração, com colisão)
func _carro_parado() -> void:
	var ids := []
	for c in Dados.carros:
		if c["id"] != Dados.carro()["id"]:
			ids.append(c["id"])
	var pref := "golg5" if "golg5" in ids else str(ids[0])
	var i := 0
	for k in Dados.carros.size():
		if Dados.carros[k]["id"] == pref:
			i = k
	var cfg := Dados.cfg(i)
	cfg["cor"] = "#f2f2ee"
	cfg["acabamento"] = "metal"
	cfg["som"] = "off"
	cfg["neon"] = "off"
	var cv := CarroVisual.new()
	add_child(cv)
	cv.montar(Dados.carros[i], cfg, true)
	var fs := mapa.drops_xf.basis * Vector3(0, 0, -1)
	cv.global_position = mapa.drops_ponto(CARRO_PARADO_LOCAL)
	cv.rotation.y = atan2(fs.x, fs.z) + 0.08
	var corpo := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(float(Dados.carros[i]["W"]), 1.3, cv.comprimento)
	col.shape = box
	col.position = Vector3(0, 0.7, (cv.frente_z + cv.tras_z) / 2.0)
	corpo.add_child(col)
	cv.add_child(corpo)


# ---------------------------------------------------------------- mapa grande (toque no minimapa)
func _margem_segura() -> float:
	var seg := DisplayServer.get_display_safe_area()
	var tela := DisplayServer.screen_get_size()
	if seg.size.x <= 0 or tela.x <= 0:
		return 0.0
	var k := get_viewport().get_visible_rect().size.x / float(tela.x)
	return maxf(seg.position.x, tela.x - seg.end.x) * k


func abrir_mapa() -> void:
	if mapa_ui == null:
		_montar_mapa_ui()
	var alvo: Node3D = pessoa if pe and pessoa else carro
	mapa_centro = Vector2(alvo.global_position.x, alvo.global_position.z)
	mapa_aberto = true
	mapa_ui.visible = true
	Input.action_release("acelerar")


func fechar_mapa() -> void:
	mapa_aberto = false
	if mapa_ui:
		mapa_ui.visible = false


func marcar_gps(p) -> void:
	gps = p
	if gps_feixe == null:
		gps_feixe = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.6
		cm.bottom_radius = 1.6
		cm.height = 40.0
		cm.cap_top = false
		cm.cap_bottom = false
		gps_feixe.mesh = cm
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		mt.albedo_color = Color(1, 0.24, 0.95, 0.28)
		gps_feixe.material_override = mt
		add_child(gps_feixe)
	gps_feixe.visible = gps != null
	if gps != null:
		gps_feixe.global_position = (gps as Vector3) + Vector3.UP * 20.0


## (17/12) seta que guia: SÓ aparece quando tem destino marcado no mapa (GPS). Antes a seta da clandestina
## já vinha ligada assim que o jogo abria. Vermelha quando o destino é a clandestina, rosa nos outros.
var seta_gps: MeshInstance3D


func _atualizar_seta_gps() -> void:
	var mostra: bool = gps != null and carro != null and not pe
	if not mostra:
		if seta_gps:
			seta_gps.visible = false
		return
	if seta_gps == null:
		seta_gps = MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(1.1, 1.3, 0.3)
		seta_gps.mesh = pm
		var sm := StandardMaterial3D.new()
		sm.emission_enabled = true
		sm.emission_energy_multiplier = 1.4
		sm.no_depth_test = true
		sm.render_priority = 10
		seta_gps.material_override = sm
		seta_gps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var cabo := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.42, 0.8, 0.3)
		cabo.mesh = bm
		cabo.material_override = sm
		cabo.position = Vector3(0, -0.95, 0)
		cabo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		seta_gps.add_child(cabo)
		add_child(seta_gps)
	var alvo := gps as Vector3
	var p := carro.global_position
	var dir := Vector3(alvo.x - p.x, 0, alvo.z - p.z)
	seta_gps.visible = dir.length() > 15.0
	var cl = historia.clandestina if historia else null
	var vermelha: bool = cl != null and cl.ativa and Vector2(alvo.x, alvo.z).distance_to(Vector2(cl.ponto_largada().x, cl.ponto_largada().z)) < 30.0
	var cor := Color(1, 0.22, 0.16) if vermelha else Color("ff3df2")
	var sm2 := seta_gps.material_override as StandardMaterial3D
	sm2.albedo_color = cor
	sm2.emission = cor
	seta_gps.global_position = p + Vector3.UP * (2.9 + sin(Time.get_ticks_msec() / 260.0) * 0.12)
	if dir.length() > 0.1:
		seta_gps.look_at(seta_gps.global_position + dir, Vector3.UP)
		seta_gps.rotate_object_local(Vector3.RIGHT, -PI / 2.0)   # ponta pro alvo
		seta_gps.rotate_object_local(Vector3.UP, PI / 2.0)       # em pé (triângulo de lado)


func _montar_mapa_ui() -> void:
	mapa_ui = Control.new()
	mapa_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	mapa_ui.mouse_filter = Control.MOUSE_FILTER_STOP
	hud.add_child(mapa_ui)
	var fundo := ColorRect.new()
	fundo.color = Color(0.04, 0.05, 0.06, 0.97)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mapa_ui.add_child(fundo)
	mapa_tela = Control.new()
	mapa_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	mapa_tela.clip_contents = true
	mapa_tela.mouse_filter = Control.MOUSE_FILTER_STOP
	mapa_tela.draw.connect(_desenhar_mapa)
	mapa_tela.gui_input.connect(_mapa_input)
	mapa_ui.add_child(mapa_tela)
	var barra := HBoxContainer.new()
	barra.add_theme_constant_override("separation", 10)
	barra.position = Vector2(26 + _margem_segura(), 20)
	mapa_ui.add_child(barra)
	var tit := Label.new()
	tit.text = "MAPA · CIC"
	tit.add_theme_font_size_override("font_size", 28)
	tit.add_theme_color_override("font_color", AMARELO)
	barra.add_child(tit)
	for par in [["✕ FECHAR", fechar_mapa], ["◎ EU", func(): var a: Node3D = pessoa if pe and pessoa else carro; mapa_centro = Vector2(a.global_position.x, a.global_position.z)],
			["+", func(): mapa_zoom = clampf(mapa_zoom * 1.4, 0.25, 6.0)], ["−", func(): mapa_zoom = clampf(mapa_zoom / 1.4, 0.25, 6.0)],
			["LIMPAR GPS", func():
				if historia and historia.clandestina and historia.clandestina.ativa and historia.clandestina.gps_aqui():
					historia.clandestina.desmarcar()
				marcar_gps(null)]]:
		var b := Button.new()
		b.text = par[0]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(70, 56)
		b.add_theme_font_size_override("font_size", 20)
		var n := _estilo(Color(0.05, 0.05, 0.07, 0.85), Color(1, 1, 1, 0.35))
		b.add_theme_stylebox_override("normal", n)
		b.add_theme_stylebox_override("hover", n)
		b.pressed.connect(par[1])
		barra.add_child(b)
	var dica := Label.new()
	dica.text = "Arraste pra mover · pinça ou + − pra zoom · toque num lugar pra marcar o GPS"
	dica.add_theme_font_size_override("font_size", 16)
	dica.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	dica.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	dica.position = Vector2(26 + _margem_segura(), get_viewport().get_visible_rect().size.y - 40)
	dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mapa_ui.add_child(dica)
	mapa_ui.visible = false


func _mapa_para_tela(w: Vector3) -> Vector2:
	return mapa_tela.size / 2.0 + (Vector2(w.x, w.z) - mapa_centro) * mapa_zoom


func _tela_para_mapa(q: Vector2) -> Vector2:
	return mapa_centro + (q - mapa_tela.size / 2.0) / mapa_zoom


func _mapa_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			_mt[e.index] = e.position
			if _mt.size() == 1:
				_mt_mexeu = 0.0
			if _mt.size() == 2:
				var v: Array = _mt.values()
				_mt_dist = (v[0] as Vector2).distance_to(v[1])
		else:
			if _mt.size() == 1 and _mt_mexeu < 12.0:
				# toque rápido: marca o GPS ali
				var q := _tela_para_mapa(e.position)
				var mp := rede.mais_perto(Vector3(q.x, 0, q.y), 60.0)
				if not mp.is_empty():
					q = mp["ponto"]
				marcar_gps(mapa.no_chao(Vector3(q.x, 0, q.y)))
				toast("GPS: " + str(mp.get("nome", "aqui")) if mp.get("nome", "") != "" else "GPS MARCADO")
			_mt.erase(e.index)
			_mt_mexeu = 99.0 if not _mt.is_empty() else _mt_mexeu
	elif e is InputEventScreenDrag:
		if _mt.size() >= 2 and _mt.has(e.index):
			_mt[e.index] = e.position
			var v: Array = _mt.values()
			var d := (v[0] as Vector2).distance_to(v[1])
			if _mt_dist > 1.0:
				mapa_zoom = clampf(mapa_zoom * d / _mt_dist, 0.25, 6.0)
			_mt_dist = d
			_mt_mexeu = 99.0
		else:
			mapa_centro -= e.relative / mapa_zoom
			_mt_mexeu += e.relative.length()
			_mt[e.index] = e.position
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			mapa_zoom = clampf(mapa_zoom * 1.15, 0.25, 6.0)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			mapa_zoom = clampf(mapa_zoom / 1.15, 0.25, 6.0)


func _desenhar_mapa() -> void:
	if _mini_tex == null:
		return
	var o: Array = mapa.dados["origem"]
	var k := float(_mini_tex.get_width()) / (float(mapa.dados["nx"]) * float(mapa.dados["bloco_m"]))
	var tam := mapa_tela.size
	var tl := _tela_para_mapa(Vector2.ZERO)
	var br := _tela_para_mapa(tam)
	# só a parte que existe da imagem (fora dela fica o fundo escuro)
	var mw := Rect2(float(o[0]), float(o[1]), _mini_tex.get_width() / k, _mini_tex.get_height() / k)
	var vis := Rect2(tl, br - tl).intersection(mw)
	if vis.size.x > 0 and vis.size.y > 0:
		var src := Rect2((vis.position.x - float(o[0])) * k, (vis.position.y - float(o[1])) * k, vis.size.x * k, vis.size.y * k)
		var dst := Rect2((vis.position - mapa_centro) * mapa_zoom + tam / 2.0, vis.size * mapa_zoom)
		mapa_tela.draw_texture_rect_region(_mini_tex, dst, src, Color(1.1, 1.1, 1.1))
	var fonte := ThemeDB.fallback_font
	var pois := [[mapa.drops_ponto(Vector3(2.3, 0, 2)), AMARELO, "D", "Drops Garage"]]
	if mapa.tem("hangar"): pois.append([mapa.xf("hangar").origin, Color("ff5cd6"), "E", "Encontro"])
	if mapa.tem("posto"): pois.append([mapa.xf("posto").origin, Color("5cc8ff"), "P", "Posto"])
	if mapa.tem("concessionaria"): pois.append([mapa.xf("concessionaria").origin, Color("ff9a3c"), "C", "Drafael Motors (concessionária)"])
	if barracao and mapa.tem("barracao"): pois.append([barracao.entrada, Color("9e4dff"), "N", "Barracão (carros novos)"])
	if mapa.tem("delegacia"): pois.append([del_xf * Vector3(-60, 0, -14.3), Color("4f7dff"), "★", "Delegacia"])
	if policia:
		for b in policia.blitz:
			pois.append([b, Color("ff3b3b"), "B", "Blitz"])
	if role and not role.mis.is_empty() and role.mis.has("alvo"):
		pois.append([role.mis["alvo"], Color("2be7ff"), "!", "Desafio"])
	if gps != null:
		pois.append([gps, Color("ff3df2"), "★", "GPS"])
	for poi in pois:
		var q := _mapa_para_tela(poi[0])
		mapa_tela.draw_circle(q, 16.0, Color(0, 0, 0, 0.8))
		mapa_tela.draw_circle(q, 13.0, poi[1])
		mapa_tela.draw_string(fonte, q + Vector2(-7, 7), poi[2], HORIZONTAL_ALIGNMENT_CENTER, 14, 18, Color.BLACK)
		mapa_tela.draw_string_outline(fonte, q + Vector2(20, 7), poi[3], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color.BLACK)
		mapa_tela.draw_string(fonte, q + Vector2(20, 7), poi[3], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	var alvo: Node3D = pessoa if pe and pessoa else carro
	var c := _mapa_para_tela(alvo.global_position)
	var fv: Vector3 = alvo.global_basis.z if not pe else Vector3(sin(ape_yaw + PI), 0, cos(ape_yaw + PI))
	var dirv := Vector2(fv.x, fv.z).normalized()
	var lado := Vector2(-dirv.y, dirv.x)
	var pulso := 22.0 + 6.0 * sin(tempo * 5.0)
	mapa_tela.draw_arc(c, pulso, 0, TAU, 32, Color(1, 1, 1, 0.8), 3.0)
	mapa_tela.draw_colored_polygon(PackedVector2Array([c + dirv * 20.0, c - dirv * 12.0 + lado * 13.0, c - dirv * 5.0, c - dirv * 12.0 - lado * 13.0]), Color.BLACK)
	mapa_tela.draw_colored_polygon(PackedVector2Array([c + dirv * 16.0, c - dirv * 9.0 + lado * 10.0, c - dirv * 3.0, c - dirv * 9.0 - lado * 10.0]), Color.WHITE)
	mapa_tela.draw_string_outline(fonte, c + Vector2(24, -16), "VOCÊ", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color.BLACK)
	mapa_tela.draw_string(fonte, c + Vector2(24, -16), "VOCÊ", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	# escala
	var m100 := 100.0 * mapa_zoom
	mapa_tela.draw_line(Vector2(tam.x - 40 - m100, tam.y - 30), Vector2(tam.x - 40, tam.y - 30), Color.WHITE, 3.0)
	mapa_tela.draw_string(fonte, Vector2(tam.x - 40 - m100, tam.y - 38), "100 m", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)


# ---------------------------------------------------------------- minimapa e nome da rua
var _mini_tex: Texture2D


func _hud_mapa() -> void:
	if ResourceLoader.exists("res://mapa_cic/minimapa.png"):
		_mini_tex = load("res://mapa_cic/minimapa.png")
	minimapa = Control.new()
	minimapa.size = Vector2(200, 200)
	minimapa.clip_contents = true
	minimapa.mouse_filter = Control.MOUSE_FILTER_STOP
	minimapa.gui_input.connect(func(e: InputEvent):
		if (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
			abrir_mapa())
	minimapa.draw.connect(_desenhar_minimapa)
	hud.add_child(minimapa)
	hud.add_child(NivelHud.new(self))   # (23/12) nível e experiência (modo história)
	rua_label = Label.new()
	rua_label.add_theme_font_size_override("font_size", 18)
	rua_label.add_theme_color_override("font_color", Color.WHITE)
	rua_label.add_theme_color_override("font_outline_color", Color.BLACK)
	rua_label.add_theme_constant_override("outline_size", 9)
	rua_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	rua_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rua_label.modulate.a = 0.0
	hud.add_child(rua_label)
	vel_label = Label.new()
	vel_label.add_theme_font_size_override("font_size", 30)
	vel_label.add_theme_color_override("font_color", AMARELO)
	vel_label.add_theme_color_override("font_outline_color", Color.BLACK)
	vel_label.add_theme_constant_override("outline_size", 8)
	vel_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vel_label.size = Vector2(150, 40)
	vel_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(vel_label)
	carro_hud.append(vel_label)
	_posicionar_botoes()


func _atualizar_hud_mapa(dt: float) -> void:
	if minimapa == null:
		return
	minimapa.queue_redraw()
	if mapa_aberto and mapa_tela:
		mapa_tela.queue_redraw()
	if gps != null and carro and Vector2(gps.x - carro.global_position.x, gps.z - carro.global_position.z).length() < 14.0:
		toast("CHEGOU NO DESTINO")
		marcar_gps(null)
	_atualizar_seta_gps()
	vel_label.text = "%d km/h" % int(absf(carro.linear_velocity.dot(carro.global_basis.z)) * 3.6)
	rua_t -= dt
	if rua_t <= 0.0:
		rua_t = 0.4
		var alvo: Node3D = pessoa if pe and pessoa else carro
		var mp := rede.mais_perto(alvo.global_position, 14.0)
		var nome: String = mp.get("nome", "")
		if nome != "" and nome != rua_atual:
			rua_atual = nome
			rua_label.text = nome
			rua_label.modulate.a = 1.0
			create_tween().tween_property(rua_label, "modulate:a", 0.0, 1.2).set_delay(3.0)


func _desenhar_minimapa() -> void:
	var tam := minimapa.size
	var c := tam / 2.0
	minimapa.draw_rect(Rect2(Vector2.ZERO, tam), Color(0.08, 0.09, 0.1, 0.85))
	if _mini_tex == null or carro == null:
		return
	var alvo: Node3D = pessoa if pe and pessoa else carro
	var p := alvo.global_position
	var o: Array = mapa.dados["origem"]
	var k := float(_mini_tex.get_width()) / (float(mapa.dados["nx"]) * float(mapa.dados["bloco_m"]))   # px da textura por metro
	var R := 170.0   # metros mostrados do centro até a borda
	var esc := (tam.x / 2.0) / (R * k)
	var f: Vector3 = cam.global_basis.z * -1.0
	var ang := -PI / 2.0 - atan2(f.z, f.x)
	var pc := Vector2((p.x - float(o[0])) * k, (p.z - float(o[1])) * k)
	var meio := R * k * 1.5
	minimapa.draw_set_transform(c, ang, Vector2.ONE * esc)
	minimapa.draw_texture_rect_region(_mini_tex, Rect2(-meio, -meio, meio * 2, meio * 2), Rect2(pc - Vector2(meio, meio), Vector2(meio * 2, meio * 2)), Color(1.15, 1.15, 1.15))
	var pois := [[mapa.drops_ponto(Vector3(2.3, 0, 2)), AMARELO, "D"]]
	if mapa.tem("hangar"): pois.append([mapa.xf("hangar").origin, Color("ff5cd6"), "E"])
	if mapa.tem("posto"): pois.append([mapa.xf("posto").origin, Color("5cc8ff"), "P"])
	if mapa.tem("concessionaria"): pois.append([mapa.xf("concessionaria").origin, Color("ff9a3c"), "C"])
	if barracao and mapa.tem("barracao"): pois.append([barracao.entrada, Color("9e4dff"), "N"])
	if mapa.tem("delegacia"): pois.append([del_xf * Vector3(-60, 0, -14.3), Color("4f7dff"), "★"])
	if policia:
		for b in policia.blitz:
			pois.append([b, Color("ff3b3b"), "B"])
	if role and not role.mis.is_empty() and role.mis.has("alvo"):
		pois.append([role.mis["alvo"], Color("2be7ff"), "!"])
	if gps != null:
		pois.append([gps, Color("ff3df2"), "★"])
	minimapa.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var fonte := ThemeDB.fallback_font
	for poi in pois:
		var w: Vector3 = poi[0]
		var q := (Vector2((w.x - float(o[0])) * k, (w.z - float(o[1])) * k) - pc).rotated(ang) * esc
		if q.length() > tam.x / 2.0 - 12.0:
			q = q.normalized() * (tam.x / 2.0 - 12.0)
		minimapa.draw_circle(c + q, 10.0, Color(0, 0, 0, 0.75))
		minimapa.draw_circle(c + q, 8.0, poi[1])
		minimapa.draw_string(fonte, c + q + Vector2(-5, 5), poi[2], HORIZONTAL_ALIGNMENT_CENTER, 10, 12, Color.BLACK)
	# você: setinha amarela apontando pra onde o carro vai
	var fv: Vector3 = alvo.global_basis.z if not pe else Vector3(sin(ape_yaw + PI), 0, cos(ape_yaw + PI))
	var dirv := Vector2(fv.x, fv.z).rotated(ang).normalized()
	var lado := Vector2(-dirv.y, dirv.x)
	minimapa.draw_colored_polygon(PackedVector2Array([c + dirv * 11.0, c - dirv * 7.0 + lado * 7.0, c - dirv * 3.0, c - dirv * 7.0 - lado * 7.0]), Color.BLACK)
	minimapa.draw_colored_polygon(PackedVector2Array([c + dirv * 9.0, c - dirv * 5.5 + lado * 5.5, c - dirv * 2.0, c - dirv * 5.5 - lado * 5.5]), AMARELO)
	minimapa.draw_rect(Rect2(Vector2.ZERO, tam), Color(1, 0.83, 0, 0.9), false, 3.0)
	if gps != null:
		var dg := Vector2(gps.x - p.x, gps.z - p.z).length()
		minimapa.draw_string(fonte, Vector2(6, tam.y - 8), "GPS %s" % (("%d m" % dg) if dg < 1000 else ("%.1f km" % (dg / 1000.0))), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("ff3df2"))
	minimapa.draw_string(fonte, Vector2(tam.x - 62, tam.y - 8), "▣ MAPA", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.8))
