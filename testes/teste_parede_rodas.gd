extends Node3D
## (29/12) só a parede das rodas, com luz de oficina. DROPS_FOTO=/tmp/x_%d.png
var mapa
func _ready() -> void:
	var e := Environment.new()
	Graficos.ceu_real(e)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.82, 0.9)
	e.ambient_light_energy = 0.35
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.ssao_enabled = true
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)
	var of := Oficina.new()
	of.m = self
	of.raiz = Node3D.new()
	add_child(of.raiz)
	var p := StandardMaterial3D.new()
	p.albedo_color = Color(0.2, 0.2, 0.21)
	for c in [[Vector3(0.1, 4.2, 16), Vector3(8.25, 2.1, 20)], [Vector3(12, 0.1, 16), Vector3(4, -0.05, 20)]]:
		var b := BoxMesh.new()
		b.size = c[0]
		var mi := MeshInstance3D.new()
		mi.mesh = b
		mi.material_override = p
		mi.position = c[1]
		add_child(mi)
	for z in [15.5, 19.5, 23.5]:
		var l := OmniLight3D.new()
		l.position = Vector3(4.2, 3.6, z)
		l.omni_range = 9.0
		l.light_energy = 2.2
		add_child(l)
	of._rack()
	var cam := Camera3D.new()
	cam.fov = 62
	add_child(cam)
	var i := 0
	for v in [[Vector3(-0.6, 1.65, 20), Vector3(8.1, 1.2, 20)], [Vector3(5.6, 1.65, 15.0), Vector3(8.1, 1.05, 17.4)]]:
		cam.position = v[0]
		cam.look_at(v[1])
		for k in 5:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % i)
		i += 1
	print("tri ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " aros ", of.aros_rack.size())
	get_tree().quit()
