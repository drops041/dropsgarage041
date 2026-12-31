extends RefCounted
## (30/12, pedido do dono) TRIO GOIANO, montado como nos carros de verdade de lá:
##   picape: caçamba cheia de sub virado pra cima, painel de 6x9 e super tweeter no vão da tampa, arte da Drops dentro da tampa;
##   carro com porta-malas: caixa com os subs pra cima e os 6x9 virados pra trás;
##   portas da frente: painel de 6x9 no lugar do forro (medido por ferramentas/medir_porta_som.py em portas_som.json).
## Estampa: ferramentas/estampa_som.py. Só o sub se mexe, no grave da música; o LED brilha junto (CarroVisual.bater).
## Painel: x = direita de quem olha, y = pra fora (de onde sai o som), z = pra baixo; origem no meio dele.
const OVAL := Vector2(0.116, 0.081)  # metade do 6x9 deitado
const SUB := 0.155                   # raio do 12"
const TWEETER := 0.036
const ESTAMPA := Vector2(1.30, 0.65) # metros que a estampa cobre antes de repetir
const COR_LED := "#ff3a18"
static var _guarda := {}
static var _uni := {}
static var _mats := {}
static var _portas: Dictionary = {}
static var tabua := "fogo"           # cor das tábuas do carro que está sendo montado (Dados.SOM_TABUAS)


# ---------------------------------------------------------------- malhas
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, uv: Array = []) -> void:
	var o := [0, 2, 1] if (b - a).cross(c - a).dot(n) > 0.0 else [0, 1, 2]
	var p := [a, b, c]
	for i: int in o:
		st.set_normal(n)
		if not uv.is_empty():
			st.set_uv(uv[i])
		st.add_vertex(p[i])


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	_tri(st, a, b, c, n)
	_tri(st, a, c, d, n)


static func _bloco(st: SurfaceTool, c: Vector3, t: Vector3) -> void:
	var h := t * 0.5
	for e in 3:
		var u := (e + 1) % 3
		var v := (e + 2) % 3
		for s: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[e] = s
			var q := []
			for k: Array in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var p := c
				p[e] += s * h[e]
				p[u] += k[0] * h[u]
				p[v] += k[1] * h[v]
				q.append(p)
			_quad(st, q[0], q[1], q[2], q[3], n)


static func _uv(p: Vector3) -> Vector2:
	return Vector2(p.x / ESTAMPA.x + 0.5, p.z / ESTAMPA.y + 0.5)


## pedaço da frente com o furo do falante: o cone fica pra dentro de verdade
static func _furo(st: SurfaceTool, x: float, z: float, mx: float, mz: float, r: Vector2) -> void:
	var angs := []
	for i in 28:
		angs.append(TAU * i / 28.0)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			angs.append(fposmod(atan2(sz * mz / r.y, sx * mx / r.x), TAU))
	angs.sort()
	var pts := []
	for a: float in angs:
		var d := Vector2(cos(a) * r.x, sin(a) * r.y)
		var k := minf(mx / maxf(absf(d.x), 1e-5), mz / maxf(absf(d.y), 1e-5))
		pts.append([Vector3(x + d.x, 0, z + d.y), Vector3(x + d.x * k, 0, z + d.y * k)])
	for i in pts.size():
		var p: Array = pts[i]
		var q: Array = pts[(i + 1) % pts.size()]
		for t: Array in [[p[0], p[1], q[1]], [p[0], q[1], q[0]]]:
			_tri(st, t[0], t[1], t[2], Vector3.UP, [_uv(t[0]), _uv(t[1]), _uv(t[2])])


static func _liso(st: SurfaceTool, x0: float, z0: float, x1: float, z1: float) -> void:
	var a := Vector3(x0, 0, z0)
	var b := Vector3(x1, 0, z0)
	var c := Vector3(x1, 0, z1)
	var d := Vector3(x0, 0, z1)
	_tri(st, a, b, c, Vector3.UP, [_uv(a), _uv(b), _uv(c)])
	_tri(st, a, c, d, Vector3.UP, [_uv(a), _uv(c), _uv(d)])


static func _st() -> SurfaceTool:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	return s


## gira o perfil [[raio, altura, quanto anda], ...] em volta de Y, com o desenho caindo de cima (UV) e a cor dizendo quanto anda
static func _torno(st: SurfaceTool, r: Vector2, perfil: Array, lados: int) -> void:
	var alt := minf(r.x, r.y)
	for k in perfil.size() - 1:
		for i in lados:
			var cantos := []
			for q: Array in [[k, i], [k, i + 1], [k + 1, i + 1], [k + 1, i]]:
				var pf: Array = perfil[q[0]]
				var a := TAU * float(q[1]) / lados
				var d := Vector2(cos(a), sin(a))
				var nn := TampaoSom._nor(perfil, q[0])
				cantos.append([Vector3(d.x * pf[0] * r.x, float(pf[1]) * alt, d.y * pf[0] * r.y), Vector3(d.x * nn.x, nn.y, d.y * nn.x).normalized(),
					d * float(pf[0]) * 0.5 + Vector2(0.5, 0.5), float(pf[2])])
			for j: int in [0, 1, 2, 0, 2, 3]:
				var c: Array = cantos[j]
				st.set_normal(c[1])
				st.set_uv(c[2])
				st.set_color(Color(c[3], 0, 0))
				st.add_vertex(c[0])


## um falante de cada tipo é torneado uma vez só; os painéis copiam. [desenhado (sub e 6x9), de cor lisa (bala e tweeter)]
static func _falante(tipo: String) -> Array:
	if _uni.has(tipo):
		return _uni[tipo]
	var arte := _st()
	var liso := _st()
	var tw := func(r: float, perfil: Array, cor: Color):
		liso.set_color(cor)
		TampaoSom._torno(liso, Transform3D(Basis().scaled(Vector3.ONE * r), Vector3.ZERO), perfil)
	var verm := Color(0.62, 0.030, 0.012)
	match tipo:
		"oval":
			_torno(arte, OVAL, [[1.0, 0.0, 0], [1.0, 0.08, 0], [0.98, 0.10, 0], [0.90, 0.10, 0], [0.885, 0.07, 0], [0.86, 0.12, 0], [0.835, 0.07, 0],
				[0.81, 0.11, 0], [0.77, 0.04, 0], [0.60, -0.16, 0], [0.42, -0.34, 0], [0.24, -0.48, 0], [0.10, -0.52, 0]], 36)
			tw.call(OVAL.y, [[0.26, -0.48], [0.25, -0.12], [0.21, 0.02], [0.12, 0.12], [0.0, 0.17]], verm)       # a bala
		"sub":
			_torno(arte, Vector2(SUB, SUB), [[1.0, 0.0, 0], [1.0, 0.07, 0], [0.985, 0.088, 0], [0.925, 0.088, 0], [0.915, 0.055, 0],      # aro
				[0.895, 0.105, 0.06], [0.86, 0.150, 0.2], [0.81, 0.170, 0.45], [0.765, 0.150, 0.75], [0.725, 0.100, 0.94], [0.70, 0.035, 1.0],     # borracha
				[0.60, -0.070, 1], [0.52, -0.150, 1], [0.450, -0.215, 1], [0.435, -0.215, 1],                                          # cone
				[0.40, -0.165, 1], [0.32, -0.095, 1], [0.22, -0.050, 1], [0.11, -0.025, 1], [0.0, -0.018, 1]], 48)                      # miolo grande
		"tw":
			tw.call(TWEETER, [[1.0, 0.0], [1.0, 0.30], [0.90, 0.40], [0.78, 0.40], [0.56, 0.10], [0.46, 0.04]], Color(0.66, 0.67, 0.70))
			tw.call(TWEETER, [[0.44, 0.02], [0.36, 0.36], [0.18, 0.60], [0.0, 0.68]], verm)
	if tipo != "tw":
		arte.generate_tangents()
	_uni[tipo] = [arte.commit() if tipo != "tw" else null, liso.commit() if tipo != "sub" else null]
	return _uni[tipo]


## painel de falantes: onde cada um vai. Devolve {linhas de células}; "tampa" = tweeters no meio, "porta" = tweeters em cima
static func _plano(w: float, h: float, tipo: String) -> Array:
	var cel := []               # [tipo do falante, x, z, meia largura da célula, meia altura]
	if tipo == "sub":
		var nx := maxi(1, int(round(w / 0.34)))
		var nz := maxi(1, int(round(h / 0.34)))
		for i in nx:
			for k in nz:
				cel.append(["sub", (i + 0.5 - nx / 2.0) * w / nx, (k + 0.5 - nz / 2.0) * h / nz, w / nx / 2.0, h / nz / 2.0])
		return cel
	var topo := 0.0
	var meio := 0.0
	if tipo == "porta" and h > 0.33:
		topo = 0.088
	else:
		meio = 0.135
	var nl := maxi(1, int(round((h - topo) / 0.145)))
	var hl := (h - topo) / nl
	if topo > 0.0:
		var nt := maxi(3, int(w / 0.15))
		for i in nt:
			cel.append(["tw", (i + 0.5 - nt / 2.0) * w / nt, -h / 2.0 + topo / 2.0, w / nt / 2.0, topo / 2.0])
	for k in nl:
		var z := -h / 2.0 + topo + (k + 0.5) * hl
		if meio > 0.0:
			cel.append(["tw", 0.0, z, meio / 2.0, hl / 2.0])
			var nm := maxi(1, int(round((w - meio) / 2.0 / 0.222)))
			var lm := (w - meio) / 2.0 / nm
			for i in nm:
				for s: float in [-1.0, 1.0]:
					cel.append(["oval", s * (meio / 2.0 + (i + 0.5) * lm), z, lm / 2.0, hl / 2.0])
		else:
			var no := maxi(1, int(round(w / 0.222)))
			for i in no:
				cel.append(["oval", (i + 0.5 - no / 2.0) * w / no, z, w / no / 2.0, hl / 2.0])
	return cel


static func _malhas(w: float, h: float, tipo: String, prof: float) -> Dictionary:
	var ch := "%s_%.2f_%.2f_%.2f" % [tipo, w, h, prof]
	if _guarda.has(ch):
		return _guarda[ch]
	var frente := _st()
	var fixo := _st()
	var grave := _st()
	var medio := _st()
	var led := _st()
	var tem := {"sub": false, "oval": false}
	for c: Array in _plano(w, h, tipo):
		var f: Array = _falante(c[0])
		var r: Vector2 = {"oval": OVAL, "sub": Vector2(SUB, SUB), "tw": Vector2(TWEETER, TWEETER)}[c[0]]
		var k: float = minf(1.0, minf(float(c[3]) * 0.965 / r.x, float(c[4]) * 0.965 / r.y))
		var t := Transform3D(Basis().scaled(Vector3.ONE * k), Vector3(c[1], 0, c[2]))
		if c[0] == "tw":
			_liso(frente, c[1] - c[3], c[2] - c[4], c[1] + c[3], c[2] + c[4])
		else:
			_furo(frente, c[1], c[2], c[3], c[4], r * k * 0.92)
			(grave if c[0] == "sub" else medio).append_from(f[0], 0, t)
			tem[c[0]] = true
		if f[1]:
			fixo.append_from(f[1], 0, t)
	# lateral da caixa e filete de LED em volta
	for s: float in [-1.0, 1.0]:
		var x := s * w / 2.0
		var z := s * h / 2.0
		fixo.set_color(Color(0.018, 0.018, 0.02))
		_quad(fixo, Vector3(x, 0, -h / 2.0), Vector3(x, 0, h / 2.0), Vector3(x, -prof, h / 2.0), Vector3(x, -prof, -h / 2.0), Vector3(s, 0, 0))
		_quad(fixo, Vector3(-w / 2.0, 0, z), Vector3(w / 2.0, 0, z), Vector3(w / 2.0, -prof, z), Vector3(-w / 2.0, -prof, z), Vector3(0, 0, s))
		_bloco(led, Vector3(x - s * 0.004, 0.003, 0), Vector3(0.008, 0.008, h))
		_bloco(led, Vector3(0, 0.003, z - s * 0.004), Vector3(w, 0.008, 0.008))
	var g := {"frente": frente.commit(), "fixo": fixo.commit(), "led": led.commit(),
		"grave": grave.commit() if tem["sub"] else null, "medio": medio.commit() if tem["oval"] else null}
	_guarda[ch] = g
	return g


# ---------------------------------------------------------------- materiais
## imagem da tábua ("estampa") ou da arte da tampa ("tampa") na cor pedida
static func imagem(q: String, cor: String) -> String:
	var a := "res://imagens/som/%s_%s.webp" % [q, cor]
	return a if ResourceLoader.exists(a) else "res://imagens/som/%s_fogo.webp" % q


static func _material(q: String) -> StandardMaterial3D:
	var arte := q in ["estampa", "tampa"]
	var arq := q
	if arte:
		q += "_" + tabua
	if _mats.has(q):
		return _mats[q]
	var m := StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if arte:
		m.albedo_texture = load(imagem(arq, tabua))
		m.roughness = 0.32
		m.metallic_specular = 0.45
		if arq == "tampa":                     # deitada pra cima com a tampa aberta: menos brilho, senão a luz lava a logo
			m.albedo_color = Color(0.72, 0.72, 0.72)
			m.roughness = 0.6
			m.metallic_specular = 0.2
	else:
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.50
	_mats[q] = m
	return m


## desenho do sub ou do 6x9. O do sub é um por painel: "anda" muda a cada batida
static func _arte(tipo: String, rumo := Vector3.UP) -> ShaderMaterial:
	if tipo == "oval" and _mats.has(tipo):
		return _mats[tipo]
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/shaders/alto_falante.gdshader")
	for k: Array in [["cor", "cor"], ["orm", "orm"], ["relevo", "n"]]:
		m.set_shader_parameter(k[0], load("res://imagens/som/%s_%s.webp" % [tipo, k[1]]))
	m.set_shader_parameter("rumo", rumo)
	if tipo == "oval":
		_mats[tipo] = m
	return m


static func led(cor: Color) -> StandardMaterial3D:
	var l := StandardMaterial3D.new()
	l.albedo_color = cor * 0.25
	l.emission_enabled = true
	l.emission = cor
	l.emission_energy_multiplier = 0.7
	return l


## MultiMesh de um só, como o vão e a sombra: tinta, espuma e medida do carro não enxergam
static func _por(pai: Node3D, malha: Mesh, mat: Material, t := Transform3D.IDENTITY) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malha
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D.IDENTITY)
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	n.visibility_range_end = 45.0
	n.transform = t
	pai.add_child(n)
	return n


## painel pronto. subs recebe o material dos subs, que o CarroVisual.bater mexe
static func painel(w: float, h: float, tipo: String, prof: float, l: Material, subs: Array) -> Node3D:
	var g := _malhas(w, h, tipo, prof)
	var no := Node3D.new()
	_por(no, g["frente"], _material("estampa"))
	_por(no, g["fixo"], _material("preto"))
	_por(no, g["led"], l)
	if g["grave"]:
		var a := _arte("sub")
		subs.append(a)
		_por(no, g["grave"], a)
	if g["medio"]:
		_por(no, g["medio"], _arte("oval"))        # 6x9 parado: só o sub bate (pedido do dono)
	return no


## põe o painel no lugar: centro, pra onde olha (n) e o lado de baixo
static func _base(n: Vector3, baixo: Vector3) -> Basis:
	n = n.normalized()
	var z := (baixo - n * baixo.dot(n)).normalized()
	return Basis(n.cross(z), n, z)


## os subs da caçamba, virados pra cima, nos lugares que o TampaoSom achou no formato de cada picape
static func _cacamba(tp: TampaoSom, subs: Array) -> void:
	var st := _st()
	var furos := PackedVector4Array()
	var n := Vector3.UP
	for l: Array in tp.lugares:
		var p: Vector3 = l[0]
		var r: float = l[1]
		n = (l[2] as Basis) * Vector3.UP
		st.append_from(_falante("sub")[0], 0, Transform3D(_base(n, Vector3(0, 0, -1)).scaled_local(Vector3.ONE * r / SUB), p))
		furos.append(Vector4(p.x, p.z, r * 0.93, 0))
	if furos.is_empty():
		return
	var a := _arte("sub", n)
	subs.append(a)
	_por(tp, st.commit(), a)
	var tb := tp.get_node_or_null("tabua") as MeshInstance3D
	if tb:
		var quantos := furos.size()
		furos.resize(40)
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shaders/estampa_furada.gdshader")
		m.set_shader_parameter("estampa", load(imagem("estampa", tabua)))
		m.set_shader_parameter("cobre", ESTAMPA)
		m.set_shader_parameter("furos", furos)
		m.set_shader_parameter("quantos", mini(quantos, 40))
		tb.material_override = m


# ---------------------------------------------------------------- no carro
## monta tudo em cv.som_no e nas portas. Devolve {"subs": [materiais], "led": material, "soltos": [nós fora do som_no]}
static func montar(cv: Node3D, d: Dictionary, cor: Color) -> Dictionary:
	var l := led(cor)
	tabua = str(cv.c.get("som_tabua", "fogo"))
	var subs := []
	var soltos := []
	var W := float(d["W"])
	var no: Node3D = cv.som_no
	var bed = d.get("bed")
	var tras: Node3D = cv.pecas.get("PTR")
	if bed != null and d.has("tampao_forma"):
		var tp := TampaoSom.criar(d, true)
		no.add_child(tp)
		_cacamba(tp, subs)
		if tras:                                     # vão da tampa: painel de 6x9 logo atrás dela
			var bb: AABB = cv.caixa_peca("PTR")
			var pv: Vector3 = tras.position
			var w := minf(bb.size.x - 0.05, 1.5)
			var y0 := pv.y + bb.position.y + 0.025
			var y1 := minf(pv.y + bb.end.y, float(bed["y"]) + 0.40) - 0.035
			var z := pv.z + bb.end.z + 0.045
			var p := painel(w, y1 - y0, "tampa", 0.20, l, subs)
			p.transform = Transform3D(_base(Vector3(0, 0, -1), Vector3.DOWN), Vector3(0, (y0 + y1) / 2.0, z))
			no.add_child(p)
			# a arte da Drops do lado de dentro da tampa
			var q := QuadMesh.new()
			q.size = Vector2(w - 0.02, bb.size.y - 0.06)
			var a := _por(tras, q, _material("tampa"), Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, 1)),      # de pé pra quem olha com a tampa aberta
				Vector3(0, bb.position.y + bb.size.y / 2.0, bb.end.z + 0.004)))
			soltos.append(a)
	else:
		var s: Dictionary = d.get("som", {"y": 0.85, "z": float(d["axR"]) - 0.3})
		var larg := minf(W - 0.66, 1.02)
		var alt := 0.34
		var fun := 0.36
		var c := Vector3(0, float(s["y"]) - (0.20 if tras else 0.08), float(s["z"]))      # sem tampa que abre: mais alto, aparece no vidro de trás
		var fr := painel(larg, alt, "tampa", 0.02, l, subs)
		fr.transform = Transform3D(_base(Vector3(0, 0, -1), Vector3.DOWN), c + Vector3(0, 0, -fun / 2.0 - 0.012))
		no.add_child(fr)
		var ci := painel(larg, fun, "sub", alt, l, subs)
		ci.transform = Transform3D(_base(Vector3.UP, Vector3(0, 0, -1)), c + Vector3(0, alt / 2.0, 0))
		no.add_child(ci)
	# ---- portas da frente
	if _portas.is_empty():
		_portas = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/portas_som.json"))
	var pp: Dictionary = _portas.get(str(d["id"]), {})
	for k: String in pp:
		var pv: Node3D = cv.pecas.get(k)
		if pv == null:
			continue
		var m: Array = pp[k]
		var pn := painel(absf(float(m[1]) - float(m[0])), float(m[3]) - float(m[2]), "porta", absf(float(m[5]) - float(m[4])) - 0.02, l, subs)
		var fecha := Transform3D(Basis(), pv.position)      # a medida é com a porta fechada
		pn.transform = fecha.affine_inverse() * Transform3D(_base(Vector3(-signf(float(m[5])), 0, 0), Vector3.DOWN),
			Vector3(float(m[4]), (float(m[2]) + float(m[3])) / 2.0, (float(m[0]) + float(m[1])) / 2.0))
		pv.add_child(pn)
		soltos.append(pn)
	return {"subs": subs, "led": l, "soltos": soltos}
