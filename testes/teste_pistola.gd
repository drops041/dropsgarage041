extends Node3D
## (19/12) foto da pistola HVLP (scripts/pistola_hvlp.gd) de vários lados. DROPS_FOTO=/tmp/p_%s.png
func _ready() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var ceu := Sky.new()
	var pan := PanoramaSkyMaterial.new()
	pan.panorama = load("res://imagens/hdri/oficina.hdr")
	ceu.sky_material = pan
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.18, 0.18, 0.2)
	env.sky = ceu
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sol)
	var g := Node3D.new()
	add_child(g)
	g.add_child(PistolaHVLP.criar(Color("#1aa86a")))
	g.scale = Vector3.ONE * 10.0
	g.rotation.x = -PI / 2.0   # +Z da pistola (caneca) vira +Y (pra cima); bico (+Y) vira -Z
	var cam := Camera3D.new()
	cam.fov = 40
	add_child(cam)
	var vistas := {"lado": Vector3(4.6, 0.5, -0.6), "tras34": Vector3(2.6, 1.4, 3.0), "frente34": Vector3(-2.4, 1.2, -3.6)}
	for k in vistas:
		cam.position = vistas[k]
		cam.look_at(Vector3(0, 0.45, -0.6))
		await get_tree().create_timer(1.5).timeout
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % k)
	get_tree().quit()
