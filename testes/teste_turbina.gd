extends Node3D
## (31/12) foto do cofre com a turbina (Estágio 3), capô aberto. DROPS_FOTO=/tmp/tb_%s.png DROPS_SO=chevette,uno DROPS_NIVEL=3 DROPS_ANG=0|1|2
var ids: Array = ["chevette", "uno", "f147", "voyage", "kadett", "opala", "astrag", "e36", "ranger", "f150", "civic98", "golg4", "golg4p4"]
var cam: Camera3D


func _ready() -> void:
	if OS.has_environment("DROPS_SO"):
		ids = Array(OS.get_environment("DROPS_SO").split(","))
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.2, 0.21, 0.23)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	var sk := Sky.new()
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = load("res://imagens/estudio/estudio.hdr")
	sk.sky_material = pm
	e.sky = sk
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	add_child(we)
	var s := DirectionalLight3D.new()
	s.rotation_degrees = Vector3(-62, 28, 0)
	s.light_energy = 1.3
	add_child(s)
	cam = Camera3D.new()
	cam.fov = 38
	add_child(cam)
	Dados.modo = "livre"
	var nivel := int(OS.get_environment("DROPS_NIVEL")) if OS.has_environment("DROPS_NIVEL") else 3
	for id in ids:
		Dados.idx = Dados.indice_de(id)
		var c: Dictionary = Dados.cfg().duplicate(true)
		c["motor"] = nivel
		var v := CarroVisual.new()
		add_child(v)
		v.montar(Dados.carro(), c)
		await get_tree().create_timer(0.3).timeout
		if not OS.has_environment("DROPS_FECHADO"):      # DROPS_FECHADO=1: confere se nada fura o capô
			v.abrir("frente")
		await get_tree().create_timer(2.0).timeout
		var capo: Node3D = v.pecas["PCA"]
		var no := v.find_child("Turbina", true, false)
		print("tb ", id, " capô ", capo.global_position.snapped(Vector3.ONE * 0.01), " frente ", snappedf(v.frente_z, 0.01), " turbina ", no != null)
		var alvo := Vector3(0, capo.global_position.y - 0.18, lerpf(capo.global_position.z, v.frente_z, 0.52))
		for a in ([0, 1] if not OS.has_environment("DROPS_ANG") else [int(OS.get_environment("DROPS_ANG"))]):
			var de: Vector3 = [Vector3(0.15, 1.25, 1.35), Vector3(0.95, 0.75, 0.95), Vector3(-0.95, 0.75, 0.95)][a]
			cam.look_at_from_position(alvo + de, alvo, Vector3.UP)
			await get_tree().create_timer(0.15).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % ("%s_%d" % [id, a]))
		v.queue_free()
		await get_tree().process_frame
	get_tree().quit()
