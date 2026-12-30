extends "res://testes/teste_braco_ik.gd"
## (22/12) martelinho, lixadeira e pistola na mão do boneco, em primeira pessoa. DROPS_FOTO=/tmp/f_%s.png
func _ready() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.57, 0.6)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.6, 0.62)
	we.environment = env
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sol)
	var mod := Pessoa.criar("res://modelos/personagens/avaturn/drops.glb", 1.78)
	add_child(mod)
	mod.rotation.y = PI
	(mod.find_child("AnimationPlayer", true, false) as AnimationPlayer).play("drops/Mira_Idle")
	var cam := Camera3D.new()
	cam.fov = 75
	cam.near = 0.03
	add_child(cam)
	cam.position = Vector3(0, 1.62, -0.1)
	cam.rotation.x = -0.45
	cam.current = true
	var c2 := Camera3D.new()
	c2.fov = 28
	add_child(c2)
	for qual in (OS.get_environment("DROPS_QUAIS").split(",") if OS.has_environment("DROPS_QUAIS") else PackedStringArray(["martelo", "bate", "lixa", "politriz"])):
		var arma := Node3D.new()
		cam.add_child(arma)
		arma.position = PinturaMao.PISTOLA_TELA + Vector3(0, 0.03, 0.04)
		var f: Node3D = Ferramenta.politriz_tela() if qual == "politriz" else (Ferramenta.lixadeira_tela() if qual == "lixa" else Ferramenta.martelo())
		arma.add_child(f)
		var alvo := Node3D.new()
		f.add_child(alvo)
		alvo.transform = PinturaMao.PEGADA[qual if qual in ["lixa", "politriz"] else "martelo"]
		var ex: Array[Node3D] = []
		for p in [Vector3(0.6, -0.8, 0.1), Vector3(-0.3, -0.95, 0.12), Vector3(-0.6, -0.5, 0.4)]:
			var n := Node3D.new()
			cam.add_child(n)
			n.position = p
			ex.append(n)
		var nos := BracoIK.montar(mod, alvo, ex[0], ex[1], ex[2])
		if qual in ["lixa", "politriz"]:
			var y := (cam.global_position - cam.global_basis.z * 0.64 - arma.global_position).normalized()
			var x := y.cross(cam.global_basis.y).normalized()
			arma.global_basis = Basis(x, y, x.cross(y)).orthonormalized().scaled(Vector3.ONE * 0.75)
		else:
			arma.scale = Vector3.ONE * 0.75
			arma.rotation = Vector3(-0.35 - (0.9 if qual == "bate" else 0.0), 0.2, 0)
		await get_tree().create_timer(0.6).timeout
		var ik: BracoIK = nos[1]
		for _k in 4:
			var d := alvo.global_position - ik.ombro_global()
			if d.length() > ik.alcance * 0.95:
				arma.global_position -= d.normalized() * (d.length() - ik.alcance * 0.95)
			await get_tree().process_frame
		await get_tree().create_timer(0.4).timeout
		print(qual, " mao->alvo ", ik.mao_global.distance_to(alvo.global_position))
		get_viewport().get_texture().get_image().save_png("/tmp/f_%s.png" % qual)
		c2.global_position = arma.global_position + cam.global_basis * Vector3(-0.75, 0.25, 0.15)
		c2.look_at(arma.global_position)
		c2.current = true
		await get_tree().create_timer(0.4).timeout
		get_viewport().get_texture().get_image().save_png("/tmp/f_%s_perto.png" % qual)
		cam.current = true
		for n in nos + ex:
			n.queue_free()
		arma.queue_free()
		await get_tree().process_frame
	get_tree().quit()
