class_name Medidor
## (29/12) QUEM FEZ O ENGASGO: cada montagem do mapa anota quanto demorou. Se o quadro passar de 50 ms, o log do jogo diz o
## lugar e o que estava sendo montado (só o log do PC; não manda nada pra internet)
static var itens: Array = []          # [nome, ms, quadro]
static var avisos := 0
static var _pipe := 0


static func ja() -> int:
	return Time.get_ticks_usec()


static func fim(nome: String, t0: int) -> void:
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	if ms > 2.0:
		itens.append([nome, ms, Engine.get_process_frames()])


## chamado todo quadro pelo Dados
static func quadro(dt: float, onde: String) -> void:
	var q := Engine.get_process_frames()
	var pipe := 0
	for k in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW]:
		pipe += int(RenderingServer.get_rendering_info(k))
	var novos := pipe - _pipe
	_pipe = pipe
	if dt > 0.05 and avisos < 150:
		avisos += 1
		var t := []
		for i in itens:
			t.append("%s %.0f ms" % [i[0], i[1]])
		print("engasgo de %.0f ms em %s: %s%s" % [dt * 1000.0, onde, ", ".join(t) if not t.is_empty() else "nada nosso", " | shaders novos %d" % novos if novos > 0 else ""])
	itens = itens.filter(func(i): return q - int(i[2]) < 1)
