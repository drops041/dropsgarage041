extends RefCounted
## (28/12) o carro sobe a guia da rua refeita, entra na Drops, sai, e a pessoa anda na calçada. DROPS_TESTE=guia
## Mede altura, tombo e se parou preso.
var m: Node
var n := 0
var caso := -1
var maxt := 0.0
var maxv := 0.0
var p0 := Vector3.ZERO
var ymin := INF
var ymax := -INF
# [nome, x, z, graus do volante de frente (0 = pra +z/sul), quadros, a pé?]
var CASOS := [["entra na Drops", 658.2, 570.5, 0.0, 150], ["sobe a guia do pergolado", 667.0, 569.5, 0.0, 70], ["desce da calçada pra rua", 646.0, 577.0, 180.0, 90],
	["rua inteira (sentido oeste)", 703.0, 570.0, -90.9, 420], ["raspa na guia de lado", 690.0, 574.2, 75.0, 120],
	["Cid Campelo pro sul", 707.7, 395.0, 0.0, 520], ["Cid Campelo pro norte", 713.4, 618.0, 180.0, 520], ["entra no pátio do Drafael", 577.0, 470.5, 183.5, 60], ["sobe na calçada larga da Cid", 713.0, 556.0, 90.0, 60]]


func _init(main: Node) -> void:
	m = main


func passo() -> void:
	m.intro = 0.0
	var c: VehicleBody3D = m.carro
	if c == null:
		return
	n += 1
	if OS.has_environment("DROPS_FOTO"):
		var v := [["barracao", Vector3(655, 1.9, 568.5), Vector3(641, 1.6, 580)], ["frente", Vector3(640, 2.0, 570), Vector3(660, 2.0, 577)], ["longe", Vector3(668, 1.8, 569), Vector3(645, 1.8, 577)]]
		var i := int(n / 60.0) - 1
		if i >= v.size():
			m.get_tree().quit()
		elif i >= 0:
			m.cam_teste = Transform3D(Basis(), m.mapa.no_chao(v[i][1], v[i][1].y)).looking_at(m.mapa.no_chao(v[i][2], v[i][2].y))
			if n % 60 == 40:
				m.get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % v[i][0])
		return
	if caso < 0 or n > int(CASOS[caso][4]) + 40:
		if caso >= 0:
			m._acel_teste = 0.0
			print("gu ", CASOS[caso][0], ": andou %.1f m, tombo máx %.1f°, velocidade máx %.1f m/s, y %.2f..%.2f, parou em (%.1f, %.1f)" % [c.global_position.distance_to(p0), maxt, maxv, ymin, ymax, c.global_position.x, c.global_position.z])
		caso += 1
		n = 0
		if caso >= CASOS.size():
			print("gu altura da calçada: ", snappedf(m.mapa.altura(690.0, 576.0) - m.mapa.altura(690.0, 573.0), 0.001), " estacionados: ", m.find_children("*", "CarroVisual", true, false).size())
			m.get_tree().quit()
			return
		var k: Array = CASOS[caso]
		if m.pe:
			m.entrar_carro()
		m.teletransportar(m.mapa.no_chao(Vector3(k[1], 0, k[2]), 0.6), deg_to_rad(float(k[3])))
		maxt = 0.0; maxv = 0.0; ymin = INF; ymax = -INF
		return
	if n == 40:
		p0 = c.global_position
	if n > 40:
		m._acel_teste = 0.5
		maxt = maxf(maxt, rad_to_deg(c.global_basis.y.angle_to(Vector3.UP)))
		maxv = maxf(maxv, c.linear_velocity.length())
		ymin = minf(ymin, c.global_position.y)
		ymax = maxf(ymax, c.global_position.y)
