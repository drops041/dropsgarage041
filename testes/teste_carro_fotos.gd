extends Node3D
## (18/12) fotos de um carro de perto (para-lamas, frente, traseira, lados) num estúdio simples, sem a cidade.
## DROPS_FOTO=/tmp/c_%s.png  DROPS_T21_CARRO=saveirog5  DROPS_VISTAS="nome:x,y,z>x,y,z;..." (opcional)
var visual: CarroVisual
var cam: Camera3D
var _f := 0
var _vistas: Array = []
var _cfg: Dictionary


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
	cfg["cor_interior"] = OS.get_environment("DROPS_COR_INTERIOR")
	if OS.has_environment("DROPS_SEM_LOD"):
		get_viewport().mesh_lod_threshold = 0.0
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
	if OS.has_environment("DROPS_ACAB"):
		cfg["acabamento"] = OS.get_environment("DROPS_ACAB")
	if OS.has_environment("DROPS_COR"):
		cfg["cor"] = OS.get_environment("DROPS_COR")
	if OS.has_environment("DROPS_FOSCA"):     # (23/12) 1 = tinta sem polir; "polida" = depois da politriz
		cfg["polido"] = OS.get_environment("DROPS_FOSCA") == "polida"
		cfg["fosca"] = 0.0 if cfg["polido"] else float(OS.get_environment("DROPS_FOSCA"))
	if OS.has_environment("DROPS_COR2"):
		cfg["cor2"] = OS.get_environment("DROPS_COR2")
	if OS.has_environment("DROPS_SEM_PECAS"):   # (19/12) ex.: PCA = sem o capô (ver o motor)
		cfg["sem_pecas"] = Array(OS.get_environment("DROPS_SEM_PECAS").split(","))
	visual = CarroVisual.new()
	add_child(visual)
	visual.montar(dados, cfg, true)
	visual.atualizar(cfg)
	for id in cfg.get("sem_pecas", []):
		if visual.pecas.has(str(id)):
			(visual.pecas[str(id)] as Node3D).visible = false
	# (19/12) reforma: carro acabado (amassados, tinta velha), contorno do martelinho e uma faixa lixada
	if OS.has_environment("DROPS_SUCATA"):
		var s := visual.gerar_sucata()
		visual.c["amassados"] = s["amassados"]
		visual.c["desgaste"] = s["desgaste"]
		visual._aplicar_cores_pecas()
		print("sucata: ", s["amassados"].size(), " amassados")
	if OS.has_environment("DROPS_DENTES"):
		visual.mostrar_dentes(true)
	if OS.has_environment("DROPS_LIXA"):
		# lixa uma faixa na lateral esquerda (porta da frente) como se tivesse passado a lixadeira
		var lx := visual.camada_lixa()
		var cx := visual.caixa_lataria()
		for mm in visual.malhas_pintadas():
			var t: Transform3D = visual.repouso(mm)
			for sfc in mm.mesh.get_surface_count():
				var vs: PackedVector3Array = mm.mesh.surface_get_arrays(sfc)[Mesh.ARRAY_VERTEX]
				for i in range(0, vs.size(), 3):
					var p := t * vs[i]
					if p.x < cx.get_center().x - cx.size.x * 0.4 and absf(p.z - cx.get_center().z - 0.4) < 0.55 and p.y > cx.position.y + cx.size.y * 0.25:
						lx.pintar(p, Color.WHITE, 1.2, 0.09)
		lx.enviar()
		visual._usar_reforma()
	if OS.has_environment("DROPS_ESPUMA"):     # (23/12) carro na espuma da WAP; valor = até que fração do comprimento
		for mm in Espuma.malhas(visual, []):
			var b := StaticBody3D.new()
			b.collision_layer = 1 << 19
			var cs := CollisionShape3D.new()
			cs.shape = mm.mesh.create_trimesh_shape()
			(cs.shape as ConcavePolygonShape3D).backface_collision = true
			b.add_child(cs)
			mm.add_child(b)
		(func():
			await get_tree().physics_frame
			await get_tree().physics_frame
			var es := visual.espuma_no_carro(1 << 19)
			var ca := visual.caixa_lataria()
			for i in es.pos.size():
				var k := (ca.end.z - es.pos[i].z) / ca.size.z
				es.por(i, clampf((float(OS.get_environment("DROPS_ESPUMA")) - k) * 14.0, 0.0, 1.0))
			print("espuma: ", es.pos.size(), " pontos")).call_deferred()
	_cfg = cfg
	if OS.has_environment("DROPS_SEM_VIDRO"):   # esconde os vidros (pra ver o que tem atrás)
		for mi in visual.find_children("*", "MeshInstance3D", true, false):
			var mm := mi as MeshInstance3D
			for si in mm.mesh.get_surface_count():
				var mt := mm.mesh.surface_get_material(si)
				if mt and mt.resource_name.begins_with(OS.get_environment("DROPS_SEM_VIDRO") if OS.get_environment("DROPS_SEM_VIDRO") != "1" else "GLASS"):
					mm.visible = false
	if OS.has_environment("DROPS_SEM_PORTAS"):   # tira as portas (como na oficina)
		for id in ["PFL", "PFR", "PRL", "PRR"]:
			visual.mostrar_peca(id, false)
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


var _spray_pronto := not OS.has_environment("DROPS_SPRAY")
var _spray_rodando := false
func _process(_dt: float) -> void:
	if not _spray_pronto:
		if not _spray_rodando:
			_spray_rodando = true
			_spray()
		return
	_f += 1
	var k := int(_f / 12)
	if _f % 12 == 1 and k < _vistas.size():
		if OS.has_environment("DROPS_TODAS_RODAS"):   # cada vista é uma roda (nome da vista = id da roda)
			_cfg["roda"] = _vistas[k][0]
			visual.atualizar(_cfg)
		cam.global_position = _vistas[k][1]
		cam.look_at(_vistas[k][2], Vector3.UP)
	if _f % 12 == 11 and k < _vistas.size():
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % _vistas[k][0])
		if OS.has_environment("DROPS_RAIOS"):   # "x,y;x,y": que malha/superfície aparece nesse pixel
			_raios()
	if k >= _vistas.size() and not _raios_rodando:
		get_tree().quit()


var _corpos_raio := {}
var _raios_rodando := false
func _raios() -> void:
	_raios_rodando = true
	if _corpos_raio.is_empty():
		for mi in visual.find_children("*", "MeshInstance3D", true, false):
			var mm := mi as MeshInstance3D
			if mm.mesh == null or not mm.is_visible_in_tree():
				continue
			var b := StaticBody3D.new()
			b.collision_layer = 1 << 20
			var cs := CollisionShape3D.new()
			var sh := mm.mesh.create_trimesh_shape()
			if sh == null:
				continue
			sh.backface_collision = true
			cs.shape = sh
			b.add_child(cs)
			mm.add_child(b)
			_corpos_raio[b] = mm
			print("corpo ", mm.name, " ", Time.get_ticks_msec())
		print("corpos prontos ", _corpos_raio.size())
		await get_tree().physics_frame
		await get_tree().physics_frame
	var esp := get_world_3d().direct_space_state
	for par in OS.get_environment("DROPS_RAIOS").split(";"):
		var xy := par.split_floats(",")
		var de := cam.project_ray_origin(Vector2(xy[0], xy[1]))
		var q := PhysicsRayQueryParameters3D.create(de, de + cam.project_ray_normal(Vector2(xy[0], xy[1])) * 20.0, 1 << 20)
		var h := esp.intersect_ray(q)
		if h.is_empty():
			print("raio ", par, ": nada")
			continue
		if OS.has_environment("DROPS_RAIO_TODOS"):
			var ex := []
			var hh := h
			while not hh.is_empty() and ex.size() < 8:
				var mmx: MeshInstance3D = _corpos_raio.get(hh["collider"])
				var sm0 := mmx.mesh.surface_get_material(0)
				print("   ", par, " -> ", mmx.name, " ", sm0.resource_name if sm0 else "-", " sup0 de ", mmx.mesh.get_surface_count(), " dist ", snappedf(de.distance_to(hh["position"]), 0.001), " pos ", (hh["position"] as Vector3).snapped(Vector3.ONE * 0.01), " n ", (hh["normal"] as Vector3).snapped(Vector3.ONE * 0.01))
				ex.append(hh["rid"])
				q.exclude = ex
				hh = esp.intersect_ray(q)
			q.exclude = []
		var mm: MeshInstance3D = _corpos_raio.get(h["collider"])
		var fi: int = h["face_index"]
		var s := 0
		var acum := 0
		for i in mm.mesh.get_surface_count():
			var n: int = mm.mesh.surface_get_array_index_len(i)
			n = (n if n > 0 else mm.mesh.surface_get_array_len(i)) / 3
			if fi < acum + n:
				s = i
				break
			acum += n
		var mat := mm.mesh.surface_get_material(s)
		print("raio ", par, ": ", mm.get_path().get_concatenated_names().right(60), " sup ", s, " mat ", mat.resource_name if mat else "-", " face ", fi - acum, " pos ", h["position"], " normal ", h["normal"])
	_raios_rodando = false


## (teste) pinta a lateral esquerda com a mesma rajada da pistola: passadas na horizontal, uma em cima da outra
func _spray() -> void:
	var camada := visual.camada_tinta()
	for mm in visual.malhas_pintadas():
		var b := StaticBody3D.new()
		b.collision_layer = PinturaMao.COLISAO
		b.collision_mask = 0
		b.set_meta("malha", mm)
		var cs := CollisionShape3D.new()
		var sh := mm.mesh.create_trimesh_shape()
		sh.backface_collision = true
		cs.shape = sh
		b.add_child(cs)
		mm.add_child(b)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var dados: Dictionary = Dados.carro()
	var W := float(dados["W"])
	var aF := float(dados["axF"])
	var aR := float(dados["axR"])
	var cor := Color(OS.get_environment("DROPS_SPRAY_COR") if OS.has_environment("DROPS_SPRAY_COR") else "#1f4fd1")
	var demaos := int(OS.get_environment("DROPS_SPRAY_DEMAOS")) if OS.has_environment("DROPS_SPRAY_DEMAOS") else 2
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var esp := get_world_3d().direct_space_state
	var eixos := [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)]
	var dt := 1.0 / 60.0
	for d in demaos:
		for y in [1.0, 0.82, 0.64, 0.46]:
			var z := aR - 0.5
			while z < aF + 0.5:
				var ponta := Vector3(-W / 2.0 - 0.26, y + rng.randf_range(-0.015, 0.015), z)
				PinturaMao.borrifar(esp, visual, camada, ponta, eixos, dt, cor, rng)
				z += 0.55 * dt
	camada.enviar()
	print("spray pronto")
	_spray_pronto = true
