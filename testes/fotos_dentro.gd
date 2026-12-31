extends Node3D
## (30/12) o que se vê dirigindo em primeira pessoa, em cada carro. DROPS_FOTO=/pasta/%s.png DROPS_SO=id,id
func _ready() -> void:
	get_window().size = Vector2i(1360, 768) if OS.has_environment("DROPS_GRANDE") else Vector2i(680, 384)
	var env := WorldEnvironment.new(); var e := Environment.new(); env.environment = e; add_child(env)
	var pano := PanoramaSkyMaterial.new(); pano.panorama = load("res://imagens/hdri/estacionamento.hdr")
	var ceu := Sky.new(); ceu.sky_material = pano
	e.sky = ceu; e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.ambient_light_energy = 1.4
	var chao := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(200, 200); chao.mesh = pm
	var mc := StandardMaterial3D.new(); mc.albedo_color = Color(0.3, 0.3, 0.32); chao.material_override = mc; add_child(chao)
	var cam := Camera3D.new(); add_child(cam); cam.near = 0.03; cam.fov = 74.0; cam.make_current()
	var so := OS.get_environment("DROPS_SO")
	var CD = load("res://scripts/camera_dentro.gd")
	await get_tree().create_timer(2.5).timeout
	for d in Dados.carros:
		if so != "" and not (str(d["id"]) in so.split(",")):
			continue
		var cv := CarroVisual.new(); add_child(cv)
		var cfg: Dictionary = (d["padrao"] as Dictionary).duplicate(true)
		cfg["neon"] = "off"; cfg["amassados"] = []; cfg["desgaste"] = {}
		cv.montar(d, cfg, true)
		if cv.painel:
			cv.painel.ligar(true); cv.painel.ponteiros(3200, 64)
		var mt: Motorista = load("res://scripts/motorista.gd").montar_foto(cv)
		for i in 20: await get_tree().process_frame
		var vd: Array = CD.tirar_vidros(cv)
		if str(d["id"]) in CD.VOLANTE_DIREITO: mt._p.visible = false
		for sk: Skeleton3D in mt._p.modelo.find_children("*", "Skeleton3D", true, false):
			for i in sk.get_bone_count():
				if sk.get_bone_name(i).to_lower().trim_prefix("mixamorig_").trim_prefix("mixamorig:") == "head":
					sk.set_bone_pose_scale(i, Vector3.ONE * 0.001)
		var corpo: Transform3D = cv.corpo.global_transform.orthonormalized()
		cam.global_transform = Transform3D(corpo.basis * (Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.12)), corpo * CD.olhos(mt._s, str(d["id"])))
		for i in 2: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % str(d["id"]))
		print("dentro ", d["id"], " vidros ", vd.size())
		cv.free()
	get_tree().quit()
