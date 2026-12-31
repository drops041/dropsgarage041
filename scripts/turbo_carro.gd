extends RefCounted
## (31/12, pedido do dono: "tem que ter em todos os carros") TURBINA NO COFRE. Quem tem o Estágio 3 (ou já saiu de fábrica com turbo)
## vê a turbina quando abre o capô: caracol, coletor, filtro cônico, pressurização de alumínio com mangotes e válvula de espirro.
##  - carro com o motor da Drops (MotorGenerico): 'no_motor' monta na frente do bloco e o filtro de caixa sai
##  - carro que já veio com motor no modelo (e a ranger, que tem uma tampa por cima do cofre): 'avulsa' põe no lugar anotado em LUGAR
## O caracol e o filtro são os mesmos da prateleira do 2º andar (modelos/cenario/tunagem/pecas.glb), sem a base de apoio.
## Sem class_name de propósito: use load("res://scripts/turbo_carro.gd").

const PECAS := "res://modelos/cenario/tunagem/pecas.glb"
## [lado (fração da largura do capô), frente (fração do comprimento, 0 = para-brisa), altura a menos do capô (m), tamanho, giro]
const LUGAR := {"golg4": [0.10, 0.52, 0.02, 0.80, 0.0], "golg4p4": [0.10, 0.52, 0.02, 0.80, 0.0],
	"civic98": [0.0, 0.66, 0.02, 1.0, 0.0], "f150": [-0.16, 0.55, 0.02, 1.0, 0.0],
	"ranger": [0.21, 0.40, -0.06, 0.78, 25.0]}

static var _malhas := {}
static var _mats := {}


## malha da peça sem o que é da prateleira (chapa e pé do caracol, cotovelo e base do filtro)
static func malha(nome: String) -> Mesh:
	if _malhas.has(nome):
		return _malhas[nome]
	if not ResourceLoader.exists(PECAS):
		return null
	var cena: Node3D = load(PECAS).instantiate()
	var no := cena.find_child(nome, true, false) as MeshInstance3D
	var out: Mesh = no.mesh if no else null
	if out:
		var nova := ArrayMesh.new()
		for s in out.get_surface_count():
			var a := out.surface_get_arrays(s)
			var mt := out.surface_get_material(s)
			if nome == "filtro" and mt and (mt.resource_name.begins_with("inox") or mt.resource_name.begins_with("plastico")):
				continue                                      # só o cone: o cotovelo e a base são da prateleira
			if mt and mt.resource_name.begins_with("aco_escuro"):
				var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				var fica := PackedInt32Array()
				for t in range(0, ix.size(), 3):
					if minf(vs[ix[t]].y, minf(vs[ix[t + 1]].y, vs[ix[t + 2]].y)) > 0.16:
						fica.append_array([ix[t], ix[t + 1], ix[t + 2]])
				if fica.is_empty():
					continue
				a[Mesh.ARRAY_INDEX] = fica
			nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			nova.surface_set_material(nova.get_surface_count() - 1, mt)
		out = nova
	cena.free()
	_malhas[nome] = out
	return out


static func mat(nome: String) -> StandardMaterial3D:
	if _mats.is_empty():
		for m in [["cano", Color(0.80, 0.81, 0.83), 1.0, 0.16], ["mangote", Color(0.06, 0.20, 0.62), 0.0, 0.42], ["braca", Color(0.70, 0.71, 0.73), 1.0, 0.3],
				["escape", Color(0.36, 0.25, 0.18), 0.85, 0.5], ["valvula", Color(0.75, 0.08, 0.06), 0.7, 0.25]]:
			var n := StandardMaterial3D.new()
			n.albedo_color = m[1]
			n.metallic = m[2]
			n.roughness = m[3]
			_mats[m[0]] = n
	return _mats[nome]


static func _por(pai: Node3D, m: Mesh, t: Transform3D, mt: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.transform = t
	if mt:
		mi.material_override = mt
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 25.0
	pai.add_child(mi)
	return mi


## cano dobrado: um tubo redondo passando pelos pontos, com as curvas arredondadas
static func tubo(pts: Array, raio: float, lados := 14) -> ArrayMesh:
	var c := Curve3D.new()
	c.bake_interval = 0.012
	for i in pts.size():
		var p: Vector3 = pts[i]
		var ant: Vector3 = pts[maxi(i - 1, 0)]
		var prox: Vector3 = pts[mini(i + 1, pts.size() - 1)]
		var tg := (prox - ant) * 0.5
		c.add_point(p, -tg.limit_length(p.distance_to(ant)) * 0.36, tg.limit_length(p.distance_to(prox)) * 0.36)
	var b := c.get_baked_points()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lado := Vector3.UP
	for i in b.size():
		var dir := (b[mini(i + 1, b.size() - 1)] - b[maxi(i - 1, 0)]).normalized()
		lado = (lado - dir * lado.dot(dir))
		lado = lado.normalized() if lado.length() > 0.01 else dir.cross(Vector3(0.3, 0.9, 0.2)).normalized()
		var outro := dir.cross(lado)
		for k in lados + 1:
			var a := TAU * k / lados
			var n := lado * cos(a) + outro * sin(a)
			st.set_normal(n)
			st.add_vertex(b[i] + n * raio)
	for i in b.size() - 1:
		for k in lados:
			var q := i * (lados + 1) + k
			for v in [q, q + lados + 1, q + 1, q + 1, q + lados + 1, q + lados + 2]:
				st.add_index(v)
	return st.commit()


static func _cil(pai: Node3D, raio: float, comp: float, pos: Vector3, eixo: Vector3, mt: Material) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = raio
	cm.bottom_radius = raio
	cm.height = comp
	cm.radial_segments = 16
	cm.rings = 1
	_por(pai, cm, Transform3D(Basis(Quaternion(Vector3.UP, eixo.normalized())), pos), mt)


## mangote de silicone com as duas abraçadeiras
static func _mangote(pai: Node3D, pos: Vector3, eixo: Vector3, raio: float) -> void:
	_cil(pai, raio + 0.005, 0.055, pos, eixo, mat("mangote"))
	for k in [-1.0, 1.0]:
		_cil(pai, raio + 0.0075, 0.008, pos + eixo.normalized() * 0.019 * k, eixo, mat("braca"))


## caracol com o compressor virado pro lado +x, filtro cônico na boca e a válvula. 'y' é o meio do caracol
static func _conjunto(pai: Node3D, pos: Vector3, esc: float, filtro := true) -> void:
	var t := malha("turbina")
	if t == null:
		return
	var b := Basis(Vector3.UP, PI).scaled(Vector3.ONE * esc)
	_por(pai, t, Transform3D(b, pos + Vector3(0, -0.15 * esc, 0)))
	var f := malha("filtro")
	if filtro and f:
		var e := esc * 0.90                       # gola do filtro na boca do compressor, cone pra fora
		_por(pai, f, Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * e), pos + Vector3(0.155 * esc + 0.13 * e, -0.095 * e, 0)))
		_cil(pai, 0.055 * esc, 0.022, pos + Vector3(0.17 * esc, 0, 0), Vector3.RIGHT, mat("braca"))


## no motor da Drops. Tudo no espaço do bloco (MotorGenerico: x = virabrequim, z = pra frente). 'teto' = altura do capô ali,
## 'frente' = até onde dá pra ir sem encostar no radiador (cofre curto: aperta tudo contra o motor)
static func no_motor(mot: Node3D, teto: float, frente: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Turbina"
	mot.add_child(n)
	var esc := 0.86
	var y := minf(0.31, teto - 0.155 * esc)
	var falta := clampf(0.515 - frente, 0.0, 0.10)
	if falta > 0.05:
		esc = 0.76
	var c := Vector3(-0.03, y, 0.345 - falta * 0.75)
	_conjunto(n, c, esc)
	# coletor: quatro canos do cabeçote até a entrada do caracol quente
	for k in 4:
		var bx := -0.135 + k * 0.09
		_por(n, tubo([Vector3(bx, 0.27, 0.11), Vector3(bx, 0.262, 0.17), Vector3(lerpf(bx, c.x - 0.09, 0.6), minf(y - 0.07, 0.22), 0.235), Vector3(c.x - 0.09, y - 0.10, c.z - 0.045)], 0.0155, 10), Transform3D(), mat("escape"))
	# descida do escape
	_por(n, tubo([Vector3(c.x - 0.125 * esc / 0.86, y, c.z), Vector3(c.x - 0.19, y - 0.01, c.z), Vector3(c.x - 0.215, y - 0.10, c.z - 0.01), Vector3(c.x - 0.215, -0.02, c.z - 0.025)], 0.03), Transform3D(), mat("escape"))
	# pressurização: sai da boca do caracol frio, passa por baixo do filtro, sobe do lado do motor e entra na borboleta
	var r := 0.027
	var bo := c + Vector3(0.075, -0.083, 0.12) * esc
	_por(n, tubo([bo, bo + Vector3(0.012, -0.008, 0.04), Vector3(0.125, y - 0.105, 0.485 - falta), Vector3(0.25, y - 0.125, 0.43 - falta), Vector3(0.315, y - 0.115, 0.29 - falta * 0.6), Vector3(0.325, minf(y - 0.05, 0.25), 0.08),
		Vector3(0.315, 0.255, -0.14), Vector3(0.265, 0.24, -0.235), Vector3(0.20, 0.24, -0.24)], r), Transform3D(), mat("cano"))
	_mangote(n, bo + Vector3(0.002, -0.001, 0.012), Vector3(0.1, -0.1, 1.0), r)
	_mangote(n, Vector3(0.323, lerpf(minf(y - 0.05, 0.25), y - 0.115, 0.42), 0.17), Vector3(-0.01, minf(y - 0.05, 0.25) - y + 0.115, -0.21), r)
	_mangote(n, Vector3(0.292, 0.249, -0.19), Vector3(-0.055, -0.012, -0.09), r)
	# válvula de espirro em cima do cano
	var pv := Vector3(0.322, 0.297, -0.02)
	if pv.y + 0.03 < teto:
		_cil(n, 0.013, 0.05, pv - Vector3(0, 0.02, 0), Vector3.UP, mat("cano"))
		_cil(n, 0.024, 0.035, pv + Vector3(0, 0.012, 0), Vector3.UP, mat("valvula"))
		_cil(n, 0.016, 0.03, pv + Vector3(0.025, 0.008, 0), Vector3.RIGHT, mat("cano"))
	return n


## nos carros que já vieram com motor no modelo. pts = pontos do capô no espaço do modelo
static func avulsa(modelo: Node3D, id: String, pts: PackedVector3Array) -> Node3D:
	if not LUGAR.has(id) or pts.size() < 8:
		return null
	var l: Array = LUGAR[id]
	var mn := pts[0]
	var mx := pts[0]
	for p in pts:
		mn = mn.min(p)
		mx = mx.max(p)
	var e: float = l[3]
	var x: float = (mn.x + mx.x) / 2.0 + float(l[0]) * (mx.x - mn.x)
	var z: float = lerpf(mn.z, mx.z, float(l[1]))
	var teto := INF
	for p in pts:
		if absf(p.x - x) < 0.2 * e and absf(p.z - z) < 0.14 * e:
			teto = minf(teto, p.y)
	if teto == INF:
		teto = mn.y
	var n := Node3D.new()
	n.name = "Turbina"
	n.position = Vector3(x, teto - float(l[2]) - 0.15 * e, z)
	n.rotation.y = deg_to_rad(float(l[4]))
	modelo.add_child(n)
	_conjunto(n, Vector3.ZERO, e)
	var r := 0.028 * e
	var bo := Vector3(0.075, -0.083, 0.12) * e
	_por(n, tubo([bo, bo + Vector3(0.012, -0.01, 0.05) * e, Vector3(0.15, -0.14, 0.17) * e, Vector3(0.21, -0.24, 0.10) * e, Vector3(0.22, -0.36, 0.02) * e], r), Transform3D(), mat("cano"))
	_mangote(n, bo + Vector3(0.002, -0.001, 0.014) * e, Vector3(0.1, -0.1, 1.0), r)
	_por(n, tubo([Vector3(-0.11, 0.0, 0.0) * e, Vector3(-0.18, -0.01, 0.0) * e, Vector3(-0.20, -0.08, -0.03) * e, Vector3(-0.20, -0.22, -0.05) * e], 0.032 * e), Transform3D(), mat("escape"))
	return n
