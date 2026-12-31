extends Node
## (30/12) rádio com as músicas do jogador. DROPS_MUSICAS=/pasta com mp3, ogg, wav e um mp3 estragado. DROPS_FOTO=/tmp/x.png tira foto do painel
func _ready() -> void:
	await get_tree().create_timer(1.0).timeout
	print("MINHAS achou ", Dados.minhas.map(func(q): return q[1]))
	var ruim := Dados.minhas.is_empty()
	Dados.faixa = Dados.MUSICAS.size() - 1
	Dados.musica_ligada = true
	Dados._carregar_faixa(true)
	var vistas := {}
	for i in Dados.lista_musicas().size() + 1:
		var t0 := Time.get_ticks_usec()
		Dados.proxima_musica()
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		await get_tree().create_timer(1.2).timeout
		vistas[Dados.nome_musica()] = true
		print("MINHAS toca '", Dados.nome_musica(), "' tocando ", Dados.musica.playing, " ", Dados.musica.stream.get_length() if Dados.musica.stream else -1.0, " s, troca ", snappedf(ms, 0.1), " ms")
		ruim = ruim or not Dados.musica.playing
	for i in 6: Dados.proxima_musica()      # clicando rápido: fica só a última
	await get_tree().create_timer(1.0).timeout
	print("MINHAS clicando rápido: '", Dados.nome_musica(), "' tocando ", Dados.musica.playing)
	Dados.tocar_musica(false)
	Dados.tocar_musica(true)
	await get_tree().create_timer(0.5).timeout
	ruim = ruim or not Dados.musica.playing
	var ant := Dados.nome_musica()
	Dados.achar_minhas()
	print("MINHAS olhou de novo: continua ", ant == Dados.nome_musica())
	if OS.has_environment("DROPS_FOTO"):
		var cl := CanvasLayer.new(); add_child(cl)
		var x := 60.0
		for comp in [false, true]:
			var p := Dados.painel_musica(comp); cl.add_child(p); p.position = Vector2(x, 60); p.visible = true; x += 420.0
		await get_tree().create_timer(2.0).timeout
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO"))
	print("MINHAS ", "RUIM" if ruim else "OK")
	get_tree().quit()
