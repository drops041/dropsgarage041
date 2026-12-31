extends Node3D
## (30/12) filme do trio goiano batendo com a música do jogo. Rodar com: --write-movie /tmp/x.avi --fixed-fps 30  DROPS_SO=saveirog5  DROPS_SEG=9
## DROPS_FOTO=/tmp/%s.png: só fotos em alguns momentos, sem gravar
func _ready() -> void:
	var env := WorldEnvironment.new(); var e := Environment.new(); env.environment = e; add_child(env)
	var pano := PanoramaSkyMaterial.new(); pano.panorama = load("res://imagens/hdri/estacionamento.hdr"); pano.energy_multiplier = 0.55
	var ceu := Sky.new(); ceu.sky_material = pano
	e.sky = ceu; e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.ambient_light_energy = 1.2
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.glow_enabled = true; e.glow_intensity = 0.5
	var chao := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(60, 60); chao.mesh = pm
	var mc := StandardMaterial3D.new(); mc.albedo_color = Color(0.05, 0.05, 0.055); mc.roughness = 0.35; chao.material_override = mc; add_child(chao)
	var sp := SpotLight3D.new(); sp.position = Vector3(2.4, 4.4, -5.2); sp.spot_range = 12.0; sp.spot_angle = 44.0; sp.light_energy = 9.0; sp.shadow_enabled = true; add_child(sp)
	var cam := Camera3D.new(); cam.near = 0.05; cam.fov = 38.0; add_child(cam); cam.make_current()
	var id := OS.get_environment("DROPS_SO")
	Dados.idx = Dados.indice_de(id)
	var d: Dictionary = Dados.carro()
	var c: Dictionary = (d["padrao"] as Dictionary).duplicate(true)
	c["som"] = "trio"; c["amassados"] = []; c["desgaste"] = {}; c["neon"] = OS.get_environment("DROPS_NEON") if OS.has_environment("DROPS_NEON") else "off"
	c["rebaixo"] = 8.0; c["rebaixo_tras"] = 8.0
	var v := CarroVisual.new(); add_child(v)
	v.montar(d, c, true); v.atualizar(c)
	for k in v.partes:
		if k != "frente": v.partes[k]["quer"] = 1.0
	for q in 40: await get_tree().process_frame
	var o := Vector3(0, 0.95 + v.corpo.position.y, float(d["axR"]) - 0.35)
	sp.look_at(o)
	if OS.has_environment("DROPS_FAIXA"): Dados.faixa = int(OS.get_environment("DROPS_FAIXA")); Dados._carregar_faixa()
	Dados.volume_musica = 0.9; Dados.aplicar_volume(); Dados.timbre_do_som("trio")
	Dados.musica.play(float(OS.get_environment("DROPS_INI")) if OS.has_environment("DROPS_INI") else 30.0)
	var seg := float(OS.get_environment("DROPS_SEG")) if OS.has_environment("DROPS_SEG") else 9.0
	var n := int(seg * 30.0)
	var de := [Vector3(0.40, 0.62, -1.10), Vector3(-0.70, 0.36, -1.65), Vector3(-2.9, 1.45, -3.9)]
	var fotos := OS.has_environment("DROPS_FOTO")
	var maxg := 0.0
	# gravando em modo filme o jogo não ouve a música (o relógio anda devagar): a batida vem pronta num arquivo {"g": [...]}
	var bat: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("DROPS_BAT"))) if OS.has_environment("DROPS_BAT") else {}
	for i in n:
		if fotos and not (i in [0, n / 2, n - 1]): continue
		var t := float(i) / n
		var p: Vector3 = de[0].lerp(de[1], smoothstep(0.0, 1.0, t / 0.62)) if t < 0.62 else de[1].lerp(de[2], smoothstep(0.0, 1.0, (t - 0.62) / 0.3))
		cam.global_position = o + p
		cam.look_at(o + Vector3(0, -0.10, 0).lerp(Vector3(0, -0.1, 0.9), smoothstep(0.0, 1.0, (t - 0.62) / 0.3)))
		if fotos: Dados.grave = 1.0
		elif bat.has("g"): Dados.grave = bat["g"][mini(i, bat["g"].size() - 1)]
		v.pulsar()
		maxg = maxf(maxg, Dados.grave)
		await get_tree().process_frame
		if fotos:
			for k in 6: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % ("trio_%d" % i))
	print("grave maximo ", maxg)
	get_tree().quit()
