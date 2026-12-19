extends Node3D
## (19/12) fotos do avatar (Avaturn) nas animações do jogo, do lado do protagonista antigo pra comparar.
## DROPS_FOTO=/caminho_%s.png  DROPS_ANIMS="Idle:0.5,Walk:0.3,..."
func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.42, 0.44, 0.47)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.75, 0.78)
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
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
	var fa := Pessoa.ficha("avatar")
	var a := Pessoa.criar(str(fa["arq"]), float(fa["altura"]))
	a.position.x = -0.55
	add_child(a)
	var fp := Pessoa.ficha("protagonista")
	var p := Pessoa.criar(str(fp["arq"]), float(fp["altura"]))
	p.position.x = 0.55
	add_child(p)
	Pessoa.vestir(p, {})
	# ferramenta na mão direita do avatar (com o giro de correção) e na do protagonista
	for par in [[a, "RightHand"], [p, "hand_r"]]:
		var esq := (par[0] as Node).find_child("Skeleton3D", true, false) as Skeleton3D
		var ba := BoneAttachment3D.new()
		ba.bone_name = par[1]
		esq.add_child(ba)
		var giro := Node3D.new()
		var lib: AnimationLibrary = (par[0] as Node).find_child("AnimationPlayer", true, false).get_animation_library("drops")
		if par[1] == "RightHand" and lib.has_meta("corr_r"):
			giro.quaternion = lib.get_meta("corr_r")
		ba.add_child(giro)
		giro.add_child(Ferramenta.criar("parafusadeira"))
	var cam := Camera3D.new()
	cam.fov = 38
	add_child(cam)
	cam.position = Vector3(0.6, 1.3, 3.9)
	cam.look_at(Vector3(0, 0.95, 0))
	var lista := (OS.get_environment("DROPS_ANIMS") if OS.has_environment("DROPS_ANIMS") else "Idle:0.5,Walk:0.3,Jog_Fwd:0.2,Interact:0.8,PickUp_Table:0.6,Carry_Idle:0.3,Idle_Torch:0.6,Mira_Walk:0.3,Crouch_Idle:0.5,Dance:1.0").split(",")
	for item in lista:
		var nome := item.get_slice(":", 0)
		var t := float(item.get_slice(":", 1))
		for b in [a, p]:
			var ap := (b as Node).find_child("AnimationPlayer", true, false) as AnimationPlayer
			if ap.has_animation("drops/" + nome):
				ap.play("drops/" + nome)
				ap.seek(t, true)
				ap.pause()
		for i in 6:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % nome)
	get_tree().quit()
