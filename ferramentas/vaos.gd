extends SceneTree
## (30i) VAOS DE PORTA, CAPO E TAMPA: acha as emendas da lataria no modelo e grava um filete escuro por cima, sem mexer no .glb.
## Uso: godot --headless --path . -s ferramentas/vaos.gd -- saveirog5 uno      Sai em modelos/carros/vaos/<id>.res
## (o mesmo tipo de arquivo da sombra: uma malha por peca que abre; o nome diz quais: "PFL", "PCA+PFL"... "corpo" = fica sempre)
## Emenda = beirada solta de uma peca com a beirada de outra peca colada nela (ate PERTO) e correndo no mesmo rumo.
## Beirada de vidro, para-lama e saia nao tem vizinha pintada: fica de fora.
const PERTO := 0.012        # distancia maxima entre as duas beiradas (m)
const LARGURA := 0.0036     # largura do filete (m)
const PASSO := 0.008
## emendas do modelo que nao sao vao de verdade (caixa em metros, vale pros dois lados do carro): nao ganham filete
const FORA := {
	"saveirog5": [AABB(Vector3(0.4, 0.8, 0.72), Vector3(0.6, 0.6, 0.285)), AABB(Vector3(0.4, 1.0, -0.6), Vector3(0.6, 0.4, 0.315)),
		AABB(Vector3(0.0, 0.0, 1.72), Vector3(1.2, 1.2, 1.0))],
}

## onde o vao e um sulco feito na propria chapa (o capo da Saveiro G5 nao e peca separada): aqui quina com quina tambem vale
const SULCO := {
	"saveirog5": [AABB(Vector3(0.58, 0.66, 1.0), Vector3(0.32, 0.3, 0.72))],
}

## peca de beirada redonda que fica por cima da lateral (tampa do uno): o filete vai onde a chapa dela vira pra dentro
const VIRADA := {"uno": ["PTR"]}
const PERTO_VIRADA := 0.03


func _init() -> void:
	for id in OS.get_cmdline_user_args():
		_carro(id)
	quit()


func _ate(n: Node, raiz: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	while n and n != raiz:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


func _carro(id: String) -> void:
	var raiz: Node3D = load("res://modelos/carros/%s.glb" % id).instantiate()
	var pts := []            # [ponto, direcao, normal, peca]
	var cel := {}
	var peca := 0
	var viradas := []        # [p0, p1, normal de um lado, normal do outro, peca]
	for n in raiz.find_children("*", "MeshInstance3D", true, false):
		var mm := n as MeshInstance3D
		if mm.mesh == null or "forro" in str(mm.name):
			continue
		var x := _ate(mm, raiz)
		var ns := x.basis.inverse().transposed()
		for s in mm.mesh.get_surface_count():
			var mt := mm.mesh.surface_get_material(s)
			if mt == null or not mt.resource_name.begins_with("PAINT"):
				continue
			var a := mm.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var nr: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var solda := {}
			var de := PackedInt32Array()
			var pos := PackedVector3Array()
			de.resize(vs.size())
			for v in vs.size():
				var w := x * vs[v]
				var k := Vector3i((w * 2500.0).round())      # 0,4 mm
				if not solda.has(k):
					solda[k] = pos.size()
					pos.append(w)
				de[v] = solda[k]
			var pai := PackedInt32Array(range(pos.size()))
			var ar := {}
			for t in range(0, ix.size() - 2, 3):
				var q := [de[ix[t]], de[ix[t + 1]], de[ix[t + 2]]]
				if q[0] == q[1] or q[1] == q[2] or q[0] == q[2]:
					continue
				var nm: Vector3 = (ns * (nr[ix[t]] + nr[ix[t + 1]] + nr[ix[t + 2]])).normalized()
				var nf := (pos[q[1]] - pos[q[0]]).cross(pos[q[2]] - pos[q[0]]).normalized()
				if nf.dot(nm) < 0.0:
					nf = -nf
				for e in 3:
					var i: int = q[e]
					var j: int = q[(e + 1) % 3]
					var k := Vector2i(mini(i, j), maxi(i, j))
					if ar.has(k):
						ar[k][0] += 1
						ar[k].append(nm)
						if nf.dot(ar[k][2]) < 0.5:       # chapa dobrada: a beirada da porta e uma quina, nao uma borda solta
							ar[k][1] = true
					else:
						ar[k] = [1, false, nf, nm]
					var ri := _raiz(pai, i)
					var rj := _raiz(pai, j)
					if ri != rj:
						pai[ri] = rj
			var dona := str(mm.name).get_slice("__", 0) if "__" in str(mm.name) else ""
			if dona in VIRADA.get(id, []):
				for k: Vector2i in ar:
					if ar[k][0] == 2:
						viradas.append([pos[k.x], pos[k.y], ar[k][3], ar[k][4], dona])
			var soltas := 0
			for k: Vector2i in ar:
				var quina: bool = ar[k][0] == 2 and ar[k][1]
				if ar[k][0] != 1 and not quina:
					continue
				soltas += 1
				var p0 := pos[k.x]
				var p1 := pos[k.y]
				var c := p0.distance_to(p1)
				var m := maxi(1, ceili(c / PASSO))
				for g in m:
					var p := p0.lerp(p1, (g + 0.5) / m)
					var ce := Vector3i((p / PERTO).floor())
					if not cel.has(ce):
						cel[ce] = PackedInt32Array()
					for y in range(3, ar[k].size()):
						cel[ce].append(pts.size())
						pts.append([p, (p1 - p0) / maxf(c, 1e-6), ar[k][y], peca * 100000 + _raiz(pai, k.x), c / m, quina, str(mm.name).get_slice("__", 0) if "__" in str(mm.name) else ""])
			print("vaos ", id, " ", mm.name, ":", s, " pontos ", pos.size(), " beiradas soltas ", soltas, " caixa ", x * mm.get_aabb())
			peca += 1
	var sts := {}
	var tot := 0
	for e in pts:
		var p: Vector3 = e[0]
		if FORA.get(id, []).any(func(b: AABB): return b.has_point(Vector3(absf(p.x), p.y, p.z))):
			continue
		var ce := Vector3i((p / PERTO).floor())
		var sulco: bool = SULCO.get(id, []).any(func(b: AABB): return b.has_point(Vector3(absf(p.x), p.y, p.z)))
		var mel := -1
		var md := PERTO
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				for dz in range(-1, 2):
					for o: int in cel.get(ce + Vector3i(dx, dy, dz), PackedInt32Array()):
						var f: Array = pts[o]
						if absf((f[1] as Vector3).dot(e[1])) < 0.75 or (f[2] as Vector3).dot(e[2]) < 0.6:
							continue
						if (e[5] or f[5]) and f[6] == e[6] and not sulco:      # quina so vale entre peca que abre e o resto do carro
							continue
						var dd := p.distance_to(f[0])
						var ao_longo := absf((f[0] - p).dot(e[1]))
						if f[3] == e[3] and ((f[0] - p) - (e[1] as Vector3) * (f[0] - p).dot(e[1])).length() < 0.0006:
							continue                             # a continuacao da mesma beirada
						if ao_longo < PASSO and dd < md:
							md = dd
							mel = o
		if mel < 0:
			continue
		var v: Array = pts[mel]
		var nm: Vector3 = ((e[2] as Vector3) + (v[2] as Vector3)).normalized()
		var dr: Vector3 = e[1]
		var meio: Vector3 = p + ((v[0] as Vector3) - p - dr * ((v[0] as Vector3) - p).dot(dr)) * 0.5 + nm * 0.0004
		var la := dr.cross(nm).normalized() * LARGURA * 0.5
		var co: Vector3 = dr * float(e[4]) * 0.55
		var ids := []
		for o: String in [e[6], v[6]]:
			if o != "" and not o in ids:
				ids.append(o)
		ids.sort()
		var chave := "+".join(ids) if not ids.is_empty() else "corpo"
		if not sts.has(chave):
			sts[chave] = SurfaceTool.new()
			sts[chave].begin(Mesh.PRIMITIVE_TRIANGLES)
		var st: SurfaceTool = sts[chave]
		for w: Vector3 in [meio - co - la, meio + co - la, meio + co + la, meio - co - la, meio + co + la, meio - co + la]:
			st.set_normal(nm)
			st.add_vertex(w)
		tot += 1
	if not viradas.is_empty():
		var solta := {}
		for e in pts:
			if e[6] == "" and not e[5]:
				var ce := Vector3i(((e[0] as Vector3) / PERTO_VIRADA).floor())
				if not solta.has(ce):
					solta[ce] = []
				solta[ce].append(e)
		for a in viradas:
			var c: float = (a[0] as Vector3).distance_to(a[1])
			if c < 0.0008:
				continue
			var dr: Vector3 = (a[1] - a[0]) / c
			var m := maxi(1, ceili(c / PASSO))
			for g in m:
				var p: Vector3 = (a[0] as Vector3).lerp(a[1], (g + 0.5) / m)
				var ce := Vector3i((p / PERTO_VIRADA).floor())
				var md := PERTO_VIRADA
				var nb := Vector3.ZERO
				for dx in range(-1, 2):
					for dy in range(-1, 2):
						for dz in range(-1, 2):
							for f in solta.get(ce + Vector3i(dx, dy, dz), []):
								if absf((f[1] as Vector3).dot(dr)) > 0.75 and p.distance_to(f[0]) < md:
									md = p.distance_to(f[0])
									nb = f[2]
				if nb == Vector3.ZERO or ((a[2] as Vector3).dot(nb) >= 0.75) == ((a[3] as Vector3).dot(nb) >= 0.75):
					continue
				if not sts.has(a[4]):
					sts[a[4]] = SurfaceTool.new()
					sts[a[4]].begin(Mesh.PRIMITIVE_TRIANGLES)
				var la := dr.cross(nb).normalized() * LARGURA * 0.5
				var co := dr * (c / m) * 0.55
				var meio := p + nb * 0.0006
				for w: Vector3 in [meio - co - la, meio + co - la, meio + co + la, meio - co - la, meio + co + la, meio - co + la]:
					sts[a[4]].set_normal(nb)
					sts[a[4]].add_vertex(w)
				tot += 1
	if tot == 0:
		print("vaos ", id, ": nada")
		return
	var malha := SombraCarro.new()
	var tudo := {}
	for chave: String in sts:
		sts[chave].index()
		tudo[chave] = sts[chave].commit()
	malha.malhas = tudo
	ResourceSaver.save(malha, "res://modelos/carros/vaos/%s.res" % id, ResourceSaver.FLAG_COMPRESS)
	print("vaos ", id, ": ", tot, " pedacos, pecas ", sts.keys(), "")
	raiz.free()


func _raiz(pai: PackedInt32Array, i: int) -> int:
	while pai[i] != i:
		pai[i] = pai[pai[i]]
		i = pai[i]
	return i
