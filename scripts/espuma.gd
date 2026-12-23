class_name Espuma
extends Node3D
## (23/12) LAVAGEM COM WAP: a espuma que gruda no carro. O carro é coberto de pontos (lataria, vidro, para-choque e roda);
## cada ponto guarda quanta espuma tem e quanto já foi enxaguado. A espuma é um "suspiro" por ponto (MultiMesh), então tem
## volume de verdade, tipo chantilly. A água tira a espuma e, onde passou, a sujeira some (grade "lavada" do CarroVisual).

const PASSO := 0.062                 # m entre um ponto e outro
const CASA := 0.13                   # m: tamanho da casa da busca por perto
const PRECISA := 0.35                # espuma que tem que ter tido pra água limpar de verdade

var visual: CarroVisual
var pos := PackedVector3Array()
var nor := PackedVector3Array()
var esp := PackedFloat32Array()      # espuma agora 0..1
var teve := PackedFloat32Array()     # o máximo de espuma que já teve
var limpo := PackedFloat32Array()    # enxaguado 0..1
var _luz := PackedVector3Array()      # direção da lataria alisada com os vizinhos: a luz bate num creme só, sem remendo
var _tam := PackedFloat32Array()
var _giro := PackedFloat32Array()
var _cx := PackedVector3Array()
var _casas := {}
var _mm: MultiMesh
var ensaboados := 0
var enxaguados := 0
var _saindo := false


## malhas do carro inteiro (com vidro, plástico e rodas): é nelas que a espuma gruda
static func malhas(visual: CarroVisual, rodas: Array) -> Array[MeshInstance3D]:
	var r: Array[MeshInstance3D] = []
	var raizes: Array = [visual.corpo]
	raizes.append_array(rodas)
	for z in raizes:
		for n in (z as Node).find_children("*", "MeshInstance3D", true, false):
			var mm := n as MeshInstance3D
			if mm.mesh == null or not mm.is_visible_in_tree() or mm.mesh is QuadMesh or mm.mesh is PlaneMesh:
				continue
			r.append(mm)
	return r


## espalha os pontos: raios de fora pra dentro, dos dois lados, da frente, de trás e de cima. Precisa da colisão montada
func preparar(v: CarroVisual, mascara: int) -> void:
	visual = v
	var cx := v.caixa_lataria()
	var t := v.corpo.global_transform
	var inv := t.affine_inverse()
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = mascara
	var espaco := v.get_world_3d().direct_space_state
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var c := cx.get_center()
	var meia := cx.size / 2.0
	var usado := {}
	var chao := cx.position.y - 0.02
	# [de que lado vem, eixo u, eixo v, meia largura u, meia largura v]
	for f in [[Vector3.RIGHT, Vector3.BACK, Vector3.UP, meia.z, meia.y], [Vector3.LEFT, Vector3.BACK, Vector3.UP, meia.z, meia.y],
			[Vector3.UP, Vector3.BACK, Vector3.RIGHT, meia.z, meia.x], [Vector3.BACK, Vector3.RIGHT, Vector3.UP, meia.x, meia.y],
			[Vector3.FORWARD, Vector3.RIGHT, Vector3.UP, meia.x, meia.y]]:
		var d: Vector3 = f[0]
		var prof: float = absf(meia.dot(d.abs()))
		var nu := int(2.0 * float(f[3]) / PASSO) + 1
		var nv := int(2.0 * float(f[4]) / PASSO) + 1
		for iu in nu:
			for iv in nv:
				var p: Vector3 = c + (f[1] as Vector3) * (-float(f[3]) + (iu + rng.randf()) * PASSO) + (f[2] as Vector3) * (-float(f[4]) + (iv + rng.randf()) * PASSO)
				q.from = t * (p + d * (prof + 0.5))
				q.to = t * (p - d * prof * 0.55)
				var hit := espaco.intersect_ray(q)
				if hit.is_empty():
					continue
				var h: Vector3 = inv * (hit["position"] as Vector3)
				var n: Vector3 = (t.basis.inverse() * (hit["normal"] as Vector3)).normalized()
				if n.dot(d) < 0.0:
					n = -n
				if n.dot(d) < 0.3 or h.y < chao:
					continue
				var k := Vector3i((h / (PASSO * 0.72)).floor())
				if usado.has(k):
					continue
				usado[k] = true
				pos.append(h)
				nor.append(n)
				_tam.append(rng.randf_range(0.088, 0.112) * (1.35 if rng.randf() < 0.07 else 1.0))
				_giro.append(rng.randf() * TAU)
	esp.resize(pos.size())
	teve.resize(pos.size())
	limpo.resize(pos.size())
	for i in pos.size():
		var k2 := Vector3i((pos[i] / CASA).floor())
		if not _casas.has(k2):
			_casas[k2] = PackedInt32Array()
		var l: PackedInt32Array = _casas[k2]
		l.append(i)
		_casas[k2] = l
	_alisar_luz()
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	var e := SphereMesh.new()
	e.radius = 1.0
	e.height = 2.0
	e.radial_segments = 12
	e.rings = 6
	_mm.mesh = e
	_mm.instance_count = pos.size()
	for i in pos.size():
		_mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), pos[i]))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	var mt := ShaderMaterial.new()
	mt.shader = load("res://scripts/espuma.gdshader")
	mi.material_override = mt
	mi.custom_aabb = cx.grow(0.3)
	add_child(mi)


func _alisar_luz() -> void:
	var soma := {}
	for k in _casas:
		var s := Vector3.ZERO
		for i in (_casas[k] as PackedInt32Array):
			s += nor[i]
		soma[k] = s
	_luz.resize(pos.size())
	for i in pos.size():
		var c := pos[i] / CASA - Vector3.ONE * 0.5
		var b := Vector3i(c.floor())
		var s2 := nor[i] * 0.6
		for x in range(-1, 3):
			for y in range(-1, 3):
				for z in range(-1, 3):
					var k := b + Vector3i(x, y, z)
					if soma.has(k):
						s2 += (soma[k] as Vector3) * maxf(0.0, 1.0 - (Vector3(k) - c).length() / 2.0)
		_luz[i] = s2.normalized() if s2.length() > 0.01 else nor[i]


func _desenhar(i: int) -> void:
	var a := esp[i]
	if a < 0.02:
		_mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), pos[i]))
		return
	var n := nor[i]
	var x := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized().rotated(n, _giro[i])
	var s := _tam[i] * (0.45 + 0.55 * a)
	var alt := s * (0.2 + 0.26 * a)                  # achatado: vira camada, não bolinha
	var cai := Vector3(0, -0.10, 0) * (1.0 - a) if limpo[i] > 0.0 else Vector3.ZERO    # enxaguando: escorre enquanto some
	# em pé (lateral), o suspiro pende um tiquinho pra baixo, com o peso
	var y := (n + Vector3(0, -0.22, 0) * (1.0 - absf(n.y))).normalized()
	x = (x - y * x.dot(y)).normalized()
	var z := x.cross(y)
	_mm.set_instance_transform(i, Transform3D(Basis(x * s, y * alt, z * s), pos[i] + n * alt * 0.25 + cai))
	var lz := _luz[i]                                 # guardada no eixo do próprio suspiro (o shader desfaz)
	_mm.set_instance_custom_data(i, Color(lz.dot(x), lz.dot(y) * s / alt, lz.dot(z), 0.0))


func _perto(p: Vector3, r: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	var a := Vector3i(((p - Vector3.ONE * r) / CASA).floor())
	var b := Vector3i(((p + Vector3.ONE * r) / CASA).floor())
	for x in range(a.x, b.x + 1):
		for y in range(a.y, b.y + 1):
			for z in range(a.z, b.z + 1):
				var l = _casas.get(Vector3i(x, y, z))
				if l != null:
					out.append_array(l)
	return out


## espuma num ponto (espaço do corpo do carro)
func jogar(p: Vector3, r: float, qtd: float) -> void:
	for i in _perto(p, r):
		var d2 := pos[i].distance_squared_to(p) / (r * r)
		if d2 >= 1.0 or esp[i] >= 1.0:
			continue
		por(i, minf(1.0, esp[i] + qtd * (1.0 - d2)))


func por(i: int, a: float) -> void:
	esp[i] = a
	if teve[i] < PRECISA and a >= PRECISA:
		ensaboados += 1
	teve[i] = maxf(teve[i], a)
	_desenhar(i)


## água: primeiro leva a espuma embora, depois a sujeira. Devolve quanta espuma saiu (pra soltar os flocos)
func enxaguar(p: Vector3, r: float, qtd: float, grade: CamadaTinta) -> float:
	var saiu := 0.0
	for i in _perto(p, r):
		var d2 := pos[i].distance_squared_to(p) / (r * r)
		if d2 >= 1.0:
			continue
		var f := qtd * (1.0 - d2)
		if esp[i] > 0.0:
			var antes := esp[i]
			esp[i] = maxf(0.0, esp[i] - f * 1.6)
			saiu += antes - esp[i]
			limpo[i] = maxf(limpo[i], 0.05)
			_desenhar(i)
		if esp[i] < 0.3 and limpo[i] < 1.0:
			var teto := 1.0 if teve[i] >= PRECISA else 0.4        # sem espuma antes, a água sozinha limpa mal
			if limpo[i] < teto:
				var novo := minf(teto, limpo[i] + f)
				if limpo[i] < 0.9 and novo >= 0.9:
					enxaguados += 1
					if grade:
						grade.pintar(pos[i], Color.WHITE, 2.2, 0.085)
				elif grade and teto < 1.0 and int(novo * 5.0) != int(limpo[i] * 5.0):
					grade.pintar(pos[i], Color.WHITE, 0.09, 0.085)
				limpo[i] = novo
	return saiu


func pct_espuma() -> float:
	return float(ensaboados) / maxf(1.0, pos.size())


func pct_agua() -> float:
	return float(enxaguados) / maxf(1.0, pos.size())


func tem_espuma() -> bool:
	for a in esp:
		if a > 0.05:
			return true
	return false


## some sozinha (entrou no carro, trocou de carro ou terminou)
func sumir(tempo := 1.2) -> void:
	if _saindo:
		return
	_saindo = true
	var tw := create_tween()
	tw.tween_method(func(k: float):
		for i in esp.size():
			if esp[i] > 0.0:
				var a := esp[i]
				esp[i] = a * k
				_desenhar(i)
				esp[i] = a, 1.0, 0.0, tempo)
	tw.tween_callback(queue_free)
