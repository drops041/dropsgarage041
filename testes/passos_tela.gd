extends RefCounted
## (31/12e) botões na tela: ninguém em cima do carro, ninguém em cima de outro. DROPS_TESTE=tela [DROPS_FOTO=/tmp/x/%s.png]
var m: Node
var i := 0
var t := 0
var ruins := 0
var ft := OS.get_environment("DROPS_FOTO")
var lista: Array = []


func _init(main: Node) -> void:
	m = main
	lista = [
		[40, func(): m.intro = 0.0; _carro("hilux", Vector3(597, 0, 569))],
		[60, func(): foto("01_dirigindo"); confere("dirigindo"); m._aterrar()],
		[70, func(): foto("02_aterrada"); m.descer()],
		[50, func(): _perto(-3.6, 0.4)],
		[25, func(): foto("03_a_pe"); confere("a pé"); m.botoes["musica"].pressed.emit()],
		[6, func(): foto("04_a_pe_som"); confere("a pé, SOM aberto"); m.botoes["musica"].pressed.emit(); m.botoes["camera"].pressed.emit()],
		[6, func(): confere("a pé, CÂMERA aberta"); m.botoes["camera"].pressed.emit(); m.entrar_carro_ja(); _carro("ranger", Vector3(597, 0, 569))],
		[60, func(): m.descer()],
		[50, func(): _perto(-3.4, -1.0)],
		[25, func(): foto("05_tres_portas"); confere("3 botões de abrir"); m.entrar_carro_ja(); _oficina("saveirog5")],
		[70, func(): foto("06_oficina_no_carro"); confere("oficina, no carro"); m.descer()],
		[50, func(): _local(Oficina.ELEV + Vector3(-2.2, 0, 0.6))],
		[25, func(): foto("07_oficina_a_pe"); confere("oficina a pé"); if not m.oficina.barra_aberta: m.oficina.alternar_barra()],
		[12, func(): foto("08_servicos"); confere("serviços"); m.oficina.alternar_barra(); _local(Vector3(Oficina.PAREDE_X - 1.0, 0, (Oficina.RACK_Z0 + Oficina.RACK_Z1) / 2.0))],
		[25, func(): foto("09_rodas"); confere("parede das rodas")],
		[2, func(): print("te FIM ruins ", ruins); m.get_tree().quit()],
	]


func _carro(id: String, onde: Vector3) -> void:
	if m.pe: m.entrar_carro_ja()
	Dados.idx = Dados.indice_de(id)
	m._criar_carro(m.mapa.no_chao(onde, 0.5), 1.2)


func _oficina(id: String) -> void:
	Dados.idx = Dados.indice_de(id)
	m._criar_carro(m.oficina.xf * (Oficina.ELEV + Vector3.UP * 0.6), m.oficina.xf.basis.get_euler().y)


func _perto(z: float, x: float) -> void:
	var g: Transform3D = m.carro.global_transform
	m.pessoa.global_position = m.mapa.no_chao(g * Vector3(x, 0, z), 0.1)
	m.ape_yaw = g.basis.get_euler().y + PI + 0.5


func _local(p: Vector3) -> void:
	m.pessoa.global_position = m.oficina.xf * (p + Vector3.UP * 0.1)
	m.ape_yaw = m.oficina.xf.basis.get_euler().y + 1.2


func foto(n: String) -> void:
	if ft != "":
		m.get_viewport().get_texture().get_image().save_png(ft % n)


func confere(o: String) -> void:
	var bs: Array = []
	for no in m.get_tree().root.find_children("*", "Button", true, false):
		var b := no as Button
		if b.is_visible_in_tree() and b.get_global_rect().size.x > 4.0 and not (b is CheckButton):
			bs.append(b)
	var tela: Rect2 = m.get_viewport().get_visible_rect()
	var meio := Rect2(tela.size * Vector2(0.2, 0.36), tela.size * Vector2(0.6, 0.64))      # onde o carro aparece
	print("te ", o, ": ", bs.map(func(b): return "%s%s" % [b.text if b.text != "" else "(ícone)", b.get_global_rect().position.round()]))
	for a in bs.size():
		var ra: Rect2 = bs[a].get_global_rect()
		if not tela.grow(1.0).encloses(ra):
			_ruim("%s: %s sai da tela %s" % [o, bs[a].text, ra])
		if ra.intersects(meio) and not m.oficina.barra_aberta:
			_ruim("%s: %s em cima do carro %s" % [o, bs[a].text, ra])
		if ra.intersects(m.minimapa.get_global_rect()) and m.minimapa.visible:
			_ruim("%s: %s em cima do mapa" % [o, bs[a].text])
		for b in range(a + 1, bs.size()):
			if ra.grow(-1.0).intersects(bs[b].get_global_rect()):
				_ruim("%s: %s em cima de %s" % [o, bs[a].text, bs[b].text])
	for p in [m.painel_som, m.painel_cam]:
		if p.is_visible_in_tree():
			for b in bs:
				if not p.is_ancestor_of(b) and p.get_global_rect().grow(-2.0).intersects(b.get_global_rect()) and b.get_parent() in [m.pe_botoes, m.partes_box]:
					_ruim("%s: painel cobre %s" % [o, b.text])


func _ruim(o: String) -> void:
	ruins += 1
	print("te RUIM ", o)


func passo() -> void:
	t += 1
	if ft != "" and i < lista.size():      # só desenha a cidade perto da hora da foto (mais rápido)
		m.get_viewport().disable_3d = t < int(lista[i][0]) - 6
	if i < lista.size() and t >= int(lista[i][0]):
		t = 0
		i += 1
		(lista[i - 1][1] as Callable).call()
