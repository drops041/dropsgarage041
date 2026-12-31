extends Node3D
## (30/12) FERRO NO CHÃO: faísca comprida saindo por baixo do carro e correndo pra trás, clarão laranja no asfalto e o para-choque
## ralando. Antes só a lombada soltava faísca, pequena e escondida embaixo do assoalho. Agora raspa por estar baixo, na lombada, na
## guia, na entrada da garagem e na freada forte. Quanto mais baixo e mais rápido, mais faísca. Quem chama é o main._raspar, a
## cada passo da física. As partículas são da placa de vídeo (o processador é o que aperta no PC do dono).
const VIDA := 0.55
const POR_LADO := 700

var m: Node
var emitting := false            # está soltando faísca agora
var forca := 0.0                 # 0..1
var _jatos: Array[GPUParticles3D] = []
var _jeito: ParticleProcessMaterial
var _luz: OmniLight3D
var _metal: AudioStreamPlayer3D
var _andou := 0.0                # metros rodados: as raspadas vêm em trechos, como o asfalto
var _v_ant := 0.0
var _freia := 0.0
var _rodas_y: Array[float] = []
var _tranco := 0.0
var _vmax := -1.0
var _q := 0
var _sobe := Vector2.ZERO           # quanto o chão sobe na ponta da frente e na de trás (medido a cada 3 passos)
var _aquece := 40                # passos com um tiquinho de faísca atrás da tela de carregamento: a placa já deixa pronta


func iniciar(main: Node) -> void:
	m = main
	_jeito = ParticleProcessMaterial.new()
	_jeito.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_jeito.emission_box_extents = Vector3(0.16, 0.008, 0.35)
	_jeito.direction = Vector3(0, 0.42, 0.9)          # pula do chão; o risco fica deitado no sentido em que o carro anda
	_jeito.spread = 34.0
	_jeito.initial_velocity_min = 0.6
	_jeito.initial_velocity_max = 2.0
	_jeito.inherit_velocity_ratio = 0.22             # a faísca ainda vai um pouco pra frente, mas o carro ganha dela
	_jeito.gravity = Vector3(0, -3.6, 0)                # mais leve que o normal: senão some no asfalto antes de dar pra ver
	_jeito.damping_min = 0.4
	_jeito.damping_max = 1.6
	_jeito.lifetime_randomness = 0.6
	_jeito.scale_min = 0.12
	_jeito.scale_max = 1.0
	var curva := Curve.new()
	curva.add_point(Vector2(0, 1))
	curva.add_point(Vector2(1, 0.25))
	var ct := CurveTexture.new()
	ct.curve = curva
	_jeito.scale_curve = ct
	var g := Gradient.new()                          # branco quente, amarelo, laranja, brasa, apaga
	g.offsets = PackedFloat32Array([0.0, 0.18, 0.5, 0.8, 1.0])
	g.colors = PackedColorArray([Color(1, 0.96, 0.82), Color(1, 0.82, 0.42), Color(1, 0.5, 0.14), Color(0.8, 0.2, 0.04, 0.8), Color(0.4, 0.05, 0.0, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	_jeito.color_ramp = gt
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mt.vertex_color_use_as_albedo = true
	mt.albedo_color = Color(3.6, 3.0, 2.3)           # acima de 1: o brilho da câmera pega
	mt.albedo_texture = _risco()
	mt.disable_receive_shadows = true
	var q := QuadMesh.new()
	q.size = Vector2(0.014, 0.42)
	q.material = mt
	for lado in 2:
		var p := GPUParticles3D.new()
		p.amount = POR_LADO
		p.lifetime = VIDA
		p.emitting = false
		p.local_coords = false
		p.fixed_fps = 60
		p.randomness = 0.4
		p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
		p.process_material = _jeito
		p.draw_pass_1 = q
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.visibility_aabb = AABB(Vector3(-4, -1, -14), Vector3(8, 4, 18))
		add_child(p)
		_jatos.append(p)
	_luz = OmniLight3D.new()
	_luz.light_color = Color(1.0, 0.56, 0.2)
	_luz.omni_range = 3.0
	_luz.omni_attenuation = 1.3
	_luz.shadow_enabled = false
	_luz.visible = false
	add_child(_luz)
	_metal = AudioStreamPlayer3D.new()
	_metal.bus = &"Efeitos"
	var st: AudioStreamWAV = load("res://audio/raspa_chao.wav").duplicate()
	st.loop_mode = AudioStreamWAV.LOOP_FORWARD
	st.loop_begin = 0
	st.loop_end = roundi(st.get_length() * st.mix_rate)
	_metal.stream = st
	_metal.unit_size = 9.0
	_metal.volume_db = -60.0
	add_child(_metal)


## risquinho macio: claro no meio, some nas pontas
static func _risco() -> ImageTexture:
	var img := Image.create(16, 64, false, Image.FORMAT_RGBA8)
	for x in 16:
		for y in 64:
			var a := clampf(1.0 - absf(x - 7.5) / 7.5, 0.0, 1.0)
			var b := clampf(1.0 - absf(y - 31.5) / 31.5, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * sqrt(b)))
	return ImageTexture.create_from_image(img)


## 'lomb': quanto o assoalho entrou na lombada (m); 'onde_l': em que ponto (z do carro)
func passo(dt: float, vel: float, lomb: float, onde_l: float) -> void:
	var c: VehicleBody3D = m.carro
	var vis: Node3D = m.visual
	var d: Dictionary = m.dados
	var v := absf(vel)
	_andou += v * dt
	_freia = lerpf(_freia, clampf((_v_ant - v) / maxf(dt, 0.001), -12.0, 14.0), 1.0 - exp(-dt * 9.0))
	_v_ant = v
	_sentir_rodas(dt)
	var alvo := 0.0
	var z := 0.0
	var no_chao: bool = m.elev_y < 0.02 and m.rolo_vel == 0.0 and not c.freeze and m.rodas.any(func(w): return w.is_in_contact())
	if v > 0.6 and no_chao:
		# o que sobra entre o ferro mais baixo (uns 2,5 cm pra baixo da saia) e o chão, em cada ponta do carro
		var axf := float(d["axF"])
		var axr := float(d["axR"])
		var base: float = float(d.get("estribo", d.get("saia", 0.23))) - 0.025 + vis.raio() - float(d["wy"])
		var ff: float = base - vis.rebaixo_eixo(true, m.rebaixo)
		var ft: float = base - vis.rebaixo_eixo(false, m.rebaixo_t)
		var zf: float = vis.frente_z - 0.3
		var zt: float = vis.tras_z + 0.35
		var incl := (ff - ft) / (axf - axr)
		var fixo_f := -(ft + incl * (zf - axr))
		var fixo_t := -(ft + incl * (zt - axr))
		if m.rebaixo >= m.AR_MAX - 1.0: fixo_f = maxf(fixo_f, 0.03)      # ATERRADO encosta em todo carro
		if m.rebaixo_t >= m.AR_MAX - 1.0: fixo_t = maxf(fixo_t, 0.03)
		var aspero := 0.014 * clampf(v / 14.0, 0.0, 1.0) * (0.5 + 0.5 * sin(_andou * 1.9 + 1.7 * sin(_andou * 0.71)))
		var ev_f := maxf(_tranco, clampf(_freia * 0.0024, 0.0, 0.03))    # freou: o nariz mergulha
		var ev_t := maxf(_tranco, clampf(-_freia * 0.0016, 0.0, 0.015))
		if v > 1.0:                              # valeta, rampa e entrada de garagem: o chão sobe antes da roda chegar
			_q += 1
			if _q % 3 == 0:
				var t := c.global_transform
				var af: float = _alt(t, axf)
				var ar: float = _alt(t, axr)
				var k := (af - ar) / (axf - axr)
				_sobe = Vector2(_alt(t, zf) - (af + k * (zf - axf)), _alt(t, zt) - (ar + k * (zt - axr)))
			ev_f = maxf(ev_f, _sobe.x)
			ev_t = maxf(ev_t, _sobe.y)
		var pen_f := fixo_f + aspero + ev_f
		var pen_t := fixo_t + aspero + ev_t
		var frente := pen_f > pen_t + 0.012
		var pen := pen_f if frente else pen_t
		var fixo := fixo_f if frente else fixo_t
		var ev := ev_f if frente else ev_t
		z = axf - 0.45 if frente else maxf(axr - 0.34, vis.tras_z + 0.12)      # logo atrás da roda: a chuva sai livre por baixo do para-choque
		if pen > 0.0 and v > 1.2:
			# baixo o tempo todo: raspa em trechos (quanto mais baixo, mais comprido o trecho). Pancada raspa sempre
			var chance := clampf(remap(fixo, 0.0, 0.16, 0.24, 0.72), 0.0, 0.72) if fixo > 0.0 else 0.0
			var onda := 0.5 + 0.5 * sin(_andou * 0.55 + 2.1 * sin(_andou * 0.23))
			if ev > 0.012:
				alvo = clampf(0.45 + pen * 4.0, 0.0, 1.0) * clampf(v / 9.0, 0.2, 1.0)
			elif onda < chance or fixo <= 0.0:
				alvo = clampf(0.32 + pen * 2.6, 0.0, 0.8) * clampf(v / 13.0, 0.12, 1.0)
	if lomb > 0.004 and v > 0.6:
		alvo = maxf(alvo, clampf(0.5 + lomb * 6.0, 0.0, 1.0) * clampf(v / 5.0, 0.3, 1.0))
		z = onde_l
	forca = move_toward(forca, alvo, dt * (14.0 if alvo > forca else 6.0))
	if forca < 0.02 and alvo <= 0.0:
		forca = 0.0
	emitting = forca > 0.03
	_por(z, v, dt, alvo > 0.0)


## altura do terreno no meio do carro, no ponto z dele (m)
func _alt(t: Transform3D, z: float) -> float:
	var p := t * Vector3(0, 0, z)
	return m.mapa.altura(p.x, p.z)


## roda que sobe ou desce de repente (guia, buraco, quebra-mola fora da lista) dá um tranco, e o carro baixo encosta
func _sentir_rodas(dt: float) -> void:
	var ys: Array[float] = m._y_solta
	if _rodas_y.size() != ys.size():
		_rodas_y = ys.duplicate()
	var maior := 0.0
	for i in ys.size():
		maior = maxf(maior, absf(ys[i] - _rodas_y[i]))
		_rodas_y[i] = lerpf(_rodas_y[i], ys[i], 1.0 - exp(-dt * 7.0))
	_tranco = maxf(clampf(maior - 0.012, 0.0, 0.07), move_toward(_tranco, 0.0, dt * 0.25))


func _por(z: float, v: float, dt: float, encosta: bool) -> void:
	var t: Transform3D = m.corpo_vis.global_transform if m.corpo_vis else m.carro.global_transform
	if _aquece > 0:
		_aquece -= 1
		for p in _jatos:
			p.global_transform = Transform3D(t.basis.orthonormalized(), t.origin)
			p.amount_ratio = 0.04
			p.emitting = _aquece > 0
		return
	if encosta:
		var x := float(m.dados["W"]) / 2.0 - 0.2
		var chao: float = (m._susp["y"][2] + m._susp["y"][3]) / 2.0 - m.visual.raio()
		for i in 2:
			_jatos[i].global_transform = Transform3D(t.basis.orthonormalized(), t * Vector3(x * (1.0 if i else -1.0), chao + 0.02, z))
		_luz.global_position = t * Vector3(0, chao + 0.16, z - 0.35)
	for p in _jatos:
		p.emitting = emitting
		if emitting:
			p.amount_ratio = clampf(forca * 1.1, 0.05, 1.0)
	var vm := snappedf(1.8 + v * 0.13, 0.25)
	if emitting and vm != _vmax:
		_vmax = vm
		_jeito.initial_velocity_max = vm
	_luz.visible = emitting
	if emitting:
		_luz.light_energy = forca * randf_range(0.7, 2.4)
	# som: para-choque ralando por cima da raspada grave que já existia
	var db := lerpf(-24.0, -6.0, sqrt(forca)) if emitting else -60.0
	_metal.volume_db = move_toward(_metal.volume_db, db, dt * (260.0 if db > _metal.volume_db else 150.0))
	if emitting:
		_metal.pitch_scale = lerpf(_metal.pitch_scale, lerpf(0.82, 1.18, clampf(v / 24.0, 0.0, 1.0)), 1.0 - exp(-dt * 5.0))
		if not _metal.playing:
			_metal.play(randf_range(0.0, 3.0))
		_metal.global_position = _luz.global_position
	elif _metal.playing and _metal.volume_db <= -58.0:
		_metal.stop()
