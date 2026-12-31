class_name Dinamometro
extends Node3D
## (24/12) DINAMÔMETRO: o carro sobe no rolo (o par de trás corre pra caber em qualquer entre-eixos), vai amarrado com
## cinta, e você segura o acelerador até o corte. O gráfico sai na hora, na sua tela e na TV do lado, com a medição
## anterior apagada atrás. Dali mesmo dá pra comprar a próxima preparação e medir de novo.
## É tudo num bloco só: pra mudar de lugar (ex.: segundo andar) é só trocar LUGAR.
const LUGAR := Vector3(5.72, 4.695, 23.3)        # centro, em coordenadas da oficina. (24/12) no segundo andar, na frente do elevador de carro
const Z_FRENTE := 1.45                            # eixo da frente do carro (daqui pra trás o entre-eixos manda)
const R_ROLO := 0.15
const MEIO_VAO := 0.25                            # meia distância entre os dois rolos de cada roda
const FUNDO_ROLO := 0.115                         # quanto o centro do rolo fica embaixo do piso
const CONSOLE := Vector3(-1.75, 0.0, -1.0)         # painel de comando, do lado da cancela do elevador
const PISO := 0.027
enum {LIVRE, SUBINDO, PRONTO, PUXANDO, SOLTOU, RESULTADO, INSTALANDO, SAINDO}

var of: Oficina
var m: Node
var estado := LIVRE
var ativo := false
var giro := 900.0
var gas := 0.0
var _t := 0.0
var _ate := 0.0                                  # giro até onde o gráfico já desenhou
var _curva: Dictionary = {}
var _antes: Dictionary = {}
var _rot_antes := ""
var _nivel := 0
var _de := Transform3D()
var _para := Transform3D()
var _reb := [0.0, 0.0]
var _rolos: Array[Node3D] = []                   # [frente, trás]: cada um com 4 cilindros
var _giram: Array[MeshInstance3D] = []
var _cintas: Array[Node3D] = []
var _pas: Node3D                                 # hélice do ventilador
var _console: Node3D
var _no_rolo_t := -1.0                           # quando o carro chegou no lugar
var _vento := 0.0
var _ang := 0.0
var _cam_t := 0.0
var _tela: CanvasLayer
var _painel: PanelContainer
var _graf: DinaGrafico
var _linha: HBoxContainer
var _dica: Label
var _sair: Button
var _medir: Button
var _botao_carro: Button
var _tv: SubViewport
var _graf_tv: DinaGrafico
var _som: AudioStreamPlayer3D
var _chave: AudioStreamPlayer3D
var _t_chave := 0.0
var _hud: Array = []
var teste_gas := -1.0


func _init(oficina: Oficina) -> void:
	of = oficina
	m = oficina.m
	name = "Dinamometro"


func _ready() -> void:
	position = LUGAR
	_montar()
	_montar_tv()
	_montar_tela()


# ======================================================================= montagem
func _mat(cor: Color, metal := 0.0, asp := 0.6) -> StandardMaterial3D:
	return of._mat(cor, metal, asp)


func _cilindro(pai: Node3D, raio: float, comp: float, pos: Vector3, mat: Material, eixo := 0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = raio
	c.bottom_radius = raio
	c.height = comp
	c.radial_segments = 32
	c.rings = 1
	mi.mesh = c
	mi.material_override = mat
	mi.position = pos
	if eixo == 0:
		mi.rotation.z = PI / 2.0
	elif eixo == 2:
		mi.rotation.x = PI / 2.0
	pai.add_child(mi)
	return mi


## aço recartilhado: riscos cruzados e uma faixa mais clara, pra dar pra ver o rolo girando
func _aco_recartilhado() -> StandardMaterial3D:
	var n := 128
	var im := Image.create(n, n, false, Image.FORMAT_RGB8)
	var nm := Image.create(n, n, false, Image.FORMAT_RGB8)
	for y in n:
		for x in n:
			var a := absf(fposmod(float(x + y) / 8.0, 1.0) - 0.5) * 2.0
			var b := absf(fposmod(float(x - y) / 8.0, 1.0) - 0.5) * 2.0
			var h := minf(a, b)
			var v := 0.34 + 0.26 * h
			if x % 32 < 3:                                    # risco de desgaste ao comprido: mostra o giro
				v *= 0.55
			im.set_pixel(x, y, Color(v, v, v * 1.03))
			nm.set_pixel(x, y, Color(0.5 + (a - 0.5) * 0.5, 0.5 + (b - 0.5) * 0.5, 0.92))
	im.generate_mipmaps()
	nm.generate_mipmaps()
	var s := StandardMaterial3D.new()
	s.albedo_texture = ImageTexture.create_from_image(im)
	s.normal_enabled = true
	s.normal_texture = ImageTexture.create_from_image(nm)
	s.normal_scale = 0.8
	s.metallic = 0.75
	s.roughness = 0.42
	s.uv1_scale = Vector3(3, 3, 1)
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return s


## chapa xadrez do piso
func _chapa() -> StandardMaterial3D:
	var n := 128
	var im := Image.create(n, n, false, Image.FORMAT_RGB8)
	var nm := Image.create(n, n, false, Image.FORMAT_RGB8)
	im.fill(Color(0.15, 0.155, 0.17))
	nm.fill(Color(0.5, 0.5, 1.0))
	for k in 8:
		var cx := (k % 4) * 32 + 16
		var cy := (k / 4) * 64 + (16 if k % 2 == 0 else 48)
		var ang := PI / 4.0 if (k % 2 == 0) else -PI / 4.0
		for y in range(-13, 14):
			for x in range(-13, 14):
				var u := x * cos(ang) + y * sin(ang)
				var v := -x * sin(ang) + y * cos(ang)
				var d := (u / 12.0) * (u / 12.0) + (v / 4.0) * (v / 4.0)
				if d < 1.0:
					var px := posmod(cx + x, n)
					var py := posmod(cy + y, n)
					im.set_pixel(px, py, Color(0.30, 0.31, 0.33).lerp(Color(0.2, 0.2, 0.22), d))
					var inc := Vector2(u / 12.0 * cos(ang) - v / 4.0 * sin(ang), u / 12.0 * sin(ang) + v / 4.0 * cos(ang)) * 0.38
					nm.set_pixel(px, py, Color(0.5 + inc.x, 0.5 - inc.y, 0.9))
	im.generate_mipmaps()
	nm.generate_mipmaps()
	var s := StandardMaterial3D.new()
	s.albedo_texture = ImageTexture.create_from_image(im)
	s.normal_enabled = true
	s.normal_texture = ImageTexture.create_from_image(nm)
	s.metallic = 0.6
	s.roughness = 0.5
	s.uv1_triplanar = true
	s.uv1_scale = Vector3.ONE * 4.0
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return s


func _montar() -> void:
	var preto := _mat(Color(0.012, 0.012, 0.014), 0.0, 0.95)
	var aco := _mat(Color(0.20, 0.21, 0.23), 0.7, 0.4)
	var amar := _mat(Color(1.0, 0.78, 0.04), 0.0, 0.55)
	var chapa := _chapa()
	var rolo := _aco_recartilhado()
	# base no nível do piso, com moldura de aço e cantoneira amarela
	of._caixa(self, Vector3(2.42, 0.012, 4.9), Vector3(0, PISO - 0.002, -0.15), chapa)
	for s: float in [-1.0, 1.0]:
		of._caixa(self, Vector3(0.07, 0.02, 5.04), Vector3(s * 1.245, PISO, -0.15), amar)
		of._caixa(self, Vector3(2.56, 0.02, 0.07), Vector3(0, PISO, -0.15 + s * 2.485), amar)
		# trilho por onde o par de trás corre
		of._caixa(self, Vector3(0.05, 0.016, 2.5), Vector3(s * 0.27, PISO, -0.95), aco)
		of._caixa(self, Vector3(0.05, 0.016, 2.5), Vector3(s * 1.17, PISO, -0.95), aco)
	for k in 2:
		var g := Node3D.new()
		g.position = Vector3(0, 0, Z_FRENTE if k == 0 else Z_FRENTE - 2.7)
		add_child(g)
		_rolos.append(g)
		for s: float in [-1.0, 1.0]:
			# o buraco onde a roda encaixa (a roda afunda uns 4 cm entre os dois rolos)
			of._caixa(g, Vector3(0.80, 0.004, 0.86), Vector3(s * 0.72, PISO + 0.007, 0), preto)
			for q: float in [-1.0, 1.0]:
				of._caixa(g, Vector3(0.84, 0.022, 0.035), Vector3(s * 0.72, PISO + 0.004, q * 0.44), aco)
				of._caixa(g, Vector3(0.035, 0.022, 0.90), Vector3(s * 0.72 + q * 0.41, PISO + 0.004, 0), aco)
				_giram.append(_cilindro(g, R_ROLO, 0.76, Vector3(s * 0.72, PISO - FUNDO_ROLO, q * MEIO_VAO), rolo))
		_cilindro(g, 0.035, 0.62, Vector3(0, PISO + 0.005, 0), aco)      # eixo que liga os dois lados
	# argolas no chão e cintas (só aparecem com o carro no rolo)
	for i in 4:
		var c := Node3D.new()
		c.visible = false
		add_child(c)
		_cintas.append(c)
		var fita := of._caixa(c, Vector3(0.045, 0.004, 1.0), Vector3.ZERO, _mat(Color(0.95, 0.42, 0.03), 0.0, 0.8))
		fita.name = "fita"
		var cat := of._caixa(c, Vector3(0.075, 0.045, 0.14), Vector3.ZERO, aco)
		cat.name = "catraca"
	# painel de comando: pedestal com tela inclinada
	var con := StaticBody3D.new()
	con.position = CONSOLE                    # do lado: caminhonete larga sai de ré sem bater nele
	_console = con
	add_child(con)
	of._caixa(con, Vector3(0.42, 0.03, 0.36), Vector3(0, 0.045, 0), aco)
	of._caixa(con, Vector3(0.16, 0.92, 0.12), Vector3(0, 0.5, 0.02), _mat(Color(0.05, 0.05, 0.06), 0.3, 0.5))
	var tampo := of._caixa(con, Vector3(0.5, 0.05, 0.34), Vector3(0, 1.0, 0), _mat(Color(0.05, 0.05, 0.06), 0.3, 0.45), Vector3(-0.55, 0, 0))
	of._caixa(tampo, Vector3(0.42, 0.006, 0.2), Vector3(0, 0.026, 0.03), of._mat(Color(1.0, 0.72, 0.02), 0.0, 0.4, 0.55))
	of._caixa(tampo, Vector3(0.05, 0.03, 0.05), Vector3(-0.17, 0.03, -0.12), _mat(Color(0.75, 0.03, 0.02), 0.1, 0.35))
	of._caixa(tampo, Vector3(0.05, 0.03, 0.05), Vector3(0.17, 0.03, -0.12), _mat(Color(0.03, 0.5, 0.08), 0.1, 0.35))
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.42, 1.1, 0.36)
	cs.shape = bs
	cs.position.y = 0.55
	con.add_child(cs)
	_ventilador()
	_som = AudioStreamPlayer3D.new()          # zumbido dos rolos: o próprio pneu gravado, bem baixo e grave
	_som.bus = &"Efeitos"
	if RoncoMotor.existe():
		_som.stream = RoncoMotor._laco("pneu.wav")
	_som.volume_db = -60.0
	_som.unit_size = 4.0
	add_child(_som)
	_chave = AudioStreamPlayer3D.new()
	_chave.bus = &"Efeitos"
	_chave.stream = of._gerar_som(1)
	_chave.volume_db = -12.0
	_chave.unit_size = 4.0
	add_child(_chave)


## ventilador grande na frente do radiador
func _ventilador() -> void:
	var v := StaticBody3D.new()
	v.position = Vector3(0.0, 0.0, 3.12)
	add_child(v)
	var preto := _mat(Color(0.03, 0.03, 0.035), 0.2, 0.5)
	var amar := _mat(Color(1.0, 0.76, 0.03), 0.1, 0.45)
	var aro := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.42
	t.outer_radius = 0.50
	aro.mesh = t
	aro.material_override = amar
	aro.rotation.x = PI / 2.0
	aro.scale = Vector3(1, 3.2, 1)
	aro.position.y = 0.62
	v.add_child(aro)
	for k in 9:                                 # grade: aros finos e raios
		if k < 3:
			var a2 := MeshInstance3D.new()
			var t2 := TorusMesh.new()
			t2.inner_radius = 0.10 + 0.115 * k
			t2.outer_radius = t2.inner_radius + 0.007
			a2.mesh = t2
			a2.material_override = preto
			a2.rotation.x = PI / 2.0
			a2.position = Vector3(0, 0.62, -0.14)
			v.add_child(a2)
		else:
			of._caixa(v, Vector3(0.88, 0.006, 0.006), Vector3(0, 0.62, -0.14), preto, Vector3(0, 0, PI * (k - 3) / 6.0))
	_pas = Node3D.new()
	_pas.position = Vector3(0, 0.62, 0)
	v.add_child(_pas)
	_cilindro(_pas, 0.075, 0.1, Vector3.ZERO, preto, 2)
	for k in 5:
		var p := Node3D.new()
		p.rotation.z = TAU * k / 5.0
		_pas.add_child(p)
		of._caixa(p, Vector3(0.15, 0.34, 0.012), Vector3(0, 0.22, 0), _mat(Color(0.32, 0.33, 0.35), 0.5, 0.45), Vector3(0, 0.5, 0))
	for s: float in [-1.0, 1.0]:
		of._caixa(v, Vector3(0.05, 0.62, 0.05), Vector3(s * 0.46, 0.31, 0), preto)
		of._caixa(v, Vector3(0.06, 0.05, 0.6), Vector3(s * 0.46, 0.05, 0), preto)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.05, 1.1, 0.34)
	cs.shape = bs
	cs.position.y = 0.55
	v.add_child(cs)


func _montar_tv() -> void:
	_tv = SubViewport.new()
	_tv.size = Vector2i(1024, 600)
	_tv.disable_3d = true
	_tv.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_tv)
	_graf_tv = DinaGrafico.new()
	_graf_tv.tv = true
	_graf_tv.size = Vector2(1024, 600)
	_tv.add_child(_graf_tv)
	var pe := StaticBody3D.new()
	pe.position = Vector3(-1.5, 0, 3.45)
	pe.rotation.y = PI + 0.42                        # a tela olha pra quem chega (e pra câmera do lado do carro)
	add_child(pe)
	var preto := _mat(Color(0.03, 0.03, 0.035), 0.3, 0.5)
	of._caixa(pe, Vector3(0.09, 1.55, 0.07), Vector3(0, 0.8, -0.06), preto)
	of._caixa(pe, Vector3(0.95, 0.05, 0.10), Vector3(0, 0.05, -0.05), preto)
	of._caixa(pe, Vector3(0.10, 0.05, 0.62), Vector3(0, 0.05, -0.05), preto)
	of._caixa(pe, Vector3(1.52, 0.91, 0.05), Vector3(0, 1.62, 0.0), preto)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.46, 0.855)
	q.mesh = qm
	q.position = Vector3(0, 1.62, 0.0265)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_texture = _tv.get_texture()
	mt.albedo_color = Color(0.86, 0.86, 0.86)
	q.material_override = mt
	pe.add_child(q)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.95, 2.0, 0.5)
	cs.shape = bs
	cs.position.y = 1.0
	pe.add_child(cs)


func _montar_tela() -> void:
	_tela = CanvasLayer.new()
	_tela.layer = 7
	add_child(_tela)
	_painel = PanelContainer.new()
	var e := StyleBoxFlat.new()
	e.bg_color = Color(0.035, 0.04, 0.055, 0.93)
	e.border_color = Oficina.AMARELO
	e.set_border_width_all(2)
	e.set_corner_radius_all(12)
	e.set_content_margin_all(12)
	_painel.add_theme_stylebox_override("panel", e)
	_painel.visible = false
	_tela.add_child(_painel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_painel.add_child(vb)
	_graf = DinaGrafico.new()
	vb.add_child(_graf)
	_dica = Label.new()
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dica.add_theme_font_size_override("font_size", 19)
	vb.add_child(_dica)
	_linha = HBoxContainer.new()
	_linha.add_theme_constant_override("separation", 8)
	vb.add_child(_linha)
	_medir = _botao("MEDIR DE NOVO", true)
	_medir.pressed.connect(func(): _preparar())
	_sair = _botao("SAIR DO ROLO (ESC)", false)
	_sair.pressed.connect(sair)
	_tela.add_child(_sair)
	_sair.visible = false
	_botao_carro = _botao("DINAMÔMETRO (T)", true)
	_botao_carro.pressed.connect(comecar)
	_botao_carro.visible = false
	_tela.add_child(_botao_carro)


func _botao(t: String, amarelo: bool) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.text = Dados.sem_tecla(t)
	b.custom_minimum_size = Vector2(0, 52)
	b.add_theme_font_size_override("font_size", 19)
	for est in ["normal", "hover", "pressed", "disabled"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Oficina.AMARELO if amarelo else Color(0.13, 0.13, 0.16)
		if est == "hover":
			s.bg_color = s.bg_color.lightened(0.15)
		elif est == "disabled":
			s.bg_color = Color(0.09, 0.09, 0.11)
		s.border_color = Oficina.AMARELO if est != "disabled" else Color(0.25, 0.25, 0.28)
		s.set_border_width_all(2)
		s.set_corner_radius_all(10)
		s.set_content_margin_all(9)
		b.add_theme_stylebox_override(est, s)
	for est in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(est, Color.BLACK if amarelo else Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(0.49, 0.9, 0.55))
	return b


# ======================================================================= quem pode usar
## o carro está dentro do salão (dali o jogo mesmo leva ele até o rolo)
func carro_perto() -> bool:
	if m.carro == null:
		return false
	var c: Vector3 = of.local(of._centro_carro())
	return c.x > -5.2 and c.x < 8.1 and c.z > 13.4 and c.z < 28.4 and absf(c.y - LUGAR.y) < 1.5


## a pé: o que o E faz aqui ("" = nada)
func acao(l: Vector3) -> String:
	if ativo:
		return ""
	var d := l - LUGAR
	if Vector2(d.x - CONSOLE.x, d.z - CONSOLE.z).length() < 1.1:
		return "USAR O DINAMÔMETRO"
	return ""


func _pode() -> bool:
	if ativo or m.carro == null or estado != LIVRE or of.elev.ativo or of.elev.andando:
		return false
	if of.carro_alto or of.subindo != 0:
		m.toast("DESCE O ELEVADOR PRIMEIRO")
		return false
	if not carro_perto():
		m.toast("O DINAMÔMETRO FICA NO 2º ANDAR\nPARA NO SALÃO E SOBE DE ELEVADOR (G)", 3.0)
		return false
	if of.desm and of.desm.carregando != "":
		m.toast("GUARDA A PEÇA NO CAVALETE PRIMEIRO")
		return false
	if m.carro.linear_velocity.length() > 1.5:
		m.toast("PARA O CARRO PRIMEIRO")
		return false
	return true


func comecar() -> void:
	if not _pode():
		return
	if m.pe:
		if of.posto and of.posto.na_mao != "":
			of.posto.guardar()
		of._soltar()
		m.entrar_carro_ja()
		if m.pe:
			return
	ativo = true
	estado = SUBINDO
	_t = 0.0
	_no_rolo_t = -1.0
	giro = 900.0
	gas = 0.0
	var d: Dictionary = m.dados
	var axF := float(d["axF"])
	var fwd: Vector3 = of.xf.basis * Vector3(0, 0, 1)
	var b := Basis.looking_at(-fwd, Vector3.UP)
	var alvo: Vector3 = of.xf * (LUGAR + Vector3(0, 0, Z_FRENTE))
	alvo.y = m.carro.global_position.y
	_de = m.carro.global_transform
	_para = Transform3D(b, alvo - b * Vector3(0, 0, axF))
	m.prender_carro()
	_reb = [m.ar_alvo, m.ar_alvo_t]
	m.ar_alvo = minf(m.ar_alvo, 6.0)                 # rebaixado demais não entra no rolo: sobe a suspensão e devolve depois
	m.ar_alvo_t = minf(m.ar_alvo_t, 6.0)
	m.cam_yaw = 0.0
	_cam_t = 0.0
	_ler_nivel()
	_esconder_hud(true)
	_console.visible = false                         # não tapa a câmera
	_sair.visible = true
	_painel.visible = false
	_posicionar()


func _ler_nivel() -> void:
	_nivel = clampi(int(Dados.cfg().get("motor", 0)), 0, Dados.MOTOR.size() - 1)
	_curva = MotorDados.curva(m.dados, _nivel)
	var ja: Array = Dados.cfg().get("dina", [])       # preparações que esse carro já mediu
	_antes = {}
	for k in range(_nivel - 1, -1, -1):
		if ja.has(k) or ja.has(float(k)):
			_antes = MotorDados.curva(m.dados, k)
			_rot_antes = str(MotorDados.nome(m.dados, k)[0])
			break


func _preparar() -> void:
	_ler_nivel()
	estado = PRONTO
	_ate = 0.0
	_painel.visible = true
	_arrumar()


## tira ou devolve os botões de dirigir (no rolo só interessa o acelerador)
func _esconder_hud(sim: bool) -> void:
	for n in _hud:
		if is_instance_valid(n):
			(n as CanvasItem).visible = true
	_hud.clear()
	if not sim:
		return
	var lista: Array = [m.minimapa, m.rua_label, m.volante, m.vel_label]
	for k in ["garagem", "foto", "musica", "camera", "ar", "frear", "freio_mao", "carro", "descer", "servicos", "desafios"]:
		lista.append(m.botoes.get(k))
	for n in lista:
		if n != null and is_instance_valid(n) and (n as CanvasItem).visible:
			(n as CanvasItem).visible = false
			_hud.append(n)


## solta as cintas e tira o carro do rolo sozinho: atrás dele é o vão do elevador e na frente o ventilador, então dirigindo
## não dava pra sair dali. Ele aparece na vaga pintada da tunagem, pronto pra andar, medir de novo (T) ou descer (G)
func sair() -> void:
	if not ativo or estado in [INSTALANDO, SAINDO]:
		return
	estado = SAINDO
	_t = 0.0
	gas = 0.0
	for c in _cintas:
		c.visible = false
	_painel.visible = false
	_sair.visible = false
	_de = m.carro.global_transform
	_para = of.elev.pose(_vaga_livre(), 1.0)


## a vaga da tunagem; se tiver outro carro parado nela (modo história), do lado
func _vaga_livre() -> Vector3:
	var v: Vector3 = SegundoAndar.VAGA[0]
	var pk: Node3D = of.elev._parado()
	if pk and of.local(pk.global_position).distance_to(v) < 3.2:
		return v + Vector3(3.6, 0, 0)
	return v


func _liberar() -> void:
	ativo = false
	estado = LIVRE
	gas = 0.0
	of.elev._preto.color.a = 0.0                      # saindo no meio da manobra a tela podia ficar escura
	m.rolo_vel = 0.0
	m.rolo_y = 0.0
	m.rolo_gas = 0.0
	m.ar_alvo = _reb[0]
	m.ar_alvo_t = _reb[1]
	m.soltar_carro()
	_console.visible = true
	_esconder_hud(false)
	m.toast("MEDIR DE NOVO (T) · DESCER (G)", 2.6)
	m.cam_yaw = 0.0
	_mostrar_tv({})
	if m.ronco:
		m.ronco.sair_do_rolo()


# ======================================================================= todo passo da física (chamado pelo main)
func passo(dt: float) -> void:
	var visual: CarroVisual = m.visual
	match estado:
		SUBINDO:
			_t += dt
			# (24/12) saindo reto da plataforma ele vai rodando até o rolo; torto, a tela escurece e ele já aparece lá
			if ElevadorCarro.manobrar(m, of.elev._preto, _de, _para, _t, dt) and _no_rolo_t < 0.0:
				_no_rolo_t = _t
			var k := clampf(1.0 - (m.carro.global_position.distance_to(_para.origin) / maxf(0.05, _de.origin.distance_to(_para.origin))), 0.0, 1.0)
			m.rolo_y = lerpf(0.0, _afunda(), smoothstep(0.75, 1.0, k))
			_ajeitar_rolos(k)
			giro = lerpf(giro, 1300.0 if k < 0.95 else 900.0, dt * 5.0)
			if _no_rolo_t >= 0.0 and _t >= _no_rolo_t + 0.45:
				m.rolo_vel = 0.0
				_amarrar()
				_chave.play()
				_preparar()
		SAINDO:
			_t += dt
			_marcha_lenta(dt)
			var chegou := ElevadorCarro.manobrar(m, of.elev._preto, _de, _para, _t, dt)
			if m.carro.global_position.distance_to(_de.origin) > 0.3:
				m.rolo_y = 0.0
			if chegou:
				_liberar()
				return
		PRONTO, SOLTOU, RESULTADO:
			_marcha_lenta(dt)
			if estado == PRONTO and _pe() > 0.15:
				estado = PUXANDO
				_ate = 0.0
				_arrumar()
			elif estado == SOLTOU and _pe() < 0.05:
				estado = PRONTO
				_arrumar()
		PUXANDO:
			_puxar(dt)
		INSTALANDO:
			_marcha_lenta(dt)
			_t += dt
			_t_chave -= dt
			if _t_chave <= 0.0:
				_t_chave = 0.8
				_chave.global_position = m.carro.global_transform * Vector3(0, 0.8, float(m.dados["axF"]))
				_chave.play()
			if _t > 3.0:
				visual.fechar_tudo()
				m.toast("INSTALADO! ACELERA E VÊ QUANTO DEU", 2.4)
				_preparar()
	# rolos: giram ao contrário da roda, na velocidade do pneu
	_ang = fmod(_ang + m.rolo_vel / R_ROLO * dt, TAU * 100.0)
	if estado != SUBINDO:
		for r in _giram:
			r.basis = Basis(Vector3.RIGHT, -_ang) * Basis(Vector3.BACK, PI / 2.0)
	var quer := 1.0 if estado in [PUXANDO, PRONTO, SOLTOU] else 0.25
	_vento = move_toward(_vento, quer, dt * 0.7)
	_pas.rotation.z = fmod(_pas.rotation.z + _vento * 26.0 * dt, TAU)
	if m.ronco:
		m.ronco.no_rolo(dt, giro, gas, giro / float(_curva["corte"]))
	m.rolo_gas = lerpf(m.rolo_gas, gas * MotorDados.no_giro(_curva, giro).y / maxf(float(_curva["kgfm"]), 1.0), 1.0 - exp(-dt * 7.0))
	var q := absf(m.rolo_vel) / 45.0
	if _som.stream:
		if q > 0.02 and not _som.playing:
			_som.play()
		_som.volume_db = lerpf(-48.0, -26.0, clampf(q, 0.0, 1.0)) if q > 0.02 else -60.0
		_som.pitch_scale = lerpf(0.25, 0.6, clampf(q, 0.0, 1.0))
		if q <= 0.02 and _som.playing:
			_som.stop()


func _pe() -> float:
	return teste_gas if teste_gas >= 0.0 else Input.get_action_strength("acelerar")


func _marcha_lenta(dt: float) -> void:
	gas = move_toward(gas, 0.0, dt * 5.0)
	var lenta := 0.0 if MotorDados.eletrico(m.dados) else 900.0
	giro = lerpf(giro, lenta, 1.0 - exp(-dt * (1.6 if giro > 1800.0 else 4.0)))
	m.rolo_vel = _vel_do_giro(giro) if giro > lenta + 80.0 else move_toward(m.rolo_vel, 0.0, dt * 6.0)


func _vel_do_giro(g: float) -> float:
	return g / float(_curva["corte"]) * float(m.dados.get("vmax", 50)) * 0.9 * float(Dados.MOTOR[_nivel][3]) * 0.92


func _puxar(dt: float) -> void:
	var pe := _pe()
	gas = move_toward(gas, pe, dt * 5.0)
	var corte := float(_curva["corte"])
	if pe < 0.05:
		estado = RESULTADO if _ate >= float(_curva["giro_cv"]) * 1.04 else PRONTO
		if estado == RESULTADO:
			_terminar()
		else:
			m.toast("SOLTOU CEDO: segura o acelerador até o corte", 2.2)
			_ate = 0.0
			_arrumar()
		return
	# carro mais forte sobe o giro mais rápido (uns 8 s original, perto de 6 s no turbo)
	var media := float(_curva["kgfm"]) * 0.88
	var dur := 8.0 / pow(float(Dados.MOTOR[_nivel][2]), 0.7)
	var sobe := (corte - 1000.0) / dur * clampf(MotorDados.no_giro(_curva, maxf(giro, 1000.0)).y / media, 0.35, 1.4)
	giro += sobe * gas * dt
	m.rolo_vel = _vel_do_giro(giro)
	_ate = maxf(_ate, giro)
	if giro >= corte:
		giro = corte
		_ate = 99999.0
		estado = RESULTADO
		if m.ronco and not MotorDados.eletrico(m.dados):
			m.ronco.pipocar(3)
		_terminar()


func _terminar() -> void:
	_ate = 99999.0
	gas = 0.0
	var ja: Array = Dados.cfg().get("dina", [])
	if not (ja.has(_nivel) or ja.has(float(_nivel))):
		ja = ja.duplicate()
		ja.append(_nivel)
		Dados.mudar("dina", ja)
		m.cfg = Dados.cfg()
		Dados.ganhar_xp(15, "dinamômetro")
	_arrumar()


## compra a próxima preparação ali mesmo: abre o capô, chave trabalhando, fecha
func comprar(k: int) -> void:
	if estado != RESULTADO or k != _nivel + 1:
		return
	if not Dados.pagar(int(Dados.MOTOR[k][1])):
		m.toast("SEM DINHEIRO PRA ESSA PREPARAÇÃO", 2.2)
		return
	Dados.mudar("motor", k)
	m.cfg = Dados.cfg()
	m.visual.por_preparacao(m.cfg)
	estado = INSTALANDO
	_t = 0.0
	_t_chave = 0.4
	_painel.visible = false
	if m.visual.partes.has("frente") and not m.visual.aberto("frente"):
		m.visual.abrir("frente")
	m.toast("INSTALANDO: " + str(MotorDados.nome(m.dados, k)[1]).to_upper(), 2.8)


# ======================================================================= carro no rolo
## quanto a roda desce entre os dois rolos (depende do raio dela)
func _afunda() -> float:
	var r: float = m.visual.raio()
	return sqrt(maxf(0.01, (r + R_ROLO) * (r + R_ROLO) - MEIO_VAO * MEIO_VAO)) - FUNDO_ROLO - r


func _ajeitar_rolos(k: float) -> void:
	var z := Z_FRENTE - (float(m.dados["axF"]) - float(m.dados["axR"]))
	_rolos[1].position.z = lerpf(_rolos[1].position.z, z, clampf(k * 1.6, 0.0, 1.0) * 0.2 if k < 0.98 else 1.0)


## cinta de cada ponta do carro até a argola no chão
func _amarrar() -> void:
	var v: CarroVisual = m.visual
	var inv := global_transform.affine_inverse()
	var larg := float(m.dados["W"]) / 2.0
	for i in 4:
		var frente := i < 2
		var s := -1.0 if i % 2 == 0 else 1.0
		var z: float = (v.frente_z - 0.09) if frente else (v.tras_z + 0.09)
		var a: Vector3 = inv * (m.carro.global_transform * Vector3(s * larg * 0.42, 0.0, z))
		a.y = 0.27                                    # na altura do gancho de reboque, no para-choque
		var b := Vector3(s * (larg + 0.05), 0.05, a.z + (0.66 if frente else -0.66))
		var c := _cintas[i]
		c.visible = true
		var eixo := b - a
		c.transform = Transform3D(Basis.looking_at(eixo.normalized(), Vector3.UP), (a + b) / 2.0)
		(c.get_node("fita") as Node3D).scale.z = eixo.length()
		(c.get_node("catraca") as Node3D).position.z = -eixo.length() * 0.18


# ======================================================================= tela
func _dados_tela() -> Dictionary:
	var n := MotorDados.nome(m.dados, _nivel)
	return {"nome": m.dados["nome"], "preparo": str(n[0]) + " · " + str(n[1]), "agora": _curva, "ate": _ate, "antes": _antes,
		"rot_antes": _rot_antes.to_lower(), "giro": giro, "gas": gas if estado == PUXANDO else 0.0, "fim": estado == RESULTADO}


func _mostrar_tv(d: Dictionary) -> void:
	_graf_tv.mostrar(d)
	_tv.render_target_update_mode = SubViewport.UPDATE_ONCE


func _arrumar() -> void:
	for n in _linha.get_children():
		_linha.remove_child(n)
		if n != _medir:
			n.queue_free()
	match estado:
		PRONTO: _dica.text = "SEGURA O ACELERADOR (W) ATÉ O CORTE"
		PUXANDO: _dica.text = "NÃO SOLTA!"
		SOLTOU: _dica.text = "SOLTA O ACELERADOR"
		RESULTADO: _dica.text = "ESTÁGIO MÁXIMO: esse motor tá no talo!" if _nivel >= Dados.MOTOR.size() - 1 else "Quer mais? Escolhe a preparação e mede de novo:"
	if estado == RESULTADO:
		_linha.add_child(_medir)
		if _nivel < Dados.MOTOR.size() - 1:
			var k := _nivel + 1
			var n := MotorDados.nome(m.dados, k)
			var mais := float(MotorDados.curva(m.dados, k)["cv"]) - float(_curva["cv"])
			var b := _botao("%s: %s\n+%d cv · %s" % [n[0], n[1], roundi(mais), Dados.reais(int(Dados.MOTOR[k][1]))], false)
			b.add_theme_font_size_override("font_size", 17)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.pressed.connect(comprar.bind(k))
			_linha.add_child(b)
	_posicionar.call_deferred()


func _posicionar() -> void:
	if not is_inside_tree():
		return
	var t := get_viewport().get_visible_rect().size
	var larg := clampf(t.x * 0.40, 430.0, 760.0)
	_graf.custom_minimum_size = Vector2(larg, larg * 0.62)
	_dica.custom_minimum_size = Vector2(larg, 0)     # sem isso a frase quebra letra por letra e o painel nasce comprido
	_painel.reset_size()
	_painel.position = Vector2(t.x - _painel.size.x - 22.0 - m._margem_segura(), maxf(16.0, (t.y - _painel.size.y) * 0.32))
	_sair.reset_size()
	_sair.position = Vector2(24.0 + m._margem_segura(), t.y - _sair.size.y - 24.0)


func _process(_dt: float) -> void:
	if not ativo:
		var mostra: bool = not m.pe and m.carro != null and carro_perto() and m.carro.linear_velocity.length() < 1.0 and not of.carro_alto and not of.elev.ativo and not of.elev.andando \
			and not m.congelado and not m.foto and not m.mapa_aberto and m.intro <= 0.0
		if mostra != _botao_carro.visible:
			_botao_carro.visible = mostra
		if mostra:
			var t := get_viewport().get_visible_rect().size
			_botao_carro.reset_size()
			_botao_carro.position = Vector2(t.x / 2.0 - _botao_carro.size.x - 8.0, t.y - _botao_carro.size.y - 28.0 if m._com_toque() else m.y_fileira())
		return
	_botao_carro.visible = false
	if _painel.visible:
		var d := _dados_tela()
		_graf.mostrar(d)
		_mostrar_tv(d)


## T dentro do carro começa; ESC (ou F) sai. true = a tecla era minha
func tecla(k: int) -> bool:
	if not ativo:
		if k == KEY_T and not m.pe and _botao_carro.visible:
			comecar()
			return true
		return false
	if (k == KEY_ESCAPE or k == KEY_F):
		sair()
	return k != KEY_N


## câmera: começa na traseira, pertinho do rolo, e vai pra frente do carro conforme o giro sobe
func camera(dt: float) -> bool:
	if not ativo:
		return false
	_cam_t += dt
	var f := clampf(giro / float(_curva.get("corte", 6000.0)), 0.0, 1.0)
	var k := smoothstep(0.15, 0.95, f) if estado == PUXANDO else (0.0 if estado in [SUBINDO, PRONTO, SOLTOU] else 1.0)
	_k_cam = lerpf(_k_cam, k, 1.0 - exp(-dt * (1.6 if estado == PUXANDO else 1.1)))
	var az: float = lerpf(-2.42, -0.72, _k_cam) + sin(_cam_t * 0.25) * 0.07 + m.cam_yaw       # 0 = de frente pro carro
	var comp: float = m.visual.frente_z - m.visual.tras_z
	var dist := lerpf(4.9, 5.5, _k_cam) * clampf(comp / 4.45, 0.95, 1.22)     # caminhonete: câmera mais longe
	var foco: Vector3 = global_transform * Vector3(0.0, 0.62, 0.0)
	var dir: Vector3 = global_basis * Vector3(sin(az), 0, cos(az))
	var lado: Vector3 = global_basis * Vector3(cos(az), 0, -sin(az))
	var alvo := foco + dir * dist + Vector3.UP * lerpf(0.75, 0.95, _k_cam)
	if _cam_t < 0.05:
		m.cam_pos = alvo
	m.cam_pos = m.cam_pos.lerp(alvo, 1.0 - exp(-dt * 3.0))
	var treme: float = 0.012 * m.rolo_gas * f + maxf(0.0, m.tremor) * 0.05
	m.tremor = maxf(0.0, m.tremor - dt * 1.5)
	m.cam.global_position = m.cam_pos + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * treme
	# o gráfico fica na direita da tela: o carro vai um pouco pra esquerda
	_lado_cam = lerpf(_lado_cam, 1.75 if _painel.visible else 0.0, 1.0 - exp(-dt * 3.0))
	m.cam.look_at(foco + lado * _lado_cam, Vector3.UP)
	return true


var _k_cam := 0.0
var _lado_cam := 0.0
