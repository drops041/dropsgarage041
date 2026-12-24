extends RefCounted
## (24/12) roteiro do teste do dinamômetro (DROPS_TESTE=dina). DROPS_FOTO=/tmp/dn/%s.png tira as fotos.
var m: Node
var i := 0
var t := 0
var ft := OS.get_environment("DROPS_FOTO")
var lista: Array = []


func _init(main: Node) -> void:
	m = main
	var id := OS.get_environment("DROPS_CARRO") if OS.has_environment("DROPS_CARRO") else "saveirog5"
	lista = [
		[40, func():
			m.intro = 0.0
			Dados.idx = Dados.indice_de(id)
			Dados.configs.erase(id)
			m._criar_carro(m.carro.global_position + Vector3.UP * 0.8, m.carro.rotation.y)],
		[10, func(): carro_em(Vector3(1.45, 0, 7.5))],
		[40, func(): print("dn na funilaria: perto? ", m.oficina.dina.carro_perto()); m.descer()],
		[20, func(): pe_em(Dinamometro.LUGAR + Dinamometro.CONSOLE + Vector3(0, 0.1, -0.8))],
		[10, func(): print("dn no painel: E = '", m.oficina._acao, "'"); m.oficina.interagir(); print("dn carro longe: ativo ", m.oficina.dina.ativo, " aviso '", m.toast_l.text, "'")],
		[10, func(): carro_em(Vector3(-0.9, SegundoAndar.Y, 20.6)); m.cam_teste = Transform3D(Basis(), m.mapa.drops_ponto(Vector3(2.2, 6.6, 19.4))).looking_at(m.mapa.drops_ponto(Vector3(5.2, 5.4, 24.5)), Vector3.UP); m.usar_cam_teste = true],
		[30, func(): foto("01_vazio"); m.usar_cam_teste = false; m.oficina.interagir(); print("dn começou ", m.oficina.dina.ativo, " estado ", m.oficina.dina.estado, " no carro ", not m.pe)],
		[24, func(): foto("02_subindo")],
		[70, func(): foto("03_pronto"); m._conferir_tela("pronto"); print("dn pronto: estado ", m.oficina.dina.estado, " afunda ", snappedf(m.rolo_y, 0.001), " carro ", m.oficina.local(m.oficina._centro_carro()).snapped(Vector3.ONE * 0.01), " painel ", m.oficina.dina._painel.visible)],
		[4, func(): m.oficina.dina.teste_gas = 1.0],
		[20, func(): m.oficina.dina.teste_gas = 0.0; print("dn soltando cedo, giro ", int(m.oficina.dina.giro))],
		[20, func(): print("dn soltou cedo: estado ", m.oficina.dina.estado, " '", m.toast_l.text, "'"); m.oficina.dina.teste_gas = 1.0; _t0 = m.tempo],
		[75, func(): foto("04_puxando"); print("dn puxando: giro ", int(m.oficina.dina.giro), " vel ", snappedf(m.rolo_vel, 0.1), " som ", int(m.ronco.rpm))],
		[90, func(): foto("05_puxando")],
		[110, func(): foto("06_resultado"); m._conferir_tela("resultado"); resultado("original")],
		[2, func(): m.oficina.dina.teste_gas = 0.0; m.oficina.dina.comprar(1); print("dn comprou: motor ", Dados.cfg().get("motor"), " estado ", m.oficina.dina.estado)],
		[50, func(): foto("07_instalando")],
		[80, func(): print("dn instalou: estado ", m.oficina.dina.estado); m.oficina.dina.teste_gas = 1.0; _t0 = m.tempo],
		[250, func(): foto("08_estagio1"); m._conferir_tela("estágio 1"); resultado("estágio 1"); m.oficina.dina.teste_gas = 0.0; m.oficina.dina.comprar(2)],
		[130, func(): m.oficina.dina.comprar(3); print("dn não deixa pular medindo: motor ", Dados.cfg().get("motor")); m.oficina.dina.teste_gas = 1.0],
		[250, func(): resultado("estágio 2"); m.oficina.dina.teste_gas = 0.0; m.oficina.dina.comprar(3)],
		[130, func(): m.oficina.dina.teste_gas = 1.0],
		[250, func(): foto("09_turbo"); resultado("estágio 3"); m.oficina.dina.teste_gas = -1.0; m.oficina.dina.sair()],
		[60, func(): foto("10_saiu"); m._conferir_tela("saiu"); print("dn saiu: ativo ", m.oficina.dina.ativo, " preso ", m.carro.freeze, " rolo_y ", m.rolo_y, " suspensão ", snappedf(m.ar_alvo, 0.1), " botão ", m.oficina.dina._botao_carro.visible); m._acel_teste = 1.0],
		[14, func(): m._acel_teste = 0.0; print("dn anda depois de sair: ", snappedf(m.carro.linear_velocity.length(), 0.1), " m/s"); m.carro.linear_velocity = -m.carro.global_basis.z * 4.0],
		[75, func(): print("dn saiu de ré: ", m.oficina.local(m.oficina._centro_carro()).snapped(Vector3.ONE * 0.1), " (em cima, na vaga da tunagem: x perto de -0.9)")],
		[4, func(): m.get_tree().quit()],
	]


var _t0 := 0.0
func resultado(n: String) -> void:
	var dn: Dinamometro = m.oficina.dina
	print("dn ", n, ": ", roundi(dn._curva["cv"]), " cv, antes ", roundi(dn._antes.get("cv", 0.0)), " estado ", dn.estado, " mediu ", Dados.cfg().get("dina"), " motor ", Dados.cfg().get("motor"))


func pe_em(c: Vector3) -> void:
	m.pessoa.global_position = m.mapa.drops_ponto(c)


func foto(n: String) -> void:
	if ft != "":
		m.get_viewport().get_texture().get_image().save_png(ft % n)


## põe o carro num ponto da oficina, de frente pro fundo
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


func passo() -> void:
	t += 1
	if ft != "" and i < lista.size():
		m.get_viewport().disable_3d = t < int(lista[i][0]) * 2 - 5
	if i < lista.size() and t >= int(lista[i][0]) * 2:
		t = 0
		i += 1
		(lista[i - 1][1] as Callable).call()
