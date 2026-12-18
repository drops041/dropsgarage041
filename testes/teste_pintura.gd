extends Node3D
## (18/12) teste do SIMULADOR DE PINTURA sem a cidade (cabe na memória do teste): chão, luzes de cabine, o carro,
## o boneco e o modo PinturaMao. Este nó faz o papel do main.gd (as variáveis que a pintura usa).
## DROPS_FOTO=/tmp/p_%s.png  DROPS_T21_CARRO=saveirog5  rodar com --fixed-fps 30
var carro: StaticBody3D
var visual: CarroVisual
var pessoa: Pessoa
var cam: Camera3D
var cam_pos := Vector3.ZERO
var pe := true
var ape_yaw := 0.0
var hud: CanvasLayer
var pe_botoes := HBoxContainer.new()
var stick := Control.new()
var partes_box := HBoxContainer.new()
var cfg: Dictionary
var dados: Dictionary
var historia = null
var mao: PinturaMao
var stick_v := Vector2.ZERO
var _f := 0
var _cam_t: Camera3D


func toast(t: String, _d := 1.6) -> void:
	print("toast: ", t)


func _estilo_ar() -> void:
	pass


func _ready() -> void:
	var cid := OS.get_environment("DROPS_T21_CARRO") if OS.has_environment("DROPS_T21_CARRO") else "saveirog5"
	for i in Dados.carros.size():
		if Dados.carros[i]["id"] == cid:
			Dados.idx = i
	CamadaTinta.apagar(cid)
	Dados.mudar("cor", "#f1f0ec")
	Dados.mudar("cores_pecas", {})
	Dados.mudar("desgaste", {})
	dados = Dados.carro()
	cfg = Dados.cfg()
	# cabine: chão claro, paredes brancas, luz forte de cima
	var chao := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(30, 1, 30)
	cs.shape = bs
	cs.position.y = -0.5
	chao.add_child(cs)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	mi.mesh = pm
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color(0.55, 0.56, 0.58)
	mc.roughness = 0.5
	mi.material_override = mc
	chao.add_child(mi)
	add_child(chao)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-60, 25, 0)
	sol.light_energy = 0.8
	add_child(sol)
	for p in [Vector3(-2, 3, 0), Vector3(2, 3, 0), Vector3(0, 3, 2.5), Vector3(0, 3, -2.5)]:
		var o := OmniLight3D.new()
		o.position = p
		o.omni_range = 7.0
		o.light_energy = 1.2
		add_child(o)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.82, 0.83, 0.85)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.8, 0.82)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)
	# carro parado (o corpo que a pintura usa pra excluir da câmera)
	carro = StaticBody3D.new()
	add_child(carro)
	visual = CarroVisual.new()
	carro.add_child(visual)
	visual.montar(dados, cfg, true)
	visual.atualizar(cfg)
	cam = Camera3D.new()
	cam.fov = 70.0
	add_child(cam)
	cam.current = true
	hud = CanvasLayer.new()
	add_child(hud)
	pessoa = Pessoa.new()
	add_child(pessoa)
	var cc: Vector3 = visual.corpo.global_transform * visual.caixa_lataria().get_center()
	pessoa.global_position = Vector3(cc.x + float(dados["W"]) / 2.0 + 0.4, 0.1, cc.z - 1.1)
	var of := Oficina.new()
	of.m = self
	mao = PinturaMao.new(of)
	add_child(mao)


func _process(_dt: float) -> void:
	if mao and mao.camera(_dt):
		return


func _physics_process(_dt: float) -> void:
	_f += 1
	# o que o _a_pe do main faz: analógico -> pessoa.desejo, pela câmera
	var fr := Vector3(sin(ape_yaw + PI), 0, cos(ape_yaw + PI))
	var di := Vector3(-fr.z, 0, fr.x)
	if not pessoa.ocupado():
		pessoa.desejo = fr * -stick_v.y + di * stick_v.x
	var ft := OS.get_environment("DROPS_FOTO")
	var foto := func(n: String) -> void:
		if ft != "":
			get_viewport().get_texture().get_image().save_png(ft % n)
	var cc: Vector3 = visual.corpo.global_transform * visual.caixa_lataria().get_center()
	match _f:
		30:
			mao.abrir()
			mao._usar_cor(Color("#1f5fd1"))
		40:
			foto.call("0_cores")
			mao._mostrar_cores(false)
		45:
			foto.call("0_mira")
	# passadas: vai e volta em duas alturas (85 e 60 cm), mirando na lateral na frente do boneco
	var pintando := (_f >= 50 and _f < 410) or (_f >= 420 and _f < 510)
	mao.teste_spray = pintando and _f >= 50
	if pintando:
		var fase := mini(int((_f - 50) / 90), 3)
		var h: float = [0.85, 0.85, 0.6, 0.6][fase]
		var no_lado := Vector3(cc.x + float(dados["W"]) / 2.0 - 0.05, h, pessoa.global_position.z)
		var dcam: Vector3 = (no_lado - cam.global_position).normalized()
		mao.pitch = asin(clampf(dcam.y, -0.99, 0.99))
		ape_yaw = atan2(-dcam.x, -dcam.z)   # olha reto pra lateral (como o jogador faria com o mouse)
		var dw := Vector3(0, 0, 1.0 if fase % 2 == 0 else -1.0)
		stick_v = Vector2(dw.dot(di), -dw.dot(fr)) * (0.62 if _f < 410 else 0.0)
		if _f == 60:
			print("t21 dbg olho ", cam.global_position, " quer ", no_lado, " alvo ", mao._alvo, " pessoa ", pessoa.global_position, " W ", dados["W"], " caixa ", visual.caixa_lataria())
		if _f % 30 == 0:
			print("t21 quadro ", _f, " alvo ", mao._tem_alvo, " dist ", snappedf(mao._dist, 0.01), " z ", snappedf(pessoa.global_position.z, 0.01), " vel ", snappedf(pessoa.velocity.length(), 0.01))
	else:
		stick_v = Vector2.ZERO
	if _f == 140:
		foto.call("1_passando")
		print("t21 depois de 1 passada: cob ", mao.cobertura, " fina ", mao.fina, " esc ", mao.escorrido)
	if _f == 300:
		foto.call("1b_pintando")
	if _f == 412:
		print("t21 depois de 4 passadas: cob ", mao.cobertura, " fina ", mao.fina, " esc ", mao.escorrido)
		var vals: Array = []
		for p in mao._amostras:
			var e := float(mao.camada.ler(p)[0])
			if e > 0.03:
				vals.append(snappedf(e, 0.01))
		vals.sort()
		print("t21 espessuras nas amostras pintadas: ", vals)
		foto.call("2_quatro_passadas")
	if _f == 515:
		print("t21 parado 1,5 s: esc ", mao.escorrido)
		_cam_t = Camera3D.new()
		_cam_t.fov = 55.0
		add_child(_cam_t)
		_cam_t.current = true
		_cam_t.global_position = cc + Vector3(4.0, 0.2, 0.0)
		_cam_t.look_at(cc, Vector3.UP)
	if _f == 525:
		foto.call("3_lado")
		_cam_t.global_position = cc + Vector3(1.5, 0.15, -0.6)
		_cam_t.look_at(cc + Vector3(0.9, -0.05, -0.9), Vector3.UP)
	if _f == 535:
		foto.call("4_perto")
	if _f == 537:
		mao.desfazer()
		print("t21 desfez: cob ", mao.cobertura, " fina ", mao.fina)
		foto.call("5_desfeito")
	if _f == 540:
		mao.fechar()
		print("t21 fechou: cor ", Dados.cfg().get("cor"), " arquivo ", FileAccess.file_exists("user://tinta/" + str(dados["id"]) + ".tinta"))
		get_tree().quit()
