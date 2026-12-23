class_name Wap
## (23/12) LAVADORA DE ALTA PRESSÃO: a máquina (corpo amarelo e preto, rodas, mangueira enrolada) e a lança com o canhão de
## espuma. A lança aponta pra +Y, como as outras ferramentas; o punho é igual ao da pistola de pintura.

const BICO := 0.6                    # m do punho até a ponta


static func lanca() -> Node3D:
	var r := Node3D.new()
	r.name = "wap_lanca"
	var preto := Ferramenta._mat(Color(0.05, 0.05, 0.055), 0.2, 0.5)
	var amarelo := Ferramenta._mat(Color(1.0, 0.83, 0.0), 0.1, 0.4)
	var aco := Ferramenta._mat(Color(0.72, 0.73, 0.75), 1.0, 0.25)
	var latao := Ferramenta._mat(Color(0.85, 0.62, 0.25), 0.9, 0.3)
	var punho := Node3D.new()
	punho.name = "punho"
	punho.position = Vector3(0, 0.0, 0.0)
	punho.rotation.x = 0.26
	r.add_child(punho)
	Ferramenta._caixa(punho, Vector3(0.03, 0.042, 0.12), Vector3(0, -0.002, -0.055), preto)            # cabo
	Ferramenta._caixa(punho, Vector3(0.012, 0.012, 0.06), Vector3(0, 0.032, -0.035), amarelo)          # gatilho
	Ferramenta._cil(r, 0.026, 0.2, Vector3(0, 0.06, 0.035), Vector3.UP, preto)                         # corpo
	Ferramenta._cil(r, 0.028, 0.03, Vector3(0, 0.13, 0.035), Vector3.UP, amarelo)
	Ferramenta._cil(r, 0.0095, 0.36, Vector3(0, 0.34, 0.035), Vector3.UP, aco)                         # tubo
	Ferramenta._cil(r, 0.018, 0.07, Vector3(0, 0.53, 0.035), Vector3.UP, latao)                        # canhão de espuma
	Ferramenta._cil(r, 0.024, 0.045, Vector3(0, 0.575, 0.035), Vector3.UP, preto, 0.017)
	var vidro := Ferramenta._mat(Color(0.95, 0.97, 1.0, 0.55), 0.0, 0.1)                              # garrafa do shampoo
	vidro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	Ferramenta._cil(r, 0.043, 0.13, Vector3(0, 0.5, -0.055), Vector3.BACK, vidro)
	Ferramenta._cil(r, 0.039, 0.08, Vector3(0, 0.5, -0.078), Vector3.BACK, Ferramenta._mat(Color(0.95, 0.4, 0.65), 0.0, 0.3))
	Ferramenta._cil(r, 0.02, 0.03, Vector3(0, 0.51, 0.015), Vector3.BACK, preto)
	Ferramenta._cil(punho, 0.013, 0.05, Vector3(0, -0.002, -0.135), Vector3.BACK, latao)               # engate da mangueira
	var b := Node3D.new()
	b.name = "bico"
	b.position = Vector3(0, BICO, 0.035)
	r.add_child(b)
	return r


## a máquina no canto da cabine. Filho "lanca" = a lança encaixada do lado (some quando está na mão). +Z = frente
static func maquina() -> Node3D:
	var r := Node3D.new()
	r.name = "wap"
	var preto := Ferramenta._mat(Color(0.05, 0.05, 0.055), 0.2, 0.5)
	var amarelo := Ferramenta._mat(Color(1.0, 0.8, 0.0), 0.1, 0.35)
	var cinza := Ferramenta._mat(Color(0.3, 0.31, 0.33), 0.3, 0.5)
	Ferramenta._caixa(r, Vector3(0.36, 0.42, 0.34), Vector3(0, 0.33, 0), amarelo)
	Ferramenta._caixa(r, Vector3(0.38, 0.1, 0.36), Vector3(0, 0.15, 0), preto)
	Ferramenta._caixa(r, Vector3(0.3, 0.16, 0.02), Vector3(0, 0.4, 0.175), preto)
	for i in 5:
		Ferramenta._caixa(r, Vector3(0.26, 0.008, 0.012), Vector3(0, 0.35 + i * 0.026, 0.187), cinza)
	Ferramenta._cil(r, 0.03, 0.02, Vector3(0.1, 0.5, 0.18), Vector3.BACK, Ferramenta._mat(Color(0.8, 0.08, 0.06), 0.1, 0.4))   # chave
	for s in [-1.0, 1.0]:
		Ferramenta._cil(r, 0.12, 0.05, Vector3(s * 0.21, 0.12, -0.12), Vector3.RIGHT, preto)
		Ferramenta._cil(r, 0.055, 0.056, Vector3(s * 0.21, 0.12, -0.12), Vector3.RIGHT, amarelo)
		Ferramenta._cil(r, 0.013, 0.56, Vector3(s * 0.14, 0.76, -0.16), Vector3.UP, preto)          # alça
	Ferramenta._cil(r, 0.016, 0.3, Vector3(0, 1.04, -0.16), Vector3.RIGHT, preto)
	for i in 4:                                                                                     # mangueira enrolada
		var t := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.115
		tm.outer_radius = 0.139
		tm.rings = 28
		tm.ring_segments = 8
		t.mesh = tm
		t.material_override = preto
		t.rotation = Vector3(PI / 2.0, 0, 0)
		t.position = Vector3(0, 0.8, -0.11 + i * 0.024)
		r.add_child(t)
	var sai := Node3D.new()          # daqui sai a mangueira
	sai.name = "saida"
	sai.position = Vector3(-0.1, 0.24, 0.19)
	r.add_child(sai)
	Ferramenta._cil(r, 0.018, 0.04, Vector3(-0.1, 0.24, 0.18), Vector3.BACK, Ferramenta._mat(Color(0.85, 0.62, 0.25), 0.9, 0.3))
	var l := Node3D.new()
	l.name = "lanca"
	l.position = Vector3(0.25, 0.42, 0.06)
	r.add_child(l)
	var la := lanca()
	la.rotation = Vector3(0.0, PI, 0.0)
	l.add_child(la)
	return r


## som contínuo: "agua" = motor + chiado forte; "espuma" = mais abafado e fofo
static var _sons := {}
static func som(qual: String) -> AudioStreamWAV:
	if _sons.has(qual):
		return _sons[qual]
	var hz := 22050
	var n := hz * 2
	var cruz := hz / 5
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var am := PackedFloat32Array()
	am.resize(n + cruz)
	var lp := 0.0
	var lp2 := 0.0
	for i in n + cruz:
		var t := float(i) / hz
		var ru := rng.randf_range(-1.0, 1.0)
		if qual == "agua":
			lp += (ru - lp) * 0.62
			lp2 += (lp - lp2) * 0.05
			am[i] = (lp - lp2) * 0.62 + 0.1 * sin(t * TAU * 100.0) + 0.05 * sin(t * TAU * 200.0)
		else:
			lp += (ru - lp) * 0.22
			lp2 += (lp - lp2) * 0.03
			am[i] = (lp - lp2) * 0.85 * (0.85 + 0.15 * sin(t * TAU * 11.0)) + 0.09 * sin(t * TAU * 100.0)
	var b := PackedByteArray()
	b.resize(n * 2)
	for i in n:
		var v := am[i]
		if i < cruz:                       # emenda do laço sem estalo
			var k := float(i) / cruz
			v = am[i] * k + am[n + i] * (1.0 - k)
		b.encode_s16(i * 2, clampi(int(v * 20000.0), -32768, 32767))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = hz
	w.data = b
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	w.set_meta("lixadeira", true)
	_sons[qual] = w
	return w


## respingo da água batendo e flocos de espuma caindo
static func gotas(pai: Node, floco: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.local_coords = false
	p.emitting = false
	p.amount = 70 if floco else 160
	p.lifetime = 0.9 if floco else 0.45
	p.direction = Vector3(0, 1, 0)
	p.spread = 55.0 if floco else 65.0
	p.gravity = Vector3(0, -7.0, 0)
	p.initial_velocity_min = 0.2 if floco else 1.2
	p.initial_velocity_max = 0.9 if floco else 3.2
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	var q := QuadMesh.new()
	q.size = Vector2.ONE * (0.05 if floco else 0.022)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_color = Color(1, 1, 1, 0.85) if floco else Color(0.85, 0.93, 1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.add_point(0.6, Color(1, 1, 1, 0.9))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 32
	gt.height = 32
	mat.albedo_texture = gt
	q.material = mat
	p.mesh = q
	pai.add_child(p)
	return p


## ajusta a névoa da pistola pra jato de espuma ou de água
static func ajustar_jato(p: CPUParticles3D, agua: bool) -> void:
	p.lifetime = 0.16 if agua else 0.22
	p.amount = 420
	p.spread = 7.0 if agua else 9.0
	p.flatness = 0.75 if agua else 0.1
	p.initial_velocity_min = 9.0 if agua else 5.5
	p.initial_velocity_max = 12.0 if agua else 7.5
	p.damping_min = 0.0
	p.damping_max = 4.0
	p.gravity = Vector3(0, -1.5, 0)
	p.scale_amount_min = 0.3 if agua else 0.6
	p.scale_amount_max = 0.8 if agua else 1.7
	var r := Gradient.new()
	var c := Color(0.82, 0.92, 1.0) if agua else Color(1, 1, 1)
	r.set_color(0, Color(c.r, c.g, c.b, 0.0))
	r.add_point(0.1, Color(c.r, c.g, c.b, 0.55 if agua else 0.85))
	r.set_color(r.get_point_count() - 1, Color(c.r, c.g, c.b, 0.15))
	p.color_ramp = r
