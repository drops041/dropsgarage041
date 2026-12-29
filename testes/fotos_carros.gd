extends Node3D
## (29/12) frente, traseira e interior de cada carro: CARS=id,id SAI=/pasta/
func _ready():
	var env := WorldEnvironment.new(); var e := Environment.new(); env.environment = e; add_child(env)
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.6,0.65,0.7); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.5
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-45,30,0); add_child(s)
	var cam := Camera3D.new(); add_child(cam); cam.fov = 40
	for id in OS.get_environment("CARS").split(","):
		var d := {}
		for c in Dados.carros:
			if c["id"] == id: d = c
		var cv := CarroVisual.new(); cv.enfeite = true; add_child(cv)
		cv.montar(d, (d["padrao"] as Dictionary).duplicate(true), true)
		for k in [[Vector3(3.6,1.5,5.2),"f"],[Vector3(-3.8,1.8,-5.0),"t"],[Vector3(0.0,1.25,0.35),"i"]]:
			cam.position = k[0]
			cam.fov = 75.0 if k[1] == "i" else 40.0
			cam.look_at(Vector3(0,0.6,0) if k[1] != "i" else Vector3(-0.1,0.9,1.5))
			for i in 3: await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(OS.get_environment("SAI") + id + "_" + k[1] + ".png")
		cv.free()
	get_tree().quit()
