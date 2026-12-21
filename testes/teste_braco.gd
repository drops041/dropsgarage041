extends Node3D
## (20/12) foto da primeira pessoa pintando: pistola + mão de luva + manga, com o gatilho solto e apertado,
## e a escadinha vista de fora. DROPS_FOTO=/tmp/b_%s.png
func _ready() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var ceu := Sky.new()
	var pan := PanoramaSkyMaterial.new()
	pan.panorama = load("res://imagens/hdri/oficina.hdr")
	ceu.sky_material = pan
	env.background_mode = Environment.BG_SKY
	env.sky = ceu
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sol)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(20, 20)
	chao.mesh = pm
	add_child(chao)
	var cam := Camera3D.new()
	cam.fov = 75
	add_child(cam)
	cam.position = Vector3(0, 1.62, 0)
	cam.look_at(Vector3(0, 1.1, -2.0))
	var arma := Node3D.new()
	cam.add_child(arma)
	arma.position = Vector3(0.21, -0.2, -0.52)
	var f := Ferramenta.criar("pistola", Color("#b5121b"), false)
	arma.add_child(f)
	var ph := f.find_child("pistola_hvlp", true, false)
	var r := BracoPintor.mao(ph.find_child("punho", true, false))
	var manga := BracoPintor.antebraco()
	manga.top_level = true
	arma.add_child(manga)
	# mira num ponto à frente (igual o pintura_mao: +Y da pistola pro alvo, +Z pra cima)
	var alvo := Vector3(0, 1.0, -1.6)
	await get_tree().process_frame
	var y := (alvo - arma.global_position).normalized()
	var x := y.cross(cam.global_basis.y).normalized()
	arma.global_basis = Basis(x, y, x.cross(y)).orthonormalized().scaled(Vector3.ONE * 0.75)
	for k in ["solto", "apertado"]:
		var a := 0.0 if k == "solto" else 1.0
		(ph.find_child("gatilho", true, false) as Node3D).rotation.x = -0.24 * a
		(r[0] as Node3D).rotation.x = -0.24 * a
		var w: Vector3 = (r[1] as Node3D).global_position
		var s := cam.to_global(Vector3(0.36, -0.52, 0.14))
		var yy := (w - s).normalized()
		var xx := yy.cross(cam.global_basis.y).normalized()
		manga.global_transform = Transform3D(Basis(xx, yy, xx.cross(yy)).orthonormalized().scaled(Vector3.ONE * 0.75), w)
		await get_tree().create_timer(1.0).timeout
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % k)
	# mão de perto (de lado)
	var cam2 := Camera3D.new()
	cam2.fov = 30
	add_child(cam2)
	cam2.global_position = arma.global_position + cam.global_basis.x * 0.35 + cam.global_basis.y * 0.05
	cam2.look_at(arma.global_position + cam.global_basis.y * -0.03)
	cam2.current = true
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % "lado")
	cam2.global_position = arma.global_position - cam.global_basis.x * 0.35 + cam.global_basis.y * 0.05
	cam2.look_at(arma.global_position + cam.global_basis.y * -0.03)
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % "dentro")
	# escadinha
	var esc := BracoPintor.plataforma()
	esc.position = Vector3(3, 0, -3)
	add_child(esc)
	cam2.global_position = Vector3(4.2, 1.2, -1.8)
	cam2.look_at(Vector3(3, 0.25, -3))
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % "escada")
	get_tree().quit()
