extends Node3D
## (24/12) foto de cada peça da tunagem. DROPS_FOTO=/tmp/pc_%s.png
var nomes := ["turbina", "escape", "comando", "filtro", "intercooler", "nitro", "motor", "notebook", "prateleira", "bancada_tun"]
var f := 0
var cam: Camera3D
var cena: Node3D

func _ready() -> void:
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
	s.rotation_degrees = Vector3(-45, 35, 0)
	s.light_energy = 1.2
	s.shadow_enabled = true
	add_child(s)
	cam = Camera3D.new()
	cam.fov = 30
	add_child(cam)
	cena = load("res://modelos/cenario/tunagem/pecas.glb").instantiate()
	add_child(cena)

func _process(_d: float) -> void:
	f += 1
	var k := (f - 1) / 6
	if k >= nomes.size():
		get_tree().quit()
		return
	if f % 6 == 1:
		var cx := AABB()
		for c in cena.get_children():
			(c as Node3D).visible = str(c.name) == nomes[k]
			if (c as Node3D).visible:
				cx = (c as MeshInstance3D).get_aabb()
		var r := cx.size.length() / 2.0
		cam.position = cx.get_center() + Vector3(-0.55, 0.42, 1.0).normalized() * r * 4.0
		cam.look_at(cx.get_center())
	if f % 6 == 0:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % nomes[k])
