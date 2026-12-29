extends Node3D
## (29/12) carro cortado (vista reta) pra achar banco e volante e conferir o motorista sentado.
## DROPS_FOTO=/pasta/%s.png DROPS_SO=id,id DROPS_VISTAS=c,l (c = de cima, cortado embaixo do teto; l = do lado do motorista, sem a porta)
## escala: 3,2 m na largura da foto (1280); de cima centro em x=0,z=meio dos eixos; do lado centro em y=0,75, z=meio
func _ready() -> void:
	var env := WorldEnvironment.new(); var e := Environment.new(); env.environment = e; add_child(env)
	var pano := PanoramaSkyMaterial.new(); pano.panorama = load("res://imagens/hdri/estacionamento.hdr")
	var ceu := Sky.new(); ceu.sky_material = pano
	e.sky = ceu; e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.35, 0.4, 0.46)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.ambient_light_energy = 2.2
	var cam := Camera3D.new(); add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.keep_aspect = Camera3D.KEEP_WIDTH; cam.size = 3.2; cam.far = 20.0
	var so := OS.get_environment("DROPS_SO")
	var vistas := OS.get_environment("DROPS_VISTAS").split(",") if OS.has_environment("DROPS_VISTAS") else PackedStringArray(["c", "l"])
	await get_tree().create_timer(2.5).timeout
	for d in Dados.carros:
		if so != "" and not (str(d["id"]) in so.split(",")):
			continue
		var cv := CarroVisual.new(); cv.enfeite = true; add_child(cv)
		var cfg: Dictionary = (d["padrao"] as Dictionary).duplicate(true)
		cfg["neon"] = "off"
		cv.montar(d, cfg, false)
		var y0 := cv.corpo.position.y
		var meio := (float(d["axF"]) + float(d["axR"])) / 2.0
		if OS.has_environment("DROPS_MOTORISTA"):
			load("res://scripts/motorista.gd").montar_foto(cv)
			await get_tree().create_timer(0.7).timeout
		var W := float(d["W"])
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 3.2
		for v in vistas:
			if v == "c":
				cam.position = Vector3(0, y0 + 4.0, meio)
				cam.rotation = Vector3(-PI / 2, PI, 0)      # frente do carro pra cima da foto
				cam.near = 4.0 - (cv.teto_em(meio) - 0.16)
			elif v in ["a", "b"]:      # de fora: 3/4 da frente e de lado, em perspectiva
				cam.projection = Camera3D.PROJECTION_PERSPECTIVE; cam.fov = 32.0; cam.near = 0.1
				var foco := Vector3(0.1, y0 + 0.95, meio + 0.1)
				cam.position = foco + (Vector3(2.6, 0.55, 3.4) if v == "a" else Vector3(3.9, 0.35, 0.6))
				cam.look_at(foco)
			else:
				cam.position = Vector3(5.0, y0 + 0.75, meio)
				cam.look_at(Vector3(0, y0 + 0.75, meio))
				cam.near = 5.0 - W * 0.275
			for i in 4: await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % (str(d["id"]) + "_" + v))
		cv.free()
	get_tree().quit()
