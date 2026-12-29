extends SceneTree
## (29/12) foto caprichada de uma ou mais rodas (.glb solto): ARQ=a.glb,b.glb SAI=/tmp/x.png LARG=1280 ALT=720 godot --path . -s res://ferramentas/foto_roda.gd
var q := 0

func _mat(cor: Color, me: float, ro: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor; m.metallic = me; m.roughness = ro
	return m

func _initialize() -> void:
	var arqs := OS.get_environment("ARQ").split(",")
	root.size = Vector2i(int(OS.get_environment("LARG")) if OS.has_environment("LARG") else 1280, int(OS.get_environment("ALT")) if OS.has_environment("ALT") else 720)
	root.msaa_3d = Viewport.MSAA_4X
	var we := WorldEnvironment.new()
	var e := Environment.new()
	var pano := PanoramaSkyMaterial.new(); pano.panorama = load("res://imagens/hdri/oficina.hdr")
	var ceu := Sky.new(); ceu.sky_material = pano
	e.sky = ceu
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.30, 0.32, 0.35)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.ambient_light_energy = 1.1; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ssao_enabled = true; e.ssao_radius = 0.15
	we.environment = e; root.add_child(we)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-38, 52, 0); s.light_energy = 1.6; s.shadow_enabled = true; root.add_child(s)
	var cam := Camera3D.new(); root.add_child(cam)
	var cols := ceili(sqrt(float(arqs.size()) * 1.6)) if arqs.size() > 1 else 1
	var lins := ceili(float(arqs.size()) / cols)
	var pneu := _mat(Color(0.018, 0.018, 0.02), 0.0, 0.85)
	for i in arqs.size():
		var doc := GLTFDocument.new(); var st := GLTFState.new()
		if doc.append_from_file(arqs[i], st) != OK:
			print("nao abriu ", arqs[i]); continue
		for giro in ([0.0, -38.0] if arqs.size() == 1 else [-18.0]):
			var no := doc.generate_scene(st)
			var eixo := Node3D.new(); root.add_child(eixo); eixo.add_child(no)
			eixo.rotation_degrees = Vector3(0, -90 + giro, 0)       # a face de fora (+X) olha pra câmera (+Z)
			if arqs.size() == 1: eixo.position = Vector3(-1.32 if giro == 0.0 else 1.32, 0, 0)
			else: eixo.position = Vector3((i % cols - (cols - 1) / 2.0) * 2.55, ((lins - 1) / 2.0 - i / cols) * 2.55, 0)
			for mi: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
				for k in mi.mesh.get_surface_count():
					var n: String = mi.mesh.surface_get_material(k).resource_name if mi.mesh.surface_get_material(k) else ""
					var orig := mi.mesh.surface_get_material(k) as BaseMaterial3D
					if n == "RIM" and orig and orig.albedo_texture: continue
					mi.set_surface_override_material(k, _mat(Color(0.80, 0.81, 0.83), 1.0, 0.09) if n in ["LIP", "BOLT"] else (_mat(Color(0.20, 0.205, 0.215), 0.8, 0.5) if n == "BARREL" else _mat(Color(0.62, 0.63, 0.65), 0.45, 0.35)))
			var t := TorusMesh.new(); t.inner_radius = 0.955; t.outer_radius = 1.23; t.rings = 96; t.ring_segments = 32
			var tm := MeshInstance3D.new(); tm.mesh = t; tm.material_override = pneu; tm.rotation_degrees = Vector3(0, 0, 90); tm.scale = Vector3(1, 3.2, 1)
			eixo.add_child(tm)
	cam.fov = 22
	var alt := maxf(lins * 2.55, cols * 2.55 * float(root.size.y) / root.size.x) if arqs.size() > 1 else 5.4 * float(root.size.y) / root.size.x
	cam.position = Vector3(0, 0, (alt if arqs.size() > 1 else 3.7) / 2.0 / tan(deg_to_rad(11.0)) + 0.6)

func _process(_d: float) -> bool:
	q += 1
	if q == 14:
		root.get_texture().get_image().save_png(OS.get_environment("SAI"))
		return true
	return false
