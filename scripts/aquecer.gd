extends RefCounted
## (30/12) PREPARAR ANTES DE SAIR: cada tipo de carro que aparecia pela primeira vez na rua fazia a placa preparar efeitos novos,
## e o jogo parava (medido no PC do dono: de 0,3 a 4,4 s, dirigindo). Agora isso acontece atrás da tela de carregamento:
##   1) toda vez: os carros em volta da Drops e o térreo da loja já nascem montados;
##   2) só quando os efeitos, os carros, a placa ou a qualidade mudam: um de cada carro passa na frente da câmera.
## Quem chama é o Carregando, com o jogo em pausa. Só no PC (no celular a memória não dá).
const ARQUIVO := "user://aquecido.txt"
const PERTO := 330.0


## o que, se mudar, obriga a placa a preparar tudo de novo
static func _assinatura() -> String:
	var t := "%s|%s|%s|%s|%d" % [Engine.get_version_info()["string"], RenderingServer.get_video_adapter_name(), "".join(OS.get_video_adapter_driver_info()),
		Dados.graficos, Dados.nivel_ultra]
	var arqs := ["res://scripts/pintura.gdshader", "res://scripts/carro_visual.gd"]
	for a in DirAccess.get_files_at("res://scripts/shaders"):
		if a.ends_with(".gdshader") or a.ends_with(".gdshaderinc"):
			arqs.append("res://scripts/shaders/" + a)
	arqs.sort()
	for a in arqs:
		t += "|" + FileAccess.get_md5(a)
	for c in Dados.carros:
		t += "|" + str(c["id"])
	return t.md5_text()


static func preparar(m: Node, tela: Node) -> void:
	if Dados.celular() or Dados.leve() or m.get("longe") == null or m.carro == null:
		return
	var arv := m.get_tree()
	arv.paused = true
	CarroVisual.de_uma_vez = true
	await _em_volta(m, tela, arv)
	CarroVisual.de_uma_vez = false
	var ass := _assinatura()
	if not FileAccess.file_exists(ARQUIVO) or FileAccess.get_file_as_string(ARQUIVO) != ass:
		await _um_de_cada(m, tela, arv)
		var f := FileAccess.open(ARQUIVO, FileAccess.WRITE)
		if f:
			f.store_string(ass)
	await _assentar(arv)
	arv.paused = false


static func _em_volta(m: Node, tela: Node, arv: SceneTree) -> void:
	var p: Vector3 = m.carro.global_position
	var fila: Array[Callable] = []
	for it in m.longe.itens:
		if int(it["estado"]) != AosPoucos.PRONTO and AosPoucos._plano(it["centro"], p) < PERTO:
			fila.append(m.longe._montar.bind(it))
	if m.concessionaria:
		fila.append_array(m.concessionaria.faltam_no_terreo(p))
	for i in fila.size():
		fila[i].call()
		tela.andar("Montando o mapa", 0.7 + 0.2 * (i + 1) / fila.size())
		await arv.process_frame


static func _um_de_cada(m: Node, tela: Node, arv: SceneTree) -> void:
	var cam: Camera3D = m.cam
	for i in Dados.carros.size():
		var d: Dictionary = Dados.carros[i]
		tela.andar("Preparando os carros (só na primeira vez)", float(i) / Dados.carros.size())
		var cfg: Dictionary = (d["padrao"] as Dictionary).duplicate(true)
		cfg["neon"] = "roxo"
		cfg["som"] = "off"
		cfg["acabamento"] = "brilho"
		var cv := CarroVisual.new()
		cv.enfeite = true
		m.add_child(cv)
		cv.montar(d, cfg, true)
		cv.global_transform = Transform3D(Basis(Vector3.UP, 0.6), cam.global_position - cam.global_basis.z * 6.0 + Vector3.DOWN * 0.8)
		await arv.process_frame
		await arv.process_frame
		cv.queue_free()


## espera a placa acabar o que está fazendo por trás: 8 quadros seguidos lisos (no máximo 5 segundos)
static func _assentar(arv: SceneTree) -> void:
	var ini := Time.get_ticks_msec()
	var ant := ini
	var lisos := 0
	while lisos < 8 and Time.get_ticks_msec() - ini < 5000:
		await arv.process_frame
		var ag := Time.get_ticks_msec()
		lisos = lisos + 1 if ag - ant < 45 else 0
		ant = ag
