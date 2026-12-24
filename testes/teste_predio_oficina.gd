extends Node3D
## teste: só o prédio da Drops (drops_garage + anexo), sem o mapa. DROPS_FOTO=/caminho_%s.png
## DROPS_VISTAS="nome:x,y,z>x,y,z;..." em coordenadas do modelo (x = esquerda de quem olha da rua)
var cam: Camera3D
var vistas := []
var f := 0
var _cima := []
var _baixo := []

func _ready() -> void:
	# (24/12) com o céu, o sol e as luzes de verdade do jogo no PC (funciona no Forward+ sem carregar a cidade)
	var e := Environment.new()
	if not Graficos.ceu_real(e):
		var sky := Sky.new()
		sky.sky_material = ProceduralSkyMaterial.new()
		e.background_mode = Environment.BG_SKY
		e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("a8a097")
	e.ambient_light_energy = 0.72
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.88
	e.glow_enabled = true
	e.glow_intensity = 0.32
	e.glow_bloom = 0.05
	e.glow_hdr_threshold = 1.3
	e.ssao_enabled = true
	e.ssao_intensity = 1.2
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.1
	var env := WorldEnvironment.new()
	env.environment = e
	add_child(env)
	var sol := DirectionalLight3D.new()
	sol.light_color = Color("ffb27a")
	sol.light_energy = 1.15
	sol.directional_shadow_max_distance = 80.0
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sol.shadow_blur = 1.5
	sol.rotation_degrees = Vector3(-16, -62, 0)
	sol.shadow_enabled = OS.get_environment("DROPS_SOL") != "semsombra"
	sol.visible = OS.get_environment("DROPS_SOL") != "0"
	if OS.has_environment("DROPS_SOL_GIRO"):
		sol.rotation_degrees.y = float(OS.get_environment("DROPS_SOL_GIRO"))
	add_child(sol)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	chao.mesh = pm
	chao.position = Vector3(0, -0.01, 14)
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color(0.35, 0.42, 0.28)
	chao.material_override = mc
	add_child(chao)
	var mp: Node3D = load("res://testes/predio_mapa.gd").new()
	add_child(mp)
	var op := OS.get_environment("DROPS_SOMBRA")
	for mi in mp.find_children("*", "MeshInstance3D", true, false):
		if op == "simples":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if op == "semmalha" and mi.mesh is ArrayMesh:
			(mi.mesh as ArrayMesh).shadow_mesh = null
		if op == "lista" and mi.mesh:
			print("MI ", mi.name, " ", mi.cast_shadow, " ", mi.get_aabb(), " vis ", mi.visible, " sm ", (mi.mesh as ArrayMesh).shadow_mesh if mi.mesh is ArrayMesh else "-")
	_cima = SegundoAndar.montar_luz(mp.drops)
	if OS.has_environment("DROPS_MOVEIS"):
		_moveis(mp.drops)
	_baixo = get_tree().get_nodes_in_group("luz_salao").map(func(l): return [l, l.light_energy])
	cam = Camera3D.new()
	cam.fov = 70
	add_child(cam)
	for v in OS.get_environment("DROPS_VISTAS").split(";"):
		var nome := v.get_slice(":", 0)
		var p := v.get_slice(":", 1)
		vistas.append([nome, p.get_slice(">", 0).split_floats(","), p.get_slice(">", 1).split_floats(",")])

## móveis, elevador, dinamômetro e um carro, sem o jogo rodando (só pra ver como fica no PC)
class Falso extends Node:
	var dados: Dictionary
	var pessoa = null
	var carro = null
	var hud = null

func _moveis(pai: Node3D) -> void:
	Dados.idx = Dados.indice_de(OS.get_environment("DROPS_MOVEIS"))
	var f := Falso.new()
	f.dados = Dados.carro()
	f.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(f)
	var o := Oficina.new()
	o.m = f
	var raiz := Node3D.new()
	raiz.process_mode = Node.PROCESS_MODE_DISABLED
	pai.add_child(raiz)
	o.dina = Dinamometro.new(o)
	raiz.add_child(o.dina)
	o.elev = ElevadorCarro.new(o)
	raiz.add_child(o.elev)
	o.elev.h = float(OS.get_environment("DROPS_ALTURA")) if OS.has_environment("DROPS_ALTURA") else ElevadorCarro.ANDAR
	o.elev._por(o.elev.h)
	o.elev._cancela.rotation.z = -1.45 if o.elev.em_cima() else 0.0
	o.cima = SegundoAndar.new(o)
	raiz.add_child(o.cima)
	for l in o.cima._luzes.slice(0, SegundoAndar.LUZES.size()):
		l[0].visible = false
	o.cima._etiqueta.text = "TURBINA\n+26 cv · R$ 20.000"
	o.cima._por("turbina", SegundoAndar.BALCAO + Vector3(0, 1.283, 0), 180.0, 1.35)
	var v := CarroVisual.new()
	raiz.add_child(v)
	v.montar(f.dados, Dados.cfg())
	v.atualizar(Dados.cfg())
	var no_elev := OS.has_environment("DROPS_ALTURA")
	var c: Vector3 = ElevadorCarro.LUGAR + Vector3(0, o.elev.h, 0) if no_elev else Dinamometro.LUGAR + Vector3(0, 0.02, 0.1)
	v.position = c + Vector3(0, 0.0, -(v.frente_z + v.tras_z) / 2.0)


func _process(_dt: float) -> void:
	f += 1
	var k := f / 10
	if k >= vistas.size():
		get_tree().quit()
		return
	var a: PackedFloat64Array = vistas[k][1]
	var b: PackedFloat64Array = vistas[k][2]
	if f % 10 == 1:
		cam.position = Vector3(a[0], a[1], a[2])
		cam.look_at(Vector3(b[0], b[1], b[2]))
		for l in _cima:
			l[0].visible = a[1] > 4.3
		for l in _baixo:
			l[0].light_energy = float(l[1]) * (0.12 if a[1] > 4.3 else 1.0)
	if f % 10 == 9:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % vistas[k][0])
