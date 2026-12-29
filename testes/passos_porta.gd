extends RefCounted
## (29/12) sair e entrar no carro com animação, dentro do jogo de verdade: na rua, dando a volta no carro, na oficina,
## apertando de novo no meio, teleporte no meio. DROPS_TESTE=porta DROPS_SO=id,id
var m: Node
var ids: Array = []
var k := 0
var n := 0
var etapa := 0
var t0 := 0
var pior := 0.0
var ult := 0


func _init(main: Node) -> void:
	m = main
	m.animar_porta = true
	var so := OS.get_environment("DROPS_SO")
	ids = Array(so.split(",")) if so != "" else ["saveirog5", "golg2", "versa"]


func _diz(o: String) -> void:
	var p: Vector3 = m.pessoa.global_position
	var c: Vector3 = m.carro.global_basis.inverse() * (p - m.carro.global_position)
	print("pt %-10s %-34s %3d passos | pé %s fase '%s' lado %.0f | eu no carro %s | chão %.2f | travado %s vel %.2f pior %.0f ms" % [ids[k], o, n - t0, m.pe, m.motorista.fase, m.motorista.lado,
		c.snapped(Vector3.ONE * 0.01), p.y - m.mapa.altura(p.x, p.z), m.pessoa.travado, m.carro.linear_velocity.length(), pior])
	pior = 0.0


func _prox() -> void:
	etapa += 1
	t0 = n


func passo() -> void:
	m.intro = 0.0
	var ag := Time.get_ticks_usec()
	if n > 3:
		pior = maxf(pior, (ag - ult) / 1000.0)
	ult = ag
	n += 1
	var e := n - t0
	match etapa:
		0:
			if e == 1:
				Dados.idx = Dados.indice_de(ids[k])
				m._criar_carro(Vector3(597, 11.6, 569), 1.2)
			elif e == 90:
				_diz("no carro")
				m.descer()
				_prox()
		1:
			if not m.motorista.ocupado() or e > 400:
				_diz("SAIU")
				_prox()
		2:      # anda um pouco pra ver se o controle voltou
			m.stick_v = Vector2(0, 1)
			if e == 40:
				m.stick_v = Vector2.ZERO
				_diz("andou")
				# vai pro lado do passageiro
				m.pessoa.global_position = m.carro.global_position - m.carro.global_basis.x * 1.7 + Vector3.UP * 0.3
			elif e == 60:
				m.stick_v = Vector2.ZERO
				m.entrar_carro()
				_prox()
			if e > 40: m.stick_v = Vector2.ZERO
		3:
			if not m.motorista.ocupado() or e > 600:
				_diz("ENTROU dando a volta")
				_prox()
		4:
			if e == 5:
				m.descer()
			elif e == 45:
				m.descer(); m.entrar_carro()
				_diz("apertou de novo no meio")
			elif e == 60:
				m.entrar_carro()
			elif e == 100:
				m.teletransportar(Vector3(652, 9.6, 597), 0.4)
				_diz("teleporte no meio de entrar")
			elif e == 190:
				m.descer()
			elif e == 230:
				m.teletransportar(Vector3(597, 11.6, 569), 1.2)
				_diz("teleporte no meio de sair")
			elif e == 300:
				_prox()
		5:      # dentro da oficina
			if e == 1:
				var o: Vector3 = m.mapa.drops_ponto(Oficina.ELEV)
				var ez: Vector3 = m.mapa.drops_ponto(Vector3(0, 0, 1)) - m.mapa.drops_ponto(Vector3.ZERO)
				m.teletransportar(o, atan2(ez.x, ez.z), false)
			elif e == 120:
				m.descer()
			elif e > 121 and (not m.motorista.ocupado() or e > 520):
				_diz("saiu na oficina")
				m.entrar_carro()
				_prox()
		6:
			if not m.motorista.ocupado() or e > 500:
				_diz("entrou na oficina")
				etapa = 0
				t0 = n
				k += 1
				if k >= ids.size():
					print("pt fim")
					m.get_tree().quit()
