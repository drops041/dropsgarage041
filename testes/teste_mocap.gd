extends Node3D
## compara passos da captura lado a lado: DROPS_JSON, DROPS_FOTO=/tmp/x/%03d.jpg, DROPS_QUADROS, DROPS_LADO=1 (câmera de lado)
var bonecos := []
var f := 0
var cam := Camera3D.new()
func _ready() -> void:
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("DROPS_JSON")))
	var lib: AnimationLibrary = load(Pessoa.AVATURN_ANIMS)
	var nomes: Array = c.keys()
	if OS.get_environment("DROPS_SO") != "":
		nomes = Array(OS.get_environment("DROPS_SO").split(","))
	var x := 0.0
	for nome in nomes:
		var m: Node3D = load("res://modelos/personagens/avaturn/drops.glb").instantiate()
		add_child(m)
		m.position.x = x
		var esq := m.find_child("Skeleton3D", true, false) as Skeleton3D
		var ap := AnimationPlayer.new()
		m.add_child(ap)
		ap.root_node = ap.get_path_to(m)
		var l := AnimationLibrary.new()
		var a: Animation = lib.get_animation(nome) if not c.has(nome) else preload("res://ferramentas/mocap_avatar.gd").criar(esq, m, c[nome], lib.get_animation("Idle"))
		l.add_animation("a", a)
		ap.add_animation_library("m", l)
		ap.play("m/a")
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		if OS.get_environment("DROPS_LADO") != "": m.rotation.y = PI / 2
		elif OS.get_environment("DROPS_34") != "": m.rotation.y = 0.7
		var t := Label3D.new()
		t.text = nome
		t.position = Vector3(x, 2.05, 0)
		t.pixel_size = 0.003
		add_child(t)
		bonecos.append(ap)
		print(nome, " dur ", snappedf(a.length, 0.01), " vel ", a.get_meta("vel", 0), " captura ", a.get_meta("vel_captura", 0))
		x += float(OS.get_environment("DROPS_PASSO")) if OS.get_environment("DROPS_PASSO") != "" else 1.1
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 20)
	mi.mesh = pm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.45, 0.45, 0.47)
	mi.material_override = mt
	add_child(mi)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-50, 35, 0)
	luz.shadow_enabled = true
	add_child(luz)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.ambient_light_color = Color(0.7, 0.7, 0.72)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.6, 0.65, 0.7)
	add_child(e)
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.4
	cam.position = Vector3((x - 1.1) / 2.0, 1.1, 8)
	cam.current = true
func _process(_d: float) -> void:
	f += 1
	if f < 3: return
	var i := f - 3
	if i > 0 and i <= int(OS.get_environment("DROPS_QUADROS")):
		get_viewport().get_texture().get_image().save_jpg(OS.get_environment("DROPS_FOTO") % (i - 1), 0.92)
	if i >= int(OS.get_environment("DROPS_QUADROS")):
		get_tree().quit()
		return
	for ap in bonecos:
		(ap as AnimationPlayer).advance(1.0 / 30.0)
