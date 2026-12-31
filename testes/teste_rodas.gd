extends Node3D
## (24/12) todas as rodas do jogo lado a lado (pneu + aro), pra achar disco de freio e peça solta.
## DROPS_FOTO=/tmp/rd_%s.png  DROPS_PARTES=1 pinta raio vermelho, borda branca, tambor azul e parafuso verde
var _f := 0
var cam: Camera3D

func _ready() -> void:
	var d: Dictionary = Dados.carros[Dados.indice_de("saveirog5")]
	var c: Dictionary = (d["padrao"] as Dictionary).duplicate(true)
	c["aro"] = 20
	c["camber"] = 0
	c["cor_roda"] = OS.get_environment("DROPS_COR") if OS.has_environment("DROPS_COR") else "#c9ccd1"
	var cv := CarroVisual.new()
	add_child(cv)
	cv.montar(d, c, false)
	cv.visible = false
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var ceu := Sky.new()
	var pan := PanoramaSkyMaterial.new()
	pan.panorama = load("res://imagens/hdri/oficina.hdr")
	ceu.sky_material = pan
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.45, 0.47, 0.5)
	env.sky = ceu
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	we.environment = env
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-35, 60, 0)
	if OS.has_environment("DROPS_LUZ"):     # luz mais fraca e de lado, pra ver o relevo
		sol.light_energy = float(OS.get_environment("DROPS_LUZ"))
		sol.rotation_degrees = Vector3(-50, 20, 0)
		env.ambient_light_energy = 0.35
	add_child(sol)
	var so := OS.get_environment("DROPS_SO").split(",", false)
	var ids: Array = []
	for r in Dados.RODAS:
		if so.is_empty() or r[0] in so:
			ids.append(r[0])
	var cols := int(OS.get_environment("DROPS_COLS")) if OS.has_environment("DROPS_COLS") else 7
	for k in ids.size():
		cv.c["roda"] = ids[k]
		cv.c["rodas"] = []
		var r := cv.nova_roda(1.0)
		add_child(r)
		r.position = Vector3(0, -(k / cols) * 0.85, -(k % cols) * 0.75)
		r.rotation.y = deg_to_rad(float(OS.get_environment("DROPS_GIRO")) if OS.has_environment("DROPS_GIRO") else 0.0)
		var t := Label3D.new()
		t.text = ids[k]
		t.pixel_size = 0.0014
		t.font_size = 48
		t.position = r.position + Vector3(0.4, 0.38, 0)
		t.rotation.y = PI / 2
		t.modulate = Color.YELLOW
		add_child(t)
		if OS.has_environment("DROPS_PARTES"):
			for m in r.find_children("*", "MeshInstance3D", true, false):
				if m.mesh is ArrayMesh:
					for i in m.mesh.get_surface_count():
						var mt: Material = m.mesh.surface_get_material(i)
						var cr: Color = {"RIM": Color.RED, "LIP": Color.WHITE, "BARREL": Color.BLUE, "BOLT": Color.GREEN}.get(mt.resource_name if mt else "", Color(0.1, 0.1, 0.1))
						var s := StandardMaterial3D.new()
						s.albedo_color = cr
						s.roughness = 0.8
						m.set_surface_override_material(i, s)
	var lin := ceili(float(ids.size()) / cols)
	cam = Camera3D.new()
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = lin * 0.85 + 0.1
	cam.position = Vector3(5, -(lin - 1) * 0.425 + 0.02, -(mini(cols, ids.size()) - 1) * 0.375)
	cam.rotation.y = PI / 2
	cam.current = true

func _process(_d: float) -> void:
	_f += 1
	if _f == 8:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % "rodas")
		get_tree().quit()
