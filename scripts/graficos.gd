class_name Graficos
## (22/12) céu de verdade (foto HDR de fim de tarde, Poly Haven), prédio fazendo sombra, imagem desenhada maior que a
##         tela e reduzida (some o serrilhado) e um vigia que baixa a qualidade sozinho se o FPS cair (Dados.nivel_ultra)
## (18/12) QUALIDADE DO GRÁFICO — o que deixa o jogo menos "chapado":
##   ALTO  (padrão no PC): luz ambiente vindo do céu (cada lado do carro/casa com um tom), luz que rebate de
##         perto (SSIL), sombra de contato mais forte e tom de cor de câmera (AgX).
##   ULTRA: + luz global (SDFGI: o sol rebate no chão e nas paredes, cantos ficam escuros de verdade),
##         reflexo na tela (SSR), sombra do sol em tudo até 120 m e névoa com volume (raio de sol no ar).
##   LEVE : como era (celular/navegador).
## Chamado pela cidade (main), pela garagem e pela oficina quando abre e quando troca no painel.


const CEU := "res://imagens/hdri/fim_de_tarde.hdr"
const EXPO_RUA := 1.16        # exposição na rua e dentro da oficina: o "olho" se acostuma quando passa de um pro outro
const EXPO_DENTRO := 0.84

## céu de fim de tarde com nuvem de verdade; o sol da foto fica na mesma direção do sol do jogo.
## Devolve false no celular/navegador (lá continua o céu simples, que é mais leve)
static func ceu_real(env: Environment) -> bool:
	if Dados.leve() or not Dados.grafico_alto() or not ResourceLoader.exists(CEU):
		return false
	var ps := PanoramaSkyMaterial.new()
	ps.panorama = load(CEU)
	ps.energy_multiplier = 1.3
	var sk := Sky.new()
	sk.sky_material = ps
	sk.radiance_size = Sky.RADIANCE_SIZE_256
	env.sky = sk
	env.background_mode = Environment.BG_SKY
	env.fog_sky_affect = 0.12            # a névoa cobria o céu inteiro de bege
	env.fog_aerial_perspective = 0.55    # de longe os prédios puxam pra cor do céu
	return true


## quanto maior que a tela a imagem 3D é desenhada no ULTRA (tela de 768 linhas: 1,5x). Cada nível do vigia baixa um pouco
static func escala_ultra(altura_tela: float) -> float:
	var alvo: float = [1152.0, 960.0, 0.0, 0.0][clampi(Dados.nivel_ultra, 0, 3)]
	return clampf(alvo / maxf(altura_tela, 1.0), 1.0, 1.6)


## placa de vídeo de PC que aguenta o ULTRA
static func placa_forte() -> bool:
	var nome := RenderingServer.get_video_adapter_name().to_lower()
	var re := RegEx.create_from_string("gtx\\s*(10[678]0|16\\d0|98[05])|rtx|rx\\s*(5[67]00|[679]\\d{3})|arc.*[ab][57]\\d0")
	return re.search(nome) != null


## borda lisa no Forward+: MSAA 2x + SMAA (o SMAA é só um passo no fim da imagem, não mexe nos materiais)
static func borda(vp: Viewport) -> void:
	vp.use_taa = false
	vp.msaa_3d = Viewport.MSAA_DISABLED if Dados.placa_sem_msaa() else Viewport.MSAA_2X
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA


static func ajustar(env: Environment, sol: DirectionalLight3D, fechado: bool) -> void:
	if env == null:
		return
	Hora.voltar(env, sol)      # (30/12) à noite: volta pro fim de tarde, ajusta a qualidade e põe a noite de novo por cima
	var alto := Dados.grafico_alto()
	var ultra := Dados.grafico_ultra()
	var forward := Dados.forward()   # GI/SSR/SSIL só existem no Forward+
	# cor de câmera: AgX segura o estouro do sol e deixa a lataria com brilho mais real que o Filmic
	env.tonemap_mode = Environment.TONE_MAPPER_AGX if alto else Environment.TONE_MAPPER_FILMIC
	# luz ambiente: do céu (muda com a direção) em vez de uma cor só igual em tudo
	if alto and env.sky != null:
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_sky_contribution = 0.45 if not fechado else 0.35
		env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# sombra de contato (cantos, embaixo do carro, junto das paredes)
	env.ssao_enabled = true
	env.ssao_radius = 1.4 if alto else 1.0
	env.ssao_intensity = 1.6 if alto else 1.2
	env.ssao_power = 1.6 if alto else 1.5
	env.ssao_detail = 0.6
	# luz que rebate de perto (a parede amarela "pinta" o carro, o chão claro clareia a lateral)
	env.ssil_enabled = alto and forward
	# (19/12) mais curta e mais fraca: a tela do PC (amarela, que brilha) "acendia" a cadeira e o chão da sala
	# gamer como um sol; dentro da oficina quem faz a luz rebatida agora é a luz global (VoxelGI)
	env.ssil_radius = 2.0
	env.ssil_intensity = 0.45
	# luz global de verdade
	env.sdfgi_enabled = ultra and forward and not fechado and Dados.nivel_ultra < 3   # na oficina fechada escurecia tudo (a luz de lá é a do HDR)
	if env.sdfgi_enabled:
		env.sdfgi_use_occlusion = true
		env.sdfgi_cascades = 4
		env.sdfgi_min_cell_size = 0.15 if fechado else 0.25
		env.sdfgi_energy = 1.0
		env.sdfgi_bounce_feedback = 0.4
	# reflexo na tela: poça/lataria refletindo o que está em volta (o asfalto é áspero, quase não reflete)
	env.ssr_enabled = ultra and forward
	if env.ssr_enabled:
		env.ssr_max_steps = 56
		env.ssr_fade_in = 0.15
		env.ssr_fade_out = 2.0
		env.ssr_depth_tolerance = 0.4
	# névoa com volume: raio de sol no ar no fim de tarde / pó dentro da oficina
	env.volumetric_fog_enabled = ultra and forward and not fechado and Dados.nivel_ultra < 3   # dentro da oficina deixava tudo amarelado
	if env.volumetric_fog_enabled:
		env.volumetric_fog_density = 0.012 if fechado else 0.002
		env.volumetric_fog_albedo = Color(0.95, 0.88, 0.8)
		env.volumetric_fog_anisotropy = 0.55
		env.volumetric_fog_sky_affect = 0.12   # o céu é foto de verdade: a névoa não pode tingir ele de roxo
		env.volumetric_fog_length = 40.0 if fechado else 140.0
		env.volumetric_fog_ambient_inject = 0.15
	env.glow_enabled = true
	env.glow_bloom = 0.08 if alto else 0.05
	if alto and forward:      # (29/12) sombra sem dente de serra
		RenderingServer.directional_shadow_atlas_set_size(8192 if ultra and Dados.nivel_ultra < 2 else 4096, true)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if ultra else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	if sol:
		sol.shadow_enabled = alto
		if ultra:
			sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			sol.directional_shadow_max_distance = 120.0
			sol.shadow_blur = 1.2
			sol.light_volumetric_fog_energy = 1.4
		elif alto and Dados.celular():
			sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL      # um desenho só da sombra, até 35 m
			sol.directional_shadow_max_distance = 35.0
		elif alto:
			sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS   # (22/12) agora prédio e árvore fazem sombra
			sol.directional_shadow_max_distance = 100.0
			sol.shadow_blur = 1.1
	if not fechado:
		Hora.ajustar(env, sol)
	else:
		Hora.globais(false)
	var vp := Engine.get_main_loop().root as Viewport if Engine.get_main_loop() else null
	if vp and ultra and forward:
		RenderingServer.gi_set_use_half_resolution(true)   # luz global calculada na metade: quase igual e bem mais leve
		var esc := escala_ultra(float(DisplayServer.window_get_size().y))
		vp.scaling_3d_scale = esc
		# (29/12) o antisserrilhado é o MESMO em todos os níveis. Antes os níveis 2 e 3 ligavam o temporal (TAA), e a troca
		# fazia a placa refazer o efeito de tudo que estava na cena (1.378 de uma vez): cada degrau do vigia era um travamento
		borda(vp)
	elif vp:
		vp.use_taa = false
		if alto and vp.scaling_3d_scale > 1.0:
			vp.scaling_3d_scale = 1.0
