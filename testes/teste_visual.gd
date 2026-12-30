extends "res://mapa_cic/teste_mapa.gd"
## (19/12) fotos de comparação do VISUAL: oficina com o céu/sol/ambiente do jogo (igual main._ambiente) e um
## carro em cima do elevador. Serve pra comparar antes/depois das mudanças de gráfico.
## DROPS_FOTO=/tmp/v_%s.png  DROPS_T21_CARRO=saveirog5  DROPS_GRAF=alto|ultra
## DROPS_ACAB=metal|perola|camaleao|brilho|fosco  DROPS_COR=#rrggbb  DROPS_COR2=#rrggbb
## DROPS_V_VISTAS="nome:ax,ay,az>bx,by,bz;..." (coordenadas da Drops)
## DROPS_ASSAR=1: em vez de fotos, ASSA a luz global da oficina (VoxelGI) e salva em OficinaLuz.GI_ARQ
var of: Oficina
var visual: CarroVisual


func _ready() -> void:
	if OS.has_environment("DROPS_GRAF"):
		Dados.graficos = OS.get_environment("DROPS_GRAF")
	# (não chama o super: o mapa carregaria a cidade toda até 600 m — aqui só o quarteirão da Drops)
	cam = Camera3D.new()
	cam.far = 1500.0
	cam.fov = 70.0
	add_child(cam)
	sol = DirectionalLight3D.new()
	sol.shadow_enabled = true
	add_child(sol)
	amb = WorldEnvironment.new()
	add_child(amb)
	_ambiente_do_jogo()
	mapa = MapaCIC.new()
	mapa.alvo = cam
	mapa.raio_carregar = 45.0
	mapa.raio_descarregar = 120.0
	if OS.has_environment("DROPS_RUA"):   # com o quarteirão da Drops em volta (foto da rua)
		mapa.raio_carregar = 130.0
		mapa.raio_descarregar = 200.0
		mapa.so_blocos = ["bloco_6_7"]
	mapa.colocar_alvo_no_spawn = false
	mapa.luzes_dos_postes = false   # igual ao jogo (main._cidade)
	mapa.sombras_cidade = Dados.grafico_alto()
	if OS.has_environment("DROPS_BLOCOS"):        # pouca memória: só estes quarteirões
		mapa.so_blocos = Array(OS.get_environment("DROPS_BLOCOS").split(","))
	add_child(mapa)
	cam.global_position = mapa.drops_ponto(Vector3(0, 1.7, 15))
	info = Label.new()
	add_child(info)
	set_process(false)
	of = Oficina.new()
	of.m = self
	of.xf = mapa.drops_xf
	of.raiz = Node3D.new()
	add_child(of.raiz)
	of.raiz.global_transform = of.xf
	of._elevador()
	of._rack()
	of._caixa_som()
	of._sala_gamer()
	if of.has_method("_enfeitar"):
		of._enfeitar()
	if OS.has_environment("DROPS_ASSAR"):
		await get_tree().create_timer(3.0).timeout
		_assar()
		get_tree().quit()
		return
	var posto := PostoFerramentas.new(of)      # ferramentas nos lugares delas (pistola, WAP, bancada, carrinho de polimento)
	of.raiz.add_child(posto)
	posto.set_process(false)
	_carro()
	if OS.has_environment("DROPS_LUZES"):   # lista as luzes perto de um ponto (coordenadas da Drops)
		await get_tree().create_timer(2.0).timeout
		var alvo := mapa.drops_ponto(Vector3(-1.0, 0.3, 27.6))
		for l in get_tree().root.find_children("*", "Light3D", true, false):
			var lz := l as Light3D
			if lz.global_position.distance_to(alvo) < 30.0:
				print("luz ", lz.get_class(), " vis=", lz.is_visible_in_tree(), " ", lz.get_path(), " ", mapa.drops_xf.affine_inverse() * lz.global_position, " e=", lz.light_energy, " cor=", lz.light_color)
		get_tree().quit()
		return
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_4X
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	Graficos.ajustar(amb.environment, sol, false)
	Hora.postes(mapa)
	if not OS.has_environment("DROPS_SEM_ALIVIO"):       # (30f) as mesmas sombras do jogo
		mapa.camada_fora = Leveza.FORA
		Leveza.sombras_da_oficina(mapa.drops, of.raiz, mapa._carregados.values() + mapa.find_children("Rua_*", "Node3D", false, false))
	cam.global_position = mapa.drops_ponto(Vector3(0, 1.7, 15))
	await get_tree().create_timer(float(OS.get_environment("DROPS_ESPERA")) if OS.has_environment("DROPS_ESPERA") else 10.0).timeout
	var vs := OS.get_environment("DROPS_V_VISTAS")
	if vs == "":
		vs = ("frente:0.6,1.45,15.6>-2.55,0.7,18.0;lado:-2.4,1.3,14.6>-2.55,0.7,18.0;"
			+ "tras:-6.0,1.5,20.6>-2.55,0.7,18.0;geral:4.2,2.0,13.2>-1.0,1.0,22.0;"
			+ "fundo:1.5,1.8,25.5>-2.0,0.8,16.5;perto:-1.0,1.05,16.2>-2.9,0.75,18.0")
	for v in vs.split(";"):
		var nome := v.get_slice(":", 0)
		var p := v.get_slice(":", 1)
		var a := p.get_slice(">", 0).split_floats(",")
		var b := p.get_slice(">", 1).split_floats(",")
		cam.global_position = mapa.drops_ponto(Vector3(a[0], a[1], a[2]))
		cam.look_at(mapa.drops_ponto(Vector3(b[0], b[1], b[2])))
		cam.fov = 70.0
		if Graficos.ceu_real(amb.environment.duplicate()):
			amb.environment.tonemap_exposure = Hora.expo_dentro() if a[2] > 13.0 else Hora.expo_rua()
		if nome.begins_with("interior"):   # mesma conta da câmera do INTERIOR da oficina (Oficina._camera_interior)
			var d: Dictionary = Dados.carro()
			var aF := float(d["axF"])
			var s := signf(aF - float(d["axR"]))
			var cx := visual.caixa_lataria()
			var topo := cx.position.y + cx.size.y if cx.size.y > 0.5 else 1.15
			var pi := visual.global_transform * Vector3(0.0, topo - 0.27, aF - s * (1.72 if bool(d.get("picape", false)) else 1.85))
			var frente := (visual.global_transform.basis * Vector3(0, 0, s)).normalized()
			var dir := frente.rotated(frente.cross(Vector3.UP).normalized(), -0.22)
			cam.global_position = pi
			cam.look_at(pi + dir, Vector3.UP)
			cam.fov = 78.0
		await get_tree().create_timer(2.0).timeout
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % nome)
		print("vram MB ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, " texturas ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576, " malhas ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576)
	if OS.has_environment("DROPS_SUSP"):     # (30/12) "0,8,20": carro no alto, uma roda no chão e a bolsa em cada altura
		visual.position.y += 1.25
		of.altura = 1.35
		of._posicionar_elevador()
		var i := int(OS.get_environment("DROPS_SUSP_RODA")) if OS.has_environment("DROPS_SUSP_RODA") else 1
		var lado := -1.0 if i % 2 == 0 else 1.0
		var fora := visual.global_basis.x.normalized() * lado
		visual.c["ar"] = not OS.has_environment("DROPS_MOLA")
		for reb in OS.get_environment("DROPS_SUSP").split(","):
			var c2: Dictionary = visual.c.duplicate()
			c2["rebaixo"] = float(reb)
			c2["rebaixo_tras"] = float(reb)
			visual.atualizar(c2)
			for r in visual.rodas:
				r.position.y -= 0.07
			var r: Node3D = visual.rodas[i]
			r.visible = false
			var n := visual.nova_roda(lado, i)
			add_child(n)
			n.global_position = Vector3(r.global_position.x, mapa.drops_ponto(Vector3.ZERO).y + visual.largura() * 0.5 + 0.03, r.global_position.z) + fora * 0.62
			n.global_basis = visual.global_basis.orthonormalized() * Basis(Vector3.BACK, PI / 2.0 * lado)
			cam.fov = 42.0
			cam.global_position = r.global_position + fora * 1.75 + visual.global_basis.z * 0.6 * (1.0 if i < 2 else -1.0) + Vector3.UP * 0.12
			cam.look_at(r.global_position + Vector3.DOWN * 0.02)
			await get_tree().create_timer(2.0).timeout
			get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % ("susp_" + reb))
			if reb == OS.get_environment("DROPS_SUSP").split(",")[0]:
				cam.global_position = r.global_position + fora * 2.6 + visual.global_basis.z * 1.3 * (1.0 if i < 2 else -1.0) + Vector3.UP * 0.35
				cam.look_at(r.global_position + Vector3.DOWN * 0.45 + fora * 0.3)
				cam.fov = 60.0
				await get_tree().create_timer(2.0).timeout
				get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % "susp_longe")
			n.queue_free()
	get_tree().quit()


## luz global da oficina: voxeliza o prédio + móveis (sem carro: carro é coisa que se mexe) e salva o resultado
func _assar() -> void:
	var vg := VoxelGI.new()
	vg.position = OficinaLuz.GI_POS
	vg.size = OficinaLuz.GI_TAM
	vg.subdiv = VoxelGI.SUBDIV_128
	mapa.drops.add_child(vg)
	# as luzes que o jogo cria pra cabine (OficinaLuz) já estão no mapa; a luz global usa as luzes "ao vivo"
	vg.bake(self, false)
	var d := vg.data
	if d == null:
		push_error("assar: não gerou dados")
		return
	d.interior = true          # dentro da oficina o céu não entra na luz global (só lâmpadas e o sol pelo portão)
	d.energy = 1.0
	d.propagation = 0.75
	d.bias = 1.5
	d.normal_bias = 0.0
	var err := ResourceSaver.save(d, OficinaLuz.GI_ARQ)
	print("assar: salvo ", OficinaLuz.GI_ARQ, " err=", err, " limites=", d.get_bounds())


## cópia do main._ambiente (fim de tarde) pra foto sair com a mesma luz do jogo
func _ambiente_do_jogo() -> void:
	CarroVisual.usar_reflexo("res://imagens/reflexo/rua.png", 0.75)
	var env := Environment.new()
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
	if not Graficos.ceu_real(env):   # (22/12) no PC o céu é uma foto HDR de fim de tarde
		env.background_mode = Environment.BG_SKY
		env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a8a097")
	env.ambient_light_energy = 0.72
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.88
	env.glow_enabled = true
	env.glow_intensity = 0.32
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.3
	env.ssao_enabled = true
	env.ssao_intensity = 1.2
	env.fog_enabled = true
	env.fog_light_color = Color("c9a58e")
	env.fog_sun_scatter = 0.25
	env.fog_density = 0.0009
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	amb.environment = env
	sol.light_color = Color("ffb27a")
	sol.light_energy = 1.15
	sol.directional_shadow_max_distance = 45.0
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.shadow_blur = 1.5
	sol.rotation_degrees = Vector3(-16, -62, 0)
	sol.shadow_enabled = Dados.grafico_alto()


func _carro() -> void:
	var cid := OS.get_environment("DROPS_T21_CARRO") if OS.has_environment("DROPS_T21_CARRO") else "saveirog5"
	for i in Dados.carros.size():
		if Dados.carros[i]["id"] == cid:
			Dados.idx = i
	var dados: Dictionary = Dados.carro()
	var cfg: Dictionary = (dados.get("padrao", {}) as Dictionary).duplicate()
	for k in Dados.cfg():
		if not cfg.has(k):
			cfg[k] = Dados.cfg()[k]
	cfg["desgaste"] = {}
	cfg["cores_pecas"] = {}
	if OS.has_environment("DROPS_ACAB"):
		cfg["acabamento"] = OS.get_environment("DROPS_ACAB")
	if OS.has_environment("DROPS_COR"):
		cfg["cor"] = OS.get_environment("DROPS_COR")
	if OS.has_environment("DROPS_COR2"):
		cfg["cor2"] = OS.get_environment("DROPS_COR2")
	if OS.has_environment("DROPS_RODA"):
		cfg["roda"] = OS.get_environment("DROPS_RODA")
	if OS.has_environment("DROPS_COR_RODA"):
		cfg["cor_roda"] = OS.get_environment("DROPS_COR_RODA")
	if OS.has_environment("DROPS_COR_INT"):
		cfg["cor_interior"] = OS.get_environment("DROPS_COR_INT")
	visual = CarroVisual.new()
	add_child(visual)
	visual.montar(dados, cfg, true)
	visual.atualizar(cfg)
	if OS.has_environment("DROPS_SUCATA"):   # (19/12) carro chegando pra reforma
		var s := visual.gerar_sucata()
		visual.c["amassados"] = s["amassados"]
		visual.c["desgaste"] = s["desgaste"]
		visual._aplicar_cores_pecas()
	if OS.has_environment("DROPS_DENTES"):
		visual.mostrar_dentes(true)
	# em cima do elevador (baixado), comprido no eixo do elevador
	var xf := mapa.drops_xf
	visual.global_position = xf * Oficina.ELEV
	var eixo: Vector3 = xf.basis * Oficina.ELEV_EIXO
	visual.global_rotation.y = atan2(eixo.x, eixo.z)
	if OS.has_environment("DROPS_V_CARRO"):   # carro noutro lugar: "x,y,z,giro em graus" (coordenadas da Drops)
		var q := OS.get_environment("DROPS_V_CARRO").split_floats(",")
		visual.global_position = mapa.no_chao(xf * Vector3(q[0], 0, q[2]), q[1])
		visual.global_rotation.y = xf.basis.get_euler().y + deg_to_rad(q[3])
