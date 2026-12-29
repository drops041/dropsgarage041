extends RefCounted
## (29/12) "na hora de sair e entrar do carro ele joga o carro pra baixo": altura do carro, contato das rodas e altura das rodas
## que aparecem, passo a passo, saindo e entrando com animação. DROPS_TESTE=afunda DROPS_SO=id,id
var m: Node
var ids: Array = []
var k := 0
var n := 0
var ref := 0.0


func _init(main: Node) -> void:
	m = main
	m.animar_porta = true
	var so := OS.get_environment("DROPS_SO")
	ids = Array(so.split(",")) if so != "" else ["e36", "saveirog5"]


func _alt() -> float:
	var p: Vector3 = m.carro.global_position
	return p.y - m.mapa.altura(p.x, p.z)


func _diz(o: String) -> void:
	var c: VehicleBody3D = m.carro
	print("af %-9s %4d %-20s fase %-8s pé %-5s | carro y %.3f (ref %.3f) toca %s fz %s vel %s | corpo %.3f rodas %s | susp %s" % [ids[k], n, o, m.motorista.fase, m.pe, _alt(), ref,
		m.rodas.map(func(w): return int(w.is_in_contact())), c.freeze, c.linear_velocity.snapped(Vector3.ONE * 0.01), m.visual.corpo.position.y,
		m.rodas_vis.map(func(r): return snappedf(r.position.y, 0.01)), m._susp.get("ok")])


func passo() -> void:
	m.intro = 0.0
	n += 1
	if n == 1:
		Dados.idx = Dados.indice_de(ids[k])
		m._criar_carro(Vector3(652, 9.6, 597) if OS.has_environment("DROPS_LUGAR2") else Vector3(597, 11.6, 569), 1.2)
	elif n == 120:
		ref = _alt(); _diz("dirigindo"); m.descer()
	elif n > 120 and n < 330 and n % 30 == 0: _diz("saindo")
	elif n == 330: _diz("a pé")
	elif n == 900: _diz("a pé faz 10 s"); m.entrar_carro()
	elif n > 900 and n < 1120 and n % 30 == 0: _diz("entrando")
	elif n == 1120: _diz("dentro"); Input.action_press("acelerar")
	elif n == 1240: Input.action_release("acelerar"); Input.action_press("frear"); _diz("andou")
	elif n == 1400: Input.action_release("frear"); _diz("parou"); m.descer()
	elif n == 1600: _diz("a pé 2")
	elif n == 1610:
		n = 0
		k += 1
		if k >= ids.size():
			print("af fim"); m.get_tree().quit()
