extends RefCounted
## (24/12) "macaco": aperta tudo ao acaso dentro da oficina por uns minutos e avisa se o carro virar número inválido (NaN),
## caiu do mapa ou ficou preso. DROPS_TESTE=macaco  DROPS_SEMENTE=1  DROPS_MINUTOS=3
var m: Node
var r := RandomNumberGenerator.new()
var t := 0
var dur := 60 * 60 * int(OS.get_environment("DROPS_MINUTOS") if OS.has_environment("DROPS_MINUTOS") else "3")
var feito: Array = []
var ruim := 0
var _voou := false
var _anel: Array = []
var _ant := Transform3D()
var _vant := Vector3.ZERO


func _init(main: Node) -> void:
	m = main
	r.seed = int(OS.get_environment("DROPS_SEMENTE")) if OS.has_environment("DROPS_SEMENTE") else 1


func anota(o: String) -> void:
	feito.append("%d %s" % [t, o])
	if feito.size() > 12:
		feito.pop_front()


func passo() -> void:
	t += 1
	if t == 20:
		m.intro = 0.0
	if t < 60 or m.carro == null:
		return
	var c: VehicleBody3D = m.carro
	var x := c.global_transform
	var ws := ""
	for w in m.rodas:
		ws += "%s%s%s " % ["T" if w.is_in_contact() else ".", w.get_contact_body().name if w.get_contact_body() else "-", str(w.get_contact_normal().snapped(Vector3.ONE * 0.01)) if w.is_in_contact() else ""]
	var sd := PhysicsServer3D.body_get_direct_state(c.get_rid())
	ws += " II %s EIX %s TD %s IT %s CM %s sono %s" % [sd.inverse_inertia, sd.principal_inertia_axes, sd.total_angular_damp, sd.inverse_inertia_tensor, sd.center_of_mass_local, c.sleeping]
	_anel.append("%d l %s v %s w %s fr %s pe %s h %.3f and %s ativo %s | %s" % [t, m.oficina.local(x.origin).snapped(Vector3.ONE * 0.001), c.linear_velocity.snapped(Vector3.ONE * 0.001), c.angular_velocity.snapped(Vector3.ONE * 0.001), c.freeze, m.pe, m.oficina.elev.h, m.oficina.elev.andando, m.oficina.elev.ativo, ws])
	if _anel.size() > 5:
		_anel.pop_front()
	# jogado longe: salto grande de velocidade sem ser teleporte
	var lp: Vector3 = m.oficina.local(x.origin)
	if ruim == 0 and not _voou and (c.linear_velocity.length() > 30.0 or lp.y < -6.0 or lp.y > 14.0):
		_voou = true
		print("mc VOOU passo ", t, " | ", feito)
		for a in _anel:
			print("mc    ", a)
	if not (x.origin.is_finite() and x.basis.x.is_finite() and x.basis.y.is_finite() and c.linear_velocity.is_finite() and c.angular_velocity.is_finite()):
		ruim += 1
		if ruim == 1:
			var l: Vector3 = m.oficina.local(_ant.origin)
			print("mc NaN no passo ", t, " vel ", c.linear_velocity, " giro ", c.angular_velocity, " | antes: local ", l, " vel ", _vant, " h ", m.oficina.elev.h, " andando ", m.oficina.elev.andando,
				" ativo ", m.oficina.elev.ativo, " passos ", m.oficina.elev._passos, " dina ", m.oficina.dina.ativo, " a pé ", m.pe, " preso ", c.freeze, " | ", feito)
			for a in _anel:
				print("mc    ", a)
			m.get_tree().quit()
		return
	_ant = x
	_vant = c.linear_velocity
	if t > dur:
		print("mc fim sem NaN, ", t, " passos, semente ", r.seed, " local ", m.oficina.local(x.origin).snapped(Vector3.ONE * 0.1))
		m.get_tree().quit()
		return
	if t % 12 == 0:
		var l2: Vector3 = m.oficina.local(x.origin)
		m._acel_teste = 1.0 if r.randf() < 0.55 else 0.0
		m._vira_teste = r.randf_range(-1.0, 1.0) if r.randf() < 0.6 else 0.0
		if r.randf() < 0.35:
			Input.action_press("frear")
		else:
			Input.action_release("frear")
		if r.randf() < 0.1:
			Input.action_press("freio_mao")
		else:
			Input.action_release("freio_mao")
		var k := r.randf()
		if k < 0.06:
			anota("G em %s" % l2.snapped(Vector3.ONE * 0.1)); tecla(KEY_G)
		elif k < 0.09:
			anota("T em %s" % l2.snapped(Vector3.ONE * 0.1)); tecla(KEY_T)
		elif k < 0.11:
			anota("F em %s" % l2.snapped(Vector3.ONE * 0.1)); tecla(KEY_F)
		elif k < 0.15:
			anota("E '%s'" % m.oficina._acao); tecla(KEY_E)
		elif k < 0.16:
			anota("ESC"); tecla(KEY_ESCAPE)
		elif k < 0.17:
			anota("volta pro salão")
			m.oficina.elev._passos = []
			if not m.oficina.elev.ativo and not m.oficina.elev.andando and not m.oficina.dina.ativo and not m.pe:
				c.linear_velocity = Vector3.ZERO
				c.global_transform = Transform3D(Basis(Vector3.UP, r.randf() * TAU), m.mapa.drops_ponto(Vector3(r.randf_range(1.0, 6.5), 0.5 if r.randf() < 0.6 else 5.2, r.randf_range(16.0, 25.0))))
		m.oficina.dina.teste_gas = m._acel_teste
		if r.randf() < 0.1:
			m.ar_alvo = r.randf_range(-8.0, 14.0)
			m.ar_alvo_t = r.randf_range(-8.0, 14.0)
		if r.randf() < 0.008 and not m.oficina.dina.ativo and not m.oficina.elev.ativo and not m.oficina.elev.andando and not m.pe:
			Dados.proximo_carro(1)
			m._criar_carro(c.global_position + Vector3.UP * 0.8, c.rotation.y)
			anota("troca carro " + str(Dados.carro()["id"]))
	if m.pe and m.pessoa and t % 40 == 0 and r.randf() < 0.5:
		var onde: Vector3 = m.mapa.drops_ponto(Vector3(r.randf_range(0.5, 7.6), 0.2 if r.randf() < 0.5 else 4.9, r.randf_range(14.0, 27.8)))
		if onde.distance_to(c.global_position) > 3.5:       # não põe a pessoa dentro do carro (isso o jogo nunca faz, e o carro voa)
			m.pessoa.global_position = onde


func tecla(k: int) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k as Key
	e.keycode = k as Key
	e.pressed = true
	Input.parse_input_event(e)
	var s := e.duplicate() as InputEventKey
	s.pressed = false
	Input.parse_input_event(s)
