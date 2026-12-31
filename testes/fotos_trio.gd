extends Node3D
## (30/12) trio goiano em cada carro, com tudo aberto. DROPS_FOTO=/tmp/%s.png  DROPS_SO=id,id  (vazio = todos)  DROPS_TABUA=azul,mdf (cor das tábuas)
func _ready() -> void:
	var we := WorldEnvironment.new(); var e := Environment.new(); we.environment = e; add_child(we)
	var pano := PanoramaSkyMaterial.new(); pano.panorama = load("res://imagens/hdri/estacionamento.hdr"); pano.energy_multiplier = 0.8
	var ceu := Sky.new(); ceu.sky_material = pano
	e.sky = ceu; e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.10, 0.10, 0.12)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.ambient_light_energy = 1.3
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.glow_enabled = true; e.glow_intensity = 0.4
	var chao := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(60, 60); chao.mesh = pm
	var mc := StandardMaterial3D.new(); mc.albedo_color = Color(0.10, 0.10, 0.11); mc.roughness = 0.6; chao.material_override = mc; add_child(chao)
	var sol := DirectionalLight3D.new(); sol.rotation_degrees = Vector3(-48, 212, 0); sol.light_energy = 1.1; sol.shadow_enabled = true; add_child(sol)
	var cam := Camera3D.new(); cam.near = 0.05; cam.fov = 40.0; add_child(cam); cam.make_current()
	var so := OS.get_environment("DROPS_SO")
	await get_tree().create_timer(2.5).timeout
	for d in Dados.carros:
		if so != "" and not (str(d["id"]) in so.split(",")): continue
		var c: Dictionary = (d["padrao"] as Dictionary).duplicate(true)
		c["som"] = OS.get_environment("DROPS_SOM") if OS.has_environment("DROPS_SOM") else "trio"; c["amassados"] = []; c["desgaste"] = {}; c["neon"] = "off"
		var v := CarroVisual.new(); add_child(v); v.montar(d, c, true)
		var t0 := Time.get_ticks_usec()
		v.atualizar(c)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		var cores := OS.get_environment("DROPS_TABUA").split(",", false)
		for cor in cores:                       # troca só a cor, como no menu
			c["som_tabua"] = cor
			c["neon"] = {"azul": "azul", "verde": "verde", "rosa": "rosa"}.get(cor, "off")
			v.atualizar(c)
			for k in v.partes: if k != "frente": v.partes[k]["quer"] = 1.0
			for q in 50: await get_tree().process_frame
			v.bater(0.6)
			var a1: float = float(d["axR"])
			cam.global_position = Vector3(0.9, 1.75, a1 - 2.9); cam.look_at(Vector3(0, 0.75, a1 + 0.2))
			for q in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % ("%s_%s" % [d["id"], cor]))
		for k in v.partes: if k != "frente": v.partes[k]["quer"] = 1.0
		for q in 50: await get_tree().process_frame
		v.bater(0.6)
		var a: float = float(d["axR"])
		for k: Array in [["a", Vector3(-3.3, 2.0, a - 3.3), Vector3(0, 0.75, a + 0.9)], ["b", Vector3(0.9, 1.75, a - 2.9), Vector3(0, 0.75, a + 0.2)], ["c", Vector3(0.15, 1.72, a - 1.75), Vector3(0, 0.80, a - 0.25)]]:
			cam.global_position = k[1]; cam.look_at(k[2])
			for q in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % (str(d["id"]) + "_" + k[0]))
		print("trio ", d["id"], " subs ", v._trio.get("subs", []).size(), " montar ", snappedf(ms, 0.1), " ms")
		v.free()
	get_tree().quit()
