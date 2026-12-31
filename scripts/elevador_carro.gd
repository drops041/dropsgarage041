class_name ElevadorCarro
extends Node3D
## (24/12) ELEVADOR DE CARRO: plataforma que sobe do salão pro segundo andar com o carro (e a pessoa) em cima.
##  - no carro: G (ou o botão). O jogo coloca o carro na plataforma, sobe e solta lá em cima; descendo, ele já sai
##    virado pra rua. A pé: E no botão amarelo do poste ou em cima da plataforma.
##  - a cancela de cima só abre com a plataforma lá; não desce se tiver gente ou carro embaixo.
## Coordenadas da oficina (Oficina.xf). Chamado pelo main todo passo da física: passo(dt).

const LUGAR := Vector3(5.72, 0.0, 17.1)           # centro do buraco (drops_andar2.py: ELEV)
const ANDAR := 4.72                               # piso de cima
const MEIA := Vector2(1.46, 3.01)                 # metade da plataforma (x, z)
const CHAO := 0.034                               # altura da plataforma embaixo (rente ao piso)
const VEL := 0.95
const SAIDA := Vector3(2.8, 0.0, 20.3)            # onde o carro aparece quando desce: reto pro portão
const CAIXA_BAIXO := Vector3(4.02, 0.0, 14.2)
const CAIXA_CIMA := Vector3(4.02, ANDAR, 20.2)

var of: Oficina
var m: Node
var h := CHAO                                     # altura da plataforma agora
var alvo := CHAO
var ativo := false                                # comando de dentro do carro em andamento
var andando := false
var _passos: Array = []                           # o que falta fazer (de dentro do carro)
var _levando := false                             # tem carro preso na plataforma
var _outros: Array = []                           # (modo história) o seu carro estacionado em cima dela
var _rel := Transform3D()                         # carro em relação à plataforma
var _corpo: AnimatableBody3D
var _bracos: Array = []
var _cancela: Node3D
var _trava: CollisionShape3D
var _abre := 0.0
var _giro_luz: Array = []
var _luz: OmniLight3D
var _som: AudioStreamPlayer3D
var _bip: AudioStreamPlayer3D
var _tela: CanvasLayer
var _preto: ColorRect
var _botao: Button
var _t := 0.0
var _de := Transform3D()
var _para := Transform3D()
var _cam_cima := false
var _cam_nova := true


func _init(oficina: Oficina) -> void:
	of = oficina
	m = oficina.m
	name = "ElevadorCarro"


func _ready() -> void:
	position = LUGAR
	_montar()
	_montar_tela()
	_por(h)


# ======================================================================= montagem
func _mat(cor: Color, metal := 0.0, asp := 0.6, brilho := 0.0) -> StandardMaterial3D:
	return of._mat(cor, metal, asp, brilho)


func _peca(pai: Node3D, tam: Vector3, pos: Vector3, mat: Material, giro := Vector3.ZERO) -> MeshInstance3D:
	var b := of._caixa(pai, tam, pos, mat, giro)
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return b


func _colisor(pai: Node3D, tam: Vector3, pos: Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = tam
	cs.shape = bs
	cs.position = pos
	pai.add_child(cs)
	return cs


## faixa preta e amarela de segurança
func _zebra() -> StandardMaterial3D:
	var im := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		for x in 64:
			im.set_pixel(x, y, Color(1.0, 0.76, 0.03) if posmod(x + y, 64) < 32 else Color(0.03, 0.03, 0.035))
	im.generate_mipmaps()
	var s := StandardMaterial3D.new()
	s.albedo_texture = ImageTexture.create_from_image(im)
	s.roughness = 0.55
	s.uv1_triplanar = true
	s.uv1_scale = Vector3.ONE * 3.2
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return s


func _montar() -> void:
	var aco := _mat(Color(0.13, 0.135, 0.15), 0.6, 0.45)
	var preto := _mat(Color(0.012, 0.012, 0.014), 0.0, 0.95)
	var amar := _mat(Color(1.0, 0.78, 0.04), 0.0, 0.5)
	var zebra := _zebra()
	var chapa: Material = of.dina._chapa()
	# fosso (aparece quando a plataforma sobe) e moldura no piso
	of._caixa(self, Vector3(MEIA.x * 2.0, 0.004, MEIA.y * 2.0), Vector3(0, 0.029, 0), preto)
	for s: float in [-1.0, 1.0]:
		of._caixa(self, Vector3(0.09, 0.012, MEIA.y * 2.0 + 0.18), Vector3(s * (MEIA.x + 0.045), 0.03, 0), zebra)
		of._caixa(self, Vector3(MEIA.x * 2.0, 0.012, 0.09), Vector3(0, 0.03, s * (MEIA.y + 0.045)), zebra)
	# plataforma
	_corpo = AnimatableBody3D.new()
	_corpo.sync_to_physics = false
	add_child(_corpo)
	_peca(_corpo, Vector3(MEIA.x * 2.0, 0.05, MEIA.y * 2.0), Vector3(0, -0.025, 0), chapa)
	_peca(_corpo, Vector3(MEIA.x * 2.0 - 0.1, 0.12, MEIA.y * 2.0 - 0.1), Vector3(0, -0.11, 0), aco)
	for s: float in [-1.0, 1.0]:
		of._caixa(_corpo, Vector3(0.012, 0.10, MEIA.y * 2.0), Vector3(s * (MEIA.x + 0.004), -0.06, 0), zebra)
		of._caixa(_corpo, Vector3(MEIA.x * 2.0, 0.10, 0.012), Vector3(0, -0.06, s * (MEIA.y + 0.004)), zebra)
		of._caixa(_corpo, Vector3(0.07, 0.008, MEIA.y * 2.0 - 0.1), Vector3(s * (MEIA.x - 0.06), 0.002, 0), amar)
	_colisor(_corpo, Vector3(MEIA.x * 2.0, 0.16, MEIA.y * 2.0), Vector3(0, -0.08, 0))
	# tesoura: dois X compridos, com pino no meio, e dois pistões
	var braco := _mat(Color(0.95, 0.70, 0.03), 0.25, 0.42)
	for s: float in [-1.0, 1.0]:
		for q: float in [-1.0, 1.0]:
			var b := Node3D.new()
			add_child(b)
			_peca(b, Vector3(0.07, 0.15, COMP), Vector3.ZERO, braco)
			for e: float in [-1.0, 1.0]:
				of.dina._cilindro(b, 0.075, 0.12, Vector3(0, 0, e * (COMP / 2.0 - 0.03)), aco)
			_bracos.append([b, s * (1.08 if q > 0.0 else 0.99), q])
		var p := Node3D.new()
		add_child(p)
		of.dina._cilindro(p, 0.065, 1.7, Vector3(0, 0, -0.85), aco, 2)
		var haste: MeshInstance3D = of.dina._cilindro(p, 0.04, 1.7, Vector3.ZERO, _mat(Color(0.75, 0.76, 0.78), 0.95, 0.15), 2)
		_bracos.append([p, s * 0.72, 0.0, haste])
	var eixo: MeshInstance3D = of.dina._cilindro(self, 0.05, 2.2, Vector3.ZERO, aco)
	_bracos.append([eixo, 0.0, 9.0])
	# quatro postes até a laje e luz giratória neles
	for x: float in [-1.57, 1.57]:
		for z: float in [-3.12, 3.12]:
			var po := StaticBody3D.new()
			po.position = Vector3(x, 0, z)
			add_child(po)
			_peca(po, Vector3(0.13, 4.24, 0.13), Vector3(0, 2.12, 0), aco)
			of._caixa(po, Vector3(0.135, 1.1, 0.135), Vector3(0, 0.58, 0), zebra)
			of._caixa(po, Vector3(0.26, 0.025, 0.26), Vector3(0, 0.04, 0), aco)
			_colisor(po, Vector3(0.14, 4.2, 0.14), Vector3(0, 2.1, 0))
	for c in [CAIXA_BAIXO, CAIXA_CIMA]:
		var g := Node3D.new()
		g.position = Vector3(-1.57 - 0.09, c.y, -3.12 if c.y < 1.0 else 3.12)
		add_child(g)
		if c.y > 1.0:
			_caixa_cima = g
		_peca(g, Vector3(0.10, 0.30, 0.20), Vector3(0, 1.2, 0), amar)
		for k in 2:
			of.dina._cilindro(g, 0.032, 0.025, Vector3(-0.055, 1.265 - k * 0.12, 0), _mat([Color(0.1, 0.85, 0.2), Color(0.9, 0.08, 0.06)][k], 0.0, 0.4, 1.2))
		var gl: MeshInstance3D = of.dina._cilindro(g, 0.06, 0.11, Vector3(0.09, (1.55 if c.y > 1.0 else 2.3), 0), _mat(Color(1.0, 0.45, 0.0), 0.0, 0.3), 1)
		_giro_luz.append(gl)
	_luz = OmniLight3D.new()
	_luz.light_color = Color(1.0, 0.55, 0.1)
	_luz.omni_range = 5.0
	_luz.light_energy = 0.0
	_luz.light_specular = 0.2
	add_child(_luz)
	_guarda_corpo(aco, amar, zebra)
	_som = AudioStreamPlayer3D.new()
	_som.bus = &"Efeitos"
	_som.stream = of._gerar_som(0)
	_som.volume_db = -11.0
	_som.unit_size = 4.0
	_som.max_distance = 30.0
	add_child(_som)
	_bip = AudioStreamPlayer3D.new()
	_bip.bus = &"Efeitos"
	_bip.stream = _gerar_bip()
	_bip.volume_db = -23.0
	_bip.unit_size = 4.0
	_bip.max_distance = 30.0
	add_child(_bip)


const COMP := 5.5                                 # comprimento de cada braço da tesoura


## guarda-corpo em volta do buraco lá em cima e a cancela do lado do dinamômetro
func _guarda_corpo(aco: Material, amar: Material, zebra: Material) -> void:
	var g := StaticBody3D.new()
	g.position.y = ANDAR
	add_child(g)
	var x0 := -1.60
	var x1 := 1.60
	var z0 := -3.15
	var z1 := 3.12
	for l in [[Vector3(x0, 0, z0), Vector3(x0, 0, z1)], [Vector3(x1, 0, z0), Vector3(x1, 0, z1)], [Vector3(x0, 0, z0), Vector3(x1, 0, z0)]]:
		var a: Vector3 = l[0]
		var b: Vector3 = l[1]
		var c := (a + b) / 2.0
		var comp := a.distance_to(b)
		var d := (b - a).normalized()
		var tam := d.abs() * comp
		for y in [[1.05, 0.05, amar], [0.70, 0.03, aco], [0.38, 0.03, aco]]:
			_peca(g, tam + Vector3(0.05, y[1], 0.05) * (Vector3.ONE - d.abs()) + d.abs() * 0.05, c + Vector3.UP * float(y[0]), y[2])
		of._caixa(g, tam + Vector3(0.012, 0.12, 0.012) * (Vector3.ONE - d.abs()), c + Vector3.UP * 0.06, zebra)
		var n := roundi(comp / 1.25)
		for k in n + 1:
			_peca(g, Vector3(0.05, 1.05, 0.05), a.lerp(b, float(k) / n) + Vector3.UP * 0.525, aco)
		_colisor(g, tam + Vector3(0.08, 1.15, 0.08) * (Vector3.ONE - d.abs()), c + Vector3.UP * 0.575)
	_cancela = Node3D.new()
	_cancela.position = Vector3(x1, ANDAR + 0.98, z1 + 0.04)
	add_child(_cancela)
	_peca(_cancela, Vector3(3.12, 0.10, 0.04), Vector3(-1.58, 0, 0), zebra)
	_peca(_cancela, Vector3(0.34, 0.16, 0.08), Vector3(0.12, 0, 0), aco)        # contrapeso
	for x: float in [x0, x1]:
		_peca(g, Vector3(0.12, 1.08, 0.12), Vector3(x, 0.54, z1 + 0.04), amar if x > 0.0 else aco)
	_trava = _colisor(g, Vector3(3.2, 1.2, 0.08), Vector3(0, 0.6, z1 + 0.04))


func _gerar_bip() -> AudioStreamWAV:
	var hz := 22050
	var n := hz
	var b := PackedByteArray()
	b.resize(n * 2)
	for i in n:
		var t := float(i) / hz
		var env := clampf(minf(t, 0.22 - t) / 0.012, 0.0, 1.0) if t < 0.22 else 0.0
		b.encode_s16(i * 2, int((sin(t * TAU * 920.0) + 0.25 * sin(t * TAU * 1840.0)) * env * 11000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = hz
	w.data = b
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	return w


func _montar_tela() -> void:
	_tela = CanvasLayer.new()
	_tela.layer = 7
	add_child(_tela)
	_preto = ColorRect.new()
	_preto.color = Color(0, 0, 0, 0)
	_preto.set_anchors_preset(Control.PRESET_FULL_RECT)
	_preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.add_child(_preto)
	_botao = of.dina._botao("SUBIR PRO 2º ANDAR (G)", true)
	_botao.pressed.connect(comecar)
	_botao.visible = false
	_tela.add_child(_botao)


# ======================================================================= onde está cada um
func em_cima() -> bool:
	return h > ANDAR - 0.05


func embaixo() -> bool:
	return h < CHAO + 0.02


## o ponto está dentro do quadrado da plataforma (visto de cima)?
func _no_quadrado(l: Vector3, folga := 0.0) -> bool:
	return absf(l.x - LUGAR.x) < MEIA.x + folga and absf(l.z - LUGAR.z) < MEIA.y + folga


func _carro_l() -> Vector3:
	return of.local(of._centro_carro())


## andar do carro: 0 = fora da oficina, 1 = salão, 2 = em cima
func andar_carro() -> int:
	if m.carro == null:
		return 0
	var c := _carro_l()
	if c.z < 13.4 or c.z > 28.6 or c.x > 8.3 or c.x < -5.3:
		return 0
	if c.y > ANDAR - 0.6:
		return 2
	return 1 if c.y < 1.6 and c.x > -0.2 else 0


func _carro_na_plataforma() -> bool:
	if m.carro == null:
		return false
	var c := _carro_l()
	return _no_quadrado(c, 0.35) and absf(c.y - h) < 1.3


func _alguem_embaixo() -> String:
	if m.pe and m.pessoa:
		var p := of.local(m.pessoa.global_position)
		if _no_quadrado(p, 0.35) and p.y < h - 0.6:
			return "SAI DE BAIXO DA PLATAFORMA"
	if m.carro:
		var c := _carro_l()
		if _no_quadrado(c, 1.2) and c.y < h - 1.4:
			return "TEM CARRO EMBAIXO DA PLATAFORMA"
	var pk := _parado()
	if pk:
		var q := of.local(pk.global_position)
		if _no_quadrado(q, 1.6) and q.y < h - 1.4:
			return "TEM CARRO EMBAIXO DA PLATAFORMA"
	return ""


## (modo história) o carro do jogador, estacionado enquanto ele mexe no do cliente
func _parado() -> Node3D:
	var hi = m.get("historia")
	var p = hi.get("parado") if hi else null
	return p as Node3D if p != null and is_instance_valid(p) else null


# ======================================================================= a pé
func acao(l: Vector3) -> String:
	if ativo or andando:
		return ""
	var cima := l.y > ANDAR - 0.8
	var nela := _no_quadrado(l, -0.1) and absf(l.y - h) < 0.6 and l.x < 6.75
	var cx := CAIXA_CIMA if cima else CAIXA_BAIXO
	var na_caixa := Vector2(l.x - cx.x, l.z - cx.z).length() < 1.0
	if not nela and not na_caixa:
		return ""
	var aqui := em_cima() if cima else embaixo()
	if not aqui:
		return "CHAMAR O ELEVADOR"
	return "DESCER DE ELEVADOR" if cima else "SUBIR DE ELEVADOR"


func fazer(a: String) -> void:
	if a == "CHAMAR O ELEVADOR":
		_ir(ANDAR if h < 2.0 else CHAO)
	elif a == "SUBIR DE ELEVADOR":
		_ir(ANDAR)
	elif a == "DESCER DE ELEVADOR":
		_ir(CHAO)


func e_minha(a: String) -> bool:
	return a in ["CHAMAR O ELEVADOR", "SUBIR DE ELEVADOR", "DESCER DE ELEVADOR"]


## manda a plataforma pra uma altura, levando o carro se ele estiver em cima
func _ir(y: float) -> bool:
	if of.dina.ativo or (is_equal_approx(h, y)):
		return false
	if y < h:
		var quem := _alguem_embaixo()
		if quem != "":
			m.toast(quem, 2.4)
			return false
	_levando = _carro_na_plataforma()
	if _levando:
		_prender()
	_outros = []
	var pk := _parado()
	if pk and _no_quadrado(of.local(pk.global_position), 0.6) and absf(of.local(pk.global_position).y - h) < 1.3:
		_outros.append(pk)
	alvo = y
	andando = true
	_som.play()
	_bip.play()
	return true


func _prender() -> void:
	m.prender_carro()
	_rel = _corpo.global_transform.affine_inverse() * m.carro.global_transform


func _soltar_carro() -> void:
	m.soltar_carro()
	_levando = false


## tem carro preso na plataforma se mexendo?
func levando() -> bool:
	return andando and _levando


# ======================================================================= de dentro do carro
func _pode() -> bool:
	if ativo or andando or m.carro == null or of.dina.ativo:
		return false
	if of.carro_alto or of.subindo != 0:
		m.toast("DESCE O ELEVADOR DA CABINE PRIMEIRO")
		return false
	if of.desm and of.desm.carregando != "":
		m.toast("GUARDA A PEÇA NO CAVALETE PRIMEIRO")
		return false
	if andar_carro() == 0:
		m.toast("TRAZ O CARRO PRO SALÃO DA OFICINA", 2.4)
		return false
	if m.carro.linear_velocity.length() > 1.5:
		m.toast("PARA O CARRO PRIMEIRO")
		return false
	return true


func comecar() -> void:
	if not _pode() or m.pe:
		return
	var a := andar_carro()
	ativo = true
	_cam_nova = true
	_cam_cima = a == 2
	_passos = []
	if (a == 2) != em_cima():
		_passos.append("chamar")
	_passos.append("entrar")
	_passos.append("subir" if a == 1 else "descer")
	if a == 2:
		_passos.append("sair")
	m.prender_carro()
	of.dina._esconder_hud(true)
	_proximo()


func _proximo() -> void:
	_t = 0.0
	if _passos.is_empty():
		_fim()
		return
	match str(_passos[0]):
		"chamar":
			alvo = ANDAR if _cam_cima else CHAO
			if alvo < h:
				var quem := _alguem_embaixo()
				if quem != "":
					m.toast("TIRA O CARRO DE BAIXO DA PLATAFORMA", 2.6)
					_passos = []
					_fim()
					return
			andando = true
			_som.play()
			_bip.play()
			m.toast("CHAMANDO O ELEVADOR…", 1.6)
		"entrar":
			_de = m.carro.global_transform
			_para = pose(LUGAR + Vector3(0, h, 0), 1.0)
		"subir", "descer":
			if not _ir(ANDAR if _passos[0] == "subir" else CHAO):
				_passos = []
				_fim()
		"sair":
			_levando = false                                   # continua preso: só muda de lugar
			_de = m.carro.global_transform
			_para = pose(SAIDA, -1.0)


func _fim() -> void:
	ativo = false
	_soltar_carro()
	_preto.color.a = 0.0
	m.rolo_vel = 0.0
	of.dina._esconder_hud(false)
	m.cam_yaw = 0.0
	if em_cima():
		m.toast("DINAMÔMETRO (T) · DESCER (G)", 2.6)


## carro centralizado num ponto da oficina, de frente pro fundo (+1) ou pra rua (-1), com as rodas no piso
func pose(centro: Vector3, frente: float) -> Transform3D:
	var fwd: Vector3 = of.xf.basis * Vector3(0, 0, frente)
	var b := Basis.looking_at(-fwd, Vector3.UP)
	var meio: float = (m.visual.frente_z + m.visual.tras_z) / 2.0
	var p: Vector3 = of.xf * centro - b * Vector3(0, 0, meio)
	# altura: a mesma folga que o carro tem agora entre a origem dele e o piso onde está
	var c := _carro_l()
	var piso := ANDAR if c.y > ANDAR - 0.6 else 0.03
	p.y = (of.xf * centro).y + clampf(of.local(m.carro.global_position).y - piso, 0.0, 0.6)
	return Transform3D(b, p)


## leva o carro de um lugar pro outro: reto rodando quando dá; senão a tela escurece e ele já aparece no lugar.
## true = terminou
static func manobrar(main: Node, preto: ColorRect, de: Transform3D, para: Transform3D, t: float, dt: float) -> bool:
	var d := para.basis.inverse() * (para.origin - de.origin)
	var alinhado := de.basis.z.dot(para.basis.z) > 0.94 and absf(d.x) < maxf(0.25, absf(d.z) * 0.22)
	if alinhado:
		var dur := clampf(d.length() / 2.0, 0.5, 3.4)
		var k := smoothstep(0.0, 1.0, clampf(t / dur, 0.0, 1.0))
		var antes: Vector3 = main.carro.global_position
		main.carro.global_transform = Transform3D(Basis(de.basis.get_rotation_quaternion().slerp(para.basis.get_rotation_quaternion(), k)), de.origin.lerp(para.origin, k))
		main.rolo_vel = (main.carro.global_position - antes).dot(main.carro.global_basis.z) / maxf(dt, 0.001)
		if t >= dur:
			main.rolo_vel = 0.0
			return true
		return false
	const F := 0.28
	preto.color.a = clampf(t / F, 0.0, 1.0) if t < F * 1.5 else clampf(1.0 - (t - F * 1.5) / F, 0.0, 1.0)
	if t >= F and main.carro.global_transform != para:
		main.carro.global_transform = para
		main._tem_xf = false
	return t >= F * 2.5


# ======================================================================= todo passo da física
func passo(dt: float) -> void:
	_mover(dt)
	if not ativo:
		return
	_t += dt
	if _passos.is_empty():
		return
	match str(_passos[0]):
		"chamar":
			if not andando:
				_passos.pop_front()
				_proximo()
		"entrar", "sair":
			if manobrar(m, _preto, _de, _para, _t, dt):
				_passos.pop_front()
				_proximo()
		"subir", "descer":
			if not andando and _t > 0.4:
				_passos.pop_front()
				_proximo()


func _mover(dt: float) -> void:
	var abrir := 1.0 if em_cima() and not andando else 0.0
	_abre = move_toward(_abre, abrir, dt * 1.6)
	_cancela.rotation.z = -smoothstep(0.0, 1.0, _abre) * 1.45
	if _trava.disabled != (_abre > 0.6):                # mexer nisso todo passo acordava a física à toa
		_trava.disabled = _abre > 0.6
	_luz.light_energy = 0.0
	if andando:
		var falta := absf(alvo - h)
		var v := VEL * clampf(minf(falta, absf(h - (CHAO if alvo > h else ANDAR)) + 0.12) / 0.45, 0.12, 1.0)
		var de := h
		h = move_toward(h, alvo, v * dt)
		_por(h)
		for o in _outros:
			if is_instance_valid(o):
				(o as Node3D).global_position.y += h - de
		if _levando and m.carro:
			m.carro.global_transform = _corpo.global_transform * _rel
		var pisca := fmod(m.tempo * 1.6, 1.0)
		for g in _giro_luz:
			((g as MeshInstance3D).material_override as StandardMaterial3D).emission_enabled = pisca < 0.5
			((g as MeshInstance3D).material_override as StandardMaterial3D).emission = Color(1.0, 0.45, 0.02)
			((g as MeshInstance3D).material_override as StandardMaterial3D).emission_energy_multiplier = 3.0
		_luz.position = Vector3(-1.2, 2.3 if h < 2.6 else ANDAR + 1.6, -2.9 if h < 2.6 else 3.0)
		_luz.light_energy = 1.4 if pisca < 0.5 else 0.0
		if is_equal_approx(h, alvo):
			andando = false
			_som.stop()
			_bip.stop()
			for g in _giro_luz:
				((g as MeshInstance3D).material_override as StandardMaterial3D).emission_enabled = false
			if not ativo and _levando:
				_soltar_carro()


## põe a plataforma e a tesoura na altura y
func _por(y: float) -> void:
	_corpo.position.y = y
	_som.position.y = y
	_bip.position.y = y
	var topo := y - 0.24                              # onde o braço encosta embaixo da plataforma
	var base := -0.12
	var alt := clampf(topo - base, 0.02, COMP * 0.97)
	var ang := asin(alt / COMP)
	for b in _bracos:
		var n: Node3D = b[0]
		var q: float = b[2]
		n.visible = topo > 0.0
		if q == 9.0:                                     # pino do meio
			n.position = Vector3(0, base + alt / 2.0, 0)
		elif q == 0.0:                                   # pistão: do chão até o braço
			var a := Vector3(float(b[1]), 0.05, 1.3)
			var e := Vector3(float(b[1]), base + alt * 0.72, -cos(ang) * COMP * 0.22)
			n.transform = Transform3D(Basis.looking_at((e - a).normalized(), Vector3.UP if alt > 0.3 else Vector3.RIGHT), a)
			var comp := a.distance_to(e)
			(b[3] as Node3D).position.z = -(comp - 0.85)
			n.visible = comp > 1.7 and topo > 0.3
		else:
			n.position = Vector3(float(b[1]), base + alt / 2.0, 0)
			n.rotation.x = ang * q


# ======================================================================= câmera, teclas e botão
## subindo de carro: olha de baixo até a metade, depois lá de cima vendo o carro aparecer pelo buraco
func camera(dt: float) -> bool:
	if not ativo:
		return false
	var c := _carro_l()
	var cima := c.y > 2.2
	if not _passos.is_empty() and str(_passos[0]) == "sair":
		cima = false
	var pos := Vector3(1.6, 1.5, 22.7) if not cima else Vector3(1.55, ANDAR + 1.95, 23.9)
	if cima != _cam_cima or _cam_nova:
		_cam_cima = cima
		_cam_nova = false
		m.cam_pos = of.xf * pos
		_foco = c
	_foco = _foco.lerp(c, 1.0 - exp(-dt * 6.0))
	m.cam_pos = m.cam_pos.lerp(of.xf * pos, 1.0 - exp(-dt * 3.0))
	m.cam.global_position = m.cam_pos
	var alvo_l := _foco + Vector3(0, 0.35, 0)
	if not cima and (_passos.is_empty() or str(_passos[0]) != "sair"):
		alvo_l.y = maxf(alvo_l.y, 1.1)
	m.cam.look_at(of.xf * alvo_l, Vector3.UP)
	return true


var _foco := Vector3.ZERO
var _caixa_cima: Node3D


func tecla(k: int) -> bool:
	if k == KEY_G and not m.pe and not m.foto and not m.mapa_aberto and not of.dina.ativo and (ativo or andar_carro() > 0):
		comecar()
		return true
	return ativo and k in [KEY_F, KEY_T, KEY_E, KEY_ESCAPE]


func _process(_dt: float) -> void:
	var a := andar_carro()
	_caixa_cima.visible = not of.dina.ativo             # a câmera do dinamômetro passa por ali
	var mostra: bool = not ativo and not andando and not m.pe and a > 0 and m.carro.linear_velocity.length() < 1.0 and not of.carro_alto and not of.dina.ativo \
		and not m.congelado and not m.foto and not m.mapa_aberto and m.intro <= 0.0
	_botao.visible = mostra
	if mostra:
		_botao.text = Dados.sem_tecla("DESCER (G)" if a == 2 else "SUBIR PRO 2º ANDAR (G)")
		var t := get_viewport().get_visible_rect().size
		_botao.reset_size()
		_botao.position = Vector2(t.x / 2.0 + 8.0 if a == 2 else (t.x - _botao.size.x) / 2.0, t.y - _botao.size.y - 28.0 if m._com_toque() else m.y_fileira())
