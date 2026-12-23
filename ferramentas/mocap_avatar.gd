extends RefCounted
## (23/12) passa os laços da captura de movimento (mocap_clipes.json, feito por mocap_clipes.py) pro esqueleto do avatar.
## Mesmo método do Pessoa.retarget_ual: o giro de cada osso no mundo em relação à pose T vai pro osso equivalente.

const PROX := {"Hips": "Spine", "Spine": "Spine1", "Spine1": "Spine2", "Spine2": "Neck", "Neck": "Head",
	"LeftShoulder": "LeftArm", "LeftArm": "LeftForeArm", "LeftForeArm": "LeftHand", "LeftUpLeg": "LeftLeg", "LeftLeg": "LeftFoot", "LeftFoot": "LeftToeBase",
	"RightShoulder": "RightArm", "RightArm": "RightForeArm", "RightForeArm": "RightHand", "RightUpLeg": "RightLeg", "RightLeg": "RightFoot", "RightFoot": "RightToeBase"}


## direção de cada osso na pose T da captura (iguais pra todos os clipes: pose T padrão, de frente pra +Z)
static func _dir_t(nm: String) -> Vector3:
	var l := 1.0 if nm.begins_with("Left") else -1.0
	if nm.ends_with("UpLeg") or nm.ends_with("Leg"): return Vector3(0, -1, 0)
	if nm.ends_with("Arm"): return Vector3(l * 0.99, -0.13, 0)
	return Vector3.ZERO


## 'maos': animação de onde vêm os dedos (relaxados)
static func criar(esq: Skeleton3D, raiz: Node, clipe: Dictionary, maos: Animation, bracos := 1.0) -> Animation:
	var caminho := str(raiz.get_path_to(esq))
	var t_rot := Pessoa._giro_ate(esq, raiz)
	var gt_rest := Pessoa._globais(esq, t_rot, {})
	var q: Dictionary = clipe["q"]
	var p: Array = clipe["p"]
	var n := p.size() / 3
	var fps := float(clipe["fps"])
	var alinha := {}
	for bi in esq.get_bone_count():
		var nm := esq.get_bone_name(bi)
		if not q.has(nm) or not PROX.has(nm):
			continue
		var ds := _dir_t(nm)
		var filho := esq.find_bone(PROX[nm])
		if ds == Vector3.ZERO or filho < 0:
			continue
		var dt: Vector3 = t_rot * (esq.get_bone_global_rest(filho).origin - esq.get_bone_global_rest(bi).origin)
		alinha[bi] = Quaternion(dt.normalized(), ds.normalized())
	for L in ["Left", "Right"]:      # mão segue o alinhamento do antebraço
		for par in [["Hand", "ForeArm"]]:       # (o pé não se alinha pela direção do osso: a sola é que tem que ficar chata)
			var a := esq.find_bone(L + par[0])
			var b := esq.find_bone(L + par[1])
			if a >= 0 and alinha.has(b):
				alinha[a] = alinha[b]
	var g := func(nm: String) -> Vector3: return t_rot * esq.get_bone_global_rest(esq.find_bone(nm)).origin
	var perna: float = (g.call("LeftUpLeg") - g.call("LeftLeg")).length() + (g.call("LeftLeg") - g.call("LeftFoot")).length()
	var hips := esq.find_bone("Hips")
	var hips_pai := esq.get_bone_parent(hips)
	var q_pai: Quaternion = t_rot if hips_pai < 0 else t_rot * esq.get_bone_global_rest(hips_pai).basis.get_rotation_quaternion()
	var h_rest: Vector3 = g.call("Hips")
	var chao_y := 0.0         # sola do tênis no modelo (Pessoa.criar encosta o ponto mais baixo da malha no chão)
	for mi in raiz.find_children("*", "MeshInstance3D", true, false):
		var t := (mi as MeshInstance3D).transform
		var pai := mi.get_parent()
		while pai and pai != raiz:
			if pai is Node3D: t = (pai as Node3D).transform * t
			pai = pai.get_parent()
		chao_y = minf(chao_y, (t * (mi as MeshInstance3D).get_aabb()).position.y)
	var anim := Animation.new()
	anim.length = n / fps
	anim.loop_mode = Animation.LOOP_LINEAR
	var tr := {}
	for bi in esq.get_bone_count():
		var nm := esq.get_bone_name(bi)
		if q.has(nm):
			tr[bi] = anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(tr[bi], NodePath(caminho + ":" + nm))
	var quadros := []        # posição do quadril e dos pés em cada quadro
	for f in n + 1:
		var fi := f % n
		var gt := {}
		var pt := {}
		for bi in esq.get_bone_count():
			var pai := esq.get_bone_parent(bi)
			var gpai: Quaternion = t_rot if pai < 0 else gt[pai]
			var o: Vector3 = esq.get_bone_rest(bi).origin
			pt[bi] = (Vector3.ZERO if pai < 0 else pt[pai]) + gpai * o
			if tr.has(bi):
				var v: Array = q[esq.get_bone_name(bi)]
				var d := Quaternion(v[fi * 4], v[fi * 4 + 1], v[fi * 4 + 2], v[fi * 4 + 3]).normalized()
				if alinha.has(bi):
					d = d * (alinha[bi] as Quaternion)
				gt[bi] = (d * gt_rest[bi]).normalized()
				anim.rotation_track_insert_key(tr[bi], f / fps, (gpai.inverse() * gt[bi]).normalized())
			else:
				gt[bi] = gpai * esq.get_bone_rest(bi).basis.get_rotation_quaternion()
		var h0: Vector3 = pt[hips]
		var pes := []        # sola do tênis: calcanhar, bola do pé e bico, de cada lado
		for L in ["Left", "Right"]:
			var bp := esq.find_bone(L + "Foot")
			var bd := esq.find_bone(L + "ToeBase")
			var dp: Quaternion = gt[bp] * (gt_rest[bp] as Quaternion).inverse()
			var dd: Quaternion = gt[bd] * (gt_rest[bd] as Quaternion).inverse()
			pes.append(pt[bp] + dp * Vector3(0, chao_y - g.call(L + "Foot").y, -0.055) - h0)
			pes.append(pt[bd] + dp * Vector3(0, chao_y - g.call(L + "ToeBase").y, 0) - h0)
			pes.append(pt[bd] + dd * Vector3(0, chao_y - g.call(L + "ToeBase").y, 0.075) - h0)
		quadros.append(pes)
	var base := []
	for f in n + 1:
		var fi := f % n
		base.append(Vector3(p[fi * 3], p[fi * 3 + 1], p[fi * 3 + 2]) * perna)
	# altura: andando e parado sempre tem um pé no chão, então a sola mais baixa encosta nele em todo quadro (alisado);
	# correndo tem voo, então só o ponto mais baixo da volta inteira encosta
	var sola := []
	for f in n:
		sola.append(range(6).map(func(k): return base[f].y + quadros[f][k].y).min())
	var baixo: float = sola.min()
	var ajuste := []
	for f in n:
		var s := 0.0
		var pesos := 0.0
		for d in range(-4, 5):
			var w := 5.0 - absf(d)
			s += float(sola[posmod(f + d, n)]) * w
			pesos += w
		ajuste.append(s / pesos if not clipe.get("voa", false) else baixo + 0.004)
	var np := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(np, NodePath(caminho + ":Hips"))
	for f in n + 1:
		var alvo := Vector3(base[f].x, base[f].y - ajuste[f % n] + chao_y, base[f].z) + Vector3(h_rest.x, 0, h_rest.z)
		anim.position_track_insert_key(np, f / fps, esq.get_bone_rest(hips).origin + q_pai.inverse() * (alvo - h_rest))
	# velocidade em que o pé apoiado não patina (medida no próprio avatar): pé mais baixo indo pra trás
	var vs := []
	for f in n:
		var alt: Array = range(6).map(func(k): return base[f].y + quadros[f][k].y)
		var k: int = alt.find(alt.min())
		if alt[k] - ajuste[f] < 0.02:
			vs.append(-((base[(f + 1) % n].z + quadros[(f + 1) % n][k].z) - (base[f].z + quadros[f][k].z)) * fps)
	vs.sort()
	var vel: float = vs[vs.size() / 2] if vs.size() > 4 else float(clipe["vel"]) * perna
	anim.set_meta("vel", vel)
	anim.set_meta("vel_captura", float(clipe["vel"]) * perna)
	if maos:
		for t in maos.get_track_count():
			var osso := str(maos.track_get_path(t).get_concatenated_subnames())
			if maos.track_get_type(t) == Animation.TYPE_ROTATION_3D and ["Thumb", "Index", "Middle", "Ring", "Pinky"].any(func(s): return s in osso):
				var nt := anim.add_track(Animation.TYPE_ROTATION_3D)
				anim.track_set_path(nt, maos.track_get_path(t))
				var bi := esq.find_bone(osso)
				var solta: Quaternion = esq.get_bone_rest(bi).basis.get_rotation_quaternion()   # mão solta: entre aberta e fechada
				anim.rotation_track_insert_key(nt, 0.0, solta.slerp(maos.rotation_track_interpolate(t, 0.0), 0.5))
	return anim


## mesma passada em exatamente 1 segundo: andar, trotar e correr ficam com o pé na mesma fase e misturam sem embolar
static func em_um_segundo(a: Animation) -> Animation:
	var b := Animation.new()
	b.length = 1.0
	b.loop_mode = Animation.LOOP_LINEAR
	for t in a.get_track_count():
		var nt := b.add_track(a.track_get_type(t))
		b.track_set_path(nt, a.track_get_path(t))
		for k in a.track_get_key_count(t):
			b.track_insert_key(nt, a.track_get_key_time(t, k) / a.length, a.track_get_key_value(t, k))
	return b


## 'base' (pernas, quadril e tronco da captura) com braços e mãos na pose de 'pose' no tempo 'tp' (carregar peça, pistola)
static func com_bracos(base: Animation, pose: Animation, tp: float, partes := ["Shoulder", "Arm", "Hand"]) -> Animation:
	var a: Animation = base.duplicate(true)
	for k in a.get_track_count():
		var osso := str(a.track_get_path(k).get_concatenated_subnames())
		if a.track_get_type(k) != Animation.TYPE_ROTATION_3D or not partes.any(func(s): return s in osso):
			continue
		var tw := pose.find_track(a.track_get_path(k), Animation.TYPE_ROTATION_3D)
		if tw < 0:
			continue
		var q := pose.rotation_track_interpolate(tw, tp)
		for i in range(a.track_get_key_count(k) - 1, -1, -1):
			a.track_remove_key(k, i)
		a.rotation_track_insert_key(k, 0.0, q)
	return a


## o contrário: gesto feito no lugar (parafusar, cruzar os braços, telefone) com as pernas e o quadril do parado novo
## (no kit todos têm a perna aberta de luta)
static func com_pernas(gesto: Animation, em_pe: Animation) -> Animation:
	var a: Animation = gesto.duplicate(true)
	for k in a.get_track_count():
		var osso := str(a.track_get_path(k).get_concatenated_subnames())
		if not (osso == "Hips" or "Leg" in osso or "Foot" in osso or "Toe" in osso):
			continue
		var tw := em_pe.find_track(a.track_get_path(k), a.track_get_type(k))
		if tw < 0:
			continue
		for i in range(a.track_get_key_count(k) - 1, -1, -1):
			a.track_remove_key(k, i)
		for c in em_pe.track_get_key_count(tw):
			var tm := em_pe.track_get_key_time(tw, c)
			if tm > gesto.length:
				break
			a.track_insert_key(k, tm, em_pe.track_get_key_value(tw, c))
	return a
