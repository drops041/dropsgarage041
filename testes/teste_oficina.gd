extends "res://mapa_cic/teste_mapa.gd"
## fotos de dentro da oficina sem rodar o jogo todo (mapa pequeno + elevador/rack/sala gamer da Oficina).
## DROPS_FOTO=/tmp/x.png  DROPS_OF_VISTAS="ax,ay,az,bx,by,bz;..." (coordenadas da Drops)
var of: Oficina
func _ready() -> void:
	super._ready()
	mapa.raio_carregar = 90.0
	mapa.raio_descarregar = 200.0
	set_process(false)
	sol.shadow_enabled = true
	of = Oficina.new()
	of.m = self
	of.xf = mapa.drops_xf
	of.raiz = Node3D.new()
	add_child(of.raiz)
	of.raiz.global_transform = of.xf
	of._elevador()
	of._rack()
	of._caixa_som()
	of._sala_gamer()
	if of.has_method("_enfeitar"):
		of._enfeitar()
	cam.global_position = mapa.drops_ponto(Vector3(0, 1.7, 15))
	await get_tree().create_timer(12.0).timeout
	var vs := OS.get_environment("DROPS_OF_VISTAS")
	if vs == "":
		vs = "2.5,1.7,19.0,-2.0,1.0,26.5;0.8,1.6,23.0,-3.0,0.9,27.5;-1.0,1.6,24.5,3.5,1.2,27.5;3.6,2.3,13.6,-2.55,0.4,18.0;0,1.7,5,0,1.4,20;2.5,1.7,27.5,1.0,1.2,14.0"
	var k := 0
	if OS.get_environment("DROPS_TOPO") != "":   # planta (câmera ortográfica de cima, abaixo do telhado)
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = 30.0
		cam.global_position = mapa.drops_ponto(Vector3(0, 2.3, 14.5))
		cam.global_basis = mapa.drops_xf.basis * Basis.from_euler(Vector3(-PI / 2, PI, 0))
		cam.near = 0.05
		await get_tree().create_timer(1.5).timeout
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO").replace(".png", "_topo.png"))
		get_tree().quit()
		return
	for v in vs.split(";"):
		var n := v.split_floats(",")
		cam.global_position = mapa.drops_ponto(Vector3(n[0], n[1], n[2]))
		cam.look_at(mapa.drops_ponto(Vector3(n[3], n[4], n[5])))
		await get_tree().create_timer(1.5).timeout
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO").replace(".png", "_%d.png" % k))
		k += 1
	get_tree().quit()
