extends PanelContainer
## (30/12) botão CÂMERA da rua: câmera normal ou primeira pessoa, qualidade do gráfico e hora do dia.
## Na garagem ('so_tela') aparece só o gráfico, a hora e a oficina (lá não tem câmera pra escolher).
var dono: Node                    # o main (tem primeira_pessoa e mudar_camera)
var _modos := {}
var _graf := {}
var _hora_b: Button
var _sala_b: Button


func _init(main: Node = null) -> void:
	dono = main
	add_theme_stylebox_override("panel", PainelMusica.estilo())
	visible = false
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	if dono:
		_titulo(col, "CÂMERA")
		var l := HBoxContainer.new()
		l.add_theme_constant_override("separation", 6)
		col.add_child(l)
		for par in [[false, "NORMAL"], [true, "1ª PESSOA"]]:
			var b := PainelMusica.botao(l, par[1], 104)
			var sim: bool = par[0]
			b.pressed.connect(func(): dono.mudar_camera(sim); atualiza())
			_modos[sim] = b
	_titulo(col, "GRÁFICO")
	var g := HBoxContainer.new()
	g.add_theme_constant_override("separation", 6)
	col.add_child(g)
	for par in ([["leve", "LEVE"], ["alto", "ALTO"]] if Dados.celular() else [["leve", "LEVE"], ["alto", "ALTO"], ["ultra", "ULTRA"]]):
		var b := PainelMusica.botao(g, par[1], 66)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var q: String = par[0]
		b.pressed.connect(func(): _graficos(q))
		_graf[q] = b
	_hora_b = PainelMusica.botao(col, "", 214)
	_hora_b.pressed.connect(func():
		Hora.proxima()
		Dados.salvar()
		_aplicar())
	if dono == null:
		_sala_b = PainelMusica.botao(col, "", 214)
		_sala_b.pressed.connect(_sala)
	if Dados.celular():               # (28/12) no celular não dá pra abrir a pasta do log: copia e cola na conversa
		var rel := PainelMusica.botao(col, "COPIAR RELATÓRIO", 214)
		rel.pressed.connect(func():
			DisplayServer.clipboard_set(Dados.relatorio())
			rel.text = "COPIADO! COLA NA CONVERSA")
	visibility_changed.connect(atualiza)


func _ready() -> void:
	atualiza()


func _titulo(pai: Node, t: String) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", Color("ffd400"))
	pai.add_child(l)


func atualiza() -> void:
	for sim in _modos:
		PainelMusica.marcar(_modos[sim], dono.primeira_pessoa == sim)
	for q in _graf:
		PainelMusica.marcar(_graf[q], Dados.graficos == q)
	_hora_b.text = "HORA: " + str(Hora.NOMES[Dados.hora])
	if _sala_b:
		_sala_b.text = "OFICINA: " + ("ANTIGA" if Dados.sala_garagem == "antiga" else "NOVA")


func _aplicar() -> void:
	atualiza()
	var cena := get_tree().current_scene
	if cena and cena.has_method("aplicar_graficos"):
		cena.aplicar_graficos()


func _graficos(q: String) -> void:
	if Dados.graficos == q:
		return
	Dados.nivel_ultra = 2   # começa do meio; sobrando placa o vigia sobe sozinho (começar do cheio engasgava)
	Dados.graficos = q
	Dados.graf_auto = q == "ultra"      # escolheu o ALTO de propósito: o vigia não troca sozinho
	Dados._teto_vigia = -1
	Dados.nivel_depois = -1
	Dados.salvar()
	_aplicar()


## (v41) troca a oficina da garagem: a nova (com textura) ou a antiga (sala escura); recarrega a garagem
func _sala() -> void:
	Dados.sala_garagem = "antiga" if Dados.sala_garagem != "antiga" else "nova"
	Dados.salvar()
	atualiza()
	var cena := get_tree().current_scene
	if cena and cena.scene_file_path.ends_with("garagem.tscn"):
		get_tree().reload_current_scene.call_deferred()
