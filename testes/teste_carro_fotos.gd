extends Node3D
## (18/12) fotos de um carro de perto (para-lamas, frente, traseira, lados) num estúdio simples, sem a cidade.
## DROPS_FOTO=/tmp/c_%s.png  DROPS_T21_CARRO=saveirog5  DROPS_VISTAS="nome:x,y,z>x,y,z;..." (opcional)
var visual: CarroVisual
var cam: Camera3D
var _f := 0
var _vistas: Array = []


func _ready() -> void:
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
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	chao.mesh = pm
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color(0.32, 0.33, 0.35)
	mc.roughness = 0.35
	chao.material_override = mc
	add_child(chao)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55, 35, 0)
	sol.light_energy = 1.1
	sol.shadow_enabled = true
	add_child(sol)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var ceu := Sky.new()
	var pan := PanoramaSkyMaterial.new()
	pan.panorama = load("res://imagens/hdri/oficina.hdr") if ResourceLoader.exists("res://imagens/hdri/oficina.hdr") else null
	ceu.sky_material = pan if pan.panorama else ProceduralSkyMaterial.new()
	env.background_mode = Environment.BG_SKY
	env.sky = ceu
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)
	visual = CarroVisual.new()
	add_child(visual)
	visual.montar(dados, cfg, true)
	visual.atualizar(cfg)
	if OS.has_environment("DROPS_ABRIR"):   # abre as peças (portas, capô...) pra conferir
		for k in visual.partes:
			visual.abrir(k)
			visual.partes[k]["t"] = 0.98   # já quase aberto (a foto sai em poucos quadros)
	cam = Camera3D.new()
	cam.fov = 45.0
	add_child(cam)
	cam.current = true
	var W := float(dados["W"])
	var aF := float(dados["axF"])
	var aR := float(dados["axR"])
	var vs := OS.get_environment("DROPS_VISTAS")
	if vs == "":
		vs = "lado_esq:%f,0.9,%f>0,0.6,%f;" % [-(W / 2 + 3.6), (aF + aR) / 2, (aF + aR) / 2]
		vs += "paralama_de:%f,0.75,%f>%f,0.55,%f;" % [-(W / 2 + 1.3), aF + 0.6, -W / 2, aF]
		vs += "paralama_te:%f,0.75,%f>%f,0.55,%f;" % [-(W / 2 + 1.3), aR - 0.6, -W / 2, aR]
		vs += "paralama_dd:%f,0.75,%f>%f,0.55,%f;" % [(W / 2 + 1.3), aF + 0.6, W / 2, aF]
		vs += "paralama_td:%f,0.75,%f>%f,0.55,%f;" % [(W / 2 + 1.3), aR - 0.6, W / 2, aR]
		vs += "frente_34:%f,1.2,%f>0,0.6,%f;" % [-(W / 2 + 2.2), aF + 3.0, aF * 0.5]
		vs += "tras_34:%f,1.3,%f>0,0.6,%f;" % [(W / 2 + 2.2), aR - 3.2, aR * 0.5]
		vs += "baixo_de:%f,0.25,%f>%f,0.45,%f" % [-(W / 2 + 0.9), aF + 0.15, -W / 2 + 0.1, aF]
	for v in vs.split(";"):
		if v.strip_edges() == "":
			continue
		var nome := v.get_slice(":", 0)
		var p := v.get_slice(":", 1)
		_vistas.append([nome, Vector3(p.get_slice(">", 0).split_floats(",")[0], p.get_slice(">", 0).split_floats(",")[1], p.get_slice(">", 0).split_floats(",")[2]),
			Vector3(p.get_slice(">", 1).split_floats(",")[0], p.get_slice(">", 1).split_floats(",")[1], p.get_slice(">", 1).split_floats(",")[2])])


func _process(_dt: float) -> void:
	_f += 1
	var k := int(_f / 12)
	if _f % 12 == 1 and k < _vistas.size():
		cam.global_position = _vistas[k][1]
		cam.look_at(_vistas[k][2], Vector3.UP)
	if _f % 12 == 11 and k < _vistas.size():
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % _vistas[k][0])
	if k >= _vistas.size():
		get_tree().quit()
