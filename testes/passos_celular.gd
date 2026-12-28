extends RefCounted
## (28/12) o jogo com jeito de celular: DROPS_CELULAR=1 DROPS_TESTE=celular DROPS_FOTO=/tmp/ce/%s.png --rendering-method mobile
## Usa DEDO de mentira (InputEventScreenTouch) pra pintar, mirar e andar, e tira foto de cada tela.
var m: Node
var i := 0
var t := 0
var ft := OS.get_environment("DROPS_FOTO")
var lista: Array = []
var _de := Vector3.ZERO
var _yaw := 0.0


func _init(main: Node) -> void:
	m = main
	var dx: Transform3D = m.mapa.drops_xf
	var po: PostoFerramentas = m.oficina.posto
	var pegar := func(ferr: String, lugar: Vector3) -> void:
		m.pessoa.global_position = m.mapa.drops_ponto(lugar)
		m.cam.look_at((po._pecas[ferr] as Node3D).global_position)
		po.fazer(po.acao(m.oficina.local(m.pessoa.global_position)))
		m.pessoa.global_position = m.oficina._centro_carro() + dx.basis * Vector3(-1.75, 0.1, 0.2)
	lista = [
		[40, func():
			m.intro = 0.0
			Dados.idx = Dados.indice_de("saveirog5")
			Dados.configs.erase("saveirog5")
			for s in ["", "_lixa", "_polir"]: CamadaTinta.apagar("saveirog5" + s)
			m._criar_carro(m.carro.global_position + Vector3.UP * 0.8, m.carro.rotation.y)],
		# DROPS_SO=mao pula o elevador, o dinamômetro e os menus
		[40, func(): foto("01_volante"); m.oficina.elev.tecla(KEY_G)],
		[220, func(): foto("02_subindo")],
		[90, func(): foto("03_segundo_andar"); m.oficina.dina.tecla(KEY_T)],
		[150, func(): foto("04_dina"); m.oficina.dina.sair()],
		[60, func(): carro_em(Oficina.ELEV)],
		[40, func(): m.descer()],
		[40, func(): foto("05_a_pe"); m.oficina.alternar_barra()],
		[10, func(): foto("06_servicos"); m.oficina.alternar_barra(); m.oficina.abrir_pintura()],
		[10, func(): foto("07_menu"); m.oficina.fechar_pintura()],
		[4, func(): pegar.call("pistola", PostoFerramentas.PINTURA + Vector3(-0.1, 0.1, 0.9))],
		[20, func(): foto("08_pistola_na_mao"); m.oficina.interagir()],
		[6, func(): foto("09_escolha"); m.oficina.rapido._escolheu(false)],
		[40, func(): foto("10_misturador"); m.oficina.mao._mostrar_cores(false)],
		[60, func(): foto("11_pintura"); _yaw = m.ape_yaw; print("ce pronto pra pintar: medir ", m.oficina.mao._medir, " mouse ", Input.mouse_mode)],
		[4, func(): m.oficina.mao.mirar_por(Vector2(-0.25, 0.16))],
		[2, func(): dedo(0, gat(), true)],
		[6, func(): print("ce gatilho ", m.oficina.mao._toque.gatilho, " spray ", m.oficina.mao._spray)],
		[2, func(): arrasta(0, gat(), Vector2(60, 10), 30)],
		[40, func(): foto("12_pintando"); print("ce mirou com o gatilho: ", snappedf(m.ape_yaw - _yaw, 0.01), " mira no carro ", m.oficina.mao._tem_alvo, " a ", snappedf(m.oficina.mao._dist, 0.01), " m, cobertura ", snappedf(m.oficina.mao.cobertura, 0.001), " fina ", snappedf(m.oficina.mao.fina, 0.001))],
		[2, func(): dedo(0, gat(), false); _de = m.pessoa.global_position; dedo(1, polegar(), true); arrasta(1, polegar(), Vector2(0, 60), 4)],
		[30, func(): print("ce soltou: spray ", m.oficina.mao._spray, " andou ", snappedf(_de.distance_to(m.pessoa.global_position), 0.01), " stick ", m.stick_v)],
		[2, func(): dedo(2, gat(), true)],
		[6, func(): print("ce andando E pintando: spray ", m.oficina.mao._spray, " stick ", m.stick_v); foto("13_dois_dedos"); dedo(2, gat(), false); dedo(1, polegar(), false)],
		[4, func(): aperta("agachar")],
		[20, func(): print("ce agachado ", m.pessoa.agachado, " stick ", m.stick_v); foto("14_agachado"); aperta("agachar")],
		[4, func(): aperta("desfazer")],
		[4, func(): aperta("leque"); print("ce leque ", m.oficina.mao.leque_em_pe)],
		[4, func(): aperta("cores")],
		[6, func(): print("ce cores abertas ", m.oficina.mao.painel_cor.visible); m.oficina.mao._mostrar_cores(false)],
		[4, func(): aperta("sair")],
		[10, func(): print("ce terminou: ativo ", m.oficina.mao.ativo, " stick visível ", m.stick.visible); foto("15_depois"); po.guardar(); carro_em(Oficina.AREAS["funilaria"][0])],
		[30, func(): pegar.call("martelo", Vector3(3.1, 0.1, 5.3))],
		[10, func(): m.oficina.interagir()],
		[4, func(): m.oficina.rapido._escolheu(false)],
		[40, func(): foto("16_martelo"); aperta("sair")],
		[10, func(): po.guardar(); pegar.call("lixa", Vector3(3.1, 0.1, 5.7))],
		[10, func(): m.oficina.interagir()],
		[4, func(): m.oficina.rapido._escolheu(false)],
		[60, func(): m.oficina.mao.mirar_por(Vector2(-0.3, 0.75)); dedo(0, gat(), true)],
		[60, func(): foto("17_lixa"); print("ce lixado ", m.oficina.mao.lixado, " gatilho ", m.oficina.mao._toque.gatilho, " alvo ", m.oficina.mao._alvo_lataria().size(), " pitch ", m.oficina.mao.pitch, " medir ", m.oficina.mao._medir); dedo(0, gat(), false); aperta("sair")],
		[10, func(): po.guardar(); carro_em(Oficina.ELEV)],
		[30, func(): pegar.call("wap", PostoFerramentas.WAP + Vector3(0.6, 0.1, -0.9))],
		[10, func(): m.oficina.interagir()],
		[4, func(): m.oficina.rapido._escolheu(false)],
		[60, func(): dedo(0, gat(), true)],
		[40, func(): foto("18_wap"); dedo(0, gat(), false); aperta("jato")],
		[4, func(): print("ce jato ", m.oficina.mao.jato); aperta("sair")],
		[10, func(): po.guardar(); m.entrar_carro_ja()],
		[20, func(): m.teletransportar(m.mapa.drops_ponto(Vector3(14.0, 0.5, -7.0)), PI / 2.0)],
		[60, func(): foto("19_rua"); m.abrir_mapa()],
		[6, func(): foto("20_mapa"); m.fechar_mapa(); print("ce fim"); m.get_tree().quit()],
	]
	if OS.get_environment("DROPS_SO") == "mao":
		lista = [lista[0], [30, func(): carro_em(Oficina.ELEV)], lista[6], lista[10], [20, func(): m.oficina.interagir()], lista[12]] + lista.slice(13)


func carro_em(c: Vector3) -> void:
	var dx: Transform3D = m.mapa.drops_xf
	var mid := (float(m.dados["axF"]) + float(m.dados["axR"])) / 2.0
	var ez: Vector3 = dx.basis * Vector3(0, 0, 1)
	if not m.pe:
		m.teletransportar(m.mapa.drops_ponto(c) - ez * mid, atan2(ez.x, ez.z))
		return
	m._tem_xf = false
	m.carro.linear_velocity = Vector3.ZERO
	m.carro.angular_velocity = Vector3.ZERO
	m.carro.global_transform = Transform3D(Basis(Vector3.UP, atan2(ez.x, ez.z)), m.mapa.drops_ponto(c) - ez * mid + Vector3.UP * 0.5)


func _tela(p: Vector2) -> Vector2:       # ponto da interface -> ponto da janela (é onde o dedo de verdade encosta)
	return m.get_viewport().get_final_transform() * p


func polegar() -> Vector2:
	var t := m.get_viewport().get_visible_rect().size as Vector2
	return Vector2(180, t.y - 130)


func gat() -> Vector2:
	return centro("gatilho")


func centro(nome: String) -> Vector2:
	for b in m.oficina.mao._toque._bts:
		if b[0] == nome:
			return b[2]
	print("ce SEM BOTÃO ", nome)
	return Vector2.ZERO


func dedo(n: int, p: Vector2, desce: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = n
	e.position = _tela(p)
	e.pressed = desce
	Input.parse_input_event(e)


func arrasta(n: int, de: Vector2, quanto: Vector2, passos: int) -> void:
	for k in passos:
		var e := InputEventScreenDrag.new()
		e.index = n
		e.position = _tela(de + quanto * (float(k + 1) / passos))
		e.relative = _tela(quanto / passos) - _tela(Vector2.ZERO)
		Input.parse_input_event(e)


func aperta(nome: String) -> void:
	dedo(5, centro(nome), true)
	dedo(5, centro(nome), false)


func foto(n: String) -> void:
	if ft != "":
		m.get_viewport().get_texture().get_image().save_png(ft % n)
		print("ce foto %s: desenhos %d, triângulos %.2f mi, vídeo %.0f MB, memória %.0f MB" % [n, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6, OS.get_static_memory_usage() / 1e6])
	m._conferir_tela(n)


func passo() -> void:
	if i >= lista.size():
		return
	t += 1
	if OS.has_environment("DROPS_PERF") and t % 5 == 0:
		print("ce quadro ", i, " ", t, " ", Time.get_ticks_msec(), " vídeo %.0f (foto %.0f malha %.0f) memória %.0f" % [Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1e6, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1e6, OS.get_static_memory_usage() / 1e6])
	if ft != "":
		m.get_viewport().disable_3d = t < int(lista[i][0]) - 3
	if t >= int(lista[i][0]):
		t = 0
		i += 1
		(lista[i - 1][1] as Callable).call()
