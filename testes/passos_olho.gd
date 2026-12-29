extends RefCounted
## (29/12) fotos dentro do jogo inteiro: DROPS_TESTE=olho, DROPS_OLHO='{"nome":[x,y,z, tx,ty,tz]}' (coordenadas da oficina se
## começar com "of_"), DROPS_FOTO=/pasta/%s.png. Sai logo depois da última (a memória daqui é pouca)
var m: Node
var n := 0
var vs: Dictionary = JSON.parse_string(OS.get_environment("DROPS_OLHO"))


func _init(main: Node) -> void:
	m = main


func passo() -> void:
	m.intro = 0.0
	n += 1
	if n < 20:
		return
	var i := (n - 20) / 14
	if i >= vs.size():
		m.get_tree().quit()
		return
	var k: String = vs.keys()[i]
	var v: Array = vs[k]
	var a := Vector3(v[0], v[1], v[2])
	var b := Vector3(v[3], v[4], v[5])
	if k.begins_with("of_"):
		a = m.mapa.drops_ponto(a)
		b = m.mapa.drops_ponto(b)
	elif k.begins_with("ch_"):
		a = m.mapa.no_chao(a, a.y)
		b = m.mapa.no_chao(b, b.y)
	m.cam_teste = Transform3D(Basis(), a).looking_at(b)
	m.usar_cam_teste = true
	if (n - 20) % 14 == 13:
		m.get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % k)
		print("olho ", k, " ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " tri ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " desenhos")
