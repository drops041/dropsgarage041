extends Node3D
## (29/12) frente e traseira de cada carro em vista reta (sem perspectiva), pra marcar onde fica cada lâmpada.
## DROPS_FOTO=/pasta/%s.png  DROPS_SO=id,id (opcional)  escala: 2,4 m de largura por foto; centro da foto em y=0,75 do corpo
func _ready() -> void:
	var env := WorldEnvironment.new(); var e := Environment.new(); env.environment = e; add_child(env)
	var pano := PanoramaSkyMaterial.new(); pano.panorama = load("res://imagens/hdri/estacionamento.hdr")
	var ceu := Sky.new(); ceu.sky_material = pano
	e.sky = ceu; e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.35, 0.4, 0.46)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.ambient_light_energy = 1.3
	var cam := Camera3D.new(); add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 2.4 * 9.0 / 16.0; cam.near = 0.1; cam.far = 20.0
	if OS.has_environment("DROPS_NOITE"):
		e.ambient_light_energy = 0.35; e.glow_enabled = true; e.glow_bloom = 0.08; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.background_color = Color(0.05, 0.06, 0.08)
	var so := OS.get_environment("DROPS_SO")
	await get_tree().create_timer(2.5).timeout
	for d in Dados.carros:
		if so != "" and not (str(d["id"]) in so.split(",")):
			continue
		var cv := CarroVisual.new(); cv.enfeite = not OS.has_environment("DROPS_LUZ"); add_child(cv)
		var cfg: Dictionary = (d["padrao"] as Dictionary).duplicate(true)
		cfg["neon"] = "off"
		cv.montar(d, cfg, false)
		if OS.has_environment("DROPS_LUZ"):
			cv.luzes.fixo(OS.get_environment("DROPS_LUZ"))
		var s := signf(float(d["axF"]) - float(d["axR"]))
		for k in [["f", 1.0], ["t", -1.0]]:
			var z: float = s * k[1]
			cam.position = Vector3(0, cv.corpo.position.y + 0.75, z * 6.0)
			cam.look_at(Vector3(0, cv.corpo.position.y + 0.75, 0))
			for i in 4: await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % (str(d["id"]) + "_" + k[0]))
		cv.free()
	get_tree().quit()
