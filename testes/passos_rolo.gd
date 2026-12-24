extends RefCounted
## (24/12) entra e sai do dinamômetro pelas TECLAS (T, W, F, ESC), em momentos ao acaso, com vários carros, e depois anda.
## Foi assim que o jogo congelava ao sair do rolo. DROPS_TESTE=rolo  DROPS_SEMENTE=1  DROPS_VOLTAS=12
const CARROS := ["saveirog5", "golfgti", "f150", "id4", "jetta", "saveirog5"]
var m: Node
var r := RandomNumberGenerator.new()
var volta := 0
var passo_ := 0
var espera := 60
var ruim := 0
var preso := 0
var _p0 := Vector3.ZERO


func _init(main: Node) -> void:
	m = main
	r.seed = int(OS.get_environment("DROPS_SEMENTE")) if OS.has_environment("DROPS_SEMENTE") else 1


func passo() -> void:
	m.intro = 0.0
	var c: VehicleBody3D = m.carro
	if c == null:
		return
	if not (c.global_position.is_finite() and c.linear_velocity.is_finite() and c.angular_velocity.is_finite()):
		ruim += 1
		if ruim == 1:
			print("rl NÚMERO INVÁLIDO na volta ", volta, " etapa ", passo_, " carro ", Dados.carro()["id"])
	if ruim > 5:
		m.get_tree().quit()
		return
	espera -= 1
	if espera > 0:
		return
	var dn: Dinamometro = m.oficina.dina
	match passo_:
		0:
			if volta >= (int(OS.get_environment("DROPS_VOLTAS")) if OS.has_environment("DROPS_VOLTAS") else 12):
				print("rl fim: ", volta, " voltas, inválido ", ruim, ", ficou preso ", preso)
				m.get_tree().quit()
				return
			var id: String = CARROS[volta % CARROS.size()]
			var dx: Transform3D = m.mapa.drops_xf
			var ez: Vector3 = dx.basis * Vector3(0, 0, 1)
			Dados.idx = Dados.indice_de(id)
			m._criar_carro(m.mapa.drops_ponto(Vector3(r.randf_range(0.0, 3.0), SegundoAndar.Y + 0.6, r.randf_range(18.5, 21.0))), atan2(ez.x, ez.z) + r.randf_range(-0.4, 0.4))
			m.ar_alvo = r.randf_range(-6.0, 12.0)
			m.ar_alvo_t = m.ar_alvo
			espera = 90 + r.randi() % 30
		1:
			tecla(KEY_T)
			espera = 6
		2:
			if not dn.ativo:
				print("rl volta ", volta, " não começou: '", m.toast_l.text, "' botão ", dn._botao_carro.visible)
				passo_ = -1
				volta += 1
			espera = [20, 150, 260, 400, 700][r.randi() % 5]        # sai subindo, pronto, puxando ou no resultado
			dn.teste_gas = 1.0 if r.randf() < 0.75 else 0.0
		3:
			print("rl volta ", volta, " ", Dados.carro()["id"], ": sai no estado ", dn.estado, " giro ", int(dn.giro))
			tecla([KEY_F, KEY_ESCAPE][r.randi() % 2])
			espera = 1 + r.randi() % 3
		4:
			dn.teste_gas = -1.0
			espera = 100
		5:
			_p0 = m.oficina.local(m.oficina._centro_carro())
			if dn.ativo or c.freeze or m.pe:
				print("rl   NÃO SOLTOU: ativo ", dn.ativo, " preso ", c.freeze, " a pé ", m.pe)
			if c.global_basis.y.y < 0.95 or absf(_p0.y - SegundoAndar.Y) > 0.6 or c.linear_velocity.length() > 0.6:
				print("rl   ESTRANHO parado: ", _p0.snapped(Vector3.ONE * 0.01), " vel ", c.linear_velocity.length(), " em pé ", c.global_basis.y.y)
			if m.oficina.elev._preto.color.a > 0.0 or m.rolo_y != 0.0:
				print("rl   SOBROU tela escura ", m.oficina.elev._preto.color.a, " rolo_y ", m.rolo_y)
			if volta % 2 == 0:
				Input.action_press("frear")                                # ré
			else:
				m._acel_teste = 1.0
			m._vira_teste = 0.5
			espera = 100 if volta % 2 == 0 else 45
		6:
			var p: Vector3 = m.oficina.local(m.oficina._centro_carro())
			Input.action_release("frear")
			m._acel_teste = 0.0
			m._vira_teste = 0.0
			print("rl   ", "de ré" if volta % 2 == 0 else "pra frente", " andou ", snappedf(p.distance_to(_p0), 0.1), " m -> ", p.snapped(Vector3.ONE * 0.1), " vel ", snappedf(c.linear_velocity.length(), 0.1), " giro ", snappedf(c.angular_velocity.length(), 0.01))
			if p.distance_to(_p0) < 0.8:
				preso += 1
				print("rl   PRESO")
			volta += 1
			passo_ = -1
			espera = 5
	passo_ += 1


func tecla(k: int) -> void:
	for ap in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k as Key
		e.keycode = k as Key
		e.pressed = ap
		Input.parse_input_event(e)
