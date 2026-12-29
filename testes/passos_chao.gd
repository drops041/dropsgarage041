extends RefCounted
## (29/12) RODA NO CHÃO: o carro anda de verdade (motor e volante) e em cada passo mede, roda por roda, a parte de baixo do pneu
## que aparece contra o chão que aparece. Negativo = pneu dentro do asfalto. DROPS_TESTE=chao
var m: Node
var n := 0
var caso := -1
var ms := []          # [TriangleMesh, AABB, nome, inv]
var v := []
var vel := []
var pul := 0
var piores := []
# [nome, pontos da rota]
var CASOS := [["rua da Drops oeste", [[700, 570.8], [660, 571], [600, 572]]], ["Cid norte-sul", [[708.5, 380], [708.5, 470], [711, 560], [713, 640]]],
	["Ilhabela", [[700, 470], [640, 469], [580, 468]]], ["rua velha (sul)", [[713, 700], [713, 900], [715, 1000]]], ["saída da oficina", [[658, 590], [658, 575], [664, 571], [690, 571]]]]


func _init(main: Node) -> void:
	m = main


func _malhas(p: Vector3) -> void:
	for mi in m.mapa.find_children("*", "MeshInstance3D", true, false):
		var nm := str(mi.name)
		if not (nm.begins_with("Chao") or nm.begins_with("Real")) or mi.has_meta("tm") or not mi.mesh:
			continue
		if not (mi.global_transform * mi.get_aabb()).grow(5).has_point(p):
			continue
		mi.set_meta("tm", true)
		ms.append([mi.mesh.generate_triangle_mesh(), (mi.global_transform * mi.get_aabb()).grow(1.0), nm + "/" + str(mi.get_parent().name), mi.global_transform.affine_inverse()])


func _chao(p: Vector3) -> Array:
	var y := -INF
	var q := ""
	for e in ms:
		if (e[1] as AABB).has_point(p):
			var h: Dictionary = (e[0] as TriangleMesh).intersect_segment(e[3] * (p + Vector3.UP * 0.25), e[3] * (p + Vector3.DOWN * 1.0))
			if not h.is_empty() and (h["position"] as Vector3).y > y:
				y = (h["position"] as Vector3).y
				q = e[2]
	return [y, q]


func passo() -> void:
	m.intro = 0.0
	var c: VehicleBody3D = m.carro
	if c == null:
		return
	n += 1
	if n < 60 and caso < 0:
		return
	if caso < 0 or v.is_empty() and n > 200 or _fim(c):
		_conta()
		caso += 1
		n = 0
		if caso >= CASOS.size():
			m.get_tree().quit()
			return
		var r: Array = CASOS[caso][1]
		if m.pe:
			m.entrar_carro()
		var d := Vector2(r[1][0] - r[0][0], r[1][1] - r[0][1])
		m.teletransportar(m.mapa.no_chao(Vector3(r[0][0], 0, r[0][1]), 0.6), atan2(d.x, d.y))
		return
	if n < 60:
		return
	var p := c.global_position
	if n % 20 == 0:
		_malhas(p)
	var alvo := _alvo(p)
	var l := c.global_transform.affine_inverse() * alvo
	m._vira_teste = clampf(atan2(l.x, l.z) * 2.0, -1.0, 1.0)
	m._acel_teste = 0.8 if c.linear_velocity.length() < 16.0 else 0.0
	vel.append(c.linear_velocity.length())
	for i in 4:
		var rv: Node3D = m.rodas_vis[i]
		var x: Transform3D = m._xf_ant * Transform3D(Basis(), Vector3(rv.position.x, m._susp["y"][i], rv.position.z))        # o que apareceu no fim do passo anterior
		var R: float = m.visual.raio()
		var b: Vector3 = x.origin - m._xf_ant.basis.y * R
		var h := _chao(b)
		if h[0] == -INF:
			continue
		var f: float = b.y - float(h[0])
		v.append(f)
		var fis: VehicleWheel3D = m.rodas[i]
		if n % 150 == 0 and i in [0, 3] and OS.has_environment("DROPS_DET"):
			var ct := fis.get_contact_point()
			print("det n%d roda %d R %.3f | cubo fis %.3f cubo visto %.3f contato %.3f chao %.3f | cubo-contato %.3f | w.y %.3f rv.y %.3f carro.y %.3f vy %.2f" % [n, i, R, (c.global_transform * fis.position).y, x.origin.y, ct.y, h[0], (c.global_transform * fis.position).y - ct.y, fis.position.y, rv.position.y, c.global_position.y, c.linear_velocity.y])
		piores.append([f, i, b.round(), h[1], c.linear_velocity.length(), fis.is_in_contact(), fis.position.y, (fis.get_contact_point().y - float(h[0])) if fis.is_in_contact() else 9.0])


var k := 1
func _alvo(p: Vector3) -> Vector3:
	var r: Array = CASOS[caso][1]
	if n <= 61:
		k = 1
	while k < r.size() - 1 and Vector2(r[k][0] - p.x, r[k][1] - p.z).length() < 9.0:
		k += 1
	return Vector3(r[k][0], p.y, r[k][1])


func _fim(c: Node3D) -> bool:
	var r: Array = CASOS[caso][1]
	return n > 60 and (Vector2(r[-1][0] - c.global_position.x, r[-1][1] - c.global_position.z).length() < 7.0 or n > 1500)


func _conta() -> void:
	if v.is_empty():
		return
	var s := v.duplicate()
	s.sort()
	print("ch %s: %d medidas, vel média %.0f m/s | fundo do pneu ao chão: p1 %.3f p5 %.3f p25 %.3f meio %.3f p75 %.3f p95 %.3f p99 %.3f | dentro do chão >1cm: %.0f%%  >3cm: %.0f%% | voando >2cm %.0f%%" % [CASOS[caso][0], s.size(), vel.reduce(func(a, b): return a + b) / vel.size(),
		s[s.size() / 100], s[s.size() / 20], s[s.size() / 4], s[s.size() / 2], s[s.size() * 3 / 4], s[s.size() * 95 / 100], s[s.size() * 99 / 100],
		100.0 * s.filter(func(x): return x < -0.01).size() / s.size(), 100.0 * s.filter(func(x): return x < -0.03).size() / s.size(), 100.0 * s.filter(func(x): return x > 0.02).size() / s.size()])
	piores.sort_custom(func(a, b): return a[0] < b[0])
	for e in piores.slice(0, 4):
		print("ch    pior ", e)
	v.clear(); vel.clear(); piores.clear()
