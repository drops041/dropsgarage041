class_name Ferramenta
## (fase 2) ferramentas na mão do boneco, feitas de peças simples (nada de modelo de fora):
## esponja (lavar), lixadeira orbital (lixar), spotter (desamassar, solta faísca), pistola de pintura (névoa da cor).
## Eixos da mão do kit: +Y = pra onde os dedos apontam, +Z = lado do polegar. A ferramenta fica na palma.

static func _mat(cor: Color, metal := 0.0, aspereza := 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.metallic = metal
	m.roughness = aspereza
	return m


static func _caixa(pai: Node3D, tam: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	pai.add_child(mi)
	return mi


## cilindro com o eixo em 'eixo' (Y, Z ou X)
static func _cil(pai: Node3D, raio: float, comp: float, pos: Vector3, eixo: Vector3, mat: Material, raio_fim := -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = raio if raio_fim < 0.0 else raio_fim
	cm.bottom_radius = raio
	cm.height = comp
	cm.radial_segments = 16
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	if eixo == Vector3.FORWARD or eixo == Vector3.BACK:
		mi.rotation.x = PI / 2.0
	elif eixo == Vector3.RIGHT or eixo == Vector3.LEFT:
		mi.rotation.z = PI / 2.0
	pai.add_child(mi)
	return mi


## partículas que saem da ponta (espuma, pó, faísca, tinta)
static func _particulas(pai: Node3D, tipo: String, cor: Color) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "particulas"
	p.local_coords = false
	p.emitting = false
	var sm := SphereMesh.new()
	sm.radial_segments = 6
	sm.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.material = m
	p.mesh = sm
	p.direction = Vector3(0, 1, 0)
	match tipo:
		"espuma":
			sm.radius = 0.012; sm.height = 0.024
			p.amount = 40; p.lifetime = 1.2; p.spread = 70.0
			p.initial_velocity_min = 0.05; p.initial_velocity_max = 0.25
			p.gravity = Vector3(0, -0.6, 0)
			p.scale_amount_min = 0.5; p.scale_amount_max = 1.6
			p.color = Color(1, 1, 1, 0.9)
		"po":
			sm.radius = 0.006; sm.height = 0.012
			p.amount = 50; p.lifetime = 0.9; p.spread = 90.0
			p.initial_velocity_min = 0.2; p.initial_velocity_max = 0.6
			p.gravity = Vector3(0, -1.5, 0)
			p.color = Color(0.75, 0.62, 0.5, 0.7)
		"faisca":
			sm.radius = 0.004; sm.height = 0.008
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			p.amount = 60; p.lifetime = 0.35; p.spread = 80.0
			p.initial_velocity_min = 1.0; p.initial_velocity_max = 2.6
			p.gravity = Vector3(0, -6.0, 0)
			p.color = Color(1.0, 0.75, 0.3, 1.0)
		"tinta":
			sm.radius = 0.02; sm.height = 0.04
			p.amount = 70; p.lifetime = 0.6; p.spread = 14.0
			p.initial_velocity_min = 1.2; p.initial_velocity_max = 2.0
			p.gravity = Vector3.ZERO
			p.damping_min = 1.5; p.damping_max = 2.5
			p.scale_amount_min = 0.6; p.scale_amount_max = 2.2
			p.color = Color(cor.r, cor.g, cor.b, 0.45)
	pai.add_child(p)
	return p


## em que mão cada ferramenta vai (depende da animação: no "Interact" e no "Idle_Torch" quem trabalha é a esquerda)
const MAO := {"esponja": "l", "lixadeira": "l", "spotter": "l", "pistola": "l", "parafusadeira": "r", "politriz": "l"}

## cria a ferramenta (pai = BoneAttachment3D da mão). Mão esquerda = espelho da direita.
static func criar(nome: String, cor := Color.WHITE, esquerda := false) -> Node3D:
	var f := Node3D.new()
	f.name = "ferramenta"
	# a palma: um pouco pra frente dos nós dos dedos e pro lado de dentro da mão
	# (medido: a palma fica no −X da mão direita; a esquerda é o espelho)
	f.position = Vector3(0.035 if esquerda else -0.035, 0.075, 0.0)
	if not esquerda:
		f.scale = Vector3(-1, 1, 1)
	f.set_meta("nome", nome)
	var preto := _mat(Color(0.05, 0.05, 0.055), 0.2, 0.5)
	match nome:
		"esponja":
			_caixa(f, Vector3(0.05, 0.12, 0.08), Vector3(0.02, 0.0, 0.0), _mat(Color(1.0, 0.82, 0.15), 0.0, 0.95))
			_caixa(f, Vector3(0.012, 0.12, 0.08), Vector3(0.049, 0.0, 0.0), _mat(Color(0.15, 0.55, 0.25), 0.0, 1.0))
			var pt := Node3D.new(); pt.position = Vector3(0.06, 0.0, 0.0); f.add_child(pt)
			_particulas(pt, "espuma", cor)
		"lixadeira":
			# corpo em cima da mão, disco de lixa embaixo (lado da palma)
			_cil(f, 0.05, 0.07, Vector3(0.0, 0.0, 0.0), Vector3.RIGHT, _mat(Color(0.95, 0.75, 0.1), 0.1, 0.5), 0.035)
			_cil(f, 0.065, 0.018, Vector3(0.045, 0.0, 0.0), Vector3.RIGHT, preto)
			_cil(f, 0.066, 0.004, Vector3(0.056, 0.0, 0.0), Vector3.RIGHT, _mat(Color(0.75, 0.55, 0.35), 0.0, 1.0))
			_cil(f, 0.012, 0.25, Vector3(-0.03, -0.14, 0.0), Vector3.UP, preto)   # fio
			var pt := Node3D.new(); pt.position = Vector3(0.06, 0.0, 0.0); f.add_child(pt)
			_particulas(pt, "po", cor)
		"politriz":
			# (23/12) politriz na mão do boneco: boina de espuma embaixo (lado da palma), motor atrás
			_cil(f, 0.045, 0.08, Vector3(0.0, 0.0, 0.0), Vector3.RIGHT, _mat(Color(0.09, 0.09, 0.1), 0.2, 0.4), 0.034)
			_cil(f, 0.03, 0.2, Vector3(-0.01, -0.12, 0.0), Vector3.UP, _mat(Color(1.0, 0.83, 0.0), 0.1, 0.4))
			_cil(f, 0.078, 0.01, Vector3(0.045, 0.0, 0.0), Vector3.RIGHT, preto)
			_cil(f, 0.085, 0.032, Vector3(0.065, 0.0, 0.0), Vector3.RIGHT, _mat(Color(0.96, 0.95, 0.9), 0.0, 1.0))
			_cil(f, 0.007, 0.25, Vector3(-0.01, -0.33, 0.0), Vector3.UP, preto)   # fio
			var pt := Node3D.new(); pt.position = Vector3(0.085, 0.0, 0.0); f.add_child(pt)
			_particulas(pt, "po", cor)
		"wap":
			f.add_child(Wap.lanca())
		"martelo":
			# (19/12) martelinho de funileiro na mão do boneco: cabo pra frente (+Y) e cabeça em cima
			var m2 := martelo()
			m2.rotation.x = PI / 2.0      # o cabo sai pelo lado do polegar (+Z), a cabeça pra fora da mão
			f.add_child(m2)
		"spotter":
			# pistola do spotter (repuxador): corpo pra frente (+Y), cabo pra baixo (−Z), ponta de cobre
			_cil(f, 0.03, 0.2, Vector3(0.0, 0.06, 0.03), Vector3.UP, _mat(Color(0.75, 0.08, 0.08), 0.2, 0.45))
			_caixa(f, Vector3(0.035, 0.04, 0.11), Vector3(0.0, 0.0, -0.025), preto)
			_cil(f, 0.012, 0.05, Vector3(0.0, 0.18, 0.03), Vector3.UP, _mat(Color(0.85, 0.5, 0.25), 0.9, 0.3), 0.006)   # ponta de cobre
			_cil(f, 0.009, 0.3, Vector3(0.0, -0.17, 0.03), Vector3.UP, preto)   # cabo de força
			var pt := Node3D.new(); pt.position = Vector3(0.0, 0.21, 0.03); f.add_child(pt)
			_particulas(pt, "faisca", cor)
		"pistola":
			# pistola de pintura: corpo, bico pra frente (+Y), caneca em cima (+Z), cabo embaixo (−Z)
			# (19/12) pistola HVLP de gravidade de verdade (scripts/pistola_hvlp.gd): era um bloco com uma lata em cima
			f.add_child(PistolaHVLP.criar(cor))
			var pt := Node3D.new(); pt.position = Vector3(0.0, PistolaHVLP.BICO_Y + 0.006, PistolaHVLP.EIXO_Z); f.add_child(pt)
			_particulas(pt, "tinta", cor)
		"parafusadeira":
			# (18/12) parafusadeira de impacto: corpo amarelo pra frente (+Y), cabo pra baixo (−Z), bateria no pé,
			# soquete de aço na ponta (é ela que solta os parafusos da dobradiça)
			var amarelo := _mat(Color(0.95, 0.72, 0.08), 0.1, 0.45)
			var aco := _mat(Color(0.62, 0.63, 0.66), 1.0, 0.25)
			_cil(f, 0.028, 0.13, Vector3(0.0, 0.055, 0.035), Vector3.UP, amarelo)
			_cil(f, 0.022, 0.03, Vector3(0.0, 0.13, 0.035), Vector3.UP, preto)
			_cil(f, 0.011, 0.045, Vector3(0.0, 0.165, 0.035), Vector3.UP, aco)            # soquete
			_caixa(f, Vector3(0.03, 0.04, 0.1), Vector3(0.0, 0.01, -0.025), preto)          # cabo
			_caixa(f, Vector3(0.06, 0.08, 0.035), Vector3(0.0, 0.02, -0.085), amarelo)    # bateria
	return f


## liga/desliga as partículas e o som da ferramenta
static func soltar(f: Node3D, sim: bool) -> void:
	if f == null:
		return
	for p in f.find_children("particulas", "CPUParticles3D", true, false):
		(p as CPUParticles3D).emitting = sim
	var nome := str(f.get_meta("nome", ""))
	var s := f.get_node_or_null("som") as AudioStreamPlayer3D
	if sim and s == null and nome != "":
		s = AudioStreamPlayer3D.new()
		s.name = "som"
		s.stream = som(nome)
		s.volume_db = -4.0
		s.unit_size = 3.0
		f.add_child(s)
	if s:
		if sim:
			s.play()
		else:
			s.stop()


## som de cada ferramenta, feito aqui mesmo (provisório até ter gravação de verdade):
## esponja = esfrega molhado, lixadeira = zumbido + lixa, spotter = estalo elétrico, pistola = chiado do ar
static var _sons := {}
static func som(nome: String) -> AudioStreamWAV:
	if _sons.has(nome):
		return _sons[nome]
	var taxa := 22050
	var dur := 2.0
	var n := int(taxa * dur)
	var dados := PackedByteArray()
	dados.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(nome)
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		var t := float(i) / taxa
		var ru := rng.randf_range(-1.0, 1.0)
		var v := 0.0
		match nome:
			"esponja":
				lp += (ru - lp) * 0.08          # ruído abafado
				var vai := 0.5 + 0.5 * sin(t * TAU * 1.5)   # vai e volta da mão
				v = lp * 2.2 * (0.35 + 0.65 * vai * vai)
			"politriz":
				lp += (ru - lp) * 0.12          # giro baixo e grave, espuma na tinta
				v = 0.4 * sin(t * TAU * 74.0) + 0.2 * sin(t * TAU * 148.0) + 0.08 * sin(t * TAU * 296.0) + lp * 0.7
			"lixadeira":
				lp += (ru - lp) * 0.35
				v = 0.35 * sin(t * TAU * 118.0) + 0.15 * sin(t * TAU * 236.0) + lp * 0.5
			"spotter":
				var ciclo := fmod(t, 0.5)
				var estalo := exp(-ciclo * 60.0)          # pulso de solda
				var puxa := exp(-absf(ciclo - 0.28) * 90.0) # "toc" do martelo deslizante
				lp += (ru - lp) * 0.6
				v = lp * estalo * 1.6 + sin(t * TAU * 160.0) * puxa * 0.9
			"pistola":
				lp += (ru - lp) * 0.5
				lp2 += (lp - lp2) * 0.5
				v = (lp - lp2) * 2.6        # chiado agudo do ar
			"parafusadeira":
				# "trrrr" de impacto: motor agudo + batidas rápidas, em rajadas (solta um parafuso, para, outro)
				var ciclo := fmod(t, 1.0)
				var liga := smoothstep(0.0, 0.03, ciclo) * (1.0 - smoothstep(0.62, 0.7, ciclo))
				var bate := exp(-fmod(t, 1.0 / 38.0) * 260.0)
				lp += (ru - lp) * 0.7
				v = liga * (0.22 * sin(t * TAU * 420.0) + 0.1 * sin(t * TAU * 840.0) + bate * lp * 1.2)
		var a := clampi(int(clampf(v, -1.0, 1.0) * 26000.0), -32768, 32767)
		dados.encode_s16(i * 2, a)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = taxa
	w.data = dados
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	_sons[nome] = w
	return w


## (19/12) MARTELINHO DE FUNILEIRO: cabo de madeira (Y = do punho pra cabeça) e cabeça de aço com uma face
## redonda de bater (−Z) e uma ponta fina do outro lado
static func martelo() -> Node3D:
	var r := Node3D.new()
	r.name = "martelo"
	var madeira := _mat(Color(0.55, 0.36, 0.18), 0.0, 0.55)
	var aco := _mat(Color(0.7, 0.71, 0.74), 1.0, 0.25)
	var borracha := _mat(Color(0.08, 0.08, 0.09), 0.0, 0.8)
	_cil(r, 0.013, 0.3, Vector3(0.0, 0.12, 0.0), Vector3.UP, madeira, 0.011)
	_cil(r, 0.016, 0.1, Vector3(0.0, 0.02, 0.0), Vector3.UP, borracha)       # empunhadura
	_cil(r, 0.019, 0.06, Vector3(0.0, 0.27, -0.03), Vector3.FORWARD, aco)    # cabeça (lado de bater)
	_cil(r, 0.021, 0.008, Vector3(0.0, 0.27, -0.063), Vector3.FORWARD, aco) # face de bater
	_cil(r, 0.014, 0.07, Vector3(0.0, 0.27, 0.035), Vector3.FORWARD, aco, 0.004)   # ponta fina
	return r


## (23/12) POLITRIZ pra primeira pessoa: a boina de espuma olha pra +Y (pra onde a mira aponta), cabeçote de metal,
## motor amarelo descendo pra trás e punho lateral. Filho "boina" gira; "ponta" fica na face da espuma
static func politriz_tela() -> Node3D:
	var r := Node3D.new()
	r.name = "politriz"
	var amarelo := _mat(Color(1.0, 0.83, 0.0), 0.1, 0.38)
	var preto := _mat(Color(0.05, 0.05, 0.055), 0.2, 0.5)
	var grafite := _mat(Color(0.12, 0.12, 0.13), 0.3, 0.4)
	var metal := _mat(Color(0.7, 0.71, 0.73), 1.0, 0.28)
	var espuma := _mat(Color(0.97, 0.96, 0.92), 0.0, 1.0)
	var boina := Node3D.new()
	boina.name = "boina"
	boina.position = Vector3(0.0, 0.125, 0.0)
	r.add_child(boina)
	_cil(boina, 0.088, 0.012, Vector3(0.0, -0.022, 0.0), Vector3.UP, preto)                  # suporte de velcro
	_cil(boina, 0.095, 0.026, Vector3.ZERO, Vector3.UP, espuma, 0.088)                       # espuma
	_cil(boina, 0.0885, 0.004, Vector3(0.0, 0.014, 0.0), Vector3.UP, _mat(Color(0.9, 0.88, 0.8), 0.0, 1.0), 0.082)
	for i in 6:                                                                              # gomos: dá pra ver girando
		var g := _caixa(boina, Vector3(0.07, 0.003, 0.007), Vector3(cos(i * TAU / 6.0), 0.0, sin(i * TAU / 6.0)) * 0.045 + Vector3(0, 0.0155, 0), _mat(Color(0.74, 0.72, 0.64), 0.0, 1.0))
		g.rotation.y = -i * TAU / 6.0
	_cil(r, 0.014, 0.03, Vector3(0.0, 0.09, 0.0), Vector3.UP, metal)                          # eixo
	_cil(r, 0.04, 0.05, Vector3(0.0, 0.055, 0.0), Vector3.UP, metal, 0.03)                    # cabeçote
	_cil(r, 0.041, 0.055, Vector3(0.0, 0.005, 0.0), Vector3.UP, grafite)                       # punho de trás (palma)
	_cil(r, 0.034, 0.012, Vector3(0.0, -0.028, 0.0), Vector3.UP, preto, 0.041)
	_cil(r, 0.034, 0.17, Vector3(0.0, 0.03, -0.115), Vector3.FORWARD, amarelo, 0.03)           # motor
	for i in 4:
		_cil(r, 0.0345, 0.004, Vector3(0.0, 0.03, -0.09 - i * 0.012), Vector3.FORWARD, preto)   # aletas
	_cil(r, 0.029, 0.03, Vector3(0.0, 0.03, -0.212), Vector3.FORWARD, preto)
	_cil(r, 0.007, 0.16, Vector3(0.0, 0.03, -0.3), Vector3.FORWARD, preto)                     # fio
	_cil(r, 0.013, 0.1, Vector3(-0.085, 0.05, 0.0), Vector3.RIGHT, preto)                      # punho lateral
	_cil(r, 0.017, 0.008, Vector3(-0.135, 0.05, 0.0), Vector3.RIGHT, grafite)
	var pt := Node3D.new()
	pt.name = "ponta"
	pt.position = Vector3(0.0, 0.142, 0.0)
	r.add_child(pt)
	return r


## (19/12) lixadeira orbital pra primeira pessoa: o disco olha pra +Y (pra onde a mira aponta), corpo
## amarelo atrás, punho em cima. Filho "ponta" com o pó ("po")
static func lixadeira_tela() -> Node3D:
	var r := Node3D.new()
	r.name = "lixadeira"
	var amarelo := _mat(Color(0.95, 0.72, 0.08), 0.1, 0.45)
	var preto := _mat(Color(0.05, 0.05, 0.055), 0.2, 0.5)
	_cil(r, 0.075, 0.03, Vector3(0.0, 0.11, 0.0), Vector3.UP, preto)                                  # base
	_cil(r, 0.076, 0.006, Vector3(0.0, 0.128, 0.0), Vector3.UP, _mat(Color(0.82, 0.62, 0.38), 0.0, 1.0))   # disco de lixa
	_cil(r, 0.055, 0.09, Vector3(0.0, 0.05, 0.0), Vector3.UP, amarelo, 0.065)                       # motor
	_cil(r, 0.03, 0.05, Vector3(0.0, -0.01, 0.0), Vector3.UP, preto)                                # punho de cima
	_caixa(r, Vector3(0.02, 0.012, 0.03), Vector3(0.0, 0.03, -0.06), preto)                       # botão
	var pt := Node3D.new()
	pt.name = "ponta"
	pt.position = Vector3(0.0, 0.135, 0.0)
	r.add_child(pt)
	var p := _particulas(pt, "po", Color.WHITE)
	p.name = "po"
	return r
