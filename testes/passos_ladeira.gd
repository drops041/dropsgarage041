extends RefCounted
## (29/12) "a gente sai pra olhar o carro e ele continua andando na descidinha": para o carro na ladeira mais forte perto
## da Drops, sai a pé e mede quanto ele andou em 8 s (com e sem mexer na suspensão a ar). DROPS_TESTE=ladeira
var m: Node
var n := 0
var lugares: Array = []
var k := 0
var p0 := Vector3.ZERO
var y0 := 0.0


func _init(main: Node) -> void:
	m = main


func _altura(x: float, z: float) -> float:
	return m.mapa.no_chao(Vector3(x, 40, z), 0.0).y


func passo() -> void:
	m.intro = 0.0
	n += 1
	if n == 60:
		var c: Vector3 = m.carro.global_position
		for gx in range(-24, 25, 3):
			for gz in range(-24, 25, 3):
				var x := c.x + gx * 2.0
				var z := c.z + gz * 2.0
				var h := _altura(x, z)
				var dx := _altura(x + 1.5, z) - _altura(x - 1.5, z)
				var dz := _altura(x, z + 1.5) - _altura(x, z - 1.5)
				var i := Vector2(dx, dz).length() / 3.0
				if i > 0.03 and i < 0.22 and absf(h - c.y) < 4.0:
					lugares.append([i, Vector3(x, h, z), atan2(-dx, -dz)])
		lugares.sort_custom(func(a, b): return a[0] > b[0])
		lugares = [lugares[0], lugares[lugares.size() / 4], lugares[lugares.size() / 2]] if lugares.size() > 3 else lugares
		print("la ladeiras: ", lugares.map(func(l): return "%.0f%%" % (l[0] * 100.0)))
	if n < 61 or lugares.is_empty():
		return
	var t := (n - 61) % 900
	var L: Array = lugares[k]
	if t == 0:
		m._criar_carro(L[1] + Vector3.UP * 0.7, L[2])
		Input.action_press("frear")
	elif t == 90:
		Input.action_release("frear")
		m.carro.linear_velocity = Vector3.ZERO
		m.descer()
		if OS.has_environment("DROPS_SEM_FREIO"): m._ancora_ok = false
	elif t == 180:
		p0 = m.carro.global_position
		y0 = p0.y
	elif t == 660:
		var p: Vector3 = m.carro.global_position
		print("la %2.0f%%: a pé %s, em 8 s andou %.3f m" % [L[0] * 100.0, m.pe, Vector2(p.x - p0.x, p.z - p0.z).length()])
		m.ar_alvo = 0.0
		m.ar_alvo_t = 0.0
		p0 = p
	elif t == 860:
		var p: Vector3 = m.carro.global_position
		print("la      suspensão a ar: rebaixo %.1f, andou %.3f m" % [m.rebaixo, Vector2(p.x - p0.x, p.z - p0.z).length()])
		m.entrar_carro_ja()
	elif t == 899:
		k += 1
		if k >= lugares.size():
			print("la fim")
			m.get_tree().quit()
