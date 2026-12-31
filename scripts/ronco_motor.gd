class_name RoncoMotor
extends Node3D
## (23/12) RONCO ESPORTIVO — gravações de motor de verdade (CC0, ver LEIA-ME) em 7 faixas de giro, cada uma COM e
## SEM o pé no acelerador. Todas foram esticadas pra mesma nota (1800 rpm) e tocam juntas; o giro muda o
## pitch_scale e a mistura entre as duas faixas vizinhas, então o timbre muda como num motor (e não só a "voz").
## (23/12 noite) MAIS SUAVE E ACOMPANHANDO A VELOCIDADE: o giro ia até 6600 em toda marcha e largava a 3600, então
## a 20 km/h já berrava igual a 150. Agora o pico de cada marcha é um pouco mais alto que o da anterior, o volume e o
## brilho do som (filtro) sobem com a velocidade, a troca é cedo e macia, e estouro/espirro são raros e baixos.

const PASTA := "res://audio/motor/"
const FAIXAS := [["0900", 924.0], ["1800", 1588.0], ["2700", 2553.0], ["3600", 3490.0], ["4700", 4291.0], ["6000", 5959.0], ["7500", 7181.0]]
const RPM_BASE := 1800.0
const LENTA := 920.0
const CORTE := 6900.0
const TROCA := [0.15, 0.28, 0.42, 0.58, 1.0]     # fração da velocidade máxima em que cada marcha acaba (pé no fundo)
const PICO := [3700.0, 4050.0, 4400.0, 4750.0, 5700.0]   # giro nesse ponto: sobe junto com a velocidade
const BUS := "Motor"

var rpm := LENTA
var marcha := 0
var ligado := false
var volume := 0.0                  # dB a mais (câmera de dentro, abertura...)
var turbo := false                 # (30/12) só carro com turbina: de fábrica ou com o Estágio 3 (antes todo carro espirrava)
var turbina := 1.0                 # tamanho/força do flutter: 0,75 original, 1 mexido, acima disso turbina grande
var flutters := 0                  # quantos já soltou (pro teste)
var _st: AudioStreamSynchronized
var _motor: AudioStreamPlayer3D
var _partida: AudioStreamPlayer3D
var _estouro: AudioStreamPlayer3D
var _espirro: AudioStreamPlayer3D        # o "stu-tu-tu" (ferramentas/sons_faisca_turbo.py)
var _tus := {"a": [], "b": []}
var _ultimo := -1
var _estouros: Array[AudioStream] = []
var _gas := 0.0                    # pé suave 0..1
var _t_troca := 0.0                # >0: no meio da troca (embreagem)
var _t_partida := 0.0
var _t_pipoco := 0.0
var _carga := 0.0                  # quanto a turbina encheu (0..1)
var _vol := -60.0
var _giro := [LENTA, 0.0]          # giro com mola [rpm, rpm/s]: sobe e desce macio
var _tq := 0.0
var _f := 0.0                      # velocidade / velocidade máxima
static var _filtro: AudioEffectLowPassFilter


static func existe() -> bool:
	return ResourceLoader.exists(PASTA + "on_3600.wav")


static func _laco(arq: String) -> AudioStreamWAV:
	var w := (load(PASTA + arq) as AudioStreamWAV).duplicate() as AudioStreamWAV
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = roundi(w.get_length() * w.mix_rate)
	return w


static func _barramento() -> void:
	if AudioServer.get_bus_index(BUS) >= 0:
		return
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, BUS)
	Dados.criar_canais()
	AudioServer.set_bus_send(i, "VolMotor")           # o volume do motor (painel SOM)
	_filtro = AudioEffectLowPassFilter.new()
	_filtro.db = AudioEffectFilter.FILTER_6DB
	_filtro.cutoff_hz = 2000.0
	_filtro.resonance = 0.3
	AudioServer.add_bus_effect(i, _filtro)


func _ready() -> void:
	_barramento()
	_st = AudioStreamSynchronized.new()
	_st.stream_count = FAIXAS.size() * 2
	for i in FAIXAS.size():
		_st.set_sync_stream(i * 2, _laco("on_%s.wav" % FAIXAS[i][0]))
		_st.set_sync_stream(i * 2 + 1, _laco("off_%s.wav" % FAIXAS[i][0]))
		_st.set_sync_stream_volume(i * 2, -60.0)
		_st.set_sync_stream_volume(i * 2 + 1, -60.0)
	_motor = _tocador(_st, -60.0)
	_partida = _tocador(load(PASTA + "partida.wav"), -8.0)
	for i in 3:
		_tus["a"].append(load(PASTA + "flutter_a%d.wav" % (i + 1)))
	for i in 2:
		_tus["b"].append(load(PASTA + "flutter_b%d.wav" % (i + 1)))
	_espirro = _tocador(_tus["a"][0], -9.0)
	_espirro.bus = "VolMotor"                          # fora do filtro do motor: ele abafa o agudo do "tu"
	_espirro.max_polyphony = 2
	for i in 3:
		_estouros.append(load(PASTA + "estouro%d.wav" % (i + 1)))
	_estouro = _tocador(_estouros[0], -6.0)
	_estouro.max_polyphony = 3


## (30/12) o carro tem turbina? 'nivel' é a preparação do motor (0 a 3)
func do_carro(d: Dictionary, nivel: int) -> void:
	var tipo := str(MotorDados.ficha(d)["tipo"])
	turbo = MotorDados.tem_turbina(d, nivel)
	turbina = 0.75 if nivel == 0 else 1.0
	if nivel >= 3 and tipo != "aspirado":
		turbina = 1.3


func _tocador(st: AudioStream, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = st
	p.volume_db = db
	p.unit_size = 10.0
	p.max_db = 3.0
	p.bus = BUS
	p.attenuation_filter_cutoff_hz = 20500.0   # sem abafar: a câmera anda logo atrás do escape
	add_child(p)
	return p


## chave no contato: arranque de verdade e o motor assume quando o arranque acaba (ou já, se você acelerar)
func ligar(com_partida := true) -> void:
	if ligado:
		return
	ligado = true
	rpm = 1150.0
	_giro = [1150.0, 0.0]
	marcha = 0
	_vol = -60.0
	if com_partida:
		_t_partida = 2.0
		_partida.volume_db = -13.0 + volume   # (23/12) no nível do motor em marcha lenta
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


## todo quadro: velocidade (m/s), velocidade máxima, pé (0..1), freio de mão puxado, pneu patinando (0..1, burnout)
func atualizar(dt: float, vel: float, vmax: float, pe_gas: float, mao := false, queima := 0.0) -> void:
	if not ligado:
		_vol = move_toward(_vol, -60.0, dt * 110.0)
		rpm = move_toward(rpm, 400.0, dt * 1500.0)
		_giro = [rpm, 0.0]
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
	_gas = move_toward(_gas, pe_gas, dt * (2.8 if pe_gas > _gas else 4.0))
	_f = clampf(v / maxf(vmax, 5.0), 0.0, 1.05)
	var alvo := LENTA
	var macio := 7.0                                       # mola do giro (rad/s): quanto maior, mais rápido responde
	if queima > 0.08:                                       # (31/12) burnout: giro lá em cima, balançando perto do corte
		marcha = 0
		_tq += dt
		alvo = lerpf(2600.0, 5750.0, minf(1.0, queima) * (0.35 + 0.65 * _gas)) + 170.0 * sin(_tq * 5.1) + 90.0 * sin(_tq * 13.7)
		macio = 6.0
	elif v < 1.2 or mao and v < 4.0:
		marcha = 0
		alvo = LENTA + 3300.0 * pow(_gas, 1.2)              # parado: acelerada redonda, sem bater no corte
		macio = 5.0 if _gas > 0.05 else 4.0
	else:
		# marcha pela velocidade; de pé leve troca mais cedo. Volta marcha só bem abaixo do ponto em que subiu
		var cedo := lerpf(0.68, 1.0, clampf(_gas * 1.2, 0.0, 1.0))
		if _t_troca <= 0.0:
			if marcha < TROCA.size() - 1 and _f > float(TROCA[marcha]) * cedo:
				_trocar(marcha + 1)
			elif marcha > 0 and _f < float(TROCA[marcha - 1]) * 0.6:
				_trocar(marcha - 1)
		alvo = maxf(_giro_da_roda(marcha), LENTA + 150.0 * _gas)
		if marcha == 0:                                     # saindo: embreagem segura o giro só um pouco acima da lenta
			alvo = maxf(alvo, lerpf(LENTA, 2000.0, _gas) * (1.0 - 0.25 * smoothstep(4.0, 8.0, v)))
	_t_troca -= dt
	CorpoVivo.mola(_giro, alvo, 11.0 if _t_troca > 0.0 else macio, dt)
	rpm = clampf(_giro[0], 600.0, CORTE)
	# turbina: enche com o pé no fundo e giro; soltou o pé, o ar volta e faz "stu-tu-tu"
	_carga = move_toward(_carga, _gas * smoothstep(1700.0, 3000.0, rpm) * maxf(smoothstep(0.03, 0.14, _f), smoothstep(0.2, 0.6, queima)), dt * (1.1 if _gas > 0.3 else 0.6))
	if gas_antes > 0.45 and _gas <= 0.45:
		_soltar_espirro()
	# pipoco: raro, só tirando o pé em velocidade
	_t_pipoco -= dt
	if _gas < 0.1 and gas_antes >= 0.1 and rpm > 4000.0 and _f > 0.3 and _t_pipoco <= 0.0:
		_t_pipoco = randf_range(4.0, 9.0)
		_soltar_estouro(randf_range(-27.0, -21.0))
	# volume: quem manda é a velocidade; o pé dá só um tempero
	var andando := maxf(smoothstep(0.0, 0.8, _f), 0.62 * queima)
	var quer := -14.0 + 5.5 * andando + 2.0 * _gas + 1.5 * smoothstep(1200.0, 5000.0, rpm)
	if _t_troca > 0.0:
		quer -= 2.0
	_vol = move_toward(_vol, quer, dt * (60.0 if _vol < -25.0 else 14.0))
	if _filtro:
		var brilho := clampf(0.6 * andando + 0.2 * _gas + 0.2 * smoothstep(1200.0, 5200.0, rpm), 0.0, 1.0)
		_filtro.cutoff_hz = lerpf(_filtro.cutoff_hz, 1100.0 * pow(6.0, brilho), 1.0 - exp(-dt * 6.0))   # 1,1 kHz -> 6,6 kHz
	_misturar(_gas * lerpf(0.55, 0.85, andando) * (0.45 if _t_troca > 0.0 else 1.0))


## (24/12) no dinamômetro quem manda no giro é o rolo: uma marcha só, da lenta até o corte
var _rolo := false
func no_rolo(dt: float, giro: float, pe_gas: float, f: float) -> void:
	if not ligado:
		ligar(false)
	_t_partida = 0.0
	_rolo = true
	if not _motor.playing:
		_motor.play()
	rpm = clampf(maxf(giro, 600.0), 600.0, CORTE)
	_giro = [rpm, 0.0]
	var gas_antes := _gas
	_gas = pe_gas
	_f = f
	# (31/12) no rolo a turbina também canta quando ele tira o pé
	_carga = move_toward(_carga, _gas * smoothstep(1700.0, 3000.0, rpm), dt * (1.1 if _gas > 0.3 else 0.6))
	if gas_antes > 0.45 and _gas <= 0.45:
		_soltar_espirro()
	var forte := smoothstep(0.1, 0.9, f)
	var quer := -13.0 + 7.0 * forte * pe_gas + 2.0 * forte
	_vol = move_toward(_vol, quer, dt * (60.0 if _vol < -25.0 else 16.0))
	if _filtro:
		_filtro.cutoff_hz = lerpf(_filtro.cutoff_hz, 1100.0 * pow(6.5, clampf(forte * 0.6 + pe_gas * 0.4, 0.0, 1.0)), 1.0 - exp(-dt * 6.0))
	_misturar(pe_gas * lerpf(0.6, 0.95, forte))


func sair_do_rolo() -> void:
	_rolo = false
	marcha = 0
	_gas = 0.0


## estouros no corte: 'n' seguidos
func pipocar(n: int) -> void:
	for i in n:
		get_tree().create_timer(0.09 * i + randf_range(0.0, 0.05)).timeout.connect(_soltar_estouro.bind(randf_range(-17.0, -12.0)))


func _giro_da_roda(m: int) -> float:
	return float(PICO[m]) * _f / float(TROCA[m])


func _trocar(m: int) -> void:
	if m > marcha and _gas > 0.6:                        # subiu marcha acelerando: solta o pé por um instante e o turbo canta
		_soltar_espirro(-4.0)
	marcha = m
	_t_troca = 0.28


## "stu-tu-tu". 'menos' = dB a menos (na troca de marcha é mais baixo que soltando o pé de vez)
func _soltar_espirro(menos := 0.0) -> void:
	if turbo and _carga > 0.35:
		var lista: Array = _tus["b" if turbina > 1.1 else "a"]
		_ultimo = (_ultimo + randi_range(1, maxi(1, lista.size() - 1))) % lista.size()      # nunca o mesmo duas vezes seguidas
		_espirro.stream = lista[_ultimo]
		_espirro.volume_db = lerpf(-15.0, -5.0, clampf(_carga, 0.0, 1.0)) + menos + volume + (-1.5 if turbina < 0.9 else 0.0)
		_espirro.pitch_scale = randf_range(0.97, 1.03)               # quase sem mexer: é o som que o dono aprovou
		_espirro.play()
		flutters += 1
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
