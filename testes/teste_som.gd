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
	while t < 21.0:
		var dt := get_process_delta_time()
		t += dt
		var gas := 0.0
		if t > 3.4 and t < 3.9 or t > 4.7 and t < 5.3: gas = 1.0        # duas aceleradas
		elif t > 6.3 and t < 8.0: gas = 1.0                                 # segura no corte
		elif t > 9.5 and t < 17.5: gas = 1.0                                # arrancada
		if t > 9.5 and t < 17.5: vel = move_toward(vel, 45.0, dt * 6.5)
		elif t > 17.5: vel = move_toward(vel, 0.0, dt * 11.0)
		r.atualizar(dt, vel, 45.0, gas)
		pico = maxf(pico, AudioServer.get_bus_peak_volume_left_db(0, 0))
		await get_tree().process_frame
	grava.set_recording_active(false)
	print("ronco: pico ", pico, " dB")
	grava.get_recording().save_to_wav(pasta + "/ronco.wav")
	get_tree().quit()
