extends RefCounted
## (29/12) REVISÃO: os carros do jogo, um por um: sai e entra com animação e confere altura do carro (suspensão), rodas no chão, porta
## fechada no fim, boneco do lado de fora e em pé no chão, dirigindo de novo e andando. DROPS_TESTE=revisao [DROPS_SO=id,id]
var m: Node
var ids: Array = []
var k := 0
var n := 0
var ref := 0.0
var baixo := 9.0
var alto := -9.0
var ruins := 0
var p0 := Vector3.ZERO


func _init(main: Node) -> void:
	m = main
	m.animar_porta = true
	var so := OS.get_environment("DROPS_SO")
	for d in Dados.carros:
		if so == "" or str(d["id"]) in so.split(","):
			ids.append(str(d["id"]))


func _ruim(o: String) -> void:
	ruins += 1
	print("rv RUIM %-13s %s" % [ids[k], o])


func _altura(o: String) -> void:
	if baixo < ref - 0.05 or alto > ref + 0.07:
		_ruim("%s: altura do carro foi de %.3f a %.3f (certo %.3f)" % [o, baixo, alto, ref])
	baixo = 9.0
	alto = -9.0


func _portas(o: String) -> void:
	for p in m.visual.pecas:
		var q: Quaternion = (m.visual.pecas[p] as Node3D).quaternion
		if q.angle_to(Quaternion.IDENTITY) > 0.02:
			_ruim("%s: %s ficou aberta %.0f graus" % [o, p, rad_to_deg(q.angle_to(Quaternion.IDENTITY))])


func passo() -> void:
	m.intro = 0.0
	n += 1
	var c: VehicleBody3D = m.carro
	if n == 1:
		Dados.idx = Dados.indice_de(ids[k])
		if m.pe: m.entrar_carro_ja()
		m._criar_carro(m.mapa.no_chao(Vector3(597, 0, 569), 0.5), 1.2)
		return
	var y: float = c.global_position.y
	if n < 160:
		return
	if n > 160:
		baixo = minf(baixo, y); alto = maxf(alto, y)
	if n == 160:
		ref = y
	elif n == 161:
		p0 = c.global_position
		m.descer()
	elif n == 162 and not m.motorista.ocupado():
		_ruim("saiu sem animação (sem espaço?)")
	elif n == 390:
		_altura("saindo")
		_portas("a pé")
		if m.motorista.ocupado(): _ruim("animação de sair não acabou: " + m.motorista.fase)
		var eu: Vector3 = c.global_transform.affine_inverse() * m.pessoa.global_position
		if absf(eu.x) < float(m.dados["W"]) / 2.0 + 0.2 and absf(eu.z) < 2.2: _ruim("boneco dentro do carro %s" % eu)
		var chao: float = m.motorista._chao(m.pessoa.global_position).y
		if absf(m.pessoa.global_position.y - chao) > 0.12: _ruim("boneco a %.2f do chão" % (m.pessoa.global_position.y - chao))
		if not m.pessoa.visible or m.pessoa.travado: _ruim("boneco invisível ou travado")
		m.entrar_carro()
	elif n == 700:
		_altura("entrando")
		_portas("dentro")
		if m.pe or m.motorista.fase != "dirige": _ruim("não entrou: " + m.motorista.fase)
		if Vector2(c.global_position.x - p0.x, c.global_position.z - p0.z).length() > 0.05: _ruim("o carro andou %.2f m parado" % c.global_position.distance_to(p0))
		var cab: float = m.pessoa.modelo.global_position.distance_to(c.global_position)
		if cab > 2.0: _ruim("boneco longe do banco %.1f" % cab)
		p0 = c.global_position
		m.clique_luz(); m.clique_luz()
		Input.action_press("acelerar")
	elif n == 760:
		Input.action_release("acelerar")
		var andou := c.global_position.distance_to(p0)
		print("rv %-13s ok, andou %.1f m, luz %s, y %.3f" % [ids[k], andou, m.visual.luzes != null and m.visual.luzes.barra, y])
		if andou < 1.0: _ruim("não anda")
		n = 0
		k += 1
		baixo = 9.0; alto = -9.0
		if k >= ids.size():
			print("rv fim: %d problemas em %d carros" % [ruins, ids.size()])
			m.get_tree().quit()
