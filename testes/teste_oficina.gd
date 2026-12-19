extends Node3D
## teste: só o prédio da Drops (drops_garage + anexo), sem o mapa. DROPS_FOTO=/caminho_%s.png
## DROPS_VISTAS="nome:x,y,z>x,y,z;..." em coordenadas do modelo (x = esquerda de quem olha da rua)
var cam: Camera3D
var vistas := []
var f := 0

func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.ssao_enabled = true
	env.environment = e
	add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 140, 0)
	sol.shadow_enabled = true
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
	for arq in ["res://mapa_cic/blocos/drops_garage.glb", "res://mapa_cic/blocos/drops_anexo.glb"]:
		var n: Node3D = load(arq).instantiate()
		add_child(n)
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			for i in m.mesh.get_surface_count():
				var mat := m.mesh.surface_get_material(i) as StandardMaterial3D
				if mat:
					mat.vertex_color_use_as_albedo = true
	for lz in [Vector3(1.6, 3.9, 16.8), Vector3(3.6, 3.9, 20.5), Vector3(0.5, 3.9, 25.8), Vector3(6.4, 3.9, 18.0), Vector3(6.4, 3.9, 24.5), Vector3(-3.4, 2.5, 18.0)]:
		var l := OmniLight3D.new()
		l.position = lz
		l.light_energy = 1.8
		l.omni_range = 10.0
		add_child(l)
	cam = Camera3D.new()
	cam.fov = 70
	add_child(cam)
	for v in OS.get_environment("DROPS_VISTAS").split(";"):
		var nome := v.get_slice(":", 0)
		var p := v.get_slice(":", 1)
		vistas.append([nome, p.get_slice(">", 0).split_floats(","), p.get_slice(">", 1).split_floats(",")])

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
	if f % 10 == 9:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % vistas[k][0])
