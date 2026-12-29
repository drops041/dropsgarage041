extends RefCounted
## (29/12) anda pelo mapa sozinho (ruas de verdade, 14 m/s), entra e sai da Drops, e mede o pior quadro. DROPS_TESTE=passeio
## Serve pra pegar travamento: imprime a cada 2 s onde está. DROPS_ULTRA=n liga o ULTRA nesse nível.
var m: Node
var n := 0
var rota: Array[Vector3] = []
var s := 0.0
var t0 := Time.get_ticks_msec()
var pior := 0
var ult := 0


func _init(main: Node) -> void:
	m = main
	for p in [[658, 583], [658, 571], [709, 571], [708, 480], [708, 400], [709, 330], [709, 420], [709, 471], [660, 469], [600, 468], [577, 469], [577, 461], [577, 469], [600, 468], [597, 520], [597, 572], [658, 571], [658, 590], [658, 571], [710, 571], [713, 640], [713, 800], [713, 700], [713, 571], [658, 571], [658, 583]]:
		rota.append(Vector3(p[0], 0, p[1]))
	if OS.has_environment("DROPS_ULTRA"):
		Dados.graficos = "ultra"
		Dados.nivel_ultra = int(OS.get_environment("DROPS_ULTRA"))
		m.aplicar_graficos()


func passo() -> void:
	m.intro = 0.0
	n += 1
	var ag := Time.get_ticks_msec()
	if ult > 0 and n > 60:
		pior = maxi(pior, ag - ult)
		if DisplayServer.get_name() == "headless":
			Medidor.quadro((ag - ult) / 1000.0 + 0.025, str(m.carro.global_position.round()) if m.carro else "")
	ult = ag
	if m.carro == null or n < 30:
		return
	s += 14.0 / 60.0
	var r := s
	for i in rota.size() - 1:
		var d := rota[i].distance_to(rota[i + 1])
		if r < d:
			var p := rota[i].lerp(rota[i + 1], r / d)
			var dir := (rota[i + 1] - rota[i]).normalized()
			m.carro.global_position = m.mapa.no_chao(p, 0.45)
			m.carro.rotation = Vector3(0, atan2(dir.x, dir.z), 0)
			m.carro.linear_velocity = dir * 14.0
			if n % 120 == 0:
				print("pa ", n, " ", p.round(), " ", (ag - t0) / 1000, " s, pior quadro ", pior, " ms, ", Dados.graficos, " ", Dados.nivel_ultra)
				pior = 0
			if OS.has_environment("DROPS_FOTO") and n % 600 == 0:
				m.get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % str(n))
			return
		r -= d
	print("pa fim")
	m.get_tree().quit()
