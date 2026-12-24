class_name Leveza
extends RefCounted
## (24/12) deixa o jogo mais leve SEM mudar o que aparece na tela (pedido do dono):
##  1. oclusores(): as paredes da oficina, do barracão e da concessionária avisam a placa do que elas tapam. O que está
##     atrás da parede não é mais desenhado (antes a rua, a loja e o barracão eram desenhados até de dentro da oficina).
##  2. sombra_de_dentro(): móvel que já está inteiro na sombra do prédio não precisa fazer sombra do sol de novo.
##     Continua fazendo a sombra das lâmpadas.
## O barracão também parou de fazer sombra de sol lá dentro (o sol bate por trás dele, não entra) e as pessoas e carros
## de lá só são desenhados quando dá pra ver pelo portão (scripts/barracao.gd).

# camadas (cada objeto da oficina fica numa só): quem faz sombra pra quem
const ANDAR_SEM_SOL := 1 << 16                     # do segundo andar e já na sombra do prédio
const SEM_SOL := 1 << 17                           # já na sombra do prédio: fora da sombra do sol
const ANDAR := 1 << 18                             # do segundo andar: as lâmpadas do salão (embaixo da laje) não fazem sombra dele
const PREDIO := 1 << 19                            # o prédio (além da camada 1)
const TUDO := 0xFFFFFFFF

static var separado := false                       # as camadas de cima já foram marcadas (sombra_de_dentro)


## junta os triângulos grandes e opacos das malhas num oclusor só. As malhas são as próprias paredes: não tem como
## esconder uma coisa que daria pra ver
static func oclusores(pai: Node, malhas: Array, area_min := 0.6) -> OccluderInstance3D:
	var vs := PackedVector3Array()
	var ids := PackedInt32Array()
	var inv := (pai as Node3D).global_transform.affine_inverse() if pai is Node3D else Transform3D.IDENTITY
	for mi: MeshInstance3D in malhas:
		if mi.mesh == null or not mi.visible:
			continue
		var x := inv * mi.global_transform
		for s in mi.mesh.get_surface_count():
			if not opaco(mi.get_active_material(s)):
				continue
			var f := _faces(mi.mesh, s)
			for i in range(0, f.size() - 2, 3):
				var a := x * f[i]
				var b := x * f[i + 1]
				var c := x * f[i + 2]
				if (b - a).cross(c - a).length() * 0.5 < area_min:
					continue
				ids.append_array([vs.size(), vs.size() + 1, vs.size() + 2])
				vs.append_array([a, b, c])
	if vs.is_empty():
		return null
	var o := ArrayOccluder3D.new()
	o.set_arrays(vs, ids)
	var oi := OccluderInstance3D.new()
	oi.name = "Oclusor"
	oi.occluder = o
	pai.add_child(oi)
	return oi


static func opaco(mt: Material) -> bool:
	return mt is BaseMaterial3D and (mt as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not (mt as BaseMaterial3D).grow


static func _faces(mesh: Mesh, s: int) -> PackedVector3Array:
	var ar := mesh.surface_get_arrays(s)
	var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
	if ar[Mesh.ARRAY_INDEX] == null:
		return v
	var r := PackedVector3Array()
	for i: int in ar[Mesh.ARRAY_INDEX]:
		r.append(v[i])
	return r


## tudo que está em "raizes" e inteiro na sombra do prédio sai da sombra do sol. "de_cima" = o que é do segundo andar.
## Devolve quantos saíram
static func sombra_de_dentro(sol: DirectionalLight3D, predio: Array, raizes: Array, de_cima: Array) -> int:
	separado = false
	var f := PackedVector3Array()
	for mi: MeshInstance3D in predio:
		if mi.mesh == null or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		for s in mi.mesh.get_surface_count():
			if opaco(mi.get_active_material(s)):
				f.append_array(mi.global_transform * _faces(mi.mesh, s))
	var tm := TriangleMesh.new()
	if f.is_empty() or not tm.create_from_faces(f):
		return 0
	for mi: MeshInstance3D in predio:
		mi.layers |= PREDIO
	var pro_sol := sol.global_basis.z * 90.0
	var n := 0
	for r: Node in raizes + de_cima:
		for g: GeometryInstance3D in r.find_children("*", "GeometryInstance3D", true, false):
			if g is Label3D or g is Sprite3D or g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or g.layers != 1:
				continue
			if _na_sombra(tm, g.global_transform, g.get_aabb(), pro_sol):
				g.layers = ANDAR_SEM_SOL if r in de_cima else SEM_SOL
				n += 1
			elif r in de_cima:
				g.layers = ANDAR
	separado = true
	sol.shadow_caster_mask = TUDO & ~(SEM_SOL | ANDAR_SEM_SOL)
	return n


## pontos na casca da caixa do objeto (um a cada 45 cm, no máximo): todos precisam estar tapados
static func _na_sombra(tm: TriangleMesh, x: Transform3D, cx: AABB, pro_sol: Vector3) -> bool:
	var q := Vector3i.ONE
	var esc := x.basis.get_scale()
	for e in 3:
		q[e] = clampi(ceili(cx.size[e] * esc[e] / 0.45), 1, 16)
	for i in q.x + 1:
		for j in q.y + 1:
			for k in q.z + 1:
				if i > 0 and i < q.x and j > 0 and j < q.y and k > 0 and k < q.z:
					continue
				var p := x * (cx.position + cx.size * Vector3(float(i) / q.x, float(j) / q.y, float(k) / q.z))
				if tm.intersect_segment(p, p + pro_sol).is_empty():
					return false
	return true
