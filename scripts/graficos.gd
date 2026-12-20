class_name Graficos
## (18/12) QUALIDADE DO GRÁFICO — o que deixa o jogo menos "chapado":
##   ALTO  (padrão no PC): luz ambiente vindo do céu (cada lado do carro/casa com um tom), luz que rebate de
##         perto (SSIL), sombra de contato mais forte e tom de cor de câmera (AgX).
##   ULTRA: + luz global (SDFGI: o sol rebate no chão e nas paredes, cantos ficam escuros de verdade),
##         reflexo na tela (SSR), sombra do sol em tudo até 120 m e névoa com volume (raio de sol no ar).
##   LEVE : como era (celular/navegador).
## Chamado pela cidade (main), pela garagem e pela oficina quando abre e quando troca no painel.


static func ajustar(env: Environment, sol: DirectionalLight3D, fechado: bool) -> void:
	if env == null:
		return
	var alto := Dados.grafico_alto()
	var ultra := Dados.grafico_ultra()
	var forward := (RenderingServer.call("get_rendering_device") if RenderingServer.has_method("get_rendering_device") else null) != null   # GI/SSR/SSIL só existem no Forward+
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
	env.sdfgi_enabled = ultra and forward and not fechado   # na oficina fechada escurecia tudo (a luz de lá é a do HDR)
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
	env.volumetric_fog_enabled = ultra and forward and not fechado   # dentro da oficina deixava tudo amarelado
	if env.volumetric_fog_enabled:
		env.volumetric_fog_density = 0.012 if fechado else 0.0035
		env.volumetric_fog_albedo = Color(0.95, 0.88, 0.8)
		env.volumetric_fog_anisotropy = 0.55
		env.volumetric_fog_length = 40.0 if fechado else 140.0
		env.volumetric_fog_ambient_inject = 0.15
	env.glow_enabled = true
	env.glow_bloom = 0.08 if alto else 0.05
	if sol:
		sol.shadow_enabled = alto
		if ultra:
			sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			sol.directional_shadow_max_distance = 120.0
			sol.shadow_blur = 1.2
			sol.light_volumetric_fog_energy = 1.4
		elif alto:
			sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			sol.directional_shadow_max_distance = 45.0
	var vp := Engine.get_main_loop().root as Viewport if Engine.get_main_loop() else null
	if vp and ultra:
		# antisserrilhado temporal junto com o MSAA: some o "chiado" das bordas finas (grade, fio, folha)
		vp.use_taa = true
	elif vp:
		vp.use_taa = false
