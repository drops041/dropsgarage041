class_name TampaoSom
extends Node3D
## (23/12) tampão com alto-falantes, feito no formato da caçamba de cada picape (carros.json "tampao_forma", medido por
## testes/medir_cacamba + ferramentas/forma_tampao.py). Antes era um tampão só, esticado: sumia embaixo da capota da G5 e
## da G3, ficava voando na F-150 e passava pra fora nas quinas.

const LADOS := 28
var linhas: Array = []       # [[z, meia largura, altura], ...] de trás pra frente


var estampado := false      # (30/12) trio goiano: só a tábua; os subs entram depois, nos lugares daqui
var lugares: Array = []      # [centro, raio, inclinação]

static func criar(d: Dictionary, trio := false) -> TampaoSom:
	var t := TampaoSom.new()
	t.estampado = trio
	t.linhas = d["tampao_forma"]["linhas"]
	t._montar(bool(d["tampao_forma"]["em_cima"]))
	return t


## (23/12) onde o paredão apoia: {"y", "larg", "z"}. Picape com capota no modelo (G3, G5, G7) = em cima dela, na largura
## dela (antes ele atravessava a capota); as outras = no fundo da caçamba. prof = profundidade da caixa
static func apoio(d: Dictionary, z: float, prof: float, larg: float) -> Dictionary:
	var f: Dictionary = d.get("tampao_forma", {})
	if not bool(f.get("em_cima", false)):
		return {"y": float(d["bed"]["y"]), "larg": larg, "z": z}
	var t := TampaoSom.new()
	t.linhas = f["linhas"]
	var meios: Array = t.linhas.map(func(l): return float(l[1]))
	meios.sort()
	var bom := float(meios[meios.size() / 2]) * 0.93
	var zf := float(t.linhas[0][0])
	for l in t.linhas:
		if float(l[1]) >= bom:
			zf = maxf(zf, float(l[0]))
	z = minf(z, zf - prof / 2.0)
	var y := maxf(t._em(z - prof / 2.0, 2), t._em(z + prof / 2.0, 2))
	var m := minf(t._em(z - prof / 2.0, 1), t._em(z + prof / 2.0, 1))
	t.free()
	return {"y": y, "larg": minf(larg, 2.0 * m - 0.03), "z": z}


func _em(z: float, k: int) -> float:
	for i in range(1, linhas.size()):
		if z <= float(linhas[i][0]) or i == linhas.size() - 1:
			var a: Array = linhas[i - 1]
			var b: Array = linhas[i]
			return lerpf(float(a[k]), float(b[k]), clampf((z - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.001), 0.0, 1.0))
	return float(linhas[0][k])


func _montar(em_cima: bool) -> void:
	var z0 := float(linhas[0][0])
	var z1 := float(linhas[-1][0])
	var sobe := 0.016 if em_cima else -0.012        # em cima da capota do carro, ou rente à borda da caçamba
	if estampado:
		sobe = 0.075 if em_cima else 0.0             # trio goiano: caixa alta, pro cone caber pra dentro
	# ---- a tábua (forrada de carpete), com os cantos arredondados
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var canto := 0.06
	var topo: Array = []
	var n := 44
	for i in n + 1:
		# mais linhas perto das pontas, pra curva do canto sair lisa
		var t := 0.5 - 0.5 * cos(PI * float(i) / n)
		var z := lerpf(z0, z1, t)
		var m := _em(z, 1)
		var q := minf(z - z0, z1 - z)
		if q < canto:
			m -= canto - sqrt(maxf(canto * canto - (canto - q) * (canto - q), 0.0))
		topo.append(Vector3(m, _em(z, 2) + sobe, z))
	var grosso := Vector3(0, -0.075 if estampado and em_cima else -0.02, 0)
	for i in n:
		var a: Vector3 = topo[i]
		var b: Vector3 = topo[i + 1]
		var ae := Vector3(-a.x, a.y, a.z)
		var be := Vector3(-b.x, b.y, b.z)
		_quad(st, ae, be, b, a)
		_quad(st, a, b, b + grosso, a + grosso)
		_quad(st, be, ae, ae + grosso, be + grosso)
	for p in [topo[0], topo[-1]]:
		var e := Vector3(-p.x, p.y, p.z)
		if p == topo[0]:
			_quad(st, e, p, p + grosso, e + grosso)
		else:
			_quad(st, p, e, e + grosso, p + grosso)
	st.generate_normals()
	_malha("tabua", st.commit(), _mat(Color(0.045, 0.045, 0.05), 0.0, 0.95))
	# ---- alto-falantes: quantos cabem, redondos (sem esticar)
	var meios: Array = linhas.map(func(l): return float(l[1]))
	meios.sort()
	var larg := 2.0 * float(meios[meios.size() / 2]) - 0.05
	var col := maxi(2, int(round(larg / 0.31)))
	var passo := larg / col
	var lin := maxi(1, int((z1 - z0 - 0.05) / passo))
	if (z1 - z0 - 0.05) / passo - lin > 0.82:         # quase cabe mais uma fileira: aperta um pouquinho
		lin += 1
		passo = (z1 - z0 - 0.05) / lin
	var r := passo * 0.46
	var inclina := atan2(_em(z1, 2) - _em(z0, 2), z1 - z0)
	var bs := Basis(Vector3.RIGHT, -inclina)
	var aro := SurfaceTool.new()
	var cone := SurfaceTool.new()
	var borracha := SurfaceTool.new()
	var miolo := SurfaceTool.new()
	for s in [aro, cone, borracha, miolo]:
		(s as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
	var meio_z := (z0 + z1) / 2.0
	var postos := {}
	for l in lin:
		var z := meio_z + (l - (lin - 1) / 2.0) * passo
		for c in col:
			var x := (c - (col - 1) / 2.0) * larg / col
			var cabe := minf(minf(_em(z - r, 1), _em(z + r, 1)), _em(z, 1)) >= absf(x) + r + 0.004
			postos[Vector2i(c, l)] = cabe
			if not cabe:
				continue
			if estampado:                                  # os subs vêm do trio_goiano.gd
				lugares.append([Vector3(x, _em(z, 2) + sobe, z), r * 1.03, bs])
				continue
			var t := Transform3D(bs.scaled(Vector3.ONE * r), Vector3(x, _em(z, 2) + sobe, z))
			_torno(aro, t, [[1.0, 0.0], [1.0, 0.1], [0.985, 0.135], [0.95, 0.15], [0.9, 0.15], [0.885, 0.13]])
			_torno(borracha, t, [[0.89, 0.12], [0.865, 0.165], [0.82, 0.185], [0.775, 0.165], [0.75, 0.12]])
			_torno(cone, t, [[0.80, 0.0], [0.80, 0.115], [0.6, 0.085], [0.45, 0.05], [0.3, 0.02]])
			_torno(miolo, t, [[0.31, 0.022], [0.285, 0.07], [0.22, 0.105], [0.12, 0.128], [0.0, 0.135]])
	if estampado:
		return
	# corneta pequena (super tweeter) no vão entre quatro
	for l in lin - 1:
		for c in col - 1:
			if not (postos[Vector2i(c, l)] and postos[Vector2i(c + 1, l)] and postos[Vector2i(c, l + 1)] and postos[Vector2i(c + 1, l + 1)]):
				continue
			var z := meio_z + (l + 0.5 - (lin - 1) / 2.0) * passo
			var x := (c + 0.5 - (col - 1) / 2.0) * larg / col
			var t := Transform3D(bs.scaled(Vector3.ONE * r * 0.3), Vector3(x, _em(z, 2) + sobe, z))
			_torno(aro, t, [[1.0, 0.0], [1.0, 0.25], [0.9, 0.34], [0.8, 0.34], [0.6, 0.12], [0.45, 0.05]])
			_torno(miolo, t, [[0.46, 0.04], [0.38, 0.3], [0.2, 0.5], [0.0, 0.56]])
	_malha("aro", _fecha(aro), _mat(Color(0.62, 0.63, 0.66), 0.9, 0.28))
	# (30/12) a borda de borracha fica presa no aro; só o cone e o miolo batem
	_malha("borda", _fecha(borracha), _mat(Color(0.02, 0.02, 0.022), 0.0, 0.5))
	var g := _fecha(cone)
	_fecha(miolo, g)
	var mc := _malha("cone", g, null)
	mc.set_surface_override_material(0, _mat(Color(0.13, 0.135, 0.15), 0.15, 0.42))
	mc.set_surface_override_material(1, _mat(Color(0.5, 0.51, 0.54), 0.85, 0.3))
	mc.set_meta("amp", 0.011)                       # quanto o cone pula no grave (m)


func _fecha(st: SurfaceTool, em: ArrayMesh = null) -> ArrayMesh:
	return st.commit(em)


func _malha(nome: String, m: Mesh, mt: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = m
	if mt:
		mi.material_override = mt
	add_child(mi)
	return mi


static func _mat(cor: Color, metal: float, aspero: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.metallic = metal
	m.roughness = aspero
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for p in [a, b, c, a, c, d]:
		st.set_smooth_group(-1)
		st.add_vertex(p)


## gira o perfil [[raio, altura], ...] em volta do eixo Y (raio 1 = o alto-falante inteiro)
static func _torno(st: SurfaceTool, t: Transform3D, perfil: Array) -> void:
	var nb := t.basis.inverse().transposed()
	for k in perfil.size() - 1:
		var r0 := float(perfil[k][0])
		var y0 := float(perfil[k][1])
		var r1 := float(perfil[k + 1][0])
		var y1 := float(perfil[k + 1][1])
		for i in LADOS:
			var a0 := TAU * i / LADOS
			var a1 := TAU * (i + 1) / LADOS
			var ps := [Vector3(cos(a0) * r0, y0, sin(a0) * r0), Vector3(cos(a1) * r0, y0, sin(a1) * r0), Vector3(cos(a1) * r1, y1, sin(a1) * r1), Vector3(cos(a0) * r1, y1, sin(a0) * r1)]
			var an := [a0, a1, a1, a0]
			var qual := [_nor(perfil, k), _nor(perfil, k), _nor(perfil, k + 1), _nor(perfil, k + 1)]
			for j in [0, 1, 2, 0, 2, 3]:
				var nn: Vector2 = qual[j]
				st.set_normal((nb * Vector3(cos(an[j]) * nn.x, nn.y, sin(an[j]) * nn.x)).normalized())
				st.add_vertex(t * (ps[j] as Vector3))


## normal lisa do perfil no ponto k (média dos dois trechos vizinhos), sempre pra cima/pra fora
static func _nor(perfil: Array, k: int) -> Vector2:
	var s := Vector2.ZERO
	for j in [k - 1, k]:
		if j < 0 or j + 1 >= perfil.size():
			continue
		var d := Vector2(float(perfil[j + 1][0]) - float(perfil[j][0]), float(perfil[j + 1][1]) - float(perfil[j][1])).normalized()
		s += Vector2(d.y, -d.x)          # andando de fora pra dentro, o lado de cima
	return s.normalized() if s.length() > 0.001 else Vector2(0, 1)
