extends RefCounted
## (31/12) burnout: freio de mão + acelerador parado. Mede se o carro fica no lugar, que roda gira, o zerinho, a saída patinando,
## o som, a turbina e o custo. DROPS_TESTE=burnout
var m: Node
var n := 0
var fase := 0
var r := {}
const CARROS := [["saveirog5", 0], ["chevette", 3], ["rs6", 0], ["opala", 0], ["uno", 0], ["hilux", 0], ["id4", 0], ["upa", 3]]
var ONDE := Vector3(700, 0, 571.6)          # vira o pátio do galpão, que é aberto
var YAW := 0.0

func _init(main: Node) -> void:
	m = main

func _giro(i: int) -> float:
	return float(m._susp["giro"]) + float(m._susp["extra"][i])

func passo() -> void:
	n += 1
	if n == 5: m.intro = 0.0
	if n < 40: return
	if n == 40:
		ONDE = m.role.hx * Vector3(-14, 0, 40)
		YAW = m.role.hx.basis.get_euler().y + PI / 2.0
	if fase >= CARROS.size() + 10:
		_drift()
		return
	var k := (n - 40) % 900
	if k == 0:
		if fase >= CARROS.size():
			fase = CARROS.size() + 10
			nd = 0
			return
		Dados.idx = Dados.indice_de(CARROS[fase][0])
		Dados.mudar("motor", CARROS[fase][1])
		m.mapa.carregar_perto(ONDE)
		m._criar_carro(m.mapa.no_chao(ONDE, 0.3), YAW)
		m.pe = false
		r = {}
	if k == 110:                                         # parou de balançar: começa
		r["p0"] = m.carro.global_position
		r["yaw0"] = m.carro.global_basis.get_euler().y
		r["y0"] = m.carro.global_position.y
		r["f0"] = [_giro(0), _giro(1)]
		r["longe"] = 0.0
		r["tus"] = m.ronco.flutters
		Input.action_press("freio_mao")
		m._acel_teste = 1.0
	if k > 110 and k <= 290:
		r["longe"] = maxf(r["longe"], Vector2(m.carro.global_position.x - r["p0"].x, m.carro.global_position.z - r["p0"].z).length())
	if k == 290:
		r["rodou"] = [(_giro(0) - r["f0"][0]) / TAU, (_giro(1) - r["f0"][1]) / TAU]
		r["fum"] = m.queima._fum.map(func(p): return int(p.emitting))
		r["torto"] = rad_to_deg(wrapf(m.carro.global_basis.get_euler().y - r["yaw0"], -PI, PI))
		r["som"] = "pneu %.0f dB tom %.2f, motor %d rpm" % [m.som_pneu.volume_db, m.som_pneu.pitch_scale, m.ronco.rpm]
		r["afundou"] = (m.carro.global_position.y - r["y0"]) * 100.0
		r["pivo0"] = m.queima._pivo()
		r["voltas"] = 0.0
		r["ya"] = m.carro.global_basis.get_euler().y
		r["pl"] = 0.0
		m._vira_teste = 1.0
	if k > 290 and k <= 470:
		var y: float = m.carro.global_basis.get_euler().y
		r["voltas"] += wrapf(y - r["ya"], -PI, PI)
		r["ya"] = y
		var pv: Vector3 = m.queima._pivo()
		r["pl"] = maxf(r["pl"], Vector2(pv.x - r["pivo0"].x, pv.z - r["pivo0"].z).length())
	if k == 470:
		m._vira_teste = 0.0
		r["marcas"] = m.queima._mm.visible_instance_count
	if k == 520:
		m.carro.global_transform = Transform3D(Basis(Vector3.UP, YAW), m.mapa.no_chao(ONDE, 0.25)); m.carro.linear_velocity = Vector3.ZERO; m.carro.angular_velocity = Vector3.ZERO
	if k == 640:
		Input.action_release("freio_mao")                    # solta o freio de mão com o pé embaixo
		r["sai"] = 0
	if k > 640 and k < 780:
		if m.queima.forca > 0.1: r["sai"] += 1
		if k == 700: r["v1"] = m.carro.linear_velocity.length() * 3.6
	if k == 780:
		r["v2"] = m.carro.linear_velocity.length() * 3.6
		r["dep"] = m.queima.forca
		m._acel_teste = 0.0
	if k == 800:
		m._criar_carro(m.mapa.no_chao(ONDE, 0.3), YAW)
	if k == 830:
		Input.action_press("freio_mao"); m._acel_teste = 1.0
	if k == 880:
		m._acel_teste = 0.0; Input.action_release("freio_mao")
	if k == 899:
		print("bo %-9s %s | parado: andou %.2f m, torceu %.1f°, afundou %.1f cm | rodas deram frente %.1f trás %.1f voltas, fumaça %s | zerinho %.2f volta em 3 s, pivô saiu %.2f m, marcas %d | saída: %d km/h em 1 s, %d em 2,3 s, patinou %.1f s, sobrou %.2f | %s | tus %d | atrito %.2f %.2f" % [CARROS[fase][0], m.queima.tracao, r["longe"], r["torto"], r["afundou"], r["rodou"][0], r["rodou"][1], r["fum"], r["voltas"] / TAU, r["pl"], r["marcas"],
			r["v1"], r["v2"], r["sai"] / 60.0, r["dep"], r["som"], m.ronco.flutters - int(r["tus"]), m.rodas[0].wheel_friction_slip, m.rodas[2].wheel_friction_slip])
		fase += 1

## freio de mão andando: [carro, volante, pé]. Tem que fumaçar e riscar só atrás, travar a roda de trás e parar sozinho
const DRIFTS := [["saveirog5", 1.0, 0.0], ["saveirog5", 0.0, 0.0], ["chevette", 1.0, 1.0], ["golfgti", -1.0, 1.0], ["saveirog5", 1.0, 1.0, "sem"]]
var nd := 0
func _drift() -> void:
	var k := nd % 420
	var q := nd / 420
	nd += 1
	if q >= DRIFTS.size():
		_fora()
		return
	var cs: Array = DRIFTS[q]
	if k == 0:
		Input.action_release("freio_mao"); m._acel_teste = 0.0; m._vira_teste = 0.0
		Dados.idx = Dados.indice_de(cs[0])
		m._criar_carro(m.mapa.no_chao(ONDE, 0.3), YAW)
		r = {"maior": 0.0, "fr": 0, "tr": 0, "antes": 0, "solta": 0, "fim": -1, "lado": 0.0}
	if k == 90:
		m.carro.linear_velocity = m.carro.global_basis.z * 15.0
	if k == 95:
		m.queima._mm.visible_instance_count = 0; m.queima._prox = 0
		if cs.size() < 4: Input.action_press("freio_mao")
		m._acel_teste = cs[2]; m._vira_teste = cs[1]
		r["g"] = [_giro(0), _giro(1)]
	if k > 95 and k <= 180:
		r["maior"] = maxf(r["maior"], m.queima.desliza)
		r["fr"] += int(m.queima._fum[0].emitting) + int(m.queima._fum[1].emitting)
		r["tr"] += int(m.queima._fum_d[0].emitting) + int(m.queima._fum_d[1].emitting)
		r["lado"] = maxf(r["lado"], absf(m.carro.linear_velocity.dot(m.carro.global_basis.x)))
	if k == 180:
		r["gd"] = [(_giro(0) - r["g"][0]) / TAU, (_giro(1) - r["g"][1]) / TAU]
		r["v"] = m.carro.linear_velocity.length() * 3.6
		r["mc"] = m.queima._mm.visible_instance_count
		Input.action_release("freio_mao"); m._acel_teste = 0.0; m._vira_teste = 0.0
	if k > 180 and r["fim"] < 0 and m.queima.desliza < 0.02: r["fim"] = k - 180
	if k == 419:
		print("bo drift %-9s volante %+.0f pé %.0f %s: escorregou até %.2f (lado %.1f m/s), fumaça frente %d trás %d passos, rodas frente %.1f trás %.1f voltas, %d riscos, %d km/h em 1,4 s, fumaça acabou %.1f s depois" % [cs[0], cs[1], cs[2], "SEM freio de mão" if cs.size() > 3 else "", r["maior"], r["lado"], r["fr"], r["tr"], r["gd"][0], r["gd"][1], r["mc"], r["v"], r["fim"] / 60.0])

## desceu do carro no meio do burnout, e o custo da conta
func _fora() -> void:
	var a := Time.get_ticks_usec()
	for q in 600:
		m.queima.passo(1.0 / 60.0, 0.0, 1.0, true, 0.3)
		m.queima.forca = 1.0
		m.queima.efeitos(1.0 / 60.0)
	print("bo custo: %.0f us por passo" % ((Time.get_ticks_usec() - a) / 600.0))
	m.queima._vivo = false
	for q in 40: m.queima._physics_process(1.0 / 60.0); m.queima._vivo = false
	print("bo largou no meio: força %.2f, fumaça %s" % [m.queima.forca, m.queima._fum.map(func(p): return int(p.emitting))])
	m.get_tree().quit()
