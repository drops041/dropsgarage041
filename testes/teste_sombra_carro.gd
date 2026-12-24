extends Node3D
## (24/12) sombra do carro num chão liso, sol baixo. DROPS_SO=id DROPS_ABRE=1 DROPS_FOTO=/tmp/x_%s.png (DROPS_SEM_ALIVIO=1 = jeito antigo)
var f := 0
var cv: CarroVisual
func _ready() -> void:
	var d: Dictionary = Dados.carros[Dados.indice_de(OS.get_environment("DROPS_SO") if OS.has_environment("DROPS_SO") else "saveirog5")]
	cv = CarroVisual.new()
	add_child(cv)
	cv.montar(d, (d["padrao"] as Dictionary).duplicate(true), true)
	if OS.has_environment("DROPS_ABRE"):
		cv.abrir("portas")
	if OS.has_environment("DROPS_SEM"):       # tira a sombra das peças com esse nome (pra achar quem faz diferença)
		for n in cv.find_children("*", "GeometryInstance3D", true, false):
			for q in OS.get_environment("DROPS_SEM").split(","):
				if String(cv.get_path_to(n)).contains(q):
					n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var jeito := OS.get_environment("DROPS_V")
	for n in cv.find_children("*", "MultiMeshInstance3D", true, false):
		if n.has_meta("so_sombra") and jeito != "":
			var mi := MeshInstance3D.new()
			mi.mesh = n.multimesh.mesh
			mi.cast_shadow = n.cast_shadow
			mi.material_override = n.material_override
			if jeito == "visivel":
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if jeito == "dupla":
				mi.material_override = StandardMaterial3D.new()
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
			n.get_parent().add_child(mi)
			n.visible = false
	var ch := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	ch.mesh = pm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.6, 0.6, 0.6)
	ch.material_override = mt
	add_child(ch)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-24, -70, 0)
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 40.0
	add_child(sol)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.5, 0.6, 0.7)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.5, 0.55)
	we.environment = env
	add_child(we)
	var c := Camera3D.new()
	add_child(c)
	c.fov = 34.0
	c.position = Vector3(6.0, 6.5, -5.0)
	c.look_at(Vector3(1.2, 0.2, -0.4), Vector3.UP)
	c.current = true

func _process(_d: float) -> void:
	f += 1
	if f == (3000 if OS.has_environment("DROPS_LONGO") else 90):
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % "sombra")
		print("ts desenhos ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " tri ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		get_tree().quit()
