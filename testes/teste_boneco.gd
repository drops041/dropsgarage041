extends Node3D
## teste: fotos do protagonista vestido (DROPS_FOTO=/caminho_%s.png, DROPS_ROUPA="cima,cor_cima,baixo,cor_baixo")
func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.42, 0.44, 0.47)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.75, 0.78)
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.ssao_enabled = true
	env.environment = e
	add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-45, 35, 0)
	sol.light_energy = 1.6
	sol.shadow_enabled = true
	add_child(sol)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(8, 8)
	chao.mesh = pm
	add_child(chao)
	var f := Pessoa.ficha("protagonista")
	var b := Pessoa.criar(str(f["arq"]), float(f["altura"]))
	add_child(b)
	var r := (OS.get_environment("DROPS_ROUPA") if OS.has_environment("DROPS_ROUPA") else "camiseta,#5b3b8c,bermuda,#5b3b8c").split(",")
	Pessoa.vestir(b, {"cima": r[0], "cor_cima": r[1], "baixo": r[2], "cor_baixo": r[3]})
	var ap := b.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap:
		for n in ["drops/Idle", "drops/parado", "Idle"]:
			if ap.has_animation(n):
				ap.play(n)
				break
	var cam := Camera3D.new()
	cam.fov = 35
	add_child(cam)
	var vistas := {"frente": [Vector3(0.2, 1.2, 3.4), Vector3(0, 1.0, 0)], "lado": [Vector3(2.6, 1.4, 2.0), Vector3(0, 1.05, 0)], "perto": [Vector3(0.9, 1.45, 1.4), Vector3(0, 1.25, 0)]}
	for k in vistas:
		cam.position = vistas[k][0]
		cam.look_at(vistas[k][1])
		for i in 12:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % k)
	get_tree().quit()
