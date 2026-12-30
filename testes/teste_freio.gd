extends Node3D
## (30/12) cada roda da coleção montada, com o freio atrás (pinça amarela pra dar pra ver): DROPS_FOTO=/tmp/fr/%s.png DROPS_SO=id,id
var cam: Camera3D
var cv: CarroVisual
var lista: Array = []
var k := -1
var f := 0

func _ready() -> void:
	Dados.modo = "livre"
	for r in Dados.rodas():
		if not OS.has_environment("DROPS_SO") or r[0] in OS.get_environment("DROPS_SO").split(","):
			lista.append(r[0])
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
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)
	var d: Dictionary = Dados.carros[Dados.indice_de("polar")]
	var c: Dictionary = (d["padrao"] as Dictionary).duplicate(true)
	c["cor_pinca"] = "#f2b705"
	c["cor_roda"] = "#7d8187"
	c["cor"] = "#1b1d20"
	c["aro"] = int(OS.get_environment("DROPS_ARO")) if OS.has_environment("DROPS_ARO") else c.get("aro", 17)
	cv = CarroVisual.new()
	add_child(cv)
	cv.montar(d, c, true)
	cv.position.z = -float(d["axF"])
	cam = Camera3D.new()
	add_child(cam)
	cam.fov = 13
	cam.position = Vector3(float(d["W"]) / 2.0 + 2.9, 0.42, 1.5)
	cam.look_at(Vector3(float(d["W"]) / 2.0 - 0.1, cv.raio_roda() if cv.has_method("raio_roda") else 0.31, 0.0))
	match OS.get_environment("DROPS_VISTA"):
		"esq":                                  # lado esquerdo, vindo de trás
			cam.position = Vector3(-float(d["W"]) / 2.0 - 2.6, 0.55, -2.0)
			cam.look_at(Vector3(-float(d["W"]) / 2.0 + 0.1, 0.32, 0.0))
		"dentro":                               # por dentro (só a roda, sem o carro)
			cv.corpo.visible = false
			cam.position = Vector3(-1.4, 0.7, 1.7)
			cam.look_at(Vector3(float(d["W"]) / 2.0 - 0.1, 0.31, 0.0))
	cam.current = true

func _process(_d: float) -> void:
	f += 1
	if f < (90 if k < 1 else 3):              # (a primeira espera a tela de abertura sair)
		return
	if k >= 0:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % lista[k])
	k += 1
	f = 0
	if k >= lista.size():
		get_tree().quit()
		return
	var c2: Dictionary = cv.c.duplicate()
	c2["roda"] = lista[k]
	c2.erase("rodas")
	cv.atualizar(c2)
	if OS.get_environment("DROPS_VISTA") == "dentro" and cv.suspensao:
		cv.suspensao.process_mode = Node.PROCESS_MODE_DISABLED
		cv.suspensao.visible = false
