extends Node3D
## (29/12) filma o dono saindo e entrando no carro, quadro a quadro (rodar com --fixed-fps 30).
## DROPS_FOTO=/pasta/%s_%s_%02d.png DROPS_SO=id DROPS_PAREDE=e (parede do lado do motorista) DROPS_CAMFIXA=1 (câmera parada, de frente pra porta)
func _ready() -> void:
	var env := WorldEnvironment.new(); var e := Environment.new(); env.environment = e; add_child(env)
	var pano := PanoramaSkyMaterial.new(); pano.panorama = load("res://imagens/hdri/estacionamento.hdr")
	var ceu := Sky.new(); ceu.sky_material = pano
	e.sky = ceu; e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.55, 0.6, 0.66)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.ambient_light_energy = 1.6
	var luz := DirectionalLight3D.new(); luz.rotation = Vector3(-0.9, 2.2, 0); luz.shadow_enabled = true; add_child(luz)
	var chao := StaticBody3D.new(); var cc := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(60, 1, 60); cc.shape = bx; cc.position.y = -0.5; chao.add_child(cc)
	var mi := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(60, 60); mi.mesh = pm; var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.42, 0.42, 0.44); mi.material_override = mt; chao.add_child(mi); add_child(chao)
	if OS.has_environment("DROPS_PAREDE"):
		var pr := StaticBody3D.new(); var c2 := CollisionShape3D.new(); var b2 := BoxShape3D.new(); b2.size = Vector3(0.2, 3, 12); c2.shape = b2; pr.add_child(c2)
		pr.position = Vector3(1.25 if OS.get_environment("DROPS_PAREDE") == "e" else -1.25, 1.5, 0); add_child(pr)
	var cam := Camera3D.new(); add_child(cam); cam.fov = 55
	await get_tree().create_timer(0.5).timeout
	for id in OS.get_environment("DROPS_SO").split(","):
		var d: Dictionary = Dados.carros[Dados.indice_de(id)]
		var cv := CarroVisual.new(); cv.enfeite = true; add_child(cv)
		var cfg: Dictionary = (d["padrao"] as Dictionary).duplicate(true)
		cfg["neon"] = "off"
		cv.montar(d, cfg, true)
		var mot := Motorista.montar_foto(cv)
		var f: Node3D = mot.m
		f.cam = cam if not OS.has_environment("DROPS_CAMFIXA") else null
		var W := float(d["W"])
		f.cam_pos = Vector3(0, 2.5, -7)
		cam.position = f.cam_pos; cam.look_at(Vector3(0, 0.9, 0))
		if f.cam == null:
			f.cam = cam
			f.set_process(false)
			cam.position = Vector3(W / 2.0 + 3.0, 1.35, -1.9); cam.look_at(Vector3(W / 2.0 + 0.1, 0.8, 0.15))
		for i in 20: await _q(mot, f)
		f.pe = true
		for modo in ["sai", "entra"]:
			var fim := [false]
			var ok := mot.sair(func(): fim[0] = true) if modo == "sai" else mot.entrar(func(): fim[0] = true)
			print("po ", id, " ", modo, " ", ok, " lado ", mot.lado, " abre ", mot._g.get("abre"), " tras ", mot._g.get("tras"), " porta ", not (mot._g.get("porta", {}) as Dictionary).is_empty())
			if not ok: break
			var n := 0
			while not fim[0] and n < 200:
				if n % 5 == 0:
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % [id, modo, n / 5])
				n += 1
				await _q(mot, f)
			print("po    ", n / 30.0, " s, eu em ", mot._p.global_position.snapped(Vector3.ONE * 0.01), " fase '", mot.fase, "'")
			for i in 6: await _q(mot, f)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % [id, modo, n / 5 + 1])
		cv.free()
	get_tree().quit()


func _q(mot: Motorista, f: Node3D) -> void:
	await get_tree().process_frame
	if not f.is_processing():
		mot.quadro(1.0 / 30.0)
