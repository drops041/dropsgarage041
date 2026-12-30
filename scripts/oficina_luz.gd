class_name OficinaLuz
## (19/12) LUZ E REFLEXO DE DENTRO DA DROPS (PC: ALTO/ULTRA). Chamado pelo mapa quando monta a oficina.
##  - as lâmpadas que já existem (tubos e aros do meio) brilham mais forte: o mesmo formato, mas agora acendem
##    o "brilho" da câmera e aparecem como faixas de luz na lataria
##  - cabine de pintura com painéis de LED no teto (como cabine de verdade) e luz de cima com sombra
##  - luz global (VoxelGI, assada em mapa_cic/blocos/drops_gi.res pelo ferramentas/assar_gi.tscn): a luz rebate
##    no chão e nas paredes, canto escuro fica escuro e a luz da rua de fora não "lava" o lado de dentro
##  - duas sondas de reflexo: uma só da cabine (o carro no elevador reflete as paredes brancas e os painéis)
##    e outra do salão. Refazem a "foto" quando o carro sobe/desce ou a pintura muda (atualizar_reflexo)
## Coordenadas = as da Oficina (mesmo xf da Drops).

const GI_ARQ := "res://mapa_cic/blocos/drops_gi.res"
const GI_POS := Vector3(1.55, 2.35, 21.0)        # centro da caixa da luz global (salão + anexo + cabine)
const GI_TAM := Vector3(14.4, 4.8, 15.8)
const TETO_CABINE := 3.6   # (19/12) era 2,8: a cabine ficou mais alta (ferramentas/cabine_maior.py)
const GI_ENERGIA := 0.5   # (19/12) luz rebatida: a cabine branca rebate muito, mais que isso estoura
# painéis de LED do teto da cabine (fileiras atravessadas). (19/12) o carro agora fica de frente (eixo z) em z 18,5
const PAINEIS := [15.2, 17.4, 19.6, 21.8]
# (19/12) 10 lâmpadas tubulares em pé nas paredes da cabine: [x, z, direção da parede (pra onde a luz olha)]
const TUBOS := [
	[-5.12, 14.7, Vector3.RIGHT], [-5.12, 16.9, Vector3.RIGHT], [-5.12, 19.1, Vector3.RIGHT], [-5.12, 21.3, Vector3.RIGHT],
	[-4.1, 13.59, Vector3.BACK], [-1.3, 13.59, Vector3.BACK],
	[-3.9, 23.41, Vector3.FORWARD], [-1.3, 23.41, Vector3.FORWARD],
	[-0.29, 13.95, Vector3.LEFT], [-0.29, 23.05, Vector3.LEFT],
]
const TUBO_Y := [1.25, 2.85]   # de onde até onde vai a lâmpada

static var sondas: Array[ReflectionProbe] = []
static var _vez := 0
static var pra_dentro := Transform3D(Basis(), Vector3(100000, 0, 0))   # (30i) mundo -> Drops: a lataria usa pra refletir as lâmpadas (shaders/lampadas.gdshaderinc)


static func montar(drops: Node3D) -> void:
	sondas.clear()
	_cabos(drops)
	_tubos(drops, Dados.grafico_alto())
	if not Dados.grafico_alto():
		return
	pra_dentro = drops.global_transform.affine_inverse()
	_lampadas_mais_fortes(drops)
	_cabine(drops)
	if not OS.has_environment("DROPS_SEM_SONDA"):
		_sondas(drops)
	_luz_global(drops)
	_marcas(drops)


## (19/12) cabos de aço das 4 luminárias penduradas (X, quadrado, bolinha e triângulo) até o teto novo (4,4 m)
## [ponto x, ponto z, altura da luminária]
const CABOS := [
	[1.63, 16.02, 3.01], [0.07, 17.58, 3.01], [1.63, 17.58, 3.01], [0.07, 16.02, 3.01],       # X
	[2.1, 15.6, 3.01], [3.5, 15.6, 3.01], [3.5, 17.0, 3.01], [2.1, 17.0, 3.01],               # quadrado
	[2.8, 20.47, 2.54], [2.22, 19.47, 2.54], [3.38, 19.47, 2.54],                            # bolinha
	[2.2, 22.9, 2.56], [3.6, 22.9, 2.56], [2.9, 21.9, 2.56],                                  # triângulo
]
const ALTURA_TETO := 4.38


static func _cabos(drops: Node3D) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.12, 0.12, 0.13)
	mat.metallic = 0.7
	mat.roughness = 0.4
	for c in CABOS:
		var h: float = ALTURA_TETO - float(c[2])
		var cm := CylinderMesh.new()
		cm.top_radius = 0.005
		cm.bottom_radius = 0.005
		cm.height = h
		cm.radial_segments = 6
		cm.rings = 1
		var m := MeshInstance3D.new()
		m.mesh = cm
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = Vector3(c[0], float(c[2]) + h / 2.0, c[1])
		drops.add_child(m)


## (19/12) lâmpadas tubulares nas paredes da cabine: calha de alumínio + tubo aceso. No gráfico alto também
## acendem luz de verdade (uma luz por parede, sem sombra: o carro fica bem iluminado dos lados, como numa cabine)
static func _tubos(drops: Node3D, alto: bool) -> void:
	var n := Node3D.new()
	n.name = "TubosCabine"
	drops.add_child(n)
	var calha := StandardMaterial3D.new()
	calha.albedo_color = Color(0.86, 0.87, 0.89)
	calha.metallic = 0.5
	calha.roughness = 0.35
	var luz := StandardMaterial3D.new()
	luz.albedo_color = Color(1, 1, 1)
	luz.emission_enabled = true
	luz.emission = Color(0.96, 0.98, 1.0)
	luz.emission_energy_multiplier = 3.0 if alto else 1.6
	var h: float = TUBO_Y[1] - TUBO_Y[0]
	for t in TUBOS:
		var d: Vector3 = t[2]
		var base := Vector3(float(t[0]), (TUBO_Y[0] + TUBO_Y[1]) / 2.0, float(t[1]))
		var lado := Vector3(d.z, 0, -d.x).abs()   # ao longo da parede
		var c := BoxMesh.new()
		c.size = lado * 0.11 + d.abs() * 0.05 + Vector3(0, h + 0.1, 0)
		var cm := MeshInstance3D.new()
		cm.mesh = c
		cm.material_override = calha
		cm.position = base
		cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(cm)
		var tb := CylinderMesh.new()
		tb.top_radius = 0.022
		tb.bottom_radius = 0.022
		tb.height = h
		tb.radial_segments = 10
		tb.rings = 1
		var tm := MeshInstance3D.new()
		tm.mesh = tb
		tm.material_override = luz
		tm.position = base + d * 0.045
		tm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(tm)
	if not alto:
		return
	# uma luz por parede (no meio das lâmpadas dela), olhando pro carro
	var grupos := {}
	for t in TUBOS:
		var k := str(t[2])
		if not grupos.has(k):
			grupos[k] = []
		grupos[k].append(t)
	for k in grupos:
		var lista: Array = grupos[k]
		var soma := Vector3.ZERO
		for t in lista:
			soma += Vector3(float(t[0]), 0, float(t[1]))
		var d: Vector3 = lista[0][2]
		var o := OmniLight3D.new()
		o.position = soma / float(lista.size()) + d * 0.5 + Vector3(0, (TUBO_Y[0] + TUBO_Y[1]) / 2.0, 0)
		o.omni_range = 5.5 if lista.size() > 2 else 4.0
		o.omni_attenuation = 1.2
		o.light_energy = 0.22 * lista.size()
		o.light_specular = 0.15
		o.light_color = Color(0.96, 0.98, 1.0)
		n.add_child(o)


## os tubos/aros que já existem (material "luz" do gerador): mesmo formato, brilho de lâmpada de verdade
static func _lampadas_mais_fortes(drops: Node3D) -> void:
	for mi in drops.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var mat := m.get_active_material(i) as StandardMaterial3D
			if mat and mat.resource_name.begins_with("luz"):
				var n := mat.duplicate() as StandardMaterial3D
				n.emission_enabled = true
				n.emission = Color(1.0, 0.99, 0.97)
				n.emission_energy_multiplier = 1.5
				n.albedo_color = Color(1, 1, 1)
				# (24/12) antes desligava a sombra da malha toda, e a malha das lâmpadas é a mesma do prédio: o sol passava
				# reto pelas paredes (parede preta ficava marrom). Material "com transparência" (100% opaco) não faz sombra
				# sozinho, então só a lâmpada deixa de fazer sombra
				n.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.set_surface_override_material(i, n)


static func _cabine(drops: Node3D) -> void:
	var cab := Node3D.new()
	cab.name = "LuzCabine"
	drops.add_child(cab)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 1, 1)
	mat.emission_enabled = true
	mat.emission = Color(0.97, 0.99, 1.0)
	mat.emission_energy_multiplier = 2.2
	var moldura := StandardMaterial3D.new()
	moldura.albedo_color = Color(0.82, 0.83, 0.85)
	moldura.metallic = 0.6
	moldura.roughness = 0.35
	var x0 := Oficina.CAB_MIN.x + 0.55
	var x1 := Oficina.CAB_MAX.x - 0.45
	for z in PAINEIS:
		var bm := BoxMesh.new()
		bm.size = Vector3(x1 - x0 + 0.06, 0.03, 0.36)
		var b := MeshInstance3D.new()
		b.mesh = bm
		b.material_override = moldura
		b.position = Vector3((x0 + x1) / 2.0, TETO_CABINE - 0.015, z)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cab.add_child(b)
		var pm := BoxMesh.new()
		pm.size = Vector3(x1 - x0, 0.012, 0.3)
		var p := MeshInstance3D.new()
		p.mesh = pm
		p.material_override = mat
		p.position = Vector3((x0 + x1) / 2.0, TETO_CABINE - 0.036, z)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cab.add_child(p)
	# luz de cima: duas "réguas" de spot sobre o carro (com sombra macia) + uma de cada ponta da cabine
	for z in [Oficina.ELEV.z - 1.75, Oficina.ELEV.z + 1.75]:
		var s := SpotLight3D.new()
		s.position = Vector3(Oficina.ELEV.x, TETO_CABINE - 0.06, z)
		s.rotation_degrees = Vector3(-90, 0, 0)
		s.spot_angle = 68.0
		s.spot_range = 5.5
		s.spot_attenuation = 0.8
		s.light_energy = 1.1
		s.light_color = Color(0.97, 0.99, 1.0)
		s.light_specular = 0.1        # o brilho na lataria vem do reflexo dos painéis (sonda), não de um ponto
		s.shadow_enabled = not Dados.celular()     # (28/12) sombra de lâmpada pesa demais no celular
		s.shadow_blur = 1.6
		s.light_size = 0.35 if Dados.grafico_ultra() else 0.0
		cab.add_child(s)
	for z in [14.4, 22.6]:
		var o := OmniLight3D.new()
		o.position = Vector3(Oficina.ELEV.x, TETO_CABINE - 0.2, z)
		o.omni_range = 4.5
		o.light_energy = 0.35
		o.light_specular = 0.3
		o.light_color = Color(0.97, 0.99, 1.0)
		cab.add_child(o)


static func _sondas(drops: Node3D) -> void:
	# cabine (sala branca): caixa justa nas paredes = o reflexo "encosta" na parede certa (box projection)
	var c := ReflectionProbe.new()
	c.name = "SondaCabine"
	var cmin := Vector3(Oficina.CAB_MIN.x, 0.0, Oficina.CAB_MIN.y)
	var cmax := Vector3(Oficina.CAB_MAX.x, TETO_CABINE, Oficina.CAB_MAX.y)
	c.size = cmax - cmin
	c.position = (cmin + cmax) / 2.0
	c.origin_offset = Vector3(Oficina.ELEV.x, 1.2, Oficina.ELEV.z) - c.position
	c.box_projection = true
	c.interior = true
	c.blend_distance = 0.3
	c.update_mode = ReflectionProbe.UPDATE_ONCE
	c.ambient_mode = ReflectionProbe.AMBIENT_ENVIRONMENT
	c.max_distance = 12.0
	drops.add_child(c)
	sondas.append(c)
	# salão + anexo
	var s := ReflectionProbe.new()
	s.name = "SondaSalao"
	s.size = Vector3(14.2, 4.7, 15.6)
	s.position = Vector3(1.55, 2.35, 21.0)
	s.origin_offset = Vector3(1.5, 1.0, 0.0)
	s.box_projection = true
	s.interior = true
	s.blend_distance = 0.6
	s.update_mode = ReflectionProbe.UPDATE_ONCE
	s.ambient_mode = ReflectionProbe.AMBIENT_ENVIRONMENT
	s.max_distance = 25.0
	drops.add_child(s)
	sondas.append(s)


## refaz a "foto" do reflexo (carro subiu/desceu, pintou, trocou roda): mexe um nada no tamanho, que é o que
## faz a sonda UPDATE_ONCE desenhar de novo. Só a da cabine (a do salão quase não muda).
static func atualizar_reflexo() -> void:
	if sondas.is_empty() or not is_instance_valid(sondas[0]):
		return
	_vez += 1
	var c := sondas[0]
	c.size = Vector3(c.size.x, c.size.y + (0.001 if _vez % 2 == 1 else -0.001), c.size.z)


## marcas de uso no epóxi (texturas geradas por ferramentas/decais_oficina.py): óleo pingado, pneu e sujeira
## no pé das paredes. Decal só "pinta" até 10 cm do chão e some de longe.
## [textura, centro, tamanho (x = comprimento, z = largura), giro em graus, força]
const MARCAS := [
	["oleo_1", Vector3(2.3, 0.0, 17.6), Vector2(1.1, 1.1), 30.0, 0.9],
	["oleo_2", Vector3(5.9, 0.0, 22.2), Vector2(0.8, 0.8), -50.0, 0.8],
	["oleo_2", Vector3(1.2, 0.0, 25.4), Vector2(0.55, 0.55), 110.0, 0.7],
	["oleo_1", Vector3(6.6, 0.0, 15.4), Vector2(0.6, 0.6), 75.0, 0.6],
	["pneu_1", Vector3(2.6, 0.0, 15.2), Vector2(3.8, 1.0), 90.0, 0.9],
	["pneu_1", Vector3(1.0, 0.0, 16.8), Vector2(3.2, 0.9), 35.0, 0.7],
	["canto_1", Vector3(Oficina.PAREDE_X - 0.35, 0.0, 21.0), Vector2(14.0, 0.7), 90.0, 0.8],
	["canto_1", Vector3(1.9, 0.0, 28.15), Vector2(12.4, 0.7), 0.0, 0.7],
]


static func _marcas(drops: Node3D) -> void:
	var pasta := "res://imagens/decais/"
	for mc in MARCAS:
		var arq: String = pasta + str(mc[0]) + ".png"
		if not ResourceLoader.exists(arq):
			continue
		var d := Decal.new()
		var t: Vector2 = mc[2]
		d.size = Vector3(t.x, 0.2, t.y)
		d.position = mc[1]
		d.rotation_degrees.y = mc[3]
		d.texture_albedo = load(arq)
		var orm: String = pasta + str(mc[0]) + "_orm.png"
		if ResourceLoader.exists(orm):
			d.texture_orm = load(orm)
		d.albedo_mix = float(mc[4])
		d.normal_fade = 0.6           # não escorre pra parede/pneu em pé
		d.upper_fade = 0.2
		d.lower_fade = 0.2
		d.distance_fade_enabled = true
		d.distance_fade_begin = 22.0
		d.distance_fade_length = 6.0
		drops.add_child(d)


static func _luz_global(drops: Node3D) -> void:
	if not Dados.forward() or not ResourceLoader.exists(GI_ARQ) or OS.has_environment("DROPS_SEM_GI"):
		return
	var vg := VoxelGI.new()
	vg.name = "LuzGlobal"
	vg.position = GI_POS
	vg.size = GI_TAM
	vg.data = load(GI_ARQ)
	vg.data.energy = GI_ENERGIA
	drops.add_child(vg)
