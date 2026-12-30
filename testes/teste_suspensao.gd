extends Node3D
## (30/12) bolsa de ar, freio e bandeja de cada carro: sem a roda (alto, meio e no chão) e com ela.
## DROPS_FOTO=/tmp/su/%s.png  DROPS_SO=id,id  DROPS_EIXO=f|t  DROPS_REB=0,8,20  DROPS_RODA=id  DROPS_MOLA=1 (mola comum)
var ids: Array = []
var casos: Array = []            # [id, rebaixo, com roda]
var k := -1
var f := 0
var cam: Camera3D
var cv: CarroVisual

func _ready() -> void:
	Dados.modo = "historia"
	for c in Dados.carros:
		if not OS.has_environment("DROPS_SO") or c["id"] in OS.get_environment("DROPS_SO").split(","):
			for r in (OS.get_environment("DROPS_REB") if OS.has_environment("DROPS_REB") else "0,8,20").split(","):
				casos.append([c["id"], float(r), false])
			casos.append([c["id"], 8.0, true])
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var ceu := Sky.new()
	var pan := PanoramaSkyMaterial.new()
	pan.panorama = load("res://imagens/hdri/oficina.hdr")
	ceu.sky_material = pan
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.4, 0.43, 0.47)
	env.sky = ceu
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_energy = 1.4
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)
	var sol := SpotLight3D.new()
	sol.position = Vector3(3.2, 1.0, 2.6)
	sol.light_energy = 6.0
	sol.spot_range = 9.0
	sol.spot_angle = 50.0
	add_child(sol)
	sol.look_at(Vector3(0.6, 0.4, 0.0))
	cam = Camera3D.new()
	add_child(cam)
	cam.fov = 24
	cam.current = true

func _process(_d: float) -> void:
	f += 1
	if f < 5 and k >= 0:
		return
	if k >= 0:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % ("%03d_%s" % [k, casos[k][0]]))
		cv.free()
	k += 1
	f = 0
	if k >= casos.size():
		get_tree().quit()
		return
	var d: Dictionary = Dados.carros[Dados.indice_de(casos[k][0])]
	var c: Dictionary = (d["padrao"] as Dictionary).duplicate(true)
	c["rebaixo"] = casos[k][1]
	c["rebaixo_tras"] = casos[k][1]
	c["ar"] = not OS.has_environment("DROPS_MOLA")
	if OS.has_environment("DROPS_RODA"):
		c["roda"] = OS.get_environment("DROPS_RODA")
	cv = CarroVisual.new()
	add_child(cv)
	cv.montar(d, c, true)
	for r in cv.rodas:
		r.visible = casos[k][2]
	var z := float(d["axF"]) if OS.get_environment("DROPS_EIXO") != "t" else float(d["axR"])
	cv.position.z = -z
	cam.position = Vector3(float(d["W"]) / 2.0 + 2.0, 0.55, 0.75)
	cam.look_at(Vector3(float(d["W"]) / 2.0 - 0.15, 0.42, 0.0))
