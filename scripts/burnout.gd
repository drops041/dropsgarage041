extends Node3D
## (31/12) BURNOUT: freio de mão puxado + acelerador com o carro parado. O carro fica no lugar, as rodas de TRAÇÃO giram em falso,
## sai fumaça, o pneu canta e a borracha fica no asfalto. Virando o volante ele roda no próprio eixo (zerinho). Soltou o freio de
## mão com o pé embaixo: sai patinando. Traseira, dianteira ou 4x4 conforme o carro (MotorDados.tracao).
## (31c) Andando, o freio de mão (drift) também solta fumaça e risca o chão com as rodas de trás, a pedido do dono.
## Quem chama é o main, a cada passo da física (passo). Fumaça é da placa de vídeo; a marca é um desenho só (MultiMesh).
const MARCAS := 1600
const GIRO_PNEU := 15.0              # velocidade do pneu patinando no talo (m/s)
const ZERINHO := {"T": 2.1, "D": 1.35, "4": 1.7}      # rad/s com o volante todo virado

var m: Node
var forca := 0.0                     # quanto está patinando (0..1)
var queimando := false               # freio de mão + acelerador, parado
var desliza := 0.0                   # drift: quanto a traseira está escorregando (0..1)
var trava := false                   # freio de mão travou a roda de trás (ela para de girar enquanto o carro anda)
var tracao := "D"
var extra := [0.0, 0.0]              # quanto cada eixo girou a mais que o chão [frente, trás] (rad)
var _vivo := false
var _larga := 0.0                    # saindo patinando: segundos que faltam
var _carro: Node
var _piv := Vector3.ZERO             # o ponto do carro que fica parado no chão
var _yaw := 0.0
var _w := 0.0
var _atrito_f := 2.1
var _fum: Array[GPUParticles3D] = []
var _fum_d: Array[GPUParticles3D] = []      # a do drift: mais fina e espalhada, um rastro em vez de nuvem
var _jeito: ParticleProcessMaterial
var _luz: OmniLight3D                # a lanterna acesa tingindo a fumaça de vermelho (só à noite, um carro que fumaça atrás)
var _mat: ShaderMaterial
var _mm: MultiMesh
var _no_mm: MultiMeshInstance3D
var _prox := 0
var _ult := {}                       # roda -> [ponto, índice da mancha parada, força dela]
var _aquece := 40                    # atrás da tela de carregamento: a placa já deixa pronta


func iniciar(main: Node) -> void:
	m = main
	var mt := ShaderMaterial.new()
	_mat = mt
	mt.shader = load("res://scripts/shaders/fumaca.gdshader")
	mt.set_shader_parameter("folha", load("res://imagens/efeitos/fumaca.png"))
	var q := QuadMesh.new()
	q.material = mt
	_jeito = ParticleProcessMaterial.new()
	_jeito.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_jeito.emission_box_extents = Vector3(0.10, 0.03, 0.12)
	_jeito.direction = Vector3(0, 0.42, -1)              # o pneu joga pra trás; dali ela enrola e sobe
	_jeito.spread = 34.0
	_jeito.initial_velocity_min = 1.0
	_jeito.initial_velocity_max = 3.6
	_jeito.gravity = Vector3(0, 0.62, 0)
	_jeito.damping_min = 1.3
	_jeito.damping_max = 2.2
	_jeito.angle_min = -180.0
	_jeito.angle_max = 180.0
	_jeito.angular_velocity_min = -28.0
	_jeito.angular_velocity_max = 28.0
	_jeito.lifetime_randomness = 0.45
	_jeito.anim_offset_min = 0.0
	_jeito.anim_offset_max = 1.0
	_jeito.scale_min = 0.75
	_jeito.scale_max = 1.35
	_jeito.scale_curve = _curva([[0.0, 0.3], [0.1, 0.85], [0.4, 1.9], [1.0, 3.3]], 3.5)
	_jeito.turbulence_enabled = true
	_jeito.turbulence_noise_strength = 0.55
	_jeito.turbulence_noise_scale = 2.4
	_jeito.turbulence_influence_min = 0.03
	_jeito.turbulence_influence_max = 0.09
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.05, 0.3, 0.65, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0.28), Color(1, 1, 1, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	_jeito.color_ramp = gt
	for i in 4:
		var p := GPUParticles3D.new()
		p.amount = 84 if Dados.graficos != "leve" else 40
		p.lifetime = 3.6
		p.emitting = false
		p.local_coords = false
		p.fixed_fps = 30
		p.randomness = 0.5
		p.process_material = _jeito
		p.draw_pass_1 = q
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.layers = 1 | 1 << 11
		p.visibility_aabb = AABB(Vector3(-9, -1, -11), Vector3(18, 8, 18))
		add_child(p)
		_fum.append(p)
	var jd: ParticleProcessMaterial = _jeito.duplicate()
	jd.emission_box_extents = Vector3(0.16, 0.04, 0.22)
	jd.spread = 48.0
	jd.initial_velocity_min = 0.4
	jd.initial_velocity_max = 1.8
	jd.inherit_velocity_ratio = 0.14                     # vai um tiquinho atrás do carro
	jd.scale_curve = _curva([[0.0, 0.5], [0.15, 1.15], [0.5, 2.0], [1.0, 3.0]], 3.5)
	var gd := Gradient.new()
	gd.offsets = PackedFloat32Array([0.0, 0.06, 0.35, 0.7, 1.0])
	gd.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.42), Color(1, 1, 1, 0.26), Color(1, 1, 1, 0.1), Color(1, 1, 1, 0.0)])
	var gdt := GradientTexture1D.new()
	gdt.gradient = gd
	jd.color_ramp = gdt
	for i in 2:
		var p: GPUParticles3D = _fum[2 + i].duplicate()
		p.process_material = jd
		p.amount = 120 if Dados.graficos != "leve" else 60
		p.lifetime = 2.2
		p.fixed_fps = 60                                 # a 50 km/h, 30 por segundo deixava bolinhas separadas
		add_child(p)
		_fum_d.append(p)
	_luz = OmniLight3D.new()
	_luz.light_color = Color(1.0, 0.09, 0.04)
	_luz.omni_range = 3.6
	_luz.omni_attenuation = 1.2
	_luz.light_specular = 0.0
	_luz.shadow_enabled = false
	_luz.visible = false
	_luz.light_cull_mask = 1 << 11                       # só a fumaça recebe: rua e poste não ficam vermelhos
	add_child(_luz)
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE
	var mm := ShaderMaterial.new()
	mm.shader = load("res://scripts/shaders/marca_pneu.gdshader")
	mm.render_priority = -1
	pm.material = mm
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = pm
	_mm.instance_count = MARCAS
	_mm.visible_instance_count = 0
	_no_mm = MultiMeshInstance3D.new()
	_no_mm.multimesh = _mm
	_no_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_no_mm.custom_aabb = AABB(Vector3(-6000, -300, -6000), Vector3(12000, 900, 12000))
	_no_mm.top_level = true
	add_child(_no_mm)


static func _curva(pts: Array, teto: float) -> CurveTexture:
	var c := Curve.new()
	c.max_value = teto
	for p in pts:
		c.add_point(Vector2(p[0], p[1]))
	var t := CurveTexture.new()
	t.curve = c
	return t


## a cada passo da física, com você dirigindo. Devolve quanto da força do motor vai pro chão (0 = tudo virou fumaça)
func passo(dt: float, vel: float, acel: float, mao: bool, curva: float) -> float:
	_vivo = true
	var c: VehicleBody3D = m.carro
	if c != _carro:
		_carro = c
		queimando = false
		_larga = 0.0
		forca = 0.0
		desliza = 0.0
		extra = [0.0, 0.0]
		_ult.clear()
		_atrito_f = m.rodas[0].wheel_friction_slip
		tracao = MotorDados.tracao(m.dados)
		_mat.set_shader_parameter("forte", 1.3 if tracao == "D" else 0.9)      # na frente o carro esconde metade: mais cheia
	var no_chao: bool = not c.freeze and m.elev_y < 0.02 and m.rolo_vel == 0.0 and c.global_basis.y.y > 0.7 and m.rodas.any(func(w): return w.is_in_contact())
	var chao_v := Vector2(c.linear_velocity.x, c.linear_velocity.z).length()
	var motor := 1.0
	if queimando:
		if not mao or acel < 0.2 or not no_chao or chao_v > 7.0:
			queimando = false
			if not mao and acel >= 0.2 and forca > 0.3 and no_chao:
				_larga = 1.25 * forca
	elif mao and acel > 0.25 and no_chao:
		if chao_v < 2.2:
			queimando = true
			_larga = 0.0
			_w = 0.0
			_marcar_lugar()
		else:
			motor = smoothstep(1.5, 5.0, absf(vel))        # quase parando de freio de mão e pé embaixo: para e vira burnout
	var quer := 0.0
	if queimando:
		motor = 0.0
		quer = clampf(acel, 0.35, 1.0)
		_segurar(curva)
	elif _larga > 0.0:
		_larga = _larga - dt if acel > 0.2 and no_chao else 0.0
		quer = clampf(_larga * 1.1, 0.0, 1.0)
		motor = 0.8
	for i in 4:                                           # rodando em falso a roda não segura o carro
		var w: VehicleWheel3D = m.rodas[i]
		if queimando:
			w.wheel_friction_slip = 0.25
			w.brake = 0.0
		elif i < 2:
			w.wheel_friction_slip = _atrito_f
		elif _larga > 0.0 and tracao == "T":
			w.wheel_friction_slip = 1.25                       # a traseira dá aquela rebolada na saída
	if queimando or _larga > 0.0:
		c.sleeping = false                                # parado muito tempo a física "dorme" e não sente o motor
	forca = move_toward(forca, quer, dt * (2.4 if quer > forca else 2.8))
	_drift(c, dt, acel, mao, no_chao, chao_v)
	return motor


## começa no freio de mão e continua enquanto a traseira ainda vem de lado. Curva normal não solta fumaça
func _drift(c: VehicleBody3D, dt: float, acel: float, mao: bool, no_chao: bool, v: float) -> void:
	var alvo := 0.0
	trava = false
	if not queimando and _larga <= 0.0 and no_chao and v > 2.5 and (m.rodas[2].is_in_contact() or m.rodas[3].is_in_contact()):
		var tras := c.linear_velocity + c.angular_velocity.cross(c.global_basis.z * float(m.dados["axR"]))
		var lado := absf(tras.dot(c.global_basis.x))
		if mao:
			alvo = clampf(v / 13.0, 0.25, 1.0) * (0.4 + 0.6 * clampf(lado / 4.5, 0.0, 1.0))
			trava = tracao == "D" or acel < 0.3                # traseira com o pé embaixo: gira em vez de travar
		elif desliza > 0.05 and lado > 1.8:
			alvo = clampf((lado - 1.2) / 5.0, 0.0, 0.8)
	desliza = move_toward(desliza, alvo, dt * (6.0 if alvo > desliza else 3.5))


## o eixo que NÃO traciona fica onde está; o volante roda o carro em volta dele. Só empurrão, nunca escrever a velocidade (ver _freio_de_mao)
func _pivo() -> Vector3:
	var z := 0.0
	match tracao:
		"T": z = float(m.dados["axF"])
		"D": z = float(m.dados["axR"])
		_: z = (float(m.dados["axF"]) + float(m.dados["axR"])) / 2.0
	return m.carro.global_transform * Vector3(0, 0, z)


func _marcar_lugar() -> void:
	_piv = _pivo()
	_yaw = m.carro.global_basis.get_euler().y


func _segurar(curva: float) -> void:
	var c: VehicleBody3D = m.carro
	var p := _pivo()
	var giro := c.global_basis.get_euler().y
	if Vector2(p.x - _piv.x, p.z - _piv.z).length() > 0.6:                    # empurraram o carro
		_piv = p
	if absf(wrapf(_yaw - giro, -PI, PI)) > 0.35:                             # encostou num muro ou poste: não força
		_yaw = giro
		_w *= 0.5
	var dt := get_physics_process_delta_time()
	_w = move_toward(_w, clampf(curva, -1.0, 1.0) * float(ZERINHO[tracao]) * smoothstep(0.35, 0.9, forca), dt * 3.0)
	_yaw += _w * dt
	var w := _w + clampf(wrapf(_yaw - giro, -PI, PI) * 6.0, -0.6, 0.6)
	var braco := c.global_transform * c.center_of_mass - p
	var quer := Vector3.UP.cross(Vector3(braco.x, 0, braco.z)) * w
	var falta := (Vector2(_piv.x - p.x, _piv.z - p.z) * 6.0).limit_length(0.6)
	var v := c.linear_velocity
	c.apply_central_impulse(Vector3(quer.x + falta.x - v.x, 0.0, quer.z + falta.y - v.z).limit_length(2.0) * c.mass * 0.6)
	c.apply_torque_impulse(Vector3.UP * clampf(w - c.angular_velocity.y, -1.5, 1.5) * c.mass * 0.9)


func traciona(i: int) -> bool:
	return tracao == "4" or (tracao == "T") == (i >= 2)


func _physics_process(dt: float) -> void:
	if m == null or m.carro == null or m.visual == null:
		return
	if not _vivo:                                        # desceu do carro, abriu o mapa, foto, oficina: para na hora
		queimando = false
		_larga = 0.0
		forca = move_toward(forca, 0.0, dt * 4.0)
		desliza = move_toward(desliza, 0.0, dt * 4.0)
		trava = false
	_vivo = false
	efeitos(dt)


func efeitos(dt: float) -> void:
	var vis: Node3D = m.visual
	var r: float = vis.raio()
	for e in 2:
		if traciona(e * 2):
			extra[e] += forca * GIRO_PNEU / maxf(r, 0.1) * dt
	if trava:
		extra[1] -= m.carro.linear_velocity.dot(m.carro.global_basis.z) / maxf(r, 0.1) * dt
	elif desliza > 0.05 and tracao != "D":
		extra[1] += desliza * 7.0 / maxf(r, 0.1) * dt
	var t: Transform3D = m.corpo_vis.global_transform if m.corpo_vis else m.carro.global_transform
	if _aquece > 0:
		_aquece -= 1
		for p in _fum + _fum_d:
			p.global_transform = Transform3D(t.basis.orthonormalized(), t.origin)
			p.amount_ratio = 0.05
			p.emitting = _aquece > 0
		if _aquece == 39:
			_carimbar(t.origin + Vector3(0, 0.05, 0), t.basis.z * 0.2, 0.2, 0.01, 1.0)
		return
	if forca < 0.02 and desliza < 0.02:
		forca = 0.0 if not queimando and _larga <= 0.0 else forca
		for p in _fum + _fum_d:
			p.emitting = false
		_luz.visible = false
		_ult.clear()
		return
	m.tremor = maxf(m.tremor, 0.05 * forca)
	var atras := maxf(forca if tracao != "D" else 0.0, desliza)
	_luz.visible = atras > 0.05 and Hora.noite()
	if _luz.visible:
		_luz.global_position = t * Vector3(0, 0.62, vis.tras_z - 0.35)
		_luz.light_energy = 0.4 * atras * randf_range(0.92, 1.05)
	for i in 4:
		var f := forca if traciona(i) else 0.0
		var d := desliza if i >= 2 and m.rodas.size() > 3 and m.rodas[i].is_in_contact() else 0.0
		var solta := maxf(f, d) > 0.1
		_fum[i].emitting = f > 0.1
		if i >= 2:
			_fum_d[i - 2].emitting = d > 0.1
		if not solta:
			_ult.erase(i)
			continue
		_fum[i].amount_ratio = clampf(f * (0.62 if tracao == "4" else 1.0), 0.08, 1.0)
		var frente := i < 2
		var x: float = (-1.0 if i % 2 == 0 else 1.0) * vis.x_roda_eixo(frente, m.rebaixo if frente else m.rebaixo_t)
		var z := float(m.dados["axF"] if frente else m.dados["axR"])
		var pe := t * Vector3(x, float(m._susp["y"][i]) - r, z)
		var abre := (0.75 if frente else 0.28) * (1.0 if i % 2 == 0 else -1.0)      # na frente ela sai pelos lados do para-lama, senão o carro esconde
		_fum[i].global_transform = Transform3D(t.basis.orthonormalized() * Basis(Vector3.UP, abre), pe + t.basis * Vector3(0, 0.10, -r * 0.55))
		if i >= 2:
			_fum_d[i - 2].amount_ratio = clampf(d, 0.15, 1.0)
			_fum_d[i - 2].global_transform = Transform3D(t.basis.orthonormalized(), pe + t.basis * Vector3(0, 0.14, -r * 0.4))
		_borracha(i, pe, t, dt, maxf(f, 0.45 + 0.55 * d if d > 0.1 else 0.0))


## a marca: andando vira risco; parado, uma mancha que vai escurecendo
func _borracha(i: int, pe: Vector3, t: Transform3D, dt: float, f: float) -> void:
	var larg := 0.17
	if not _ult.has(i):
		_ult[i] = [pe, -1, 0.0]
	var u: Array = _ult[i]
	var d: Vector3 = pe - u[0]
	if d.length() > 1.5:
		_ult[i] = [pe, -1, 0.0]
		return
	var anda: float = m.carro.linear_velocity.length()
	if d.length() > clampf(anda * 0.03, 0.09, 0.45):                 # rápido: pedaço mais comprido, pra marca durar mais no chão
		var de_lado := 1.0 - absf(d.normalized().dot(t.basis.z.normalized()))
		_carimbar((u[0] + pe) / 2.0, d, larg * (1.0 + 0.5 * de_lado), randf_range(0.56, 0.76) * clampf(f * 1.3, 0.0, 1.0), 0.0)
		_ult[i] = [pe, -1, 0.0]
		return
	if anda > 1.5:                                                   # ainda no meio de um pedaço
		return
	u[2] = minf(0.85, float(u[2]) + f * dt * 0.7)
	if int(u[1]) < 0:
		u[1] = _carimbar(pe, t.basis.z * 0.36, larg, float(u[2]), 1.0)
	else:
		_mm.set_instance_custom_data(u[1], Color(u[2], 1.0, 0, 0))


func _carimbar(meio: Vector3, ao_longo: Vector3, larg: float, quanto: float, mancha: float) -> int:
	var i := _prox
	_prox = (_prox + 1) % MARCAS
	var cima: Vector3 = m.carro.global_basis.y.normalized()
	var x := cima.cross(ao_longo).normalized() * larg
	_mm.set_instance_transform(i, Transform3D(Basis(x, cima, ao_longo), meio + cima * 0.012))
	_mm.set_instance_custom_data(i, Color(quanto, mancha, 0, 0))
	_mm.visible_instance_count = maxi(_mm.visible_instance_count, i + 1)
	return i
