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
const FORA := 1 << 12                              # (30f) rua, casas e barracão: não têm como fazer sombra nas lâmpadas de dentro da Drops
const LA_FORA := FORA | (1 << 1)                   # (a camada 2 é o lado de dentro do barracão e da loja)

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


## (30f) as lâmpadas de dentro da oficina redesenhavam a rua, o barracão e cada pote do carrinho em 6 lados, todo quadro (1.500
## pedidos, 4 ms no PC do dono). Peça pequena já tem a sombra de contato (SSAO); a rua fica do outro lado da parede
static func sombras_da_oficina(drops: Node, raiz: Node, fora: Array) -> int:
	for r in fora:
		if is_instance_valid(r):
			la_fora(r)
	for l: Light3D in drops.find_children("*", "Light3D", true, false):
		if l.shadow_enabled:
			l.shadow_caster_mask &= ~LA_FORA
			if l is SpotLight3D and l.global_basis.z.y > 0.9 and l.get_parent().name == "LuzCabine":
				l.shadow_caster_mask &= ~(ANDAR | ANDAR_SEM_SOL)      # aponta pra baixo: o andar de cima não entra
	var n := 0
	for g: GeometryInstance3D in raiz.find_children("*", "GeometryInstance3D", true, false):
		if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		var t := g.get_aabb().size * g.global_basis.get_scale()
		var maior := maxf(t.x, maxf(t.y, t.z))
		if maior < 0.36 or maior < 0.62 and t.x + t.y + t.z - maior < 0.42:      # pote, trapo; politriz e pistola
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n += 1
		elif g is MeshInstance3D and g.mesh and g.mesh.get_surface_count() >= 4:
			sombra_unica(g)
	for g: MeshInstance3D in drops.find_children("*", "MeshInstance3D", true, false):
		if g.mesh and g.mesh.get_surface_count() >= 4 and g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			sombra_unica(g)
	return n


## peça de muitos materiais: a sombra não olha o material, então sai tudo de uma vez numa malha só (um pedido em vez de 14 ou 21)
static func sombra_unica(mi: MeshInstance3D) -> void:
	if mi.skin != null or not mi.mesh is ArrayMesh or (mi.mesh as ArrayMesh).get_blend_shape_count() > 0:
		return
	var vs := PackedVector3Array()
	for s in mi.mesh.get_surface_count():
		if mi.mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES or not opaco(mi.get_active_material(s)):
			return                                 # tem vidro ou recorte: fica como estava
	for s in mi.mesh.get_surface_count():
		vs.append_array(_faces(mi.mesh, s))
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = vs
	var st := SurfaceTool.new()
	st.create_from_arrays(ar)
	st.index()
	var n := MeshInstance3D.new()
	n.name = "SombraUnica"
	n.mesh = st.commit()
	n.material_override = _mat_sombra(mi.get_active_material(0) as BaseMaterial3D)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	n.layers = mi.layers
	mi.add_child(n)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static var _ms := {}
static func _mat_sombra(orig: BaseMaterial3D) -> StandardMaterial3D:
	var c := orig.cull_mode if orig else BaseMaterial3D.CULL_BACK
	if not _ms.has(c):
		_ms[c] = StandardMaterial3D.new()
		_ms[c].cull_mode = c
	return _ms[c]


static func la_fora(r: Node) -> void:
	for g: GeometryInstance3D in r.find_children("*", "GeometryInstance3D", true, false):
		if g.layers == 1:
			g.layers = FORA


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


## 3. juntar(): a oficina tem quase mil caixinhas (prateleira, faixa, armário, elevador), e cada uma era um pedido separado
##    pra placa de vídeo, repetido em cada lâmpada com sombra. Aqui as irmãs (filhas do mesmo nó) com o mesmo material viram
##    uma malha só. Quem é guardado em variável de script fica de fora (pode mexer, sumir ou trocar de cor).
##    A peça original continua no lugar, só que sem desenhar (layers = 0). DROPS_VIGIA=1 avisa se alguma delas mexer.
const MAX_TRI := 1500                             # peça com mais que isso tem versão simples de longe: melhor deixar sozinha
static var juntas: Array = []                     # [peça, lugar, visível, material] pro vigia


## Nó com a meta "parado" = as peças dele podem ter nome e ser maiores: ninguém procura nem mexe nelas
static func juntar(raizes: Array, donos: Array) -> Array:
	var guardados := {}
	for d: Node in donos:
		_guardar(d, guardados)
		for n in d.find_children("*", "", true, false):
			if n.get_script() != null:
				_guardar(n, guardados)
	var antes := 0
	var depois := 0
	var cara := {}                                 # material -> o primeiro igualzinho a ele
	var iguais := {}
	for r: Node in raizes:
		var pais: Array = [r]
		pais.append_array(r.find_children("*", "Node3D", true, false))
		for pai: Node in pais:
			var grupos := {}
			for mi in pai.get_children():
				if mi is MeshInstance3D and _da_pra_juntar(mi, guardados, pai.has_meta("parado"), 12000 if pai.has_meta("parado") else MAX_TRI):
					for s in (mi as MeshInstance3D).mesh.get_surface_count():
						var mt: Material = mi.get_active_material(s)
						if not cara.has(mt):
							cara[mt] = mt if guardados.has(mt) else iguais.get_or_add(_assinatura(mt), mt)
						mt = cara[mt]
						var fmt: int = (mi.mesh as ArrayMesh).surface_get_format(s) if mi.mesh is ArrayMesh else 0
						grupos.get_or_add([mt, mi.cast_shadow, mi.layers, mi.visibility_range_end, mi.visibility_range_end_margin, mi.gi_mode, fmt], []).append([mi, s])
			var usadas := {}
			for k in grupos:
				for q in grupos[k]:
					usadas[q[0]] = int(usadas.get(q[0], 0)) + 1
			# só sai a peça que teve TODOS os materiais juntados com alguém (nas de vários materiais que se repetem, tudo junto)
			for k in grupos:
				if grupos[k].size() < 2 and not (pai.has_meta("parado") and grupos.size() * 2 < usadas.size() * 3):
					for q in grupos[k]:
						usadas.erase(q[0])
			for k in grupos:
				var lista: Array = grupos[k].filter(func(q): return usadas.has(q[0]))
				if lista.is_empty():
					continue
				var st := SurfaceTool.new()
				for q in lista:
					st.append_from((q[0] as MeshInstance3D).mesh, q[1], (q[0] as MeshInstance3D).transform)
				var novo := MeshInstance3D.new()
				novo.name = "Juntas"
				novo.mesh = st.commit()
				novo.material_override = k[0]
				novo.cast_shadow = k[1]
				novo.layers = k[2]
				novo.visibility_range_end = k[3]
				novo.visibility_range_end_margin = k[4]
				novo.gi_mode = k[5]
				pai.add_child(novo)
				antes += lista.size()
				depois += 1
			for mi in usadas:
				juntas.append([mi, mi.transform, mi.visible, mi.material_override])
				mi.layers = 0
	return [antes, depois]


static func _da_pra_juntar(mi: MeshInstance3D, guardados: Dictionary, nome_vale: bool, max_tri: int) -> bool:
	if mi.mesh == null or not mi.visible or mi.layers == 0 or mi.skin != null or mi.get_script() != null or guardados.has(mi) or mi.material_overlay != null \
			or mi.visibility_range_begin > 0.0 or mi.transparency > 0.0 or mi.name == "Juntas":
		return false
	if not nome_vale and not String(mi.name).begins_with("@"):      # com nome próprio: alguém pode procurar por ele
		return false
	if not (mi.mesh is PrimitiveMesh or mi.mesh is ArrayMesh) or (mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).get_blend_shape_count() > 0):
		return false
	var tri := 0
	for s in mi.mesh.get_surface_count():
		var b := mi.get_active_material(s) as BaseMaterial3D
		if b == null or b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or b.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED or (b.uv1_triplanar and not b.uv1_world_triplanar):
			return false
		if mi.mesh is ArrayMesh:
			if mi.mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				return false
			tri += maxi(mi.mesh.surface_get_array_index_len(s), mi.mesh.surface_get_array_len(s) if mi.mesh.surface_get_array_index_len(s) == 0 else 0) / 3
	return tri <= max_tri


## dois materiais com tudo igual contam como um só
static func _assinatura(mt: Material) -> int:
	var v: Array = [mt.get_class()]
	for p in mt.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_STORAGE and not (p["name"] in ["resource_name", "resource_path", "resource_scene_unique_id", "resource_local_to_scene", "script"]):
			v.append(mt.get(p["name"]))
	return hash(v)


## nós guardados nas variáveis de um script (também dentro de listas e dicionários)
static func _guardar(n: Object, onde: Dictionary) -> void:
	for p in n.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			_ver(n.get(p["name"]), onde, 0)


static func _ver(v: Variant, onde: Dictionary, fundo: int) -> void:
	if fundo > 4:
		return
	if v is Node or v is Material:
		if is_instance_valid(v):
			onde[v] = true
	elif v is Array:
		for e in v:
			_ver(e, onde, fundo + 1)
	elif v is Dictionary:
		for k in v:
			_ver(k, onde, fundo + 1)
			_ver(v[k], onde, fundo + 1)


## teste: peça juntada que mexeu, sumiu ou trocou de material (a malha junta não acompanha)
static func vigiar() -> void:
	for e in juntas.duplicate():
		var mi = e[0]
		if not is_instance_valid(mi):
			print("VIGIA: peça juntada foi apagada")
			juntas.erase(e)
		elif not (mi as MeshInstance3D).transform.is_equal_approx(e[1]) or mi.visible != e[2] or mi.material_override != e[3]:
			print("VIGIA: mexeu ", (mi as Node).get_path(), " visível ", mi.visible)
			juntas.erase(e)
