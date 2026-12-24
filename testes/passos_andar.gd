extends RefCounted
## (24/12) roteiro do teste do segundo andar (DROPS_TESTE=andar). DROPS_FOTO=/tmp/an/%s.png tira as fotos.
var m: Node
var i := 0
var t := 0
var ft := OS.get_environment("DROPS_FOTO")
var lista: Array = []


func _init(main: Node) -> void:
	m = main
	if OS.get_environment("DROPS_SO") == "fotos":
		lista = fotos()
		return
	lista = jogo()


func fotos() -> Array:
	return [
		[40, func(): m.intro = 0.0],
		[10, func(): m.descer(); m.hud.visible = false; planta(Vector3(1.5, 3.6, 21.0), 17.0)],
		[4, func(): foto("p1_terreo"); planta(Vector3(1.5, 7.6, 21.0), 17.0)],
		[4, func(): foto("p2_cima"); olhar(Vector3(2.2, 1.7, 13.2), Vector3(5.5, 2.2, 20.0))],
		[4, func(): foto("p3_salao"); olhar(Vector3(16.0, 14.0, -4.0), Vector3(1.5, 4.0, 16.0))],
		[4, func(): foto("p4_fora"); olhar(Vector3(2.6, 6.5, 26.6), Vector3(3.0, 5.6, 14.0))],
		[4, func(): foto("p5_cima_frente"); olhar(Vector3(1.4, 6.6, 15.2), Vector3(1.0, 5.6, 28.0))],
		[4, func(): foto("p6_cima_fundo"); olhar(Vector3(-0.6, 6.4, 24.6), Vector3(-1.6, 5.7, 28.4))],
		[4, func(): foto("p7_prateleira"); olhar(Vector3(4.6, 1.8, 24.6), Vector3(7.3, 2.0, 27.6))],
		[4, func(): foto("p8_caracol"); olhar(Vector3(4.0, 6.6, 24.8), Vector3(-4.4, 5.6, 18.0))],
		[4, func(): foto("p9_direita"); m.get_tree().quit()],
	]


func diz(o: String) -> void:
	var el: ElevadorCarro = m.oficina.elev
	print("an ", o, ": E='", m.oficina._acao, "' h ", snappedf(el.h, 0.01), " ativo ", el.ativo, " carro ", m.oficina.local(m.oficina._centro_carro()).snapped(Vector3.ONE * 0.01),
		" preso ", m.carro.freeze, " eu ", m.oficina.local(m.pessoa.global_position).snapped(Vector3.ONE * 0.01) if m.pe else Vector3.ZERO, " aviso '", str(m.toast_l.text).replace("\n", " / ") if m.toast_t > 0.0 else "", "'")


func jogo() -> Array:
	var id := OS.get_environment("DROPS_CARRO") if OS.has_environment("DROPS_CARRO") else "saveirog5"
	return [
		[40, func():
			m.intro = 0.0
			Dados.idx = Dados.indice_de(id)
			Dados.configs.erase(id)
			m._criar_carro(m.carro.global_position + Vector3.UP * 0.8, m.carro.rotation.y)],
		[40, func(): diz("no salão"); foto("01_botao"); m._conferir_tela("botão"); m.oficina.elev.tecla(KEY_G)],
		[10, func(): diz("apertou G"); foto("02_preto")],
		[50, func(): diz("subindo"); foto("03_subindo")],
		[80, func(): diz("subindo"); foto("04_subindo")],
		[90, func(): diz("subindo"); foto("05_chegando")],
		[40, func(): m.descer()],
		[30, func(): diz("desci na plataforma"); m.entrar_carro_ja()],
		[30, func(): diz("chegou"); foto("06_chegou"); m._conferir_tela("chegou"); m.oficina.dina.tecla(KEY_T)],
		[60, func(): diz("indo pro dina"); foto("07_indo")],
		[90, func(): diz("no dina estado %d" % m.oficina.dina.estado); foto("08_dina"); m.oficina.dina.teste_gas = 1.0],
		[290, func(): foto("09_dina"); print("an mediu ", Dados.cfg().get("dina")); m.oficina.dina.teste_gas = -1.0; m.oficina.dina.sair()],
		[20, func(): m.descer()],
		[40, func(): diz("desci do carro em cima"); foto("10_a_pe"); pe_em(Vector3(-1.5, SegundoAndar.Y + 0.05, 27.2)); virar(0.0)],
		[20, func(): diz("na prateleira"); foto("11_balcao"); m.oficina.interagir()],
		[20, func(): diz("peguei"); perto_carro(false)],
		[20, func(): diz("no carro"); foto("12_leva"); m.oficina.interagir()],
		[90, func(): foto("13_instala"); diz("instalando %s" % snappedf(m.oficina.cima._inst, 0.1))],
		[90, func(): diz("instalou, motor %s" % str(Dados.cfg().get("motor"))); pe_em(Vector3(-1.5, SegundoAndar.Y + 0.05, 27.2))],
		[20, func(): diz("na prateleira de novo"); m.oficina.interagir()],
		[20, func(): perto_carro(true)],
		[20, func(): diz("no carro"); m.oficina.interagir()],
		[60, func(): foto("14_instala"); m.entrar_carro_ja()],
		[20, func(): diz("entrei no meio: motor %s mão '%s'" % [str(Dados.cfg().get("motor")), m.oficina.cima.na_mao]); m.descer()],
		[20, func(): pe_em(Vector3(-1.5, SegundoAndar.Y + 0.05, 27.2))],
		[20, func(): m.oficina.interagir()],
		[20, func(): m.oficina.interagir(); diz("guardei, mão '%s'" % m.oficina.cima.na_mao); pe_em(Vector3(6.0, SegundoAndar.Y + 0.05, 27.41))],
		[20, func(): diz("na escada em cima"); m.oficina.interagir()],
		[70, func(): foto("15_escada")],
		[230, func(): diz("desci a escada"); foto("16_embaixo"); pe_em(ElevadorCarro.CAIXA_BAIXO + Vector3(-0.4, 0.05, 0.3))],
		[20, func(): diz("no botão de baixo"); m.oficina.interagir()],
		[240, func(): diz("chamei"); pe_em(ElevadorCarro.LUGAR + Vector3(0, 0.1, 0))],
		[20, func(): diz("em cima da plataforma"); m.oficina.interagir()],
		[120, func(): diz("subindo a pé"); foto("17_a_pe_sobe")],
		[150, func(): diz("cheguei a pé"); foto("18_a_pe_chegou"); m.entrar_carro_ja()],
		[30, func(): diz("no carro"); m.oficina.elev.tecla(KEY_G)],
		[90, func(): diz("indo pra plataforma"); foto("19_volta")],
		[110, func(): diz("descendo"); foto("20_descendo")],
		[150, func(): diz("descendo"); foto("21_descendo")],
		[80, func(): diz("embaixo"); foto("22_saida"); m._conferir_tela("embaixo"); m._acel_teste = 1.0],
		[70, func(): m._acel_teste = 0.0; diz("saindo pra rua"); foto("23_rua")],
		[4, func(): m.get_tree().quit()],
	]


func virar(yaw: float) -> void:
	m.ape_yaw = yaw


func perto_carro(frente: bool) -> void:
	var z: float = m.visual.frente_z + 0.55 if frente else m.visual.tras_z - 0.55
	m.pessoa.global_position = m.carro.global_transform * Vector3(0.0, 0.3, z)


func planta(c: Vector3, tam: float) -> void:
	var cam: Camera3D = m.cam
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = tam
	m.cam_teste = Transform3D(m.mapa.drops_xf.basis * Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)), m.mapa.drops_ponto(c))
	m.usar_cam_teste = true


func olhar(de: Vector3, para: Vector3) -> void:
	m.cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	m.cam_teste = Transform3D(Basis(), m.mapa.drops_ponto(de)).looking_at(m.mapa.drops_ponto(para), Vector3.UP)
	m.usar_cam_teste = true


func pe_em(c: Vector3) -> void:
	m.pessoa.global_position = m.mapa.drops_ponto(c)


func foto(n: String) -> void:
	if ft != "":
		m.get_viewport().get_texture().get_image().save_png(ft % n)


func passo() -> void:
	t += 1
	if ft != "" and i < lista.size():
		m.get_viewport().disable_3d = t < int(lista[i][0]) * 2 - 5
	if i < lista.size() and t >= int(lista[i][0]) * 2:
		t = 0
		i += 1
		(lista[i - 1][1] as Callable).call()
