extends Node
## (30/12) o jogo está ouvindo a música? Precisa de placa de som (no PC, ou pulseaudio com saída "null" na nuvem).
## Certo: "sem sinal 0", várias batidas, e só efeito tocando dá grave 0.
func _ready() -> void:
	await get_tree().create_timer(3.0).timeout
	Dados.volume_musica = 0.8
	Dados.faixa = 1
	Dados._carregar_faixa()
	await get_tree().create_timer(1.0).timeout
	var ruim := false
	for som: String in ["off", "trio"]:
		Dados.timbre_do_som(som)
		Dados.musica.play(20.0)
		var g := []
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 6000:
			await get_tree().process_frame
			if Time.get_ticks_msec() - t0 > 600:
				g.append(Dados.grave)
		var sobe := 0
		var embaixo := true
		for v: float in g:
			if embaixo and v > 0.6:
				sobe += 1
				embaixo = false
			elif v < 0.35:
				embaixo = true
		print("BATIDA som %s: grave %.2f a %.2f, %d batidas em 5,4 s, sem sinal %.1f s" % [som, g.min(), g.max(), sobe, Dados._sem_sinal])
		ruim = ruim or Dados._sem_sinal > 0.5 or sobe < 4
	Dados.musica.stop()
	await get_tree().create_timer(1.5).timeout
	Dados.musica.volume_db = -80.0
	Dados.musica.play(20.0)
	var p := AudioStreamPlayer.new()
	p.stream = load("res://audio/raspa_chao.wav")
	p.bus = &"Efeitos"
	add_child(p)
	p.play()
	await get_tree().create_timer(0.8).timeout
	print("BATIDA só efeito tocando: grave %.2f" % Dados.grave)
	ruim = ruim or Dados.grave > 0.2
	print("BATIDA ", "RUIM" if ruim else "OK")
	get_tree().quit()
