extends Node3D
## (30/12) portas abertas dos dois lados: DROPS_SO=ids DROPS_FOTO=/tmp/pa/%s_%d.png
func _ready():
	var e := WorldEnvironment.new(); var v := Environment.new(); e.environment = v; add_child(e)
	var p := PanoramaSkyMaterial.new(); p.panorama = load("res://imagens/hdri/estacionamento.hdr"); var s := Sky.new(); s.sky_material = p
	v.sky = s; v.background_mode = Environment.BG_COLOR; v.background_color = Color(.55,.6,.66); v.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; v.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; v.ambient_light_energy = 1.4
	var cam := Camera3D.new(); add_child(cam); cam.fov = 38
	for id in OS.get_environment("DROPS_SO").split(","):
		var d: Dictionary = Dados.carros[Dados.indice_de(id)]
		var cv := CarroVisual.new(); add_child(cv); cv.montar(d, (d["padrao"] as Dictionary).duplicate(true), true)
		cv.abrir("portas")
		for i in 60: await get_tree().process_frame
		var W := float(d["W"])
		var k := 0
		for q in [[Vector3(-W/2-2.6,1.3,-2.6), Vector3(-W/2-.4,.7,.7)], [Vector3(W/2+2.6,1.3,-2.6), Vector3(W/2+.4,.7,.7)], [Vector3(-W/2-1.6,.5,-1.6), Vector3(-W/2-.4,.55,.7)]]:
			cam.position = q[0]; cam.look_at(q[1])
			for i in 4: await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % [id, k]); k += 1
		cv.free()
	get_tree().quit()
