class_name PistolaHVLP
## (19/12) PISTOLA DE PINTURA HVLP de gravidade, no formato das de funilaria de verdade (tipo SATA / DeVilbiss):
## corpo de alumínio forjado, capa de ar com os dois "chifres", bico de fluido, gatilho de dois dedos,
## punho inclinado com engate de ar e manômetro embaixo, reguladores atrás (agulha e leque) e caneca de 600 ml
## translúcida com a tinta dentro. Tudo feito em código (peças torneadas = perfil girado), sem arquivo de modelo.
## Eixos iguais aos da Ferramenta: bico pra frente (+Y), caneca pra cima (+Z), punho pra baixo (−Z). Unidade: metro.

const EIXO_Z := 0.03          # altura do eixo do corpo (bico) acima da palma
const BICO_Y := 0.142         # ponta do bico (de onde sai a névoa)


static func criar(cor: Color) -> Node3D:
	var r := Node3D.new()
	r.name = "pistola_hvlp"
	var alu := _mat(Color(0.78, 0.79, 0.81), 0.85, 0.32)        # alumínio forjado acetinado
	var alu_escovado := _mat(Color(0.7, 0.71, 0.73), 0.9, 0.42)
	var cromo := _mat(Color(0.86, 0.87, 0.89), 1.0, 0.1)
	var latao := _mat(Color(0.86, 0.66, 0.32), 1.0, 0.25)
	var preto := _mat(Color(0.04, 0.04, 0.045), 0.1, 0.55)
	var borracha := _mat(Color(0.06, 0.06, 0.065), 0.0, 0.85)
	var azul := _mat(Color(0.08, 0.32, 0.78), 0.4, 0.35)         # anel colorido da capa de ar (marca da pistola)
	var acrilico := _mat(Color(0.92, 0.94, 0.96, 0.32), 0.0, 0.08)
	acrilico.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	acrilico.cull_mode = BaseMaterial3D.CULL_DISABLED
	acrilico.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS

	# ---- corpo: cilindro torneado (de trás pra frente) com a "cabeça" mais grossa onde entra a caneca
	_torno(r, [Vector2(0.0, -0.006), Vector2(0.012, -0.006), Vector2(0.015, 0.0), Vector2(0.016, 0.03),
		Vector2(0.0185, 0.05), Vector2(0.019, 0.085), Vector2(0.017, 0.1), Vector2(0.0145, 0.112),
		Vector2(0.0145, 0.118), Vector2(0.0, 0.118)], Vector3(0, 0, EIXO_Z), Vector3.UP, alu)
	# costas da cabeça (forjado reto em cima, onde aparece o logo)
	_caixa(r, Vector3(0.024, 0.06, 0.012), Vector3(0, 0.07, EIXO_Z + 0.016), alu)
	# entrada da caneca (pescoço) com a porca de aperto
	_torno(r, [Vector2(0.0, 0.0), Vector2(0.0105, 0.0), Vector2(0.0105, 0.028), Vector2(0.0, 0.028)],
		Vector3(0, 0.07, EIXO_Z + 0.016), Vector3.BACK, alu_escovado)
	_sextavado(r, 0.0135, 0.01, Vector3(0, 0.07, EIXO_Z + 0.04), Vector3.BACK, alu)

	# ---- frente: anel da capa de ar (recartilhado), capa com os chifres e o bico de fluido
	_torno(r, [Vector2(0.0, 0.0), Vector2(0.019, 0.0), Vector2(0.0205, 0.003), Vector2(0.0205, 0.011),
		Vector2(0.019, 0.014), Vector2(0.0, 0.014)], Vector3(0, 0.116, EIXO_Z), Vector3.UP, azul)
	for k in 18:   # ranhuras do anel
		var a := TAU * k / 18.0
		_caixa(r, Vector3(0.0025, 0.009, 0.0025), Vector3(cos(a) * 0.0207, 0.1235, EIXO_Z + sin(a) * 0.0207), preto)
	_torno(r, [Vector2(0.0, 0.0), Vector2(0.016, 0.0), Vector2(0.0155, 0.006), Vector2(0.011, 0.013),
		Vector2(0.006, 0.0155), Vector2(0.0, 0.0155)], Vector3(0, 0.13, EIXO_Z), Vector3.UP, cromo)
	# chifres (em cima e embaixo: o leque sai em pé)
	for s in [-1.0, 1.0]:
		var ch := _cil(r, 0.0045, 0.022, Vector3(0, 0.141, EIXO_Z + s * 0.0125), Vector3.UP, cromo, 0.0035)
		ch.rotation.x = -s * 0.35
		_esfera(r, 0.0042, Vector3(0, 0.151, EIXO_Z + s * 0.0165), cromo)
	_cil(r, 0.0032, 0.006, Vector3(0, BICO_Y - 0.002, EIXO_Z), Vector3.UP, latao, 0.0018)   # bico de fluido

	# ---- traseira: regulagem da agulha (botão grande recartilhado) e do leque (botão em cima, de lado)
	_torno(r, [Vector2(0.0, 0.0), Vector2(0.0085, 0.0), Vector2(0.0085, 0.014), Vector2(0.0, 0.014)],
		Vector3(0, -0.02, EIXO_Z), Vector3.UP, cromo)
	_torno(r, [Vector2(0.0, 0.0), Vector2(0.0125, 0.0), Vector2(0.0135, 0.004), Vector2(0.0135, 0.014),
		Vector2(0.012, 0.017), Vector2(0.0, 0.017)], Vector3(0, -0.037, EIXO_Z), Vector3.UP, preto)
	for k in 14:
		var a := TAU * k / 14.0
		_caixa(r, Vector3(0.0022, 0.012, 0.0022), Vector3(cos(a) * 0.0136, -0.028, EIXO_Z + sin(a) * 0.0136), borracha)
	var leque := Node3D.new()
	leque.position = Vector3(0.0, 0.004, EIXO_Z + 0.014)
	leque.rotation = Vector3(0.6, 0, 0)
	r.add_child(leque)
	_torno(leque, [Vector2(0.0, 0.0), Vector2(0.004, 0.0), Vector2(0.004, 0.012), Vector2(0.0, 0.012)],
		Vector3.ZERO, Vector3.BACK, cromo)
	_torno(leque, [Vector2(0.0, 0.0), Vector2(0.0085, 0.0), Vector2(0.009, 0.008), Vector2(0.0075, 0.011),
		Vector2(0.0, 0.011)], Vector3(0, 0, 0.012), Vector3.BACK, preto)

	# ---- punho: inclinado pra trás, achatado dos lados, com borracha na frente
	var punho := Node3D.new()
	punho.name = "punho"
	punho.position = Vector3(0, 0.008, EIXO_Z - 0.008)
	punho.rotation.x = 0.26          # inclina o pé do punho pra trás
	r.add_child(punho)
	var cap := CapsuleMesh.new()
	cap.radius = 0.0145
	cap.height = 0.118
	cap.radial_segments = 20
	cap.rings = 6
	var cpm := MeshInstance3D.new()
	cpm.mesh = cap
	cpm.material_override = alu
	cpm.scale = Vector3(0.72, 1.0, 1.0)
	cpm.rotation.x = PI / 2.0
	cpm.position = Vector3(0, 0, -0.05)
	punho.add_child(cpm)
	_caixa(punho, Vector3(0.017, 0.006, 0.07), Vector3(0, 0.012, -0.05), borracha)   # apoio dos dedos
	# engate de ar embaixo do punho: rosca, regulador de ar (botão) e manômetro
	_torno(punho, [Vector2(0.0, 0.0), Vector2(0.0072, 0.0), Vector2(0.0072, 0.016), Vector2(0.0, 0.016)],
		Vector3(0, 0, -0.12), Vector3.FORWARD, latao)
	_sextavado(punho, 0.0095, 0.008, Vector3(0, 0, -0.112), Vector3.FORWARD, latao)
	_torno(punho, [Vector2(0.0, 0.0), Vector2(0.0058, 0.0), Vector2(0.0058, 0.022), Vector2(0.0045, 0.026),
		Vector2(0.0, 0.026)], Vector3(0, 0, -0.136), Vector3.FORWARD, cromo)
	var man := Node3D.new()
	man.position = Vector3(0, 0.0, -0.106)
	punho.add_child(man)
	_cil(man, 0.003, 0.016, Vector3(0, -0.012, 0), Vector3.UP, latao)
	_torno(man, [Vector2(0.0, 0.0), Vector2(0.0145, 0.0), Vector2(0.0145, 0.011), Vector2(0.0, 0.011)],
		Vector3(0, -0.03, 0), Vector3.UP, preto)
	var vidro := _mat(Color(0.95, 0.95, 0.92), 0.0, 0.25)
	_cil(man, 0.0122, 0.0015, Vector3(0, -0.0305, 0), Vector3.UP, vidro)
	_caixa(man, Vector3(0.0012, 0.0006, 0.009), Vector3(0.002, -0.0315, 0.002), _mat(Color(0.8, 0.05, 0.05)))

	# ---- gatilho de dois dedos: pino em cima, desce curvo na frente do punho
	var gat := Node3D.new()
	gat.name = "gatilho"
	gat.position = Vector3(0, 0.05, EIXO_Z + 0.013)
	r.add_child(gat)
	_cil(gat, 0.0035, 0.03, Vector3.ZERO, Vector3.RIGHT, cromo)   # pino
	var pts := [Vector3(0, 0.0, 0.0), Vector3(0, 0.004, -0.025), Vector3(0, 0.003, -0.05), Vector3(0, -0.004, -0.075),
		Vector3(0, -0.014, -0.095)]
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var seg := _caixa(gat, Vector3(0.019, 0.006, (b - a).length() + 0.004), (a + b) / 2.0, cromo)
		var dd := (b - a).normalized()
		seg.rotation.x = atan2(-dd.y, dd.z)
	# haste da agulha aparecendo entre o gatilho e o corpo
	_cil(r, 0.0022, 0.02, Vector3(0, 0.04, EIXO_Z), Vector3.UP, cromo)

	# ---- caneca de 600 ml (acrílico fosco translúcido) com tampa, respiro e a tinta dentro
	var can := Node3D.new()
	can.position = Vector3(0, 0.07, EIXO_Z + 0.04)
	r.add_child(can)
	var perfil := [Vector2(0.0, 0.0), Vector2(0.0115, 0.0), Vector2(0.0115, 0.008), Vector2(0.03, 0.022),
		Vector2(0.041, 0.034), Vector2(0.043, 0.05), Vector2(0.043, 0.112), Vector2(0.0, 0.112)]
	_torno(can, perfil, Vector3.ZERO, Vector3.BACK, acrilico)
	var tinta := _mat(cor, 0.1, 0.35)
	var mi_t := _torno(can, [Vector2(0.0, 0.003), Vector2(0.0095, 0.003), Vector2(0.0095, 0.009), Vector2(0.028, 0.0235),
		Vector2(0.0385, 0.035), Vector2(0.0405, 0.05), Vector2(0.0405, 0.078), Vector2(0.0, 0.078)], Vector3.ZERO, Vector3.BACK, tinta)
	mi_t.name = "tinta_caneca"
	# marcas de medida na caneca
	for k in 4:
		_caixa(can, Vector3(0.012, 0.0008, 0.0012), Vector3(0, 0.0432, 0.058 + k * 0.012), preto)
	# tampa (rosca) + respiro
	_torno(can, [Vector2(0.0, 0.0), Vector2(0.0445, 0.0), Vector2(0.0455, 0.004), Vector2(0.0455, 0.014),
		Vector2(0.042, 0.017), Vector2(0.0, 0.017)], Vector3(0, 0, 0.11), Vector3.BACK, preto)
	_torno(can, [Vector2(0.0, 0.0), Vector2(0.007, 0.0), Vector2(0.007, 0.012), Vector2(0.004, 0.015),
		Vector2(0.0, 0.015)], Vector3(0.012, 0.0, 0.126), Vector3.BACK, preto)
	for k in 24:   # nervuras da tampa
		var a := TAU * k / 24.0
		_caixa(can, Vector3(0.0018, 0.0018, 0.012), Vector3(cos(a) * 0.0457, sin(a) * 0.0457, 0.119), borracha)
	for mi in r.find_children("*", "GeometryInstance3D", true, false):
		(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return r


# ---------------------------------------------------------------- peças
static func _mat(c: Color, metal := 0.0, aspereza := 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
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


static func _esfera(pai: Node3D, raio: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = raio
	sm.height = raio * 2.0
	sm.radial_segments = 12
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	pai.add_child(mi)
	return mi


static func _base_eixo(eixo: Vector3) -> Basis:
	# o perfil do torno é girado em volta do Y do mesh; isso vira o 'eixo' pedido
	if eixo == Vector3.UP:
		return Basis.IDENTITY
	if eixo == Vector3.BACK:        # +Z
		return Basis(Vector3.RIGHT, PI / 2.0)
	if eixo == Vector3.FORWARD:     # −Z
		return Basis(Vector3.RIGHT, -PI / 2.0)
	if eixo == Vector3.RIGHT:
		return Basis(Vector3.BACK, -PI / 2.0)
	return Basis.IDENTITY


static func _cil(pai: Node3D, raio: float, comp: float, pos: Vector3, eixo: Vector3, mat: Material, raio_fim := -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = raio if raio_fim < 0.0 else raio_fim
	cm.bottom_radius = raio
	cm.height = comp
	cm.radial_segments = 16
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.basis = _base_eixo(eixo)
	pai.add_child(mi)
	return mi


static func _sextavado(pai: Node3D, raio: float, comp: float, pos: Vector3, eixo: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = raio
	cm.bottom_radius = raio
	cm.height = comp
	cm.radial_segments = 6
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.basis = _base_eixo(eixo)
	pai.add_child(mi)
	return mi


## peça torneada: 'perfil' = pontos (raio, altura) de baixo pra cima, girados em volta do eixo
static func _torno(pai: Node3D, perfil: Array, pos: Vector3, eixo: Vector3, mat: Material, lados := 28) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i in perfil.size() - 1:
		var a: Vector2 = perfil[i]
		var b: Vector2 = perfil[i + 1]
		if a.x < 1e-5 and b.x < 1e-5:
			continue
		# quina viva onde o perfil vira (degrau horizontal x vertical): grupos de suavização separados
		st.set_smooth_group(i)
		for k in lados:
			var t0 := TAU * k / lados
			var t1 := TAU * (k + 1) / lados
			var p00 := Vector3(cos(t0) * a.x, a.y, sin(t0) * a.x)
			var p01 := Vector3(cos(t1) * a.x, a.y, sin(t1) * a.x)
			var p10 := Vector3(cos(t0) * b.x, b.y, sin(t0) * b.x)
			var p11 := Vector3(cos(t1) * b.x, b.y, sin(t1) * b.x)
			# Godot: face da frente = sentido horário visto de fora
			st.add_vertex(p00)
			st.add_vertex(p11)
			st.add_vertex(p10)
			st.add_vertex(p00)
			st.add_vertex(p01)
			st.add_vertex(p11)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.position = pos
	mi.basis = _base_eixo(eixo)
	pai.add_child(mi)
	return mi
