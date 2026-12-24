extends Node3D
## (24/12) o que sobrou de freio no modelo de cada carro: foto da roda da frente e de trás, SEM a roda e com ela.
## DROPS_FOTO=/tmp/arc_%s.png  DROPS_SO=id,id
var ids: Array = []
var k := -1
var f := 0
var cam: Camera3D
var cv: CarroVisual
var fase := 0

func _ready() -> void:
	for c in Dados.carros:
		if not OS.has_environment("DROPS_SO") or c["id"] in OS.get_environment("DROPS_SO").split(","):
			ids.append(c["id"])
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.75, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 1.2
	we.environment = env
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-20, 70, 0)
	add_child(sol)
	cam = Camera3D.new()
	add_child(cam)
	cam.fov = 26
	cam.current = true

func _process(_d: float) -> void:
	f += 1
	if f < 4 and k >= 0:
		return
	if k >= 0:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % ("%02d_%s_%d" % [k, ids[k], fase]))
		fase += 1
	if k < 0 or fase >= 4:
		fase = 0
		k += 1
		if k >= ids.size():
			get_tree().quit()
			return
	f = 0
	if fase in [0, 2]:
		if cv:
			cv.free()
		var d: Dictionary = Dados.carros[Dados.indice_de(ids[k])]
		var c: Dictionary = (d["padrao"] as Dictionary).duplicate(true)
		c["camber"] = 0
		c["roda"] = "revu"
		cv = CarroVisual.new()
		add_child(cv)
		cv.montar(d, c, fase == 2)
		print("arco ", ids[k], " corpo ", cv.corpo.transform)
	var dd: Dictionary = Dados.carros[Dados.indice_de(ids[k])]
	var z := float(dd["axF"]) if fase % 2 == 0 else float(dd["axR"])
	cam.position = Vector3(float(dd["W"]) / 2.0 + 2.3, 0.75, z + 0.7)
	cam.look_at(Vector3(float(dd["W"]) / 2.0 - 0.15, 0.36, z))
