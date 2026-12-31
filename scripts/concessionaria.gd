class_name Concessionaria
extends Node
## (v37) Concessionária DRAFAEL MOTORS (antes DROPS CAR; o dono é o Drafael), feita aqui no jogo.
## (23/12, pedido do dono) TRÊS ANDARES, com os carros só do lado de DENTRO e por VALOR: baratos no térreo, médios no
## 2º e caros no 3º. O térreo é de vidro; os de cima têm vidro fumê, então da rua só se vê o térreo: ele carrega
## primeiro (e bem antes de você chegar) e os de cima carregam enquanto você anda por lá. Cada andar só é desenhado
## quando você está nele (ou na escada).
## Coordenadas locais: origem no meio da frente do prédio; +Z = pátio/rua (0..7), o prédio vai de z 0 a -16.

const LARG := 30.0
const FUNDO := 16.0
const PE := 4.1                  # de um piso ao outro
const ANDARES := 3
const VIDRO_T := 3.55            # altura do vidro do térreo
const ESC_Z0 := -13.3            # escadas no fundo: começa aqui...
const ESC_X0 := 13.2             # ...do lado da parede (|x|) ...
const ESC_X1 := 7.0              # ...e chega no piso de cima aqui
const CAMADA_DENTRO := 2
const AMARELO := Color("ffd400")

var m: Node
var xf := Transform3D.IDENTITY
var _mats := {}
var paredes: Array = []        # (24/12) o que tapa a vista (Leveza.oclusores)
var _pai: Node3D                 # onde as próximas caixas entram (um grupo por andar)
var _andar: Array[Node3D] = []   # parede, forro, luz e placa de cada andar
var _expo: Array[Node3D] = []    # carros de cada andar


func _ready() -> void:
	if not m.mapa.tem("concessionaria"):
		return
	xf = m.mapa.xf("concessionaria")
	_predio()
	_carros()
	if not Dados.celular():
		_criar_drafael()      # (29/12) já na abertura: montar ele quando você chegava perto parava o jogo


func _mat(nome: String, cor: Color, rug := 0.85, metal := 0.0, emis := 0.0) -> StandardMaterial3D:
	if _mats.has(nome):
		return _mats[nome]
	var s := StandardMaterial3D.new()
	s.albedo_color = cor
	s.roughness = rug
	s.metallic = metal
	if cor.a < 1.0:
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		s.cull_mode = BaseMaterial3D.CULL_DISABLED
	if emis > 0.0:
		s.emission_enabled = true
		s.emission = Color(cor.r, cor.g, cor.b)
		s.emission_energy_multiplier = emis
	_mats[nome] = s
	return s


func _caixa(pos: Vector3, tam: Vector3, mat: Material, dentro := false, colide := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	mi.mesh = bm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if (dentro or mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED) else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if dentro:
		mi.layers = 1 << (CAMADA_DENTRO - 1)
	mi.visibility_range_end = 300.0
	(_pai if _pai else self).add_child(mi)
	mi.global_transform = xf * Transform3D(Basis(), pos)
	if _pai == null and colide and maxf(tam.x, tam.z) > 2.0:      # paredes de fora e lajes (o vidro não conta)
		paredes.append(mi)
	if colide:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = tam
		cs.shape = bx
		sb.add_child(cs)
		add_child(sb)
		sb.global_transform = mi.global_transform
	return mi


func _predio() -> void:
	for k in ANDARES:
		var g := Node3D.new()
		g.name = "Andar%d" % k
		add_child(g)
		_andar.append(g)
		var e := Node3D.new()
		e.name = "Carros%d" % k
		add_child(e)
		_expo.append(e)
	var branco := _mat("branco", Color(0.93, 0.93, 0.92), 0.6)
	if Dados.grafico_alto() and not Dados.leve() and ResourceLoader.exists(RuaReal.PASTA + "grafiato_nor.jpg"):      # (29/12) reboco com relevo, não um bloco liso
		branco.albedo_color = Color(1.55, 1.66, 1.86)
		branco.albedo_texture = load(RuaReal.PASTA + "grafiato_diff.jpg")
		branco.normal_enabled = true
		branco.normal_texture = load(RuaReal.PASTA + "grafiato_nor.jpg")
		branco.roughness = 0.9
		branco.uv1_triplanar = true
		branco.uv1_world_triplanar = true
		branco.uv1_scale = Vector3.ONE * 0.5
	var grafite := _mat("grafite", Color(0.1, 0.1, 0.11), 0.45, 0.3)
	var vidro := _mat("vidro", Color(0.55, 0.7, 0.8, 0.28), 0.05, 0.2)
	var fume := _mat("fume", Color(0.035, 0.05, 0.065, 0.86), 0.04, 0.55)
	var caixilho := _mat("caixilho", Color(0.08, 0.08, 0.09), 0.4, 0.6)
	var piso := _mat("piso", Color(0.82, 0.82, 0.83), 0.12, 0.0)
	var luz := _mat("luz", Color(1, 0.98, 0.92), 0.3, 0.0, 3.0)
	var parede_in := _mat("parede_in", Color(0.85, 0.85, 0.86), 0.8)
	var forro := _mat("forro", Color(0.9, 0.9, 0.9), 0.9)
	var filete := _mat("filete", AMARELO, 0.4, 0.0, 1.5)
	var hx := LARG / 2.0
	var zc := -FUNDO / 2.0
	var topo := PE * ANDARES + 0.2
	var fonte := SystemFont.new()
	fonte.font_weight = 900
	# piso do salão e calçada do pátio
	_caixa(Vector3(0, -0.15, zc), Vector3(LARG, 0.36, FUNDO), piso, true, true)
	_caixa(Vector3(0, -0.2, 3.5), Vector3(LARG + 4.0, 0.42, 7.0), _mat("patio", Color(0.55, 0.55, 0.56), 0.85), false, true)
	# vagas de cliente pintadas no pátio (agora ele é livre: é aqui que você para)
	for vx in [-11.5, -8.5, 8.5, 11.5]:
		for s in [-1.35, 1.35]:
			_caixa(Vector3(vx + s, 0.014, 3.7), Vector3(0.1, 0.012, 5.2), _mat("faixa", Color(0.95, 0.8, 0.1), 0.7))
	# paredes: laterais e fundo, brancas por fora
	for s in [-1.0, 1.0]:
		_caixa(Vector3(s * (hx - 0.15), topo / 2.0, zc), Vector3(0.3, topo, FUNDO), branco, false, true)
		for zz in [-4.0, -8.0, -12.0]:          # frisos grafite na lateral, pra não ficar um paredão liso
			_caixa(Vector3(s * (hx + 0.02), topo / 2.0 + 1.0, zz), Vector3(0.06, topo - 3.0, 0.5), grafite)
	_caixa(Vector3(0, topo / 2.0, -FUNDO + 0.15), Vector3(LARG, topo, 0.3), branco, false, true)
	_caixa(Vector3(0, topo + 0.2, zc - 0.1), Vector3(LARG + 0.6, 0.4, FUNDO + 0.2), branco)
	# lajes dos andares de cima, com o vão da escada num canto do fundo (1ª escada à esquerda, 2ª à direita)
	for k in range(1, ANDARES):
		var y := PE * k
		var lado := -1.0 if k == 1 else 1.0
		_caixa(Vector3(0, y - 0.13, ESC_Z0 / 2.0), Vector3(LARG - 0.6, 0.3, -ESC_Z0), piso, true, true)
		var larg := hx - 0.3 + ESC_X1
		_caixa(Vector3(-lado * (larg / 2.0 - ESC_X1), y - 0.13, (ESC_Z0 - FUNDO) / 2.0), Vector3(larg, 0.3, FUNDO + ESC_Z0 - 0.3), piso, true, true)
		_escada(k - 1, lado, grafite, filete, vidro, caixilho)
	# por dentro, andar por andar: parede clara, forro com luminária, luz e a placa com a faixa de preço
	for k in ANDARES:
		_pai = _andar[k]
		var y0 := PE * k
		var h := PE - 0.28
		for s in [-1.0, 1.0]:
			_caixa(Vector3(s * (hx - 0.32), y0 + h / 2.0, zc), Vector3(0.02, h, FUNDO - 0.4), parede_in, true)
			_caixa(Vector3(s * (hx - 0.34), y0 + 1.0, zc), Vector3(0.02, 0.1, FUNDO - 0.4), filete, true)
		_caixa(Vector3(0, y0 + h / 2.0, -FUNDO + 0.32), Vector3(LARG - 0.6, h, 0.02), parede_in, true)
		var fy := y0 + PE - 0.3
		# forro (com o vão da escada que sobe deste andar)
		if k < ANDARES - 1:
			var ld := -1.0 if k == 0 else 1.0
			var lg := hx - 0.3 + ESC_X1
			_caixa(Vector3(0, fy, ESC_Z0 / 2.0), Vector3(LARG - 0.6, 0.03, -ESC_Z0), forro, true)
			_caixa(Vector3(-ld * (lg / 2.0 - ESC_X1), fy, (ESC_Z0 - FUNDO) / 2.0), Vector3(lg, 0.03, FUNDO + ESC_Z0), forro, true)
		else:
			_caixa(Vector3(0, fy, zc), Vector3(LARG - 0.6, 0.03, FUNDO - 0.4), forro, true)
		for zz in [-3.4, -7.0, -10.6]:
			for xx in [-10.0, -3.4, 3.4, 10.0]:
				_caixa(Vector3(xx, fy - 0.03, zz), Vector3(4.6, 0.04, 0.22), luz, true)
		for xx in [-9.5, 0.0, 9.5]:
			var l := OmniLight3D.new()
			l.light_color = Color(1, 0.97, 0.92)
			l.light_energy = 1.7
			l.omni_range = 11.0
			l.shadow_enabled = false
			_andar[k].add_child(l)
			l.global_position = xf * Vector3(xx, y0 + PE - 0.9, -7.0)
		_placa_do_andar(k, fonte)
	_pai = null
	# TÉRREO: fachada de vidro com caixilhos e a porta no meio (aberta pra entrar a pé)
	var porta := 2.4
	var n_pain := 8
	var lp := LARG / n_pain
	for k in n_pain:
		var x0 := -hx + k * lp
		var x1 := x0 + lp
		if x0 < porta / 2.0 and x1 > -porta / 2.0:   # painel do meio: vão da porta
			if x0 < -porta / 2.0:
				_caixa(Vector3((x0 - porta / 2.0) / 2.0, VIDRO_T / 2.0, -0.05), Vector3(-porta / 2.0 - x0, VIDRO_T, 0.04), vidro, false, true)
			if x1 > porta / 2.0:
				_caixa(Vector3((x1 + porta / 2.0) / 2.0, VIDRO_T / 2.0, -0.05), Vector3(x1 - porta / 2.0, VIDRO_T, 0.04), vidro, false, true)
		else:
			_caixa(Vector3((x0 + x1) / 2.0, VIDRO_T / 2.0, -0.05), Vector3(lp, VIDRO_T, 0.04), vidro, false, true)
		if absf(x0) > 0.1:                            # (sem caixilho no meio da porta)
			_caixa(Vector3(x0, VIDRO_T / 2.0, -0.05), Vector3(0.1, VIDRO_T, 0.14), caixilho)
	_caixa(Vector3(hx, VIDRO_T / 2.0, -0.05), Vector3(0.1, VIDRO_T, 0.14), caixilho)
	for s in [-1.0, 1.0]:
		_caixa(Vector3(s * (hx + porta / 2.0) / 2.0, 0.03, -0.05), Vector3(hx - porta / 2.0, 0.06, 0.16), caixilho)
		_caixa(Vector3(s * (porta / 2.0 + 0.04), VIDRO_T / 2.0, -0.05), Vector3(0.08, VIDRO_T, 0.16), caixilho)
	# ANDARES DE CIMA: vidro fumê (de fora reflete o céu; de dentro dá pra ver a rua mais escura)
	var y1 := VIDRO_T + 1.15
	# duas folhas de um lado só: a de fora é escura (não se vê os carros da rua) e a de dentro é clara (vê a cidade)
	_vidraca(Vector3(0, (y1 + topo) / 2.0, -0.02), Vector2(LARG - 0.2, topo - y1), false, fume)
	_vidraca(Vector3(0, (y1 + topo) / 2.0, -0.06), Vector2(LARG - 0.2, topo - y1), true, _mat("fume_dentro", Color(0.1, 0.13, 0.16, 0.38), 0.05, 0.1))
	_parede_invisivel(Vector3(0, (y1 + topo) / 2.0, -0.05), Vector3(LARG - 0.2, topo - y1, 0.06))
	for k in 11:
		_caixa(Vector3(-hx + k * 3.0, (y1 + topo) / 2.0, 0.02), Vector3(0.09, topo - y1, 0.16), caixilho)
	_caixa(Vector3(0, PE * 2.0 - 0.1, 0.02), Vector3(LARG, 0.42, 0.18), grafite)
	_caixa(Vector3(0, PE * 2.0 - 0.33, 0.1), Vector3(LARG, 0.05, 0.06), filete)
	_caixa(Vector3(0, PE * 1.0 + 1.95, 0.02), Vector3(LARG, 0.05, 0.14), caixilho)
	_caixa(Vector3(0, PE * 2.0 + 1.95, 0.02), Vector3(LARG, 0.05, 0.14), caixilho)
	for vx in [-13.2, 13.2]:                        # dois filetes em pé acesos, do térreo ao topo
		_caixa(Vector3(vx, (y1 + topo) / 2.0, 0.12), Vector3(0.07, topo - y1 - 0.3, 0.05), filete)
	# FAIXA DA FACHADA com o letreiro DRAFAEL MOTORS (letras acesas presas na faixa, não soltas)
	var faixa_y := VIDRO_T + 0.6
	_caixa(Vector3(0, faixa_y, 0.1), Vector3(LARG + 0.6, 1.2, 0.5), grafite)
	_caixa(Vector3(0, faixa_y - 0.62, 0.12), Vector3(LARG + 0.6, 0.06, 0.52), filete)
	_caixa(Vector3(0, topo + 0.2, 0.1), Vector3(LARG + 0.7, 0.9, 0.5), grafite)      # coroa do prédio
	_caixa(Vector3(0, topo - 0.27, 0.12), Vector3(LARG + 0.7, 0.05, 0.52), filete)
	var placa := _caixa(Vector3(0, faixa_y + 0.05, 0.37), Vector3(14.6, 1.5, 0.08), _mat("placa", Color(0.04, 0.04, 0.05), 0.3, 0.2))
	placa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_letras("DRAFAEL MOTORS", Vector3(0, faixa_y + 0.07, 0.42), 190, 0.0072, AMARELO, fonte, 320.0)
	_letras("3 ANDARES DE CARRO", Vector3(0, topo + 0.2, 0.37), 90, 0.0072, Color(0.95, 0.95, 0.95), fonte, 320.0)
	var l2 := OmniLight3D.new()     # o letreiro ilumina a frente à noite
	l2.light_color = AMARELO
	l2.light_energy = 1.2
	l2.omni_range = 8.0
	l2.shadow_enabled = false
	add_child(l2)
	l2.global_position = xf * Vector3(0, faixa_y, 2.0)
	# totem na esquerda do pátio
	_caixa(Vector3(-hx - 0.8, 3.0, 6.0), Vector3(1.4, 6.0, 0.5), grafite, false, true)
	_letras("DRAFAEL\nMOTORS", Vector3(-hx - 0.8, 4.6, 6.27), 64, 0.005, AMARELO, fonte, 220.0)
	# balcão de atendimento no fundo do térreo
	_pai = _andar[0]
	_caixa(Vector3(0, 0.55, -FUNDO + 2.0), Vector3(5.0, 1.1, 0.8), grafite, true, true)
	_caixa(Vector3(0, 1.13, -FUNDO + 2.0), Vector3(5.2, 0.06, 0.9), _mat("tampo", AMARELO, 0.4), true)
	_pai = null


func _vidraca(pos: Vector3, tam: Vector2, pra_dentro: bool, mat: StandardMaterial3D) -> void:
	mat.cull_mode = BaseMaterial3D.CULL_BACK
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = tam
	mi.mesh = q
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 300.0
	add_child(mi)
	mi.global_transform = xf * Transform3D(Basis(Vector3.UP, PI) if pra_dentro else Basis(), pos)


func _letras(t: String, pos: Vector3, tam: int, px: float, cor: Color, fonte: Font, longe: float, dentro := false) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font_size = tam
	l.outline_size = 0
	l.pixel_size = px
	l.modulate = cor
	l.shaded = false
	l.double_sided = false
	l.visibility_range_end = longe
	l.font = fonte
	if dentro:
		l.layers = 1 << (CAMADA_DENTRO - 1)
	(_pai if _pai else self).add_child(l)
	l.global_transform = xf * Transform3D(Basis(), pos)
	return l


## faixa de preço de cada andar: até [0] no térreo, até [1] no 2º, o resto no 3º
const FAIXAS := [20000, 80000]      # (29/12) 43 carros: 11 no térreo, 16 no meio, 16 em cima

func _placa_do_andar(k: int, fonte: Font) -> void:
	var y0 := PE * k
	var preco: String = ["ATÉ R$ %d MIL" % (FAIXAS[0] / 1000), "DE R$ %d A %d MIL" % [FAIXAS[0] / 1000, FAIXAS[1] / 1000], "ACIMA DE R$ %d MIL" % (FAIXAS[1] / 1000)][k]
	var nome: String = ["TÉRREO", "2º ANDAR", "3º ANDAR"][k]
	_caixa(Vector3(0, y0 + 2.75, -FUNDO + 0.36), Vector3(9.6, 1.15, 0.05), _mat("placa", Color(0.04, 0.04, 0.05), 0.3, 0.2), true)
	_letras(nome + "  ·  " + preco, Vector3(0, y0 + 2.75, -FUNDO + 0.4), 84, 0.0056, AMARELO, fonte, 60.0, true)
	if k < ANDARES - 1:                              # seta em cima da escada
		var lado := -1.0 if k == 0 else 1.0
		var prox: String = ["2º ANDAR", "3º ANDAR"][k]
		_letras(prox + "  ↑", Vector3(lado * (ESC_X0 + 0.2), y0 + 2.35, -FUNDO + 0.4), 64, 0.0052, Color(0.12, 0.12, 0.13), fonte, 40.0, true)


## escada encostada no fundo: degraus de verdade no visual e rampa na colisão (sobe liso, sem tranco)
func _escada(k: int, lado: float, mat: Material, filete: Material, vidro: Material, caixilho: Material) -> void:
	var y0 := PE * k + 0.02
	var n := 20
	var passo := (ESC_X0 - ESC_X1) / n
	var z0 := ESC_Z0 - 0.06
	var z1 := -FUNDO + 0.34
	var zm := (z0 + z1) / 2.0
	var lz := z0 - z1
	for i in n:
		var h := PE * (i + 1) / n
		var x := lado * (ESC_X0 - passo * (i + 0.5))
		_caixa(Vector3(x, y0 + h / 2.0, zm), Vector3(passo, h, lz), mat, true)
		_caixa(Vector3(x + lado * passo * 0.46, y0 + h + 0.003, zm), Vector3(0.03, 0.012, lz), filete, true)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cv := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for z in [z0, z1]:
		pts.append(Vector3(lado * (ESC_X0 + 0.15), y0 - 0.05, z))
		pts.append(Vector3(lado * ESC_X1, y0 - 0.05, z))
		pts.append(Vector3(lado * ESC_X1, y0 + PE + 0.005, z))
		pts.append(Vector3(lado * (ESC_X1 + 0.45), y0 + PE + 0.005, z))   # patamar: chega no piso antes da quina da laje
	cv.points = pts
	cs.shape = cv
	sb.add_child(cs)
	add_child(sb)
	sb.global_transform = xf
	# guarda-corpo de vidro: do lado da escada (inclinado) e em volta do vão no andar de cima
	var comp := ESC_X0 - ESC_X1
	var ang := atan2(PE, comp)
	var g := _caixa(Vector3(lado * (ESC_X0 + ESC_X1) / 2.0, y0 + PE / 2.0 + 0.55, ESC_Z0 - 0.02), Vector3(comp / cos(ang), 0.9 * cos(ang), 0.03), vidro, true)
	g.global_transform = xf * Transform3D(Basis(Vector3(0, 0, 1), -lado * ang), Vector3(lado * (ESC_X0 + ESC_X1) / 2.0, y0 + PE / 2.0 + 0.55, ESC_Z0 - 0.02))
	var cm := _caixa(Vector3.ZERO, Vector3(comp / cos(ang), 0.05, 0.06), caixilho, true)
	cm.global_transform = xf * Transform3D(Basis(Vector3(0, 0, 1), -lado * ang), Vector3(lado * (ESC_X0 + ESC_X1) / 2.0, y0 + PE / 2.0 + 1.0, ESC_Z0 - 0.02))
	_parede_invisivel(Vector3(lado * (ESC_X0 + ESC_X1) / 2.0, y0 + PE / 2.0, ESC_Z0 - 0.02), Vector3(comp, PE, 0.05))
	var yc := y0 + PE
	var hx := LARG / 2.0 - 0.3
	_caixa(Vector3(lado * (hx + ESC_X1) / 2.0, yc + 0.5, ESC_Z0 + 0.03), Vector3(hx - ESC_X1, 0.95, 0.03), vidro, true)
	_caixa(Vector3(lado * (hx + ESC_X1) / 2.0, yc + 1.0, ESC_Z0 + 0.03), Vector3(hx - ESC_X1, 0.05, 0.06), caixilho, true)
	_parede_invisivel(Vector3(lado * (hx + ESC_X1) / 2.0, yc + 0.6, ESC_Z0 + 0.03), Vector3(hx - ESC_X1, 1.2, 0.05))


func _parede_invisivel(pos: Vector3, tam: Vector3) -> void:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = tam
	cs.shape = bx
	sb.add_child(cs)
	add_child(sb)
	sb.global_transform = xf * Transform3D(Basis(), pos)


# ---------------------------------------------------------------- exposição: UM DE CADA CARRO (22/11)
## (23/12) Só dentro do prédio, por valor. Antes eram 31 carros lidos UM por vez a partir de 110 m (uns 30 s, e os do
## pátio apareciam em cima de quem já tinha parado ali). Agora o térreo (10 carros) começa a ser lido a 320 m, vários
## arquivos ao mesmo tempo, e os andares de cima vêm depois, com você já na loja.
const COMECA := 170.0          # (30f) os carros só aparecem a 90 m: começar a 320 montava 40 carros, com engasgo, pra quem só passava na rua
const PERTO := 60.0            # daqui pra dentro o Drafael aparece
const PERTO_CIMA := 32.0       # (30j) os andares de cima só carregam com você aqui dentro, a pé ou com o carro parado (ver _quer_cima)
const LONGE := 560.0
var vagas: Array = []          # [{id, i, pos (local), andar, cv}]
var _lendo: Array = []         # vagas com o arquivo sendo lido agora
var _guardado := {}            # arquivos do térreo ficam na memória: na 2ª visita ele já está pronto
var _tick := 0.0
var _folga := 0
var drafael: Node3D
var _anim: AnimationPlayer
var _rota := [Vector3(-11.5, 0, -7.0), Vector3(-4.0, 0, -7.0), Vector3(4.0, 0, -7.0), Vector3(11.5, 0, -7.0)]
var _alvo_k := 1
var _parado := 2.0
var _falando_com: Node3D
const VIRADO := 0.36           # carros meio de lado, como em exposição


func _carros() -> void:
	var por: Array = [[], [], []]
	for i in Dados.carros.size():
		var d: Dictionary = Dados.carros[i]
		var p := int(d.get("preco", 0))
		por[0 if p <= FAIXAS[0] else (1 if p <= FAIXAS[1] else 2)].append(i)
	for k in ANDARES:
		var lista: Array = por[k]
		lista.sort_custom(func(a, b):       # do mais barato pro mais caro
			var pa := int(Dados.carros[a].get("preco", 0))
			var pb := int(Dados.carros[b].get("preco", 0))
			return pa < pb if pa != pb else a < b)
		var frente := ceili(lista.size() / 2.0) if k > 0 else mini(6, lista.size())   # no térreo a porta fica livre
		var lugares: Array = []
		if k == 0:
			for x in [-12.4, -8.8, -5.2, 5.2, 8.8, 12.4]:
				lugares.append(Vector3(x, 0.03, -3.3))
			for x in [-10.6, -6.4, 6.4, 10.6, 14.0]:
				lugares.append(Vector3(x, 0.03, -10.4))
		else:
			var vf := minf(4.6, 25.6 / maxf(1.0, float(frente) - 1.0))
			for n in frente:
				lugares.append(Vector3((n - (float(frente) - 1.0) / 2.0) * vf, PE * k + 0.03, -3.3))
			var fundo := lista.size() - frente       # fila de trás: passagem livre no meio, por onde se chega da escada
			var esq := ceili(fundo / 2.0)
			for n in fundo:
				var lado := -1.0 if n < esq else 1.0
				var nl := esq if n < esq else fundo - esq
				var j := esq - 1 - n if n < esq else n - esq       # do meio pra ponta (o preço continua subindo da esquerda pra direita)
				lugares.append(Vector3(lado * (2.75 + j * minf(4.6, 10.05 / maxf(1.0, nl - 1.0))), PE * k + 0.03, -10.4))
		for n in mini(lista.size(), lugares.size()):
			vagas.append({"id": str(Dados.carros[lista[n]]["id"]), "i": lista[n], "pos": lugares[n], "andar": k, "cv": null,
				"vira": VIRADO if k == 0 or lista.size() <= 13 else 0.18})       # fila cheia: menos de lado, pra não encostar no vizinho


func _process(dt: float) -> void:
	_tick += dt
	_folga -= 1
	if _tick >= 0.25 or (not _lendo.is_empty() and _folga <= 0):
		_tick = 0.0
		_carregar_perto()
	_ver_andares()
	_andar_drafael(dt)


func _voce() -> Vector3:
	if m.pe and m.pessoa:
		return m.pessoa.global_position
	return m.carro.global_position if m.carro else Vector3(1e9, 0, 1e9)


## em que andar o ponto está (0, 1, 2); fora do prédio = térreo
func andar_de(p: Vector3) -> int:
	var l := xf.affine_inverse() * p
	if absf(l.x) > LARG / 2.0 or l.z > 0.4 or l.z < -FUNDO:
		return 0
	return clampi(floori((l.y + 0.5) / PE), 0, ANDARES - 1)


## só desenha os carros do andar em que você está (na escada, os dois); a sala do andar vizinho aparece junto quando
## você está dentro da loja, por causa do vão da escada
func _ver_andares() -> void:
	var p := _voce()
	var a := andar_de(p)
	var l := xf.affine_inverse() * p
	var y := l.y - a * PE
	var dentro := absf(l.x) < LARG / 2.0 and l.z < 0.4 and l.z > -FUNDO
	for k in ANDARES:
		var ve := k == a or (k == a + 1 and y > 0.25) or (k == a - 1 and y < 0.0)
		if _expo[k].visible != ve:
			_expo[k].visible = ve
		var sala := k == a or (dentro and absi(k - a) == 1)
		if _andar[k].visible != sala:
			_andar[k].visible = sala


## (30j) ENGASGO: passar de carro na frente da loja montava os 35 carros do 2º e do 3º andar, que da rua nem aparecem (o vidro é
## fumê), e depois tirava todos. Agora só pra quem veio à loja: a pé ali perto ou com o carro parado no pátio
func _quer_cima(dist: float) -> bool:
	if dist > PERTO_CIMA:
		return false
	return m.pe or m.carro == null or m.carro.linear_velocity.length() < 1.0


func _carregar_perto() -> void:
	if vagas.is_empty():
		return
	var dist := _voce().distance_to(xf.origin)
	if dist > LONGE or dist > PERTO * 2.0:
		for v in vagas:
			if v["cv"] and (dist > LONGE or int(v["andar"]) > 0):   # os de cima saem da memória antes
				(v["cv"] as Node).queue_free()
				v["cv"] = null
				break                    # (30j) um por vez: tirar os 35 no mesmo quadro parava o jogo 0,1 s
		if drafael and Dados.celular():      # (30j) no PC ele fica guardado, só escondido (_andar_drafael): refazer parava o jogo 0,1 s
			drafael.queue_free()
			drafael = null
	if dist > COMECA:
		return
	if drafael == null and dist < PERTO:
		var td := Medidor.ja()
		_criar_drafael()
		Medidor.fim("drafael", td)
	# 1) terminou de ler algum? monta UM por vez, com uns quadros de folga (montar leva uns 20 ms)
	for v in _lendo:
		if (v["arqs"] as Array).any(func(a): return ResourceLoader.load_threaded_get_status(a) == ResourceLoader.THREAD_LOAD_IN_PROGRESS):
			continue
		_lendo.erase(v)
		var res := []
		for a in v["arqs"]:
			if ResourceLoader.load_threaded_get_status(a) == ResourceLoader.THREAD_LOAD_LOADED:
				res.append(ResourceLoader.load_threaded_get(a))
		if int(v["andar"]) == 0:
			_guardado[v["id"]] = res
		_expor(v)
		_folga = 7           # monta em 4 quadros: o próximo só depois
		break
	# 2) pede os próximos: térreo primeiro; os de cima só depois dele pronto e com você perto. Dirigindo, menos
	# arquivos ao mesmo tempo, pra não atrasar a cidade
	var juntos := 4 if m.pe or dist < 40.0 else 2
	for k in ANDARES:
		if k > 0 and not _quer_cima(dist):
			return
		var falta := false
		for v in vagas:
			if int(v["andar"]) != k or v["cv"] != null:
				continue
			falta = true
			if _lendo.has(v):
				continue
			if _lendo.size() >= juntos:
				return
			v["arqs"] = CarroVisual.arquivos(Dados.carros[int(v["i"])], Dados.carros[int(v["i"])]["padrao"])
			for a in v["arqs"]:
				ResourceLoader.load_threaded_request(a)
			_lendo.append(v)
		if falta:
			return


## (30/12) carros do térreo que ainda não nasceram, um serviço por carro: o Aquecer monta atrás da tela de carregamento
func faltam_no_terreo(p: Vector3) -> Array[Callable]:
	var r: Array[Callable] = []
	if p.distance_to(xf.origin) < 330.0:
		for v in vagas:
			if int(v["andar"]) == 0 and v["cv"] == null:
				r.append(_montar_ja.bind(v))
	return r


func _montar_ja(v: Dictionary) -> void:
	if v["cv"] != null:
		return
	var lendo := _lendo.has(v)
	_lendo.erase(v)
	if not lendo:
		v["arqs"] = CarroVisual.arquivos(Dados.carros[int(v["i"])], Dados.carros[int(v["i"])]["padrao"])
	var res := []
	for a in v["arqs"]:
		res.append(ResourceLoader.load_threaded_get(a) if lendo else load(a))
	_guardado[v["id"]] = res
	_expor(v)


## quantos carros do andar já estão no lugar
func prontos(k: int) -> Array:
	var tem := 0
	var todos := 0
	for v in vagas:
		if int(v["andar"]) == k:
			todos += 1
			tem += 1 if v["cv"] != null else 0
	return [tem, todos]


## lugar livre no pátio pra deixar um carro (o do meio, em frente à porta, se der)
func vaga_no_patio(ocupados: Array) -> Vector3:
	for x in [0.0, -8.5, 8.5, -11.5, 11.5, -4.3, 4.3]:
		var p: Vector3 = xf * Vector3(x, 0.0, 3.9)
		if ocupados.all(func(o): return Vector2(o.x - p.x, o.z - p.z).length() > (4.6 if x == 0.0 else 2.6)):
			return p
	return xf * Vector3(0, 0.0, 3.9)


func _expor(v: Dictionary) -> void:
	var d: Dictionary = Dados.carros[int(v["i"])]
	var cfg: Dictionary = (d["padrao"] as Dictionary).duplicate(true)
	cfg["neon"] = "off"
	cfg["som"] = "off"
	cfg["acabamento"] = "brilho"
	var cv := CarroVisual.new()
	cv.enfeite = true
	_expo[int(v["andar"])].add_child(cv)
	v["cv"] = cv
	if not await CarroVisual.montar_devagar(cv, d, cfg, "carro da loja"):
		return
	# (17/12) DESEMPENHO: 31 carros parados na loja: sem sombra do sol e com menos detalhe (o LOD baixa antes)
	for g in cv.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).lod_bias = minf((g as GeometryInstance3D).lod_bias, 0.6)
	CarroVisual.tirar_sombra(cv)
	cv.alcance(90.0)
	var centro := (cv.frente_z + cv.tras_z) / 2.0
	var p: Vector3 = v["pos"]
	var gira := Basis(Vector3.UP, -float(v["vira"]) if p.x > 0.0 else float(v["vira"]))      # os dois lados virados pro meio
	cv.global_transform = xf * Transform3D(gira, p - gira * Vector3(0, 0, centro))
	var corpo := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(float(d["W"]), 1.3, cv.comprimento)
	col.shape = box
	col.position = Vector3(0, 0.65, centro)
	corpo.add_child(col)
	cv.add_child(corpo)
	var placa := Label3D.new()   # nome e preço em cima do carro
	placa.text = "%s\n%s" % [d["nome"], Dados.reais(int(d.get("preco", 0)))]
	placa.font_size = 44
	placa.pixel_size = 0.004
	placa.outline_size = 10
	placa.modulate = AMARELO
	placa.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	placa.visibility_range_end = 16.0
	placa.position = Vector3(0, 2.1, centro)
	cv.add_child(placa)


## carro em exposição mais perto do ponto (até 'raio' metros), ou {} se nenhum
func carro_perto(p: Vector3, raio := 3.2) -> Dictionary:
	var melhor := {}
	var md := raio
	for v in vagas:
		if v["cv"] == null:
			continue
		var c: Vector3 = xf * (v["pos"] as Vector3)
		if absf(p.y - c.y) > PE * 0.5:
			continue                              # é de outro andar
		var dd := Vector2(p.x - c.x, p.z - c.z).length()
		if dd < md:
			md = dd
			melhor = v
	return melhor


# ---------------------------------------------------------------- o Drafael andando pela loja
func _criar_drafael() -> void:
	drafael = Pessoa.criar("res://modelos/personagens/protagonista.glb", 1.80)
	add_child(drafael)
	Pessoa.vestir(drafael, Historia.VISUAL_DRAFAEL)
	drafael.global_position = xf * _rota[0]
	_anim = drafael.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var nome := Label3D.new()
	nome.text = "DRAFAEL"
	nome.font_size = 48
	nome.pixel_size = 0.005
	nome.modulate = AMARELO
	nome.outline_size = 8
	nome.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nome.visibility_range_end = 40.0
	nome.position = Vector3(0, 2.15, 0)
	drafael.add_child(nome)
	_tocar("drops/parado")


func _tocar(a: String, vel := 1.0) -> void:
	if _anim and _anim.has_animation(a):
		if _anim.current_animation != a:
			_anim.play(a, 0.25)
		_anim.speed_scale = vel


## com você do lado ele para e vira pra você; senão anda de um lado pro outro olhando os carros
func atender(quem: Node3D) -> void:
	_falando_com = quem


func _andar_drafael(dt: float) -> void:
	if drafael == null:
		return
	# (história) quando ele está lá na Drops te esperando com um serviço, não está na loja
	var fora: bool = (m.historia != null and m.historia.drafael != null) or _voce().distance_to(xf.origin) > PERTO * 2.0      # (30j) longe da loja ele descansa
	drafael.visible = not fora
	var modo := Node.PROCESS_MODE_DISABLED if fora else Node.PROCESS_MODE_INHERIT
	if drafael.process_mode != modo:
		drafael.process_mode = modo
	if fora:
		return
	if _falando_com and is_instance_valid(_falando_com) and _falando_com.global_position.distance_to(drafael.global_position) < 4.0:
		var o := _falando_com.global_position - drafael.global_position
		drafael.rotation.y = lerp_angle(drafael.rotation.y, atan2(o.x, o.z), minf(1.0, dt * 6.0))
		_tocar("drops/parado")
		return
	_falando_com = null
	if _parado > 0.0:
		_parado -= dt
		_tocar("drops/parado")
		if _parado <= 0.0:
			_alvo_k = (_alvo_k + 1) % _rota.size()
		return
	var alvo: Vector3 = xf * (_rota[_alvo_k] as Vector3)
	var d := Vector3(alvo.x - drafael.global_position.x, 0, alvo.z - drafael.global_position.z)
	if d.length() < 0.15:
		_parado = randf_range(2.0, 5.0)
		# para olhando pra um carro do lado
		drafael.rotation.y += PI / 2.0 * (1.0 if randf() < 0.5 else -1.0)
		if _alvo_k == _rota.size() - 1 or _alvo_k == 0:
			_rota.reverse()
			_alvo_k = 0
		return
	var passo := minf(d.length(), Pessoa.UAL_PASSO_ANDA * dt)
	drafael.global_position += d.normalized() * passo
	drafael.rotation.y = lerp_angle(drafael.rotation.y, atan2(d.x, d.z), minf(1.0, dt * 8.0))
	_tocar("drops/anda")
