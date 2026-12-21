extends Node3D
## (20/12) primeira pessoa com o BRAÇO DO BONECO (avatar) segurando a pistola via IK. DROPS_FOTO=/tmp/ik_%s.png
func _ready() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.57, 0.6)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.6, 0.62)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 30, 0)
	sol.shadow_enabled = true
	add_child(sol)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(20, 20)
	chao.mesh = pm
	add_child(chao)
	var parede := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(4, 1.2, 1.8)
	parede.mesh = bx
	parede.position = Vector3(0, 0.6, -1.8)
	add_child(parede)
	var arq := OS.get_environment("DROPS_PERS") if OS.has_environment("DROPS_PERS") else "res://modelos/personagens/avaturn/drops.glb"
	var mod := Pessoa.criar(arq, 1.78)
	add_child(mod)
	mod.rotation.y = PI   # olhando pra −Z
	var ap := mod.find_child("AnimationPlayer", true, false) as AnimationPlayer
	ap.play("drops/Mira_Idle")
	var cam := Camera3D.new()
	cam.fov = 75
	cam.near = 0.03
	add_child(cam)
	cam.position = Vector3(0, 1.62, -0.1)
	var pitch := float(OS.get_environment("DROPS_PITCH")) if OS.has_environment("DROPS_PITCH") else -0.35
	cam.rotation = Vector3(pitch, 0, 0)
	cam.current = true
	var arma := Node3D.new()
	cam.add_child(arma)
	arma.position = Vector3(0.2, -0.2, -0.46)
	var f := Ferramenta.criar("pistola", Color("#b5121b"), false)
	arma.add_child(f)
	var punho := f.find_child("punho", true, false) as Node3D
	var alvo := Node3D.new()
	punho.add_child(alvo)
	alvo.position = Vector3(float(OS.get_environment("DROPS_AX")) if OS.has_environment("DROPS_AX") else -0.02, -0.045, -0.035)
	var polo := Node3D.new()
	cam.add_child(polo)
	polo.position = Vector3(0.6, -0.8, 0.1)
	var esq := Node3D.new()
	cam.add_child(esq)
	esq.position = Vector3(-0.3, -0.95, 0.12)
	var polo_e := Node3D.new()
	cam.add_child(polo_e)
	polo_e.position = Vector3(-0.6, -0.5, 0.4)
	var nos := BracoIK.montar(mod, alvo, polo, esq, polo_e)
	print("ik: ", nos.size())
	if OS.has_environment("DROPS_CABECA"):
		(nos[1] as BracoIK).esconder_cabeca = false
		cam.position = Vector3(0, float(OS.get_environment("DROPS_CABECA")), -0.17)
		for mi in mod.find_children("*hair*", "GeometryInstance3D", true, false):
			(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var ponto := cam.global_position + (-cam.global_basis.z) * 1.6
	await get_tree().process_frame
	var y := (ponto - arma.global_position).normalized()
	var x := y.cross(cam.global_basis.y).normalized()
	arma.global_basis = Basis(x, y, x.cross(y)).orthonormalized().scaled(Vector3.ONE * 0.75)
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % "fp")
	# de fora (terceira pessoa, de lado e de frente)
	var c2 := Camera3D.new()
	add_child(c2)
	c2.position = Vector3(1.6, 1.5, -1.2)
	c2.look_at(Vector3(0, 1.35, -0.3))
	c2.current = true
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % "lado")
	c2.position = Vector3(0.3, 1.5, -2.0)
	c2.look_at(Vector3(0, 1.35, -0.3))
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % "frente")
	get_tree().quit()
