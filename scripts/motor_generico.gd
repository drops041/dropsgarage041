class_name MotorGenerico
## (19/12) MOTOR GENÉRICO pros carros que vieram com o cofre vazio: tirando o capô aparecia o chão e umas partes
## "transparentes" (o modelo não tem a parede de dentro do cofre). Monta, embaixo do capô, um cofre de verdade:
## forração preta (assoalho, parede corta-fogo, caixas de roda), radiador com ventoinha, um 4 cilindros 16V
## (bloco, cabeçote, tampa de válvulas vermelha "DROPS", bobinas, coletor de admissão e de escape, polias,
## alternador), filtro de ar, bateria e os reservatórios (água, freio, limpador).
## Tamanho e posição saem da caixa do capô (peça PCA) e da altura de baixo dele.
## Tudo em primitivas (caixa/cilindro): leve e sem arquivo de modelo.

const ID_CAPO := "PCA"


## coloca o motor no carro se ele tiver capô removível e nada dentro do cofre. Chamado pelo CarroVisual.
## turbo = o carro tem turbina (scripts/turbo_carro.gd); tampado = o modelo tem uma tampa por cima do cofre, a turbina vai avulsa
static func montar(modelo: Node3D, capo: Node3D, turbo := false, tampado := false) -> Node3D:
	var pts := _pontos(capo, modelo)
	if pts.size() < 8:
		return null
	var mn := pts[0]
	var mx := pts[0]
	for p in pts:
		mn = mn.min(p)
		mx = mx.max(p)
	var W := mx.x - mn.x
	var L := mx.z - mn.z
	if W < 0.6 or L < 0.5:
		return null
	var cx := (mn.x + mx.x) / 2.0
	var zc := mn.z + L * 0.42              # motor um pouco pra trás do meio (na frente fica o radiador)
	# altura de baixo do capô em cima do motor (os pontos do capô perto do meio)
	var teto := mx.y
	for p in pts:
		if absf(p.x - cx) < W * 0.25 and absf(p.z - zc) < L * 0.25:
			teto = minf(teto, p.y)
	var teto_frente := mx.y
	for p in pts:
		if absf(p.x - cx) < W * 0.3 and p.z > mx.z - L * 0.22:
			teto_frente = minf(teto_frente, p.y)
	var m := Node3D.new()
	m.name = "MotorGenerico"
	modelo.add_child(m)
	var larg := minf(0.44, W * 0.48)
	var s := larg / 0.44                    # escala do motor (carro pequeno = motor um pouco menor)
	var topo := teto - 0.05
	var alt := 0.46 * s
	var base := topo - alt
	var piso := base - 0.03

	var mats := _materiais()
	# ---- forração do cofre (preta, os dois lados aparecem): é ela que tira o "transparente".
	# Só assoalho e corta-fogo, bem por dentro: o capô é abaulado e baixa na frente e nos lados (o que fica
	# perto da borda furava a lataria)
	var fz0 := mn.z + 0.05
	var fz1 := mx.z - 0.06
	_caixa(m, Vector3(W * 0.76, 0.012, fz1 - fz0), Vector3(cx, piso, (fz0 + fz1) / 2.0), mats.forro)
	var tf := _teto_em(pts, cx, fz0, W * 0.3, teto) - 0.03
	_caixa(m, Vector3(W * 0.7, tf - piso, 0.012), Vector3(cx, (tf + piso) / 2.0, fz0), mats.forro)   # corta-fogo
	for sx in [-1.0, 1.0]:
		# torre do amortecedor (copo com o parafuso no meio)
		var tx: float = cx + sx * W * 0.3
		var tz := fz0 + (fz1 - fz0) * 0.28
		var tt := _teto_em(pts, tx, tz, 0.12, teto) - 0.07
		_cil(m, 0.065 * s, 0.025, Vector3(tx, tt, tz), Vector3.UP, mats.cinza_escuro)
		_cil(m, 0.02 * s, 0.03, Vector3(tx, tt + 0.012, tz), Vector3.UP, mats.aco)
		_caixa(m, Vector3(0.11 * s, tt - piso, 0.012), Vector3(tx, (tt + piso) / 2.0, tz), mats.forro)
	# ---- radiador + ventoinha (na frente)
	var rz := mx.z - 0.11
	var rtopo := minf(_teto_em(pts, cx, rz, W * 0.35, teto_frente) - 0.05, topo)
	var ralt := clampf(rtopo - piso, 0.2, 0.42)
	_caixa(m, Vector3(W * 0.66, ralt, 0.045), Vector3(cx, rtopo - ralt / 2.0, rz), mats.radiador)
	for k in 9:   # aletas
		_caixa(m, Vector3(W * 0.64, 0.004, 0.047), Vector3(cx, rtopo - ralt * (k + 0.5) / 9.0, rz), mats.aletas)
	_caixa(m, Vector3(W * 0.68, 0.03, 0.06), Vector3(cx, rtopo + 0.005, rz), mats.forro)   # travessa
	_cil(m, 0.03 * s, 0.05, Vector3(cx + W * 0.27, rtopo + 0.02, rz), Vector3.UP, mats.preto)   # tampa do radiador
	_cil(m, minf(ralt * 0.42, 0.16), 0.03, Vector3(cx, rtopo - ralt / 2.0, rz - 0.04), Vector3.BACK, mats.preto)   # coifa
	for k in 5:
		var pa := _caixa(m, Vector3(0.025, minf(ralt * 0.36, 0.13), 0.004), Vector3(cx, rtopo - ralt / 2.0, rz - 0.06), mats.preto)
		pa.rotation.z = TAU * k / 5.0
		pa.position += Vector3(cos(TAU * k / 5.0 + PI / 2.0), sin(TAU * k / 5.0 + PI / 2.0), 0) * minf(ralt * 0.18, 0.065)

	# ---- motor 4 cilindros (eixo do virabrequim atravessado no carro: motor transversal)
	var mot := Node3D.new()
	mot.position = Vector3(cx, base, zc)
	mot.scale = Vector3.ONE * s
	m.add_child(mot)
	# bloco + cárter
	_caixa(mot, Vector3(0.44, 0.22, 0.3), Vector3(0, 0.12, 0), mats.bloco)
	_caixa(mot, Vector3(0.4, 0.06, 0.26), Vector3(0, -0.01, 0.0), mats.cinza_escuro)
	# cabeçote
	_caixa(mot, Vector3(0.43, 0.08, 0.26), Vector3(0, 0.27, -0.01), mats.aluminio)
	# tampa de válvulas vermelha (com nervuras, parafusos e tampa do óleo)
	_caixa(mot, Vector3(0.4, 0.05, 0.2), Vector3(0, 0.335, -0.01), mats.vermelho)
	_caixa(mot, Vector3(0.36, 0.025, 0.16), Vector3(0, 0.37, -0.01), mats.vermelho)
	for k in 6:
		_caixa(mot, Vector3(0.006, 0.012, 0.16), Vector3(-0.15 + k * 0.06, 0.388, -0.01), mats.vermelho_escuro)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_cil(mot, 0.008, 0.012, Vector3(sx * 0.19, 0.365, -0.01 + sz * 0.09), Vector3.UP, mats.aco)
	_cil(mot, 0.022, 0.018, Vector3(0.13, 0.39, 0.05), Vector3.UP, mats.preto)        # tampa do óleo
	_cil(mot, 0.012, 0.004, Vector3(0.13, 0.4, 0.05), Vector3.UP, mats.amarelo)
	var nome := Label3D.new()
	nome.text = "DROPS 16V"
	nome.font_size = 48
	nome.pixel_size = 0.0007
	nome.outline_size = 0
	nome.modulate = Color(0.92, 0.92, 0.9)
	nome.position = Vector3(-0.05, 0.3836, -0.01)
	nome.rotation = Vector3(-PI / 2.0, 0, 0)
	nome.double_sided = false
	nome.shaded = true
	mot.add_child(nome)
	# bobinas (uma por cilindro) com os cabinhos
	for k in 4:
		var bx := -0.135 + k * 0.09
		_caixa(mot, Vector3(0.035, 0.03, 0.05), Vector3(bx, 0.395, -0.07), mats.preto)
		_cil(mot, 0.006, 0.05, Vector3(bx, 0.405, -0.1), Vector3.BACK, mats.preto)
	# coletor de admissão (atrás, virado pro corta-fogo): 4 dutos, plenum e corpo de borboleta
	for k in 4:
		var bx := -0.135 + k * 0.09
		var du := _cil(mot, 0.018, 0.13, Vector3(bx, 0.27, -0.18), Vector3.BACK, mats.aluminio)
		du.rotation.x = PI / 2.0 + 0.5
	_cil(mot, 0.045, 0.4, Vector3(0, 0.24, -0.24), Vector3.RIGHT, mats.aluminio)
	_cil(mot, 0.032, 0.05, Vector3(0.22, 0.24, -0.24), Vector3.RIGHT, mats.aco)
	# mangueira até o filtro de ar (com turbina o filtro vai na boca do caracol e a pressurização ocupa esse lugar)
	if not turbo:
		var mg := _cil(mot, 0.035, 0.18, Vector3(0.29, 0.25, -0.17), Vector3.BACK, mats.borracha)
		mg.rotation.y = 0.9
	# coletor de escape (na frente, virado pro radiador) com a capa de calor
	if turbo and not tampado:
		load("res://scripts/turbo_carro.gd").no_motor(mot, (_teto_em(pts, cx, zc + 0.33 * s, 0.17, teto_frente) - 0.02 - base) / s, (rz - 0.05 - zc) / s)
	elif not turbo:
		for k in 4:
			var bx := -0.135 + k * 0.09
			var es := _cil(mot, 0.016, 0.12, Vector3(bx, 0.2, 0.17), Vector3.BACK, mats.escape)
			es.rotation.x = PI / 2.0 - 0.6
		_caixa(mot, Vector3(0.38, 0.11, 0.012), Vector3(0, 0.2, 0.215), mats.aluminio_fosco)
	# lado da correia: polias, alternador e tensor
	var lx := -0.235
	_cil(mot, 0.07, 0.03, Vector3(lx, 0.06, 0.03), Vector3.RIGHT, mats.preto)          # polia do virabrequim
	_cil(mot, 0.045, 0.03, Vector3(lx, 0.27, -0.04), Vector3.RIGHT, mats.preto)        # polia do comando
	_caixa(mot, Vector3(0.02, 0.3, 0.2), Vector3(lx + 0.012, 0.2, -0.01), mats.preto)  # capa da correia dentada
	_cil(mot, 0.055, 0.1, Vector3(lx + 0.03, 0.17, 0.15), Vector3.RIGHT, mats.aluminio)   # alternador
	_cil(mot, 0.03, 0.02, Vector3(lx - 0.03, 0.17, 0.15), Vector3.RIGHT, mats.preto)
	# vareta do óleo (argola amarela)
	var tor := TorusMesh.new()
	tor.inner_radius = 0.008
	tor.outer_radius = 0.014
	var vm := MeshInstance3D.new()
	vm.mesh = tor
	vm.material_override = mats.amarelo
	vm.position = Vector3(-0.17, 0.33, 0.13)
	vm.rotation.x = PI / 2.0
	mot.add_child(vm)

	# ---- filtro de ar (caixa preta) no canto, bateria do outro lado e os reservatórios
	# cada peça fica embaixo do capô no lugar dela (o capô é mais baixo nos cantos)
	var ax := cx + W * 0.27
	var at := minf(_teto_em(pts, ax, zc - 0.02, 0.16, teto) - 0.05, topo)
	if not turbo:
		_caixa(m, Vector3(0.18 * s, 0.11 * s, 0.26 * s), Vector3(ax, at - 0.06 * s, zc - 0.02), mats.preto_fosco)
		_caixa(m, Vector3(0.19 * s, 0.015, 0.27 * s), Vector3(ax, at - 0.004, zc - 0.02), mats.preto)
	var bx2 := cx - W * 0.27
	var bz := mx.z - L * 0.34
	var bt := minf(_teto_em(pts, bx2, bz, 0.16, teto) - 0.05, topo)
	_caixa(m, Vector3(0.17 * s, 0.17 * s, 0.24 * s), Vector3(bx2, bt - 0.1 * s, bz), mats.bateria)
	_caixa(m, Vector3(0.172 * s, 0.03 * s, 0.242 * s), Vector3(bx2, bt - 0.02 * s, bz), mats.preto)
	_cil(m, 0.012 * s, 0.02, Vector3(bx2 + 0.05 * s, bt - 0.005, bz + 0.08 * s), Vector3.UP, mats.vermelho)
	_cil(m, 0.012 * s, 0.02, Vector3(bx2 + 0.05 * s, bt - 0.005, bz - 0.08 * s), Vector3.UP, mats.preto)
	# reservatório de água (branco translúcido, tampa preta), de freio (tampa amarela) e do limpador (tampa azul)
	var rx := cx - W * 0.27
	var rzz := fz0 + 0.12
	var rt := minf(_teto_em(pts, rx, rzz, 0.12, teto) - 0.05, topo)
	_caixa(m, Vector3(0.1 * s, 0.13 * s, 0.14 * s), Vector3(rx, rt - 0.08 * s, rzz), mats.plastico_branco)
	_cil(m, 0.022 * s, 0.025, Vector3(rx, rt - 0.012, rzz), Vector3.UP, mats.preto)
	var ft := minf(_teto_em(pts, cx + W * 0.2, fz0 + 0.06, 0.1, teto) - 0.05, topo)
	_caixa(m, Vector3(0.07 * s, 0.08 * s, 0.06 * s), Vector3(cx + W * 0.2, ft - 0.05 * s, fz0 + 0.06), mats.plastico_branco)
	_cil(m, 0.02 * s, 0.02, Vector3(cx + W * 0.2, ft - 0.01, fz0 + 0.06), Vector3.UP, mats.amarelo)
	var lz := mx.z - L * 0.3
	var lt := minf(_teto_em(pts, cx + W * 0.27, lz, 0.12, teto) - 0.05, topo)
	if not turbo:                           # com turbina o cano da pressurização passa ali
		_caixa(m, Vector3(0.09 * s, 0.1 * s, 0.09 * s), Vector3(cx + W * 0.27, lt - 0.06 * s, lz), mats.plastico_branco)
		_cil(m, 0.02 * s, 0.02, Vector3(cx + W * 0.27, lt - 0.01, lz), Vector3.UP, mats.azul)
	for mi in m.find_children("*", "GeometryInstance3D", true, false):
		(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## altura de baixo do capô perto de (x, z): o ponto mais baixo do capô num raio r (se não achar, 'padrao')
static func _teto_em(pts: PackedVector3Array, x: float, z: float, r: float, padrao: float) -> float:
	var t := INF
	for p in pts:
		if absf(p.x - x) < r and absf(p.z - z) < r:
			t = minf(t, p.y)
	return t if t < INF else padrao


## o cofre tem alguma coisa dentro? (conta os vértices de outras peças no volume embaixo do capô)
static func cofre_vazio(modelo: Node3D, capo: Node3D) -> bool:
	var pts := _pontos(capo, modelo)
	if pts.size() < 8:
		return false
	var mn := pts[0]
	var mx := pts[0]
	for p in pts:
		mn = mn.min(p)
		mx = mx.max(p)
	var cx := (mn.x + mx.x) / 2.0
	var hw := (mx.x - mn.x) * 0.3
	var y0 := mn.y - 0.35
	var y1 := mn.y + (mx.y - mn.y) * 0.4
	var z0 := mn.z + (mx.z - mn.z) * 0.2
	var z1 := mn.z + (mx.z - mn.z) * 0.7
	var dentro := 0
	for mi in modelo.find_children("*", "MeshInstance3D", true, false):
		var mm := mi as MeshInstance3D
		if mm.mesh == null or capo.is_ancestor_of(mm):
			continue
		var t := _ate(mm, modelo)
		for sfc in mm.mesh.get_surface_count():
			var arr := mm.mesh.surface_get_arrays(sfc)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var passo := maxi(1, vs.size() / 4000)
			for i in range(0, vs.size(), passo):
				var p := t * vs[i]
				if absf(p.x - cx) < hw and p.y > y0 and p.y < y1 and p.z > z0 and p.z < z1:
					dentro += passo
	return dentro < 600


static func _ate(n: Node3D, raiz: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var k: Node = n
	while k != null and k != raiz:
		if k is Node3D:
			t = (k as Node3D).transform * t
		k = k.get_parent()
	return t


static func _pontos(capo: Node3D, modelo: Node3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	for mi in capo.find_children("*", "MeshInstance3D", true, false):
		var mm := mi as MeshInstance3D
		if mm.mesh == null:
			continue
		var t := _ate(mm, modelo)
		for sfc in mm.mesh.get_surface_count():
			var vs: PackedVector3Array = mm.mesh.surface_get_arrays(sfc)[Mesh.ARRAY_VERTEX]
			var passo := maxi(1, vs.size() / 3000)
			for i in range(0, vs.size(), passo):
				out.append(t * vs[i])
	return out


static func _materiais() -> Dictionary:
	var forro := _mat(Color(0.035, 0.035, 0.04), 0.0, 0.9)
	forro.cull_mode = BaseMaterial3D.CULL_DISABLED
	var plast := _mat(Color(0.88, 0.88, 0.84, 0.75), 0.0, 0.35)
	plast.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return {
		"forro": forro,
		"preto": _mat(Color(0.03, 0.03, 0.035), 0.1, 0.5),
		"preto_fosco": _mat(Color(0.05, 0.05, 0.055), 0.0, 0.75),
		"borracha": _mat(Color(0.04, 0.04, 0.045), 0.0, 0.85),
		"bloco": _mat(Color(0.25, 0.26, 0.27), 0.7, 0.55),
		"cinza_escuro": _mat(Color(0.12, 0.12, 0.13), 0.6, 0.5),
		"aluminio": _mat(Color(0.72, 0.73, 0.75), 0.9, 0.3),
		"aluminio_fosco": _mat(Color(0.6, 0.6, 0.62), 0.8, 0.5),
		"aco": _mat(Color(0.75, 0.76, 0.78), 1.0, 0.2),
		"vermelho": _mat(Color(0.62, 0.04, 0.05), 0.2, 0.45),
		"vermelho_escuro": _mat(Color(0.4, 0.02, 0.03), 0.2, 0.5),
		"amarelo": _mat(Color(0.95, 0.72, 0.05), 0.0, 0.5),
		"azul": _mat(Color(0.1, 0.35, 0.85), 0.0, 0.5),
		"escape": _mat(Color(0.32, 0.22, 0.16), 0.8, 0.6),
		"radiador": _mat(Color(0.08, 0.08, 0.09), 0.5, 0.6),
		"aletas": _mat(Color(0.22, 0.22, 0.24), 0.8, 0.5),
		"bateria": _mat(Color(0.06, 0.06, 0.07), 0.0, 0.6),
		"plastico_branco": plast,
	}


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


static func _cil(pai: Node3D, raio: float, comp: float, pos: Vector3, eixo: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = raio
	cm.bottom_radius = raio
	cm.height = comp
	cm.radial_segments = 16
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	if eixo == Vector3.BACK or eixo == Vector3.FORWARD:
		mi.rotation.x = PI / 2.0
	elif eixo == Vector3.RIGHT or eixo == Vector3.LEFT:
		mi.rotation.z = PI / 2.0
	pai.add_child(mi)
	return mi
