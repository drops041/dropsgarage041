class_name RoncoMotor
extends Node3D
## (31/12) MOTOR DE VERDADE, COM CÂMBIO. Cada tipo de motor é uma gravação profissional (microfone no escape, carro puxando em cada
## marcha): 4 cilindros, V8, 6 cilindros e diesel, em faixas de giro COM e SEM o pé. Ficam em audio/motor/real/<voz>.res; a licença
## deixa vender o jogo mas não deixa publicar o som solto, então NÃO vão pro GitHub (sem elas toca o conjunto antigo, on_/off_).
## As faixas de um motor têm o mesmo cilindro explodindo no mesmo lugar: tocam juntas e somam sem brigar. O giro vem da VELOCIDADE e da
## MARCHA (relações de um câmbio de 5 de verdade): sobe até perto do corte, corta na troca, cai pro giro da próxima e puxa de novo.
## Como as faixas foram feitas: ferramentas/som/motor_real/.
const PASTA := "res://audio/motor/"
const FAIXAS := [["0900", 924.0], ["1800", 1588.0], ["2700", 2553.0], ["3600", 3490.0], ["4700", 4291.0], ["6000", 5959.0], ["7500", 7181.0]]
const RPM_BASE := 1800.0
const LENTA := 920.0
const CORTE := 6900.0
const REL := [3.45, 1.94, 1.29, 0.97, 0.81]      # câmbio de 5 marchas
const T_TROCA := 0.24                            # pé na embreagem (s)
const VOZES := {"v8": ["monaro", "f150", "rs6"], "seis": ["opala", "e36", "polar"]}      # diesel e elétrico saem da ficha do motor; o resto é 4 cilindros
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
var _carga := 0.0                  # quanto a turbina encheu (0..1)
var _pisando := false              # pé embaixo (pra saber a hora que ele solta)
var _tu_solto := false             # o flutter tocando é de quando soltou o pé: pisou de novo, ele para
var _vol := -60.0
var _voz := ""
var _pedida := ""                  # voz carregando em segundo plano (trocou de carro)
var _giros := PackedFloat32Array()
var _sobe := 6000.0                # giro em que troca de marcha com o pé embaixo
var _pe := 0.0                     # quanto o motor está empurrando agora (0 na troca de marcha)
var _calma := 0.0                  # tempo mínimo entre trocas
var _calma_tus := 0.0
var _tw_tus: Tween
var _treme := 0.0                  # motor de verdade nunca fica cravado: treme uns 0,4% no giro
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
	_motor = _tocador(null, -60.0)
	_partida = _tocador(load(PASTA + "partida.wav"), -8.0)
	for i in 3:
		_tus["a"].append(load(PASTA + "flutter_a%d.wav" % (i + 1)))
	for i in 2:
		_tus["b"].append(load(PASTA + "flutter_b%d.wav" % (i + 1)))
	_espirro = _tocador(_tus["a"][0], -9.0)
	_espirro.bus = "VolMotor"                          # fora do filtro do motor: ele abafa o agudo do "tu"
	_espirro.max_polyphony = 1                         # nunca dois ao mesmo tempo
	for i in 3:
		_estouros.append(load(PASTA + "estouro%d.wav" % (i + 1)))
	_estouro = _tocador(_estouros[0], -6.0)
	_estouro.max_polyphony = 3


## o carro tem turbina? que motor ele tem? 'nivel' é a preparação (0 a 3)
func do_carro(d: Dictionary, nivel: int) -> void:
	var f := MotorDados.ficha(d)
	var tipo := str(f["tipo"])
	turbo = MotorDados.tem_turbina(d, nivel)
	turbina = 0.75 if nivel == 0 else 1.0
	if nivel >= 3 and tipo != "aspirado":
		turbina = 1.3
	_sobe = clampf(float(f["corte"]) - 300.0, 3400.0, 6600.0)
	var v := "quatro"
	if tipo in ["diesel", "eletrico"]:
		v = tipo
	else:
		for k in VOZES:
			if str(d.get("id", "")) in VOZES[k]:
				v = k
	_usar_voz(v)


func _usar_voz(v: String) -> void:
	if v == _voz:
		return
	var arq := PASTA + "real/%s.res" % v
	if not ResourceLoader.exists(arq):
		if v != "eletrico" and _voz != "antigo":
			_antigo()
		return
	if _voz != "":                                       # trocou de carro andando pelo jogo: carrega por trás, sem travar
		if _pedida != v:
			_pedida = v
			ResourceLoader.load_threaded_request(arq)
			return
		if ResourceLoader.load_threaded_get_status(arq) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
	_st = ResourceLoader.load_threaded_get(arq) if _pedida == v else load(arq)
	_pedida = ""
	_giros = _st.get_meta("giros")
	_por_voz(v)


func _antigo() -> void:
	_st = AudioStreamSynchronized.new()
	_st.stream_count = FAIXAS.size() * 2
	_giros = PackedFloat32Array()
	for i in FAIXAS.size():
		_giros.append(FAIXAS[i][1])
		_st.set_sync_stream(i * 2, _laco("on_%s.wav" % FAIXAS[i][0]))
		_st.set_sync_stream(i * 2 + 1, _laco("off_%s.wav" % FAIXAS[i][0]))
	_por_voz("antigo")


func _por_voz(v: String) -> void:
	_voz = v
	var tocava := _motor.playing
	_motor.stop()
	for i in _giros.size() * 2:
		_st.set_sync_stream_volume(i, -60.0)
	_motor.stream = _st
	if tocava:
		_motor.play()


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
	marcha = 0
	_vol = -60.0
	if com_partida and _voz != "eletrico":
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
	if _voz == "":
		_antigo()
	if not ligado:
		_vol = move_toward(_vol, -60.0, dt * 110.0)
		rpm = move_toward(rpm, 400.0, dt * 1500.0)
		if _motor.playing:
			_misturar()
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
	_soltou_o_pe(pe_gas)
	_gas = move_toward(_gas, pe_gas, dt * (6.0 if pe_gas > _gas else 7.0))
	_f = clampf(v / maxf(vmax, 5.0), 0.0, 1.05)
	if _voz == "eletrico":
		_eletrico(dt, queima)
		return
	_t_troca -= dt
	_calma -= dt
	_calma_tus -= dt
	var alvo := LENTA
	var rapidez := 30.0                                     # embreagem solta: o giro é o da roda, na hora
	if queima > 0.08:                                       # burnout: giro lá em cima, balançando perto do corte
		marcha = 0
		_tq += dt
		alvo = lerpf(2600.0, _sobe - 200.0, minf(1.0, queima) * (0.35 + 0.65 * _gas)) + 170.0 * sin(_tq * 5.1) + 90.0 * sin(_tq * 13.7)
		rapidez = 7.0
	elif v < 1.2 or mao and v < 4.0:
		marcha = 0
		alvo = LENTA + (_sobe * 0.72 - LENTA) * pow(_gas, 1.2)      # parado: acelerada redonda, sem bater no corte
		rapidez = 6.0 if alvo > rpm else 3.6
	else:
		_escolher_marcha()
		alvo = maxf(_giro_da_roda(marcha), LENTA)
		if marcha == 0:                                     # saindo: a embreagem patina e segura o giro
			alvo = maxf(alvo, lerpf(LENTA, 2700.0, _gas) * (1.0 - smoothstep(5.0, 9.0, v) * 0.4))
			rapidez = 12.0 if v < 6.0 else 30.0
		if _t_troca > 0.0:
			rapidez = 13.0
	rpm = clampf(lerpf(rpm, alvo, 1.0 - exp(-dt * rapidez)), 600.0, _sobe + 350.0)
	# motor empurrando ou solto: na troca de marcha ele alivia de verdade
	_pe = move_toward(_pe, 0.0 if _t_troca > 0.0 else _gas, dt * 16.0)
	_carga = move_toward(_carga, _gas * smoothstep(1800.0, 3200.0, rpm) * maxf(smoothstep(0.03, 0.14, _f), smoothstep(0.2, 0.6, queima)), dt * (1.3 if _gas > 0.3 else 1.6))
	_vol = move_toward(_vol, _volume_do_giro(), dt * (60.0 if _vol < -25.0 else 45.0))
	_brilho(dt)
	_misturar()


## (31/12f) a turbina encheu e ele tirou o pé: o ar volta e faz o "stu-tu-tu". Toquinho no acelerador não enche a turbina, então não toca;
## logo depois de uma troca de marcha também não (já tocou ali)
func _soltou_o_pe(pe_gas: float) -> void:
	if pe_gas > 0.5:
		if _tu_solto and _espirro.playing and not _pisando:      # fechou de novo: o ar para de voltar
			if _tw_tus:
				_tw_tus.kill()
			_tw_tus = create_tween()
			_tw_tus.tween_property(_espirro, "volume_db", -50.0, 0.16)
			_tw_tus.tween_callback(_espirro.stop)
			_tu_solto = false
		_pisando = true
	elif pe_gas < 0.2 and _pisando:
		_pisando = false
		if _carga > 0.6 and _calma_tus <= -0.3:
			_soltar_espirro(-1.0)                                # com o pé fora o motor abaixa: 1 dB a menos pra parecer igual
			_tu_solto = true


func _volume_do_giro() -> float:
	return -17.5 + 9.0 * smoothstep(LENTA, _sobe, rpm) + 3.5 * _pe


func _brilho(dt: float) -> void:
	if _filtro:
		var x := clampf(0.35 + 0.35 * _pe + 0.3 * smoothstep(1200.0, 5200.0, rpm), 0.0, 1.0)
		var hz := 2600.0 * pow(5.5, x) if _voz != "antigo" else 1100.0 * pow(6.0, x)
		_filtro.cutoff_hz = lerpf(_filtro.cutoff_hz, hz, 1.0 - exp(-dt * 10.0))


## sobe marcha perto do corte com o pé embaixo (de pé leve, antes); reduz quando o giro cai ou quando pisa com o motor "morto"
func _escolher_marcha() -> void:
	if _calma > 0.0:
		return
	var g := _giro_da_roda(marcha)
	if marcha < REL.size() - 1 and _gas > 0.1 and g > lerpf(2700.0, _sobe, smoothstep(0.15, 0.85, _gas)):
		_trocar(marcha + 1)
	elif marcha > 0 and _gas > 0.6 and g < _sobe * 0.5 and _giro_da_roda(marcha - 1) < _sobe * 0.86:
		_trocar(marcha - 1)
	elif marcha > 0 and g < 1450.0:
		_trocar(marcha - 1)


## carro elétrico: uma marcha só, um apito baixinho que sobe com a velocidade
func _eletrico(dt: float, queima: float) -> void:
	marcha = 0
	var anda := maxf(_f, queima * 0.5)
	rpm = lerpf(rpm, 9000.0 * anda, 1.0 - exp(-dt * 14.0))
	_pe = move_toward(_pe, _gas, dt * 8.0)
	_vol = move_toward(_vol, lerpf(-60.0, -21.0, smoothstep(0.0, 0.12, anda)) + 7.0 * _pe + 4.0 * anda, dt * 60.0)
	if _filtro:
		_filtro.cutoff_hz = 9000.0
	_misturar()


## quanto da força chega na roda: na troca de marcha o motor desacopla um instante (o main usa na física)
func embreagem() -> float:
	return 0.35 if _t_troca > 0.0 and _voz != "eletrico" else 1.0


## (24/12) no dinamômetro quem manda no giro é o rolo: uma marcha só, da lenta até o corte
var _rolo := false
func no_rolo(dt: float, giro: float, pe_gas: float, f: float) -> void:
	if not ligado:
		ligar(false)
	_t_partida = 0.0
	_rolo = true
	if not _motor.playing and _motor.stream:
		_motor.play()
	rpm = clampf(maxf(giro, 600.0), 600.0, CORTE)
	if _voz == "":
		_antigo()
	var gas_antes := _gas
	_gas = pe_gas
	_pe = pe_gas
	_f = f
	_calma_tus -= dt
	# no rolo a turbina canta uma vez, quando ele tira o pé no fim da puxada
	_carga = move_toward(_carga, _gas * smoothstep(1700.0, 3000.0, rpm), dt * (1.1 if _gas > 0.3 else 0.6))
	if gas_antes > 0.45 and _gas <= 0.45:
		_soltar_espirro()
	var forte := smoothstep(0.1, 0.9, f)
	_vol = move_toward(_vol, -15.0 + 7.0 * forte + 4.0 * pe_gas, dt * (60.0 if _vol < -25.0 else 24.0))
	_brilho(dt)
	_misturar()


func sair_do_rolo() -> void:
	_rolo = false
	marcha = 0
	_gas = 0.0


## estouros no corte: 'n' seguidos
func pipocar(n: int) -> void:
	for i in n:
		get_tree().create_timer(0.09 * i + randf_range(0.0, 0.05)).timeout.connect(_soltar_estouro.bind(randf_range(-17.0, -12.0)))


func _giro_da_roda(m: int) -> float:
	return _f * _sobe * 0.95 * float(REL[m]) / float(REL[-1])


func _trocar(m: int) -> void:
	if m > marcha and _gas > 0.6:                        # flutter: aqui (subiu marcha com o pé embaixo) e quando solta o pé (_soltou_o_pe)
		_soltar_espirro(0.0, 0.42)
		_tu_solto = false
	marcha = m
	_t_troca = T_TROCA
	_calma = 0.55


## "stu-tu-tu", uma vez só. 'corta' = segundos até sumir (na troca de marcha é curto, senão invade a marcha seguinte)
func _soltar_espirro(menos := 0.0, corta := 0.0) -> void:
	if turbo and _carga > 0.5 and _calma_tus <= 0.0:
		_calma_tus = 0.8
		var lista: Array = _tus["b" if turbina > 1.1 else "a"]
		_ultimo = (_ultimo + randi_range(1, maxi(1, lista.size() - 1))) % lista.size()      # nunca o mesmo duas vezes seguidas
		if _tw_tus:
			_tw_tus.kill()
		_espirro.stream = lista[_ultimo]
		_espirro.volume_db = lerpf(-24.0, -17.0, clampf(_carga, 0.0, 1.0)) + menos + volume + (-1.5 if turbina < 0.9 else 0.0)
		_espirro.pitch_scale = randf_range(0.97, 1.03)               # quase sem mexer: é o som que o dono aprovou
		_espirro.play()
		if corta > 0.0:
			_tw_tus = create_tween()
			_tw_tus.tween_interval(corta)
			_tw_tus.tween_property(_espirro, "volume_db", -50.0, 0.22)
			_tw_tus.tween_callback(_espirro.stop)
		flutters += 1
	_carga *= 0.35


func _soltar_estouro(db: float) -> void:
	_estouro.stream = _estouros[randi() % _estouros.size()]
	_estouro.volume_db = db + volume
	_estouro.pitch_scale = randf_range(0.85, 1.25)
	_estouro.play()


func _misturar() -> void:
	_treme = lerpf(_treme, randf_range(-1.0, 1.0), 0.22)
	_motor.pitch_scale = clampf(rpm / RPM_BASE * (1.0 + 0.009 * _treme), 0.05, 6.0)
	_motor.volume_db = _vol + volume + 0.9 * _treme
	var x := clampf(_pe * 1.25, 0.0, 1.0) * PI / 2.0
	var on := sin(x)
	var off := cos(x) * 0.56                                 # sem o pé o motor fala mais baixo
	var n := _giros.size()
	var lr := log(maxf(rpm, 1.0))
	for i in n:
		var c := log(_giros[i])
		var g := 0.0
		if lr < c:
			g = 1.0 if i == 0 else clampf((lr - log(_giros[i - 1])) / (c - log(_giros[i - 1])), 0.0, 1.0)
		else:
			g = 1.0 if i == n - 1 else clampf(1.0 - (lr - c) / (log(_giros[i + 1]) - c), 0.0, 1.0)
		g = 0.85 * g + 0.15 * sin(g * PI / 2.0)               # vizinhas na mesma fase: somam em linha reta
		_st.set_sync_stream_volume(i * 2, linear_to_db(maxf(g * on, 0.001)))
		_st.set_sync_stream_volume(i * 2 + 1, linear_to_db(maxf(g * off, 0.001)))
