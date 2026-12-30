class_name PostoFerramentas
extends Node3D
## (23/12) FERRAMENTAS NO LUGAR DELAS (pedido do dono): a pistola fica pendurada na cabine, a lixadeira e o martelinho em
## cima da bancada da FUNILARIA (corredor) e a politriz no CARRINHO DE POLIMENTO (salão, do lado do quadrado). A pessoa vai lá, aperta E pra pegar, leva até o carro e aperta E pra trabalhar. Terminou (ESC),
## a ferramenta continua na mão; é só guardar no painel. Entrou no carro ou saiu da oficina: volta sozinha pro lugar.

const PINTURA := Vector3(-0.83, 0.0, 13.72)       # parede da frente da cabine, canto do vão
const BANCADA := Vector3(4.0, 0.935, 5.5)         # (23/12) em cima da bancada vermelha do corredor
const POLIR := Vector3(0.42, 0.0, 24.35)          # (29/12) carrinho de polimento atrás do sofá, no canto do quadrado e longe da escada (era um painel do lado dela)
const CARRINHO := "res://modelos/cenario/polimento/carrinho.glb"      # ferramentas/carrinho_polimento.py
const DIST := 1.35                                # quão perto do painel
const DIST_CARRO := 1.7                           # quão perto da lataria pra começar a trabalhar
const WAP := Vector3(-4.55, 0.0, 21.95)            # (23/12) lavadora no canto do fundo da cabine
const NOMES := {"wap": "WAP", "pistola": "PISTOLA", "lixa": "LIXADEIRA", "martelo": "MARTELINHO", "politriz": "POLITRIZ"}
const TRABALHO := {"wap": "LAVAR", "pistola": "PINTAR", "lixa": "LIXAR", "martelo": "DESAMASSAR", "politriz": "POLIR"}
const NA_MAO := {"wap": "wap", "pistola": "pistola", "lixa": "lixadeira", "martelo": "martelo", "politriz": "politriz"}   # modelo que o boneco segura

var of: Oficina
var m: Node
var na_mao := ""                                  # "" | "pistola" | "politriz" | "lixa" | "martelo"
var saida_wap: Node3D                             # onde a mangueira da WAP começa
var _pecas := {}                                  # ferramenta pendurada: nome -> Node3D
var _corpos: Array[StaticBody3D] = []
var _segurando := ""                              # o que está no modelo da mão agora


func _init(oficina: Oficina) -> void:
	of = oficina
	m = oficina.m
	name = "PostoFerramentas"


func _ready() -> void:
	var pin := _painel(PINTURA, 0.0, "PINTURA")
	var gancho := Node3D.new()
	gancho.position = Vector3(-0.18, 1.62, 0.17)
	pin.add_child(gancho)
	var pist := PistolaHVLP.criar(Color("ffd400"))
	pist.rotation = Vector3(0.0, PI / 2.0, 0.0)   # de lado, caneca pra cima
	pist.rotation = Vector3(-PI / 2.0, 0.0, PI / 2.0)
	pist.scale = Vector3.ONE * 1.25               # um tiquinho maior: dá pra ver de longe
	gancho.add_child(pist)
	_pecas["pistola"] = gancho
	# latas de tinta em cima do armário e o copo de mistura
	var cores := [Color("b5121b"), Color("1f6fd1"), Color("f4f4f1"), Color("ffd400")]
	for i in 4:
		_lata(pin, Vector3(-0.24 + i * 0.16, 0.985, 0.13), cores[i])
	# (23/12) LAVAGEM: a WAP no canto do fundo da cabine, com a lança encaixada do lado
	var wa := Wap.maquina()
	wa.position = WAP
	wa.rotation.y = PI * 0.78                     # virada pro carro
	add_child(wa)
	_pecas["wap"] = wa.get_node("lanca") as Node3D
	saida_wap = wa.get_node("saida") as Node3D
	var cw := StaticBody3D.new()
	var fw := CollisionShape3D.new()
	var bw := BoxShape3D.new()
	bw.size = Vector3(0.5, 1.0, 0.45)
	fw.shape = bw
	fw.position.y = 0.5
	cw.add_child(fw)
	wa.add_child(cw)
	# (29/12) POLIMENTO: carrinho com as politrizes penduradas do lado (a da frente é a que se pega; a outra fica de reserva)
	var car := Node3D.new()
	car.name = "carrinho_polimento"
	car.position = POLIR
	car.rotation.y = PI / 2.0                     # de frente pro quadrado do polimento
	add_child(car)
	car.add_child((load(CARRINHO) as PackedScene).instantiate())
	var pendura := Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0))      # boina pra fora, motor pra baixo
	var pz := Node3D.new()
	pz.transform = Transform3D(pendura, Vector3(-0.50, 0.835, 0.105))
	pz.add_child(Ferramenta.politriz_tela())
	car.add_child(pz)
	_pecas["politriz"] = pz
	var p2 := Ferramenta.politriz_tela(Color(0.91, 0.48, 0.19))
	p2.transform = Transform3D(pendura, Vector3(-0.50, 0.905, -0.115))
	car.add_child(p2)
	var cc := StaticBody3D.new()
	var fc := CollisionShape3D.new()
	var bc := BoxShape3D.new()
	bc.size = Vector3(1.02, 1.0, 0.50)
	fc.shape = bc
	fc.position = Vector3(-0.09, 0.5, 0.0)
	cc.add_child(fc)
	car.add_child(cc)
	_corpos.append(cc)
	# (23/12) FUNILARIA: martelinho e lixadeira em cima da bancada vermelha do corredor, num tapete de borracha
	var ban := Node3D.new()
	ban.name = "bancada_funilaria"
	ban.position = BANCADA
	add_child(ban)
	_caixa(ban, Vector3(0.52, 0.012, 1.15), Vector3(0, 0.006, 0), _mat(Color(0.05, 0.05, 0.055), 0.0, 0.95))
	for s in [-1.0, 1.0]:
		_caixa(ban, Vector3(0.52, 0.0125, 0.03), Vector3(0, 0.0065, s * 0.56), _mat(Oficina.AMARELO, 0.0, 0.6))
	var lx := Node3D.new()
	lx.position = Vector3(0.0, 0.012, 0.28)
	ban.add_child(lx)
	var lm := Ferramenta.lixadeira_tela()
	lm.rotation.x = PI                            # disco pra baixo, apoiada no tapete
	lm.position.y = 0.155
	lm.scale = Vector3.ONE * 1.15
	lx.add_child(lm)
	_pecas["lixa"] = lx
	var mt := Node3D.new()
	mt.position = Vector3(0.0, 0.012, -0.28)
	ban.add_child(mt)
	var mm := Ferramenta.martelo()
	mm.scale = Vector3.ONE * 1.25
	mm.rotation = Vector3(0.0, 0.0, PI / 2.0)     # deitado, cabo atravessado na bancada
	mm.position = Vector3(0.16, 0.03, 0.0)
	mt.add_child(mm)
	_pecas["martelo"] = mt
	for i in 3:                                   # folhas de lixa empilhadas
		_caixa(ban, Vector3(0.13, 0.006, 0.17), Vector3(-0.14, 0.016 + i * 0.007, 0.0), _mat(Color(0.72, 0.5, 0.28).darkened(i * 0.12), 0.0, 1.0), i * 0.12)
	for par in [["LIXADEIRA", 0.28], ["MARTELINHO", -0.28]]:
		var l := Label3D.new()
		l.text = par[0]
		l.font = load("res://fontes/Rajdhani-Bold.ttf")
		l.font_size = 64
		l.pixel_size = 0.0013
		l.modulate = Oficina.AMARELO
		l.outline_size = 0
		l.transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)), Vector3(-0.205, 0.0135, float(par[1])))
		ban.add_child(l)
	for t in find_children("*", "GeometryInstance3D", true, false):
		(t as GeometryInstance3D).visibility_range_end = 40.0


# ---------------------------------------------------------------- modelos
func _mat(c: Color, metal := 0.0, asp := 0.6, luz := 0.0) -> StandardMaterial3D:
	var mt := StandardMaterial3D.new()
	mt.albedo_color = c
	mt.metallic = metal
	mt.roughness = asp
	if luz > 0.0:
		mt.emission_enabled = true
		mt.emission = c
		mt.emission_energy_multiplier = luz
	return mt


func _caixa(pai: Node3D, tam: Vector3, pos: Vector3, mat: Material, giro := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = giro
	pai.add_child(mi)
	return mi


## painel furado na parede + armário estreito com gavetas embaixo. +Z = pra fora da parede
func _painel(pos: Vector3, giro: float, titulo: String) -> Node3D:
	var p := Node3D.new()
	p.name = "painel_" + titulo.to_lower()
	p.position = pos
	p.rotation.y = giro
	add_child(p)
	var chapa := _mat(Color(0.1, 0.1, 0.115), 0.5, 0.45)
	var gaveta := _mat(Color(0.16, 0.16, 0.18), 0.4, 0.4)
	var am := _mat(Oficina.AMARELO, 0.0, 0.45)
	var inox := _mat(Color(0.75, 0.76, 0.78), 1.0, 0.3)
	_caixa(p, Vector3(0.74, 0.86, 0.025), Vector3(0, 1.45, 0.013), chapa)
	_caixa(p, Vector3(0.74, 0.13, 0.03), Vector3(0, 1.945, 0.016), am)
	# furos do painel: uma malha só (leve)
	var mmi := MultiMeshInstance3D.new()
	var mult := MultiMesh.new()
	mult.transform_format = MultiMesh.TRANSFORM_3D
	var furo := CylinderMesh.new()
	furo.top_radius = 0.006
	furo.bottom_radius = 0.006
	furo.height = 0.002
	furo.radial_segments = 8
	furo.rings = 1
	mult.mesh = furo
	mult.instance_count = 13 * 14
	for i in 13:
		for j in 14:
			mult.set_instance_transform(i * 14 + j, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(-0.33 + i * 0.055, 1.08 + j * 0.057, 0.0262)))
	mmi.multimesh = mult
	mmi.material_override = _mat(Color(0.02, 0.02, 0.022), 0.0, 1.0)
	p.add_child(mmi)
	# armário
	_caixa(p, Vector3(0.74, 0.9, 0.27), Vector3(0, 0.5, 0.135), chapa)
	_caixa(p, Vector3(0.76, 0.03, 0.29), Vector3(0, 0.965, 0.14), inox)
	for i in 4:
		_caixa(p, Vector3(0.68, 0.19, 0.012), Vector3(0, 0.17 + i * 0.21, 0.274), gaveta)
		_caixa(p, Vector3(0.3, 0.018, 0.02), Vector3(0, 0.235 + i * 0.21, 0.288), am if i == 3 else inox)
	var t := Label3D.new()
	t.text = titulo
	t.font_size = 96
	t.pixel_size = 0.00085
	t.outline_size = 0
	t.modulate = Color(0.05, 0.05, 0.055)
	t.position = Vector3(0, 1.945, 0.033)
	t.double_sided = false
	p.add_child(t)
	var corpo := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.76, 2.0, 0.29)
	cs.shape = bs
	cs.position = Vector3(0, 1.0, 0.145)
	corpo.add_child(cs)
	p.add_child(corpo)
	_corpos.append(corpo)
	return p


func _lata(pai: Node3D, pos: Vector3, cor: Color) -> void:
	for q in [[0.055, 0.12, 0.06, Color(0.8, 0.81, 0.83), 0.9, 0.3], [0.0555, 0.07, 0.06, cor, 0.0, 0.5], [0.048, 0.004, 0.1215, cor, 0.0, 0.15]]:
		var mi := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = q[0]
		c.bottom_radius = q[0]
		c.height = q[1]
		c.radial_segments = 20
		mi.mesh = c
		mi.material_override = _mat(q[3], q[4], q[5])
		mi.position = pos + Vector3(0, q[2], 0)
		pai.add_child(mi)


# ---------------------------------------------------------------- o que o E faz
func _livre() -> bool:
	return of.segurando == "" and not (of.banco and of.banco.na_mao) and not (of.desm and of.desm.carregando != "")


## distância da pessoa até a lataria (0 = encostada)
func dist_carro() -> float:
	if m.carro == null or m.visual == null or m.visual.corpo == null:
		return 99.0
	var cx: AABB = m.visual.caixa_lataria()
	var p: Vector3 = m.visual.corpo.global_transform.affine_inverse() * m.pessoa.global_position
	var q := Vector3(clampf(p.x, cx.position.x, cx.end.x), p.y, clampf(p.z, cx.position.z, cx.end.z))
	return Vector2(p.x - q.x, p.z - q.z).length()


## painel mais perto: qual ferramenta a pessoa quer (a da mão pra guardar, ou a que ela está olhando)
func _no_painel(l: Vector3) -> String:
	if l.x < -0.3 and Vector2(l.x - PINTURA.x, l.z - PINTURA.z).length() < DIST:   # (de fora é a botoeira do elevador)
		return "pistola"
	if Vector2(l.x - WAP.x, l.z - WAP.z).length() < DIST:
		return "wap"
	if Vector2(l.x - POLIR.x, l.z - POLIR.z).length() < DIST:
		return "politriz"
	if Vector2(l.x - BANCADA.x, l.z - BANCADA.z).length() < DIST + 0.15:
		return _olhando(["lixa", "martelo"])      # com uma na mão, dá pra trocar direto pela outra
	return ""


## as duas estão no mesmo painel: vale a que está mais no meio da visão
func _olhando(nomes: Array) -> String:
	var cam: Camera3D = m.cam
	var melhor := ""
	var menor := INF
	for n in nomes:
		var a := cam.global_position.direction_to((_pecas[n] as Node3D).global_position).angle_to(-cam.global_basis.z)
		if na_mao == "" and m.visual != null and (n == "martelo") == not (m.visual.c.get("amassados", []) as Array).is_empty():
			a -= 0.03                             # na dúvida, a que serve agora: tem amassado = martelinho
		if a < menor:
			menor = a
			melhor = n
	return melhor


func acao(l: Vector3) -> String:
	if not _livre():
		return ""
	var q := _no_painel(l)
	if q != "":
		return ("GUARDAR " if na_mao == q else "PEGAR ") + str(NOMES[q])
	if na_mao != "" and dist_carro() < DIST_CARRO and of.dentro(m.pessoa.global_position):
		return str(TRABALHO[na_mao])
	return ""


func e_minha(a: String) -> bool:
	if a in TRABALHO.values():
		return true
	return a.get_slice(" ", 1) in NOMES.values() and (a.begins_with("PEGAR ") or a.begins_with("GUARDAR "))


func fazer(a: String) -> void:
	if m.pessoa.ocupado() or a == "":
		return
	if a in TRABALHO.values():
		of.rapido.perguntar(na_mao)           # (23/12) NA MÃO ou INSTANTÂNEO
		return
	var q := str(NOMES.find_key(a.get_slice(" ", 1)))
	if a.begins_with("GUARDAR"):
		guardar()
	else:
		pegar(q)


func pegar(q: String) -> void:
	guardar()
	na_mao = q
	(_pecas[q] as Node3D).visible = false
	if q == "pistola":
		of.mao.pedir_cor = true               # pegou a pistola: na primeira vez no carro abre o misturador
	_por_na_mao()
	m.toast(str(NOMES[q]) + " NA MÃO: chega perto do carro e aperta E", 2.0)


func guardar() -> void:
	if na_mao == "":
		return
	(_pecas[na_mao] as Node3D).visible = true
	na_mao = ""
	_segurando = ""
	if m.pessoa and not m.pessoa.ocupado():
		m.pessoa.segurar("")


func _por_na_mao() -> void:
	_segurando = na_mao
	m.pessoa.segurar(NA_MAO[na_mao], of.mao.cor)


func _process(_dt: float) -> void:
	if na_mao == "":
		return
	if m.pessoa == null or not m.pe:
		guardar()
		return
	if of.mao.ativo:
		_segurando = ""                       # em primeira pessoa quem mostra a ferramenta é a PinturaMao
		return
	if m.pessoa.ocupado():
		_segurando = ""
		return
	if not of.dentro(m.pessoa.global_position):
		var n := str(NOMES[na_mao])
		guardar()
		m.toast(n + " FICOU NA OFICINA", 1.6)
		return
	# mãos cheias (banco, roda, porta): a ferramenta fica no cinto e volta pra mão depois
	if not _livre():
		if _segurando != "":
			m.pessoa.segurar("")
			_segurando = ""
	elif _segurando != na_mao:
		_por_na_mao()
