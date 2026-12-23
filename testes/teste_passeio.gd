extends Node3D
## (23/12) passeio do personagem: parado, anda, curva, corre, meia-volta, para. Mede o quanto o pé apoiado patina e, com
## DROPS_FOTO=/tmp/x/%04d.jpg, grava os quadros (30 por segundo). DROPS_ANIMS=arquivo.res usa outra biblioteca (antes x depois).
const ROTEIRO := [[1.6, Vector2.ZERO, false], [2.4, Vector2(0, 1), false], [2.0, Vector2(1, 0), false], [1.8, Vector2(0, -1), true],
	[1.7, Vector2(0, 1), true], [1.2, Vector2(-0.7, 0.7), false], [1.8, Vector2.ZERO, false]]
var p: Pessoa
var cam := Camera3D.new()
var t := 0.0
var esq: Skeleton3D
var ant := {}
var patina := {"anda": [], "corre": [], "parado": []}
var foto := OS.get_environment("DROPS_FOTO")
var n := 0
var giro_max := 0.0
var y_ant := 0.0
func _ready() -> void:
	Engine.max_fps = 0
	if OS.get_environment("DROPS_ANIMS") != "":
		Pessoa._cache_anims["res://modelos/personagens/avaturn/drops.glb"] = load(OS.get_environment("DROPS_ANIMS"))
	var chao := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(200, 1, 200)
	cs.shape = bs
	cs.position.y = -0.5
	chao.add_child(cs)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	mi.mesh = pm
	var im := Image.create(64, 64, true, Image.FORMAT_RGB8)
	im.fill(Color(0.42, 0.43, 0.45))
	for i in 64:
		im.set_pixel(i, 0, Color(0.72, 0.6, 0.15)); im.set_pixel(0, i, Color(0.72, 0.6, 0.15))
	im.generate_mipmaps()
	var mt := StandardMaterial3D.new()
	mt.albedo_texture = ImageTexture.create_from_image(im)
	mt.uv1_scale = Vector3(200, 200, 1)
	mi.material_override = mt
	chao.add_child(mi)
	add_child(chao)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-52, 30, 0)
	l.shadow_enabled = true
	add_child(l)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.ambient_light_color = Color(0.7, 0.7, 0.72)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.6, 0.66, 0.72)
	add_child(e)
	p = Pessoa.new()
	add_child(p)
	p.global_position = Vector3(0, 0.05, 0)
	esq = p.modelo.find_child("Skeleton3D", true, false)
	cam.fov = 38
	add_child(cam)
	cam.current = true
	p.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	if p.arvore:
		p.arvore.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
func _physics_process(dt: float) -> void:
	t += dt
	var s := 0.0
	var fim := true
	for r in ROTEIRO:
		s += float(r[0])
		if t < s:
			p.desejo = Vector3((r[1] as Vector2).x, 0, (r[1] as Vector2).y)
			p.correndo = r[2]
			p.olha = true
			if (r[1] as Vector2) != Vector2.ZERO:
				p.olha_yaw = atan2(p.desejo.x, p.desejo.z)
			elif t < 1.6:
				p.olha_yaw = sin(t * 2.0) * 0.9
			fim = false
			break
	if fim:
		_relatorio()
		get_tree().quit()
		set_physics_process(false)
		return
	var v := Vector2(p.velocity.x, p.velocity.z).length()
	for nm in ["LeftToeBase", "RightToeBase"]:
		var g: Vector3 = (esq.global_transform * esq.get_bone_global_pose(esq.find_bone(nm))).origin
		if ant.has(nm):
			var d: Vector3 = (g - ant[nm]) / dt
			baixo[nm] = minf(baixo.get(nm, 9.0), g.y)
			if g.y < _repouso() + 0.02 and absf(d.y) < 0.35:
				(patina[p.atual] as Array).append(Vector2(d.x, d.z).length() / maxf(v, 1.0))
		ant[nm] = g
	giro_max = maxf(giro_max, absf(wrapf(p.modelo.rotation.y - y_ant, -PI, PI)) / dt)
	y_ant = p.modelo.rotation.y
func _process(_dt: float) -> void:
	var c := p.lisa()
	cam.global_position = c + Vector3(3.6, 1.5, 3.0)
	cam.look_at(c + Vector3(0, 0.92, 0))
	if foto != "" and t > 0.05:
		n += 1
		if n > 1:
			get_viewport().get_texture().get_image().save_jpg(foto % (n - 2), 0.92)
var baixo := {}
func _repouso() -> float:
	return (esq.global_transform * esq.get_bone_global_rest(esq.find_bone("LeftToeBase"))).origin.y
func _relatorio() -> void:
	print("passeio altura do osso da ponta do pé: repouso ", snappedf(_repouso(), 0.001), " mínimo ", baixo)
	for k in patina:
		var a: Array = patina[k]
		a.sort()
		if a.size() > 4:
			print("passeio ", k, ": pé apoiado patina ", snappedf(a[a.size() / 2] * 100, 0.1), "% da velocidade (mediana), 90%: ", snappedf(a[int(a.size() * 0.9)] * 100, 0.1), "%  (", a.size(), ")")
	print("passeio giro máximo ", snappedf(rad_to_deg(giro_max), 1), " graus/s")
