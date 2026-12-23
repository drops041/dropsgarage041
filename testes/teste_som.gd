extends Node
## (23/12) grava o som que o jogo solta de verdade (barramento Master) pra conferir que não está mudo:
## DROPS_SOM=pasta -> filme.wav (abertura) e ronco.wav (partida, aceleradas, arrancada de 5 marchas, freada)
var grava: AudioEffectRecord

func _ready() -> void:
	var pasta := OS.get_environment("DROPS_SOM")
	grava = AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, grava)
	print("driver ", AudioServer.get_driver_name(), " volume_musica=", Dados.volume_musica, " ligada=", Dados.musica_ligada, " master=", AudioServer.get_bus_volume_db(0), " mudo=", AudioServer.is_bus_mute(0))
	await get_tree().create_timer(0.5).timeout
	Dados.musica.stream_paused = true
	# 1) filme
	var v := VideoStreamPlayer.new()
	v.stream = load("res://videos/abertura_drops.ogv")
	add_child(v)
	grava.set_recording_active(true)
	v.play()
	var pico := -200.0
	var t := 0.0
	while v.is_playing() and t < 20.0:
		pico = maxf(pico, AudioServer.get_bus_peak_volume_left_db(0, 0))
		t += get_process_delta_time()
		await get_tree().process_frame
	grava.set_recording_active(false)
	print("filme: pico ", pico, " dB em ", snappedf(t, 0.1), " s")
	grava.get_recording().save_to_wav(pasta + "/filme.wav")
	v.queue_free()
	# 2) ronco
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1.4, 5.0)
	cam.current = true
	var r := RoncoMotor.new()
	add_child(r)
	grava.set_recording_active(true)
	r.ligar()
	var vel := 0.0
	t = 0.0
	pico = -200.0
	var serie := []
	var prox := 0.0
	# partida, uma acelerada parado, anda de leve até 40 km/h, cruza, pé no fundo até 150, tira o pé, freia
	while t < 30.0:
		var dt := get_process_delta_time()
		t += dt
		var gas := 0.0
		if t > 3.4 and t < 4.2: gas = 1.0
		elif t > 6.0 and t < 9.0: gas = 0.45
		elif t >= 9.0 and t < 12.0: gas = 0.2
		elif t >= 12.0 and t < 23.0: gas = 1.0
		if t > 6.0 and t < 9.0: vel = move_toward(vel, 11.1, dt * 3.7)
		elif t >= 12.0 and t < 23.0: vel = move_toward(vel, 42.0, dt * lerpf(4.5, 1.8, vel / 42.0))
		elif t >= 25.0: vel = move_toward(vel, 0.0, dt * 9.0)
		elif t >= 23.0: vel = move_toward(vel, 0.0, dt * 2.0)
		r.atualizar(dt, vel, 45.0, gas)
		pico = maxf(pico, AudioServer.get_bus_peak_volume_left_db(0, 0))
		if t >= prox:
			prox += 1.0
			serie.append("%ds %dkm/h %dª %drpm" % [int(t), int(vel * 3.6), r.marcha + 1, int(r.rpm)])
		await get_tree().process_frame
	print("ronco série: ", serie)
	grava.set_recording_active(false)
	print("ronco: pico ", pico, " dB")
	grava.get_recording().save_to_wav(pasta + "/ronco.wav")
	get_tree().quit()
