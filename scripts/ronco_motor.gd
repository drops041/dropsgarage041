class_name RoncoMotor
extends Node3D
## (23/12) RONCO ESPORTIVO — gravações de motor de verdade (CC0, ver LEIA-ME) em 7 faixas de giro, cada uma COM e
## SEM o pé no acelerador. Todas foram esticadas pra mesma nota (1800 rpm) e tocam juntas; o giro muda o
## pitch_scale e a mistura entre as duas faixas vizinhas, então o timbre muda como num motor (e não só a "voz").
## Câmbio de 5 marchas simulado, corte de giro parado, espirro da turbina ao tirar o pé, pipoco no escape.

const PASTA := "res://audio/motor/"
const FAIXAS := [["0900", 924.0], ["1800", 1588.0], ["2700", 2553.0], ["3600", 3490.0], ["4700", 4291.0], ["6000", 5959.0], ["7500", 7181.0]]
const RPM_BASE := 1800.0
const LENTA := 920.0
const CORTE := 6900.0
const MARCHAS := [0.2, 0.36, 0.55, 0.77, 1.0]   # fração da velocidade máxima em que cada marcha chega no corte

var rpm := LENTA
var marcha := 0
var ligado := false
var volume := 0.0                  # dB a mais (câmera de dentro, abertura...)
var turbo := true
var _st: AudioStreamSynchronized
var _motor: AudioStreamPlayer3D
var _partida: AudioStreamPlayer3D
var _estouro: AudioStreamPlayer3D
var _espirro: AudioStreamPlayer3D
var _estouros: Array[AudioStream] = []
var _gas := 0.0                    # pé suave 0..1
var _t_troca := 0.0                # >0: no meio da troca (embreagem)
var _t_partida := 0.0
var _t_pipoco := 0.0
var _carga := 0.0                  # quanto a turbina encheu (0..1)
var _cortando := false
var _vol := -60.0


static func existe() -> bool:
	return ResourceLoader.exists(PASTA + "on_3600.wav")


static func _laco(arq: String) -> AudioStreamWAV:
	var w := (load(PASTA + arq) as AudioStreamWAV).duplicate() as AudioStreamWAV
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = roundi(w.get_length() * w.mix_rate)
	return w


func _ready() -> void:
	_st = AudioStreamSynchronized.new()
	_st.stream_count = FAIXAS.size() * 2
	for i in FAIXAS.size():
		_st.set_sync_stream(i * 2, _laco("on_%s.wav" % FAIXAS[i][0]))
		_st.set_sync_stream(i * 2 + 1, _laco("off_%s.wav" % FAIXAS[i][0]))
		_st.set_sync_stream_volume(i * 2, -60.0)
		_st.set_sync_stream_volume(i * 2 + 1, -60.0)
	_motor = _tocador(_st, -60.0)
	_partida = _tocador(load(PASTA + "partida.wav"), -8.0)
	_espirro = _tocador(load(PASTA + "espirro.wav"), -9.0)
	for i in 3:
		_estouros.append(load(PASTA + "estouro%d.wav" % (i + 1)))
	_estouro = _tocador(_estouros[0], -6.0)
	_estouro.max_polyphony = 3


func _tocador(st: AudioStream, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = st
	p.volume_db = db
	p.unit_size = 10.0
	p.max_db = 3.0
	p.attenuation_filter_cutoff_hz = 20500.0   # sem abafar: a câmera anda logo atrás do escape
	add_child(p)
	return p


## chave no contato: arranque de verdade e o motor assume quando o arranque acaba (ou já, se você acelerar)
func ligar(com_partida := true) -> void:
	if ligado:
		return
	ligado = true
	rpm = 1150.0
	marcha = 0
	_vol = -60.0
	if com_partida:
		_t_partida = 2.0
		_partida.volume_db = -8.0 + volume   # (23/12) era -1: a partida saía bem mais alta que o motor
		_partida.play()
	else:
		_t_partida = 0.0


## desceu do carro: a pé o carro não é atualizado todo quadro, então o motor apaga sozinho
func desligar() -> void:
	ligado = false
	_partida.stop()
	if _motor.playing:
		var tw := create_tween().set_parallel()
		tw.tween_property(_motor, "volume_db", -60.0, 0.45)
		tw.tween_property(_motor, "pitch_scale", 0.25, 0.45)
		tw.chain().tween_callback(func(): if not ligado: _motor.stop())


func parar_ja() -> void:
	ligado = false
	_vol = -60.0
	for p in [_motor, _partida, _espirro, _estouro]:
		p.stop()


## todo quadro: velocidade (m/s), velocidade máxima, pé (0..1), freio de mão puxado
func atualizar(dt: float, vel: float, vmax: float, pe_gas: float, mao := false) -> void:
	if not ligado:
		_vol = move_toward(_vol, -60.0, dt * 110.0)
		rpm = move_toward(rpm, 400.0, dt * 1500.0)
		if _motor.playing:
			_misturar(0.0)
			if _vol <= -59.0:
				_motor.stop()
		return
	if _t_partida > 0.0:
		_t_partida -= dt
		if _t_partida > 0.0 and not (pe_gas > 0.1 and _t_partida < 1.2):
			return
		_t_partida = 0.0
		if _partida.playing:
			var tw := create_tween()
			tw.tween_property(_partida, "volume_db", -40.0, 0.5)
	if not _motor.playing:
		_motor.play()
	var v := absf(vel)
	var gas_antes := _gas
	_gas = move_toward(_gas, pe_gas, dt * (7.0 if pe_gas > _gas else 9.0))
	var alvo := LENTA
	if v < 1.2 or mao and v < 4.0:
		marcha = 0
		# parado (ou segurando no freio de mão): o giro sobe solto até o corte
		alvo = LENTA + (CORTE + 500.0 - LENTA) * pow(_gas, 0.8)
		if rpm >= CORTE - 20.0:
			if not _cortando:
				_cortando = true
				_soltar_estouro(-9.0)
		if _cortando:
			alvo = CORTE - 900.0
			if rpm < CORTE - 650.0:
				_cortando = false
	else:
		_cortando = false
		var f := clampf(v / maxf(vmax, 5.0), 0.0, 1.05)
		var roda := func(m: int) -> float: return CORTE * f / float(MARCHAS[m])   # giro que a roda pede nessa marcha
		if _t_troca <= 0.0:
			var sobe := lerpf(3300.0, CORTE - 250.0, clampf(_gas * 1.15, 0.0, 1.0))
			var desce := lerpf(1500.0, 3100.0, clampf(_gas, 0.0, 1.0))
			var giro: float = roda.call(marcha)
			if giro > sobe and marcha < MARCHAS.size() - 1:
				_trocar(marcha + 1)
			elif giro < desce and marcha > 0:
				marcha -= 1
				_t_troca = 0.12
		alvo = maxf(roda.call(marcha), LENTA + 500.0 * _gas)
		if marcha == 0 and v < 5.0:                       # saindo: embreagem patinando segura o giro lá em cima
			alvo = maxf(alvo, lerpf(LENTA, 3600.0, _gas))
	_t_troca -= dt
	var ritmo := 9000.0 if alvo > rpm else 6500.0
	if _t_troca > 0.0:
		ritmo = 16000.0
	rpm = move_toward(rpm, alvo, dt * ritmo)
	# turbina: enche com pé e giro; tirou o pé (ou trocou de marcha) cheia = espirra
	_carga = move_toward(_carga, _gas * smoothstep(2200.0, 4200.0, rpm), dt * 1.8)
	if gas_antes > 0.45 and _gas <= 0.45 or (_t_troca > 0.0 and _carga > 0.55):
		_soltar_espirro()
	# pipoco: tirou o pé com giro alto
	_t_pipoco -= dt
	if _gas < 0.1 and rpm > 3200.0 and v > 3.0 and _t_pipoco <= 0.0:
		_t_pipoco = randf_range(0.12, 0.7)
		_soltar_estouro(randf_range(-22.0, -13.0))
	var quer := lerpf(lerpf(-9.0, -13.0, smoothstep(1100.0, 2600.0, rpm)), -5.5, _gas) + 4.0 * smoothstep(1000.0, 6500.0, rpm)
	_vol = move_toward(_vol, quer, dt * (90.0 if _vol < -25.0 else 45.0))
	_misturar(_gas if _t_troca <= 0.0 else 0.15)


func _trocar(m: int) -> void:
	marcha = m
	_t_troca = 0.16
	if _gas > 0.6 and rpm > 5200.0:
		_soltar_estouro(-12.0)


func _soltar_espirro() -> void:
	if turbo and _carga > 0.35 and not _espirro.playing:
		_espirro.volume_db = lerpf(-20.0, -10.0, _carga) + volume
		_espirro.pitch_scale = randf_range(0.94, 1.08)
		_espirro.play()
	_carga *= 0.2


func _soltar_estouro(db: float) -> void:
	_estouro.stream = _estouros[randi() % _estouros.size()]
	_estouro.volume_db = db + volume
	_estouro.pitch_scale = randf_range(0.85, 1.25)
	_estouro.play()


func _misturar(gas: float) -> void:
	_motor.pitch_scale = clampf(rpm / RPM_BASE, 0.2, 4.5)
	_motor.volume_db = _vol + volume
	var lr := log(rpm)
	var on := sin(clampf(gas * 1.3, 0.0, 1.0) * PI / 2.0)
	var off := cos(clampf(gas * 1.3, 0.0, 1.0) * PI / 2.0)
	var n := FAIXAS.size()
	for i in n:
		var x := log(float(FAIXAS[i][1]))
		var g := 0.0
		if lr < x:
			g = 1.0 if i == 0 else sin(clampf((lr - log(float(FAIXAS[i - 1][1]))) / (x - log(float(FAIXAS[i - 1][1]))), 0.0, 1.0) * PI / 2.0)
		else:
			g = 1.0 if i == n - 1 else cos(clampf((lr - x) / (log(float(FAIXAS[i + 1][1])) - x), 0.0, 1.0) * PI / 2.0)
		_st.set_sync_stream_volume(i * 2, linear_to_db(maxf(g * on, 0.001)))
		_st.set_sync_stream_volume(i * 2 + 1, linear_to_db(maxf(g * off, 0.001)))
