class_name SegundoAndar
extends Node3D
## (24/12) SEGUNDO ANDAR DA OFICINA (pedido do dono): área de TUNAGEM em cima do salão.
##  - a construção (laje, paredes, janelas, telhado, colmeia de LED, escada caracol) é o drops_andar2.glb
##  - aqui ficam: luz e reflexo do andar, subir/descer a escada caracol, prateleiras e o trabalho de INSTALAR A PEÇA NA MÃO:
##    pega a próxima preparação na prateleira, leva até o carro e segura do lado enquanto instala
##  - o elevador de carro é scripts/elevador_carro.gd e o dinamômetro scripts/dinamometro.gd
## Coordenadas da oficina (Oficina.xf).

const Y := 4.72                                   # piso
const MIN := Vector2(-5.2, 13.5)                  # x, z (por dentro)
const MAX := Vector2(8.2, 28.5)
const CARACOL := Vector3(7.21, 0.0, 27.41)        # centro da escada; entra e sai pelo lado do salão (-x)
const PECAS := "res://modelos/cenario/tunagem/pecas.glb"
const BALCAO := Vector3(-1.55, Y, 28.18)          # prateleira de onde sai a próxima preparação
const T_INSTALAR := 5.0
const VAGA := [Vector3(-0.9, Y, 20.6), Vector2(3.1, 5.8)]        # quadrado pintado embaixo da colmeia

const LUZES := [[Vector3(-3.0, 7.55, 17.6), 2.3, 9.5, true], [Vector3(1.0, 7.55, 22.6), 2.3, 10.0, true], [Vector3(5.7, 7.5, 17.2), 1.9, 9.0, false],
	[Vector3(5.7, 7.5, 24.4), 2.1, 9.0, true], [Vector3(-2.4, 7.4, 25.8), 1.8, 8.5, false]]   # [ponto, energia, alcance, sombra]

var of: Oficina
var m: Node
var subindo := false                              # no meio da escada
var na_mao := ""                                  # modelo da peça que o boneco leva
var _nivel_mao := 0
var _pago := 0                                     # quanto saiu do bolso (volta se parar no meio)
var _pecas: Node3D
var _mostra: Node3D                               # a próxima peça, na prateleira
var _mostra_id := "-"
var _etiqueta: Label3D
var _mostra2: Node3D                              # (31/12) a turbina, do lado: dá pra pegar direto
var _etiqueta2: Label3D
var _braco: Node3D
var _inst := -1.0
var _t_chave := 0.0
var _luzes: Array = []                            # [luz, energia]
var _luzes_salao: Array = []
var _masc := 0                                    # quem faz sombra das lâmpadas do salão agora
var _f := 0.0
var _tela: DinaGrafico


func _init(oficina: Oficina) -> void:
	of = oficina
	m = oficina.m
	name = "SegundoAndar"
	set_meta("parado", true)                          # os móveis não mexem (Leveza.juntar)


func _ready() -> void:
	if ResourceLoader.exists(PECAS):
		_pecas = load(PECAS).instantiate()
	_luz()
	_moveis()
	_pintura_no_chao()
	_letreiro()


func _exit_tree() -> void:
	if _pecas:
		_pecas.free()
		_pecas = null


func em_cima(l: Vector3) -> bool:
	return l.y > Y - 0.9 and l.z > MIN.y - 0.3 and l.z < MAX.y + 0.3 and l.x > MIN.x - 0.3 and l.x < MAX.x + 0.3


# ======================================================================= luz
func _luz() -> void:
	_luzes = montar_luz(self)


## separado pra dar pra ver o prédio sozinho no teste (testes/teste_predio_oficina)
static func montar_luz(pai: Node3D) -> Array:
	var lista := []
	for lz in LUZES:
		var l := OmniLight3D.new()
		l.position = lz[0]
		l.light_energy = float(lz[1]) * (0.85 if Dados.grafico_alto() else 1.0)
		l.omni_range = lz[2]
		l.light_color = Color(0.94, 0.97, 1.0)
		l.light_specular = 0.0
		l.omni_attenuation = 0.8
		l.shadow_enabled = Dados.grafico_alto() and not Dados.celular() and lz[3]
		l.shadow_blur = 1.5
		pai.add_child(l)
		lista.append([l, l.light_energy])
	if Dados.grafico_alto():
		var s := ReflectionProbe.new()
		s.size = Vector3(MAX.x - MIN.x + 0.1, 4.1, MAX.y - MIN.y + 0.1)
		s.position = Vector3((MIN.x + MAX.x) / 2.0, Y + 1.98, (MIN.y + MAX.y) / 2.0)
		s.origin_offset = Vector3(-0.6, -0.5, 0.0)
		s.box_projection = true
		s.interior = true
		s.blend_distance = 0.4
		s.update_mode = ReflectionProbe.UPDATE_ONCE
		s.ambient_mode = ReflectionProbe.AMBIENT_COLOR
		s.ambient_color = Color(0.62, 0.66, 0.72)
		s.ambient_color_energy = 0.42
		s.max_distance = 25.0
		pai.add_child(s)
	return lista


## a luz de um andar não passa pela laje: quem está embaixo vê o salão aceso, quem está em cima vê a tunagem acesa
func _apagar_o_outro(dt: float) -> void:
	if _luzes_salao.is_empty():
		for l in get_tree().get_nodes_in_group("luz_salao"):
			_luzes_salao.append([l, (l as OmniLight3D).light_energy])
	var c := of.local(m.cam.global_position)
	var alvo := smoothstep(3.7, 5.0, c.y) if c.z > 13.0 and c.z < 29.0 and c.x > -5.6 and c.x < 8.6 else 0.0
	_f = alvo if absf(alvo - _f) > 0.9 else move_toward(_f, alvo, dt * 3.0)
	for l in _luzes:
		(l[0] as Light3D).light_energy = float(l[1]) * lerpf(0.0, 1.0, _f)
		(l[0] as Light3D).visible = _f > 0.02
	for l in _luzes_salao:
		(l[0] as OmniLight3D).light_energy = float(l[1]) * lerpf(1.0, 0.12, _f)
	# (24/12) mais leve: lâmpada do salão não faz sombra das coisas de cima (tem a laje no meio); com a câmera em cima, quase
	# apagada, só o prédio faz sombra dela
	var masc := Leveza.TUDO if not Leveza.separado else Leveza.PREDIO if _f > 0.95 else Leveza.TUDO & ~(Leveza.ANDAR | Leveza.ANDAR_SEM_SOL)
	masc &= ~Leveza.LA_FORA
	if masc != _masc:
		_masc = masc
		for l in _luzes_salao:
			(l[0] as OmniLight3D).shadow_caster_mask = masc


# ======================================================================= móveis e peças
func _peca(nome: String) -> Node3D:
	if _pecas == null:
		return null
	var o := _pecas.find_child(nome, true, false) as Node3D
	if o == null:
		return null
	var n := o.duplicate() as Node3D
	n.transform = Transform3D()
	return n


func _por(nome: String, pos: Vector3, giro := 0.0, esc := 1.0, colide := false) -> Node3D:
	var n := _peca(nome)
	if n == null:
		return null
	n.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(giro)).scaled(Vector3.ONE * esc), pos)
	add_child(n)
	(n as MeshInstance3D).visibility_range_end = 60.0
	if colide:
		var cx := (n as MeshInstance3D).get_aabb()
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = cx.size
		cs.shape = bs
		cs.position = cx.get_center()
		sb.add_child(cs)
		n.add_child(sb)
	return n


func _moveis() -> void:
	# parede do fundo: estoque (esquerda de quem olha), balcão da próxima preparação e bancada do remap
	_por("prateleira", Vector3(-3.95, Y, 28.18), 180.0, 1.0, true)
	_por("prateleira", BALCAO, 180.0, 1.0, true)
	_por("bancada_tun", Vector3(1.0, Y, 28.10), 180.0, 1.0, true)
	var z := 28.18
	for p in [["nitro", -4.5, 0.16, 172.0, 1.0], ["nitro", -3.9, 0.16, 186.0, 1.0], ["nitro", -3.35, 0.16, 178.0, 1.0],
			["intercooler", -4.35, 0.72, 184.0, 0.95], ["turbina", -3.55, 0.72, 200.0, 1.25],
			["comando", -4.35, 1.28, 176.0, 1.0], ["filtro", -3.45, 1.28, 190.0, 1.15],
			["escape", -4.0, 1.84, 181.0, 1.0],
			["filtro", -2.05, 0.16, 195.0, 1.2], ["inversor", -1.35, 0.16, 176.0, 1.0],
			["turbina", -2.05, 0.72, 160.0, 1.25], ["intercooler", -1.25, 0.72, 182.0, 0.9]]:
		_por(p[0], Vector3(p[1], Y + float(p[2]) + 0.002, z), p[3], p[4])
	var nb := _por("notebook", Vector3(0.95, Y + 0.922, 28.12), 180.0)
	_tela_do_remap(nb)
	_por("comando", Vector3(1.62, Y + 0.922, 28.18), 168.0, 0.9)
	_por("turbina", Vector3(0.35, Y + 0.922, 28.2), 215.0, 1.1)
	# motores: um no cavalete do lado da janela, outro perto das prateleiras
	_por("motor", Vector3(2.9, Y, 14.7), 200.0, 1.0, true)      # longe da câmera do dinamômetro
	_por("motor", Vector3(-4.35, Y, 24.6), 62.0, 1.0, true)
	# coisas da oficina que já existiam no pacote do corredor
	if ResourceLoader.exists(Oficina.PROPS):
		var cena: Node3D = load(Oficina.PROPS).instantiate()
		for e in [["balanceadora", Vector3(-4.45, Y, 14.6), 45.0], ["estante_pneus", Vector3(-5.18, Y, 18.6), 90.0], ["palete", Vector3(-5.0, Y, 21.9), 90.0]]:
			var g := cena.find_child(e[0], true, false) as Node3D
			if g == null:
				continue
			var no := g.duplicate() as Node3D
			for filho in no.get_children():
				if filho is Node3D and Vector2((filho as Node3D).position.x, (filho as Node3D).position.z).length() > Oficina.MAX_LONGE:
					no.remove_child(filho)
					filho.free()
			no.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(e[2])), e[1])
			add_child(no)
			var cx := AABB()
			var um := true
			for mi in no.find_children("*", "MeshInstance3D", true, false):
				var a := (no.global_transform.affine_inverse() * (mi as MeshInstance3D).global_transform) * (mi as MeshInstance3D).get_aabb()
				cx = a if um else cx.merge(a)
				um = false
			var sb := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = cx.size
			cs.shape = bs
			cs.position = cx.get_center()
			sb.add_child(cs)
			no.add_child(sb)
		cena.free()
	# a próxima peça fica na prateleira do meio, na altura do peito, com a etiqueta do preço
	_etiqueta = Label3D.new()
	_etiqueta.font = load("res://fontes/Rajdhani-Bold.ttf")
	_etiqueta.font_size = 64
	_etiqueta.pixel_size = 0.0017
	_etiqueta.outline_size = 14
	_etiqueta.modulate = Oficina.AMARELO
	_etiqueta.position = BALCAO + Vector3(0.0, 2.03, -0.20)     # em cima da prateleira
	_etiqueta.rotation.y = PI
	_etiqueta.visibility_range_end = 14.0
	add_child(_etiqueta)
	_etiqueta2 = _etiqueta.duplicate()
	add_child(_etiqueta2)
	var foco := SpotLight3D.new()                     # luzinha em cima do balcão
	foco.position = BALCAO + Vector3(0.0, 2.75, -1.1)
	foco.rotation_degrees = Vector3(-62, 180, 0)
	foco.spot_angle = 36.0
	foco.spot_range = 3.4
	foco.light_energy = 1.6
	foco.light_color = Color(1.0, 0.93, 0.78)
	foco.light_specular = 0.4
	add_child(foco)
	_luzes.append([foco, 1.6])


## a tela do notebook mostra o gráfico do carro que está sendo mexido
func _tela_do_remap(nb: Node3D) -> void:
	if nb == null:
		return
	var sv := SubViewport.new()
	sv.size = Vector2i(660, 400)
	sv.disable_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(sv)
	_tela = DinaGrafico.new()
	_tela.tv = true
	_tela.size = Vector2(660, 400)
	sv.add_child(_tela)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.333, 0.203)
	q.mesh = qm
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_texture = sv.get_texture()
	mt.albedo_color = Color(0.85, 0.85, 0.85)
	q.material_override = mt
	# mesma inclinação da tampa (16 graus pra trás)
	var i := Basis(Vector3.RIGHT, deg_to_rad(-16.0))
	q.transform = Transform3D(i, Vector3(0, 0.016, -0.125) + i * Vector3(0, 0.122, 0.0075))
	nb.add_child(q)


func _pintura_no_chao() -> void:
	var tinta := of._mat(Color(0.95, 0.70, 0.02), 0.0, 0.55)
	var a := Node3D.new()
	a.position = VAGA[0]
	add_child(a)
	var t: Vector2 = VAGA[1]
	for s: float in [-1.0, 1.0]:
		of._caixa(a, Vector3(0.10, 0.004, t.y), Vector3(s * (t.x / 2.0 - 0.05), 0.004, 0), tinta)
		of._caixa(a, Vector3(t.x, 0.004, 0.10), Vector3(0, 0.004, s * (t.y / 2.0 - 0.05)), tinta)
	var l := Label3D.new()
	l.text = "TUNAGEM"
	l.font = load("res://fontes/Rajdhani-Bold.ttf")
	l.font_size = 150
	l.pixel_size = 0.0034
	l.modulate = Color(1.0, 0.78, 0.04)
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	l.transform = Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)), Vector3(0, 0.008, 0))
	l.visibility_range_end = 45.0
	a.add_child(l)


func _letreiro() -> void:
	var arq := "res://imagens/logo_drops_parede.png"
	if ResourceLoader.exists(arq):
		var s := Sprite3D.new()
		s.texture = load(arq)
		s.pixel_size = 2.5 / float(s.texture.get_width())
		s.shaded = true
		s.position = Vector3(1.0, Y + 2.45, 28.47)
		s.rotation.y = PI
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		add_child(s)
	for t in [["TUNAGEM", Vector3(-2.75, Y + 2.62, 28.46), 0.0052], ["DINAMÔMETRO", Vector3(5.72, Y + 2.75, 28.46), 0.0040]]:
		var l := Label3D.new()
		l.text = t[0]
		l.font = load("res://fontes/Rajdhani-Bold.ttf")
		l.font_size = 130
		l.pixel_size = t[2]
		l.modulate = Color(1.0, 0.82, 0.08)
		l.outline_size = 0
		l.position = t[1]
		l.rotation.y = PI
		l.visibility_range_end = 45.0
		add_child(l)


# ======================================================================= a próxima preparação
func _nivel() -> int:
	return clampi(int(Dados.cfg().get("motor", 0)), 0, Dados.MOTOR.size() - 1)


## qual modelo representa a preparação k desse carro
func _modelo(k: int) -> String:
	if MotorDados.eletrico(m.dados):
		return ["", "notebook", "inversor", "inversor"][k]
	if str(MotorDados.ficha(m.dados)["tipo"]) in ["turbo", "diesel"]:
		return ["", "escape", "intercooler", "turbina"][k]
	return ["", "escape", "comando", "turbina"][k]


## (31/12, pedido do dono) turbina direto, sem passar pelas outras duas: 3, ou 0 se não tem atalho (já é a próxima, já tem ou é elétrico)
func _atalho() -> int:
	return 0 if _nivel() >= Dados.MOTOR.size() - 2 or MotorDados.eletrico(m.dados) else Dados.MOTOR.size() - 1


## qual das duas peças do balcão está na frente dele
func _no_atalho(l: Vector3) -> bool:
	return _atalho() > 0 and l.x < BALCAO.x


func _apelido(k: int) -> String:
	return {"escape": "KIT DE ESCAPE", "comando": "COMANDO", "turbina": "TURBINA", "intercooler": "INTERCOOLER", "notebook": "REMAP", "inversor": "INVERSOR"}[_modelo(k)]


func _atualizar_balcao() -> void:
	if m.carro == null or _etiqueta == null:
		return
	var k := _nivel() + 1
	var id := "%s/%d/%s" % [m.dados["id"], k, na_mao]
	if id == _mostra_id:
		return
	_mostra_id = id
	if _mostra:
		_mostra.queue_free()
		_mostra = null
	if _mostra2:
		_mostra2.queue_free()
		_mostra2 = null
	var at := _atalho()
	var lado := 0.0 if at == 0 else 0.46
	_etiqueta.position.x = BALCAO.x + lado
	_etiqueta2.position.x = BALCAO.x - lado
	_etiqueta2.visible = at > 0
	if _tela:
		_tela.mostrar({"nome": m.dados["nome"], "preparo": " · ".join(MotorDados.nome(m.dados, _nivel())), "agora": MotorDados.curva(m.dados, _nivel()), "ate": 99999.0,
			"antes": {}, "rot_antes": "", "giro": 0.0, "gas": 0.0, "fim": true})
		(_tela.get_parent() as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	if k >= Dados.MOTOR.size():
		_etiqueta.text = "MOTOR NO TALO"
		return
	var ganho := roundi(MotorDados.curva(m.dados, k)["cv"]) - roundi(MotorDados.curva(m.dados, k - 1)["cv"])
	_etiqueta.text = "%s\n+%d cv · %s" % [_apelido(k), ganho, Dados.reais(int(Dados.MOTOR[k][1]))]
	if na_mao == "":
		var esc := 1.35 if _modelo(k) == "turbina" else (0.66 if at > 0 and _modelo(k) in ["escape", "intercooler"] else 1.0)     # dividindo a prateleira, a peça comprida encolhe
		_mostra = _por(_modelo(k), BALCAO + Vector3(lado + (0.0 if _modelo(k) != "escape" else -0.1 * esc), 1.283, 0.0), 180.0, esc)
	if at > 0:
		_etiqueta2.text = "%s\n+%d cv · %s" % [_apelido(at), roundi(MotorDados.curva(m.dados, at)["cv"]) - roundi(MotorDados.curva(m.dados, k - 1)["cv"]), Dados.reais(MotorDados.preco(k - 1, at))]
		if na_mao == "":
			_mostra2 = _por(_modelo(at), BALCAO + Vector3(-lado, 1.283, 0.0), 180.0, 1.35)


# ======================================================================= o que o E faz
func acao(l: Vector3) -> String:
	if subindo:
		return ""
	if na_mao != "" and _inst < 0.0 and em_cima(l) and _perto_do_carro(l):      # antes do elevador: caminhonete no rolo encosta na plataforma
		return "INSTALAR " + _apelido(_nivel_mao)
	if _inst >= 0.0:
		return ""
	var a := of.elev.acao(l)
	if a != "":
		return a
	var d := Vector2(l.x - (CARACOL.x - 1.15), l.z - CARACOL.z).length()
	if d < 0.85 and l.y < 1.2:
		return "SUBIR A ESCADA"
	if not em_cima(l):
		return ""
	if d < 0.85:
		return "DESCER A ESCADA"
	if of.segurando != "" or (of.posto and of.posto.na_mao != "") or (of.desm and of.desm.carregando != ""):
		return ""
	if na_mao != "":
		if _no_balcao(l):
			return "GUARDAR A PEÇA"
		return ""
	if _no_balcao(l) and _nivel() + 1 < Dados.MOTOR.size():
		return "PEGAR " + _apelido(_atalho() if _no_atalho(l) else _nivel() + 1)
	return of.dina.acao(l)


func _no_balcao(l: Vector3) -> bool:
	return absf(l.x - BALCAO.x) < 1.15 and l.z > BALCAO.z - 1.35


## onde se trabalha no carro: escape é atrás; o resto é no motor (no Fusca, também atrás)
func _ponto_no_carro() -> Vector3:
	var atras := na_mao == "escape" or str(m.dados["id"]) == "fusca"
	var z: float = m.visual.tras_z + 0.15 if atras else m.visual.frente_z - 0.35
	return m.carro.global_transform * Vector3(0, 0.45, z)


func _perto_do_carro(l: Vector3) -> bool:
	if m.carro == null or of.elev.andar_carro() != 2:
		return false
	var p := of.local(_ponto_no_carro())
	return Vector2(p.x - l.x, p.z - l.z).length() < 1.75


func e_minha(a: String) -> bool:
	return of.elev.e_minha(a) or a in ["SUBIR A ESCADA", "DESCER A ESCADA", "USAR O DINAMÔMETRO", "GUARDAR A PEÇA"] \
		or (na_mao != "" and a == "INSTALAR " + _apelido(_nivel_mao)) \
		or (_nivel() + 1 < Dados.MOTOR.size() and (a == "PEGAR " + _apelido(_nivel() + 1) or (_atalho() > 0 and a == "PEGAR " + _apelido(_atalho()))) and em_cima(of.local(m.pessoa.global_position)))


func fazer(a: String) -> void:
	if of.elev.e_minha(a):
		of.elev.fazer(a)
	elif a == "SUBIR A ESCADA" or a == "DESCER A ESCADA":
		_escada(a.begins_with("SUBIR"))
	elif a == "USAR O DINAMÔMETRO":
		of.dina.comecar()
	elif a == "GUARDAR A PEÇA":
		soltar()
	elif a.begins_with("PEGAR"):
		_pegar(_atalho() if _atalho() > 0 and a == "PEGAR " + _apelido(_atalho()) else _nivel() + 1)
	elif a.begins_with("INSTALAR"):
		_comecar_instalar()


func _pegar(k: int) -> void:
	var custo := MotorDados.preco(_nivel(), k)
	if Dados.modo == "historia" and Dados.dinheiro < custo:
		m.toast("FALTA DINHEIRO: ESSA PREPARAÇÃO CUSTA " + Dados.reais(custo), 2.6)
		return
	na_mao = _modelo(k)
	_nivel_mao = k
	_braco = Node3D.new()
	m.pessoa.add_child(_braco)
	var p := _peca(na_mao)
	if p:
		_braco.add_child(p)
		p.position = Vector3(0, 0.98 if na_mao != "escape" else 1.02, 0.42)
		p.scale = Vector3.ONE * (1.2 if na_mao == "turbina" else 1.0)
	m.pessoa.carregando = true
	m.toast("LEVA PRO CARRO: " + ("PELA TRASEIRA" if na_mao == "escape" or str(m.dados["id"]) == "fusca" else "PELA FRENTE") +
		("" if of.elev.andar_carro() == 2 else "\n(sobe ele de elevador primeiro)"), 3.0)


## larga a peça (guardou, instalou ou entrou no carro)
func soltar() -> void:
	if na_mao == "":
		return
	na_mao = ""
	_inst = -1.0
	if _braco:
		_braco.queue_free()
		_braco = null
	if m.pessoa:
		m.pessoa.carregando = false


func _comecar_instalar() -> void:
	if m.carro == null or _nivel_mao <= _nivel():
		m.toast("ESSA PEÇA NÃO SERVE NESSE CARRO AGORA")
		return
	if of.dina.ativo or of.elev.andando:
		return
	_pago = MotorDados.preco(_nivel(), _nivel_mao)
	if not Dados.pagar(_pago):
		m.toast("SEM DINHEIRO PRA ESSA PREPARAÇÃO", 2.4)
		return
	_inst = 0.0
	_t_chave = 0.0
	if na_mao != "escape" and m.visual.partes.has("frente") and not m.visual.aberto("frente"):
		m.visual.abrir("frente")
	if _braco:
		_braco.visible = false                           # a peça vai pro carro
	m.pessoa.carregando = false
	# de pé no motor; agachado no escape
	var alvo := _ponto_no_carro()
	var fora: float = 1.0 if (alvo - m.carro.global_position).dot(m.carro.global_basis.z) > 0.0 else -1.0
	var pe: Vector3 = alvo + m.carro.global_basis.z * fora * 0.72
	pe.y = m.pessoa.global_position.y
	m.pessoa.trabalhar(pe, alvo, "Crouch_Idle" if na_mao == "escape" else "Interact", T_INSTALAR, _instalou, func(k: float): _inst = k * T_INSTALAR, "parafusadeira")


## barra, chave trabalhando e o que fazer se ele entrar no carro no meio
func _instalar(dt: float) -> void:
	if _inst < 0.0:
		return
	if m.pessoa == null or not m.pe:
		if Dados.modo == "historia":                         # parou no meio: devolve o dinheiro
			Dados.dinheiro += _pago
			Dados.salvar()
		if m.pessoa:
			m.pessoa._trab = {}
			m.pessoa.segurar("")
		m.toast("PAROU NO MEIO: NÃO INSTALOU")
		m.visual.fechar_tudo()
		soltar()
		return
	_t_chave -= dt
	if _t_chave <= 0.0 and _inst > 0.0:
		_t_chave = 1.25
		of._som_chave.global_position = _ponto_no_carro()
		of._som_chave.play()
	of.barra.visible = _inst > 0.0
	of.barra.value = _inst / T_INSTALAR * 100.0
	var tela := get_viewport().get_visible_rect().size
	of.barra.position = Vector2((tela.x - of.barra.size.x) / 2.0, tela.y * 0.62)


func _instalou() -> void:
	if na_mao == "" or _inst < 0.0:
		return
	var antes := roundi(MotorDados.curva(m.dados, _nivel())["cv"])
	Dados.mudar("motor", _nivel_mao)
	m.cfg = Dados.cfg()
	m.visual.por_preparacao(m.cfg)
	Dados.ganhar_xp(10, "preparação")
	m.visual.fechar_tudo()
	m.toast("%s NO LUGAR: +%d cv\nMEDE NO DINAMÔMETRO PRA VER" % [_apelido(_nivel_mao), roundi(MotorDados.curva(m.dados, _nivel_mao)["cv"]) - antes], 3.4)
	soltar()


# ======================================================================= escada caracol
func _escada(subir: bool) -> void:
	var p: Pessoa = m.pessoa
	if p == null or subindo:
		return
	subindo = true
	p.set_physics_process(false)
	p.velocity = Vector3.ZERO
	p._tem_p = false
	var pts: Array = [Vector3(CARACOL.x - 1.1, 0.03, CARACOL.z)]
	for k in 20:
		var a := deg_to_rad(180.0 + 18.0 * k + 10.0)
		pts.append(CARACOL + Vector3(cos(a) * 0.50, 0.03 + (Y - 0.03) * (k + 1) / 20.0, sin(a) * 0.50))
	pts.append(Vector3(CARACOL.x - 1.15, Y + 0.02, CARACOL.z))
	if not subir:
		pts.reverse()
	p._tocar("anda")
	p.ritmo(0.85)
	var tw := create_tween()
	var ant: Vector3 = pts[0]
	for i in pts.size():
		var q: Vector3 = pts[i]
		var dest: Vector3 = of.xf * q
		var prox: Vector3 = of.xf * (pts[mini(i + 1, pts.size() - 1)] as Vector3)
		var dur := 0.3 if i == 0 else clampf(ant.distance_to(q) / 1.35, 0.12, 0.6)
		var rumo := (prox - dest) if i < pts.size() - 1 else (dest - of.xf * ant)
		tw.tween_property(p, "global_position", dest, dur)
		if p.modelo and Vector2(rumo.x, rumo.z).length() > 0.02:
			tw.parallel().tween_property(p.modelo, "rotation:y", _perto(p.modelo.rotation.y if i == 0 else _yaw, atan2(rumo.x, rumo.z)), dur)
			_yaw = _perto(p.modelo.rotation.y if i == 0 else _yaw, atan2(rumo.x, rumo.z))
		ant = q
	tw.tween_callback(func():
		p.set_physics_process(true)
		p.ritmo(1.0)
		p.velocity = Vector3.ZERO
		subindo = false)


var _yaw := 0.0
## o mesmo ângulo, pela volta mais curta a partir de "de"
func _perto(de: float, ate: float) -> float:
	return de + wrapf(ate - de, -PI, PI)


# ======================================================================= sempre
func dicas(l: Vector3) -> void:
	if of.elev._no_quadrado(l, 1.5) or _no_balcao(l):
		of._dica("tunagem", "TUNAGEM: pega a próxima preparação na prateleira, leva até o carro e instala NA MÃO.\nDepois mede no DINAMÔMETRO. De carro: T mede, G desce.")
	elif Vector2(l.x - (Dinamometro.LUGAR.x + Dinamometro.CONSOLE.x), l.z - (Dinamometro.LUGAR.z + Dinamometro.CONSOLE.z)).length() < 1.6:
		of._dica("dina", "DINAMÔMETRO: aperta E no painel (ou T dentro do carro). Segura o acelerador até o corte\npra ver os cavalos, compra a preparação e mede de novo.")


func _process(dt: float) -> void:
	_apagar_o_outro(dt)
	_atualizar_balcao()
	if na_mao != "" and (not m.pe or m.pessoa == null) and _inst < 0.0:
		soltar()
	if _braco and m.pessoa and m.pessoa.modelo:
		_braco.rotation.y = m.pessoa.modelo.rotation.y
	_instalar(dt)
