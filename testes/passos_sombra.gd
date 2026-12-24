extends RefCounted
## (24/12) compara a sombra simples do carro com a de antes. DROPS_TESTE=sombra DROPS_FOTO=/tmp/so/%s.png (DROPS_SEM_ALIVIO=1 = antes)
var m: Node
var t := 0
var k := -1
var CARROS: Array = OS.get_environment("DROPS_SO").split(",") if OS.has_environment("DROPS_SO") else ["saveirog5", "hilux", "fusca", "golfgti"]

func _init(main: Node) -> void:
	m = main


func passo() -> void:
	t += 1
	m.get_viewport().disable_3d = t < 200 and k < 0
	if t == 20:
		m.intro = 0.0
		m.hud.visible = false
	if t < 120:
		return
	var f := (t - 120) % 70
	if f == 0:
		k += 1
		if k >= CARROS.size():
			m.get_tree().quit()
			return
		Dados.idx = Dados.indice_de(CARROS[k])
		var fs: Vector3 = m.mapa.drops_xf.basis * Vector3(0, 0, -1)
		m._criar_carro(m.mapa.no_chao(m.mapa.drops_ponto(Vector3(26.0, 0, -9.0)), 0.6), atan2(fs.x, fs.z) + 0.6)
	m.get_viewport().disable_3d = f < 62
	if f == 40 and k == 0:
		m.visual.abrir("portas")
	if f == 55:
		var c: Vector3 = m.carro.global_position
		m.carro.freeze = true
		m.cam_teste = Transform3D(Basis(), c + Vector3(3.6, 2.6, 4.6)).looking_at(c + Vector3(0, 0.2, 0), Vector3.UP)
		m.usar_cam_teste = true
	if f == 66:
		m.get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % CARROS[k])
		print("so ", CARROS[k], " desenhos ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " tri ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
