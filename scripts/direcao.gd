extends RefCounted
## (31/12) DIREÇÃO: quanto o volante vira, quanto o pneu segura e a ajuda pra não rodar. O teclado é tudo ou nada, então quem
## dosa é aqui: o volante só vira até onde o pneu aguenta naquela velocidade (CURVA_G) e fica um pouco mais pesado quanto mais rápido.
## Antes, acelerar virando soltava a traseira em QUALQUER velocidade: toda ultrapassagem acima de 100 km/h rodava o carro.
## Freio de mão continua soltando a traseira (drift). Teste: DROPS_TESTE=estrada.
## força da curva com o volante todo virado, em g (arcade: carro de rua de verdade faz ~0,9): na cidade e em alta (acima de 130 km/h).
## (31/12e) era 1,45 em qualquer velocidade: o dono achou duro demais. Maior = vira mais
const CURVA_G := 2.0
const CURVA_G_ALTA := 1.65
const VOLTA := {"T": 1.0, "4": 0.55, "D": 0.0}         # quanto a traseira solta acelerando na curva, só DEVAGAR
var m: Node
var _solto := 0.0                    # depois do freio de mão a ajuda volta aos poucos: dá pra emendar o drift
var _carro: Node
var _inercia := 1500.0


func iniciar(main: Node) -> void:
	m = main


func carro_novo() -> void:
	_carro = m.carro
	_solto = 0.0
	var t: String = MotorDados.tracao(m.dados)
	for i in 4:                                              # a força do motor vai na roda que puxa de verdade
		m.rodas[i].use_as_traction = t == "4" or (t == "T") == (i >= 2)


## a força do motor é por roda: 4x4 divide entre as quatro
func divide() -> float:
	return 0.5 if MotorDados.tracao(m.dados) == "4" else 1.0


func passo(dt: float, vel: float, acel: float, mao: bool, curva: float) -> void:
	var c: VehicleBody3D = m.carro
	if c != _carro:
		carro_novo()
	var v := absf(vel)
	var plano := Vector3(c.linear_velocity.x, 0.0, c.linear_velocity.z)
	var de_lado := c.linear_velocity.dot(c.global_basis.x)
	var torto := atan2(absf(de_lado), maxf(v, 0.1)) if plano.length() > 4.0 else 0.0
	_solto = 1.0 if mao and v > 4.0 else move_toward(_solto, 0.0, dt / 0.9)
	var rapido := smoothstep(11.0, 24.0, plano.length())     # 40 a 86 km/h
	# volante
	var eixos := float(m.dados["axF"]) - float(m.dados["axR"])
	var antigo := lerpf(0.55, 0.16, clampf(v / 32.0, 0.0, 1.0))
	var g := lerpf(CURVA_G, CURVA_G_ALTA, smoothstep(15.0, 36.0, v))
	var cabe := atan(eixos * g * 9.8 / maxf(v * v, 1.0))
	var teto := lerpf(minf(antigo, cabe * 1.25), minf(antigo, cabe), rapido)
	teto = lerpf(teto, antigo, maxf(_solto, smoothstep(0.16, 0.4, torto)))      # de lado precisa de volante pra consertar
	var tempo := lerpf(0.18, 0.30, rapido) if curva != 0.0 else 0.22            # do centro até o fim: mais pesado em alta
	c.steering = move_toward(c.steering, curva * teto, dt * maxf(teto, 0.02) / tempo)
	# pneu
	var solta: float = VOLTA[MotorDados.tracao(m.dados)] * smoothstep(0.5, 0.8, absf(curva)) * (1.0 if acel > 0.0 and vel > 8.0 else 0.0) * (1.0 - rapido)
	for i in 4:
		var w: VehicleWheel3D = m.rodas[i]
		if i < 2:
			w.wheel_friction_slip = lerpf(2.4, 2.7, rapido)
		else:
			w.brake = 40.0 if mao else 0.0
			w.wheel_friction_slip = 0.9 if mao else lerpf(2.2, 3.3, rapido) - 0.7 * solta
	# ajuda: segura o giro que passar do que o volante pediu e tira a escorregada de lado
	var ajuda := rapido * (1.0 - _solto)
	if ajuda > 0.01 and not c.freeze and m.rodas.any(func(w): return w.is_in_contact()):
		var iv: Vector3 = c.get_inverse_inertia_tensor().y
		if iv.y > 0.0:
			_inercia = 1.0 / iv.y
		var quer := vel * tan(c.steering) / eixos
		var limite := g * 9.8 / maxf(plano.length(), 5.0)
		quer = clampf(quer, -limite, limite)
		var sobra := c.angular_velocity.y - quer
		c.apply_torque_impulse(Vector3.UP * -sobra * _inercia * (1.0 - exp(-dt * 7.0 * ajuda)))
