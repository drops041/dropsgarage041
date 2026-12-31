extends Node3D
## (31/12) grava o som do carro acelerando, igual no jogo. xvfb-run ... --write-movie /tmp/mov/x.wav --fixed-fps 60 testes/teste_ronco.tscn
## DROPS_SO=saveirog5:0,saveirog5:3,monaro:0 (carro:preparação). Sai também a lista de trocas de marcha e flutters.
const ROTEIRO := [[1.6, 0.0], [10.5, 1.0], [2.2, 0.0], [2.6, 1.0], [3.4, 0.0]]
var fila: PackedStringArray
var r: RoncoMotor
var d: Dictionary
var nivel := 0
var t := 0.0
var v := 0.0
var m_ant := 0
var tus := 0
var quem := ""
var linha := []

func _ready() -> void:
	fila = OS.get_environment("DROPS_SO").split(",") if OS.has_environment("DROPS_SO") else PackedStringArray(["saveirog5:0", "saveirog5:3", "monaro:0", "opala:0", "hilux:0"])
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1.6, 5.4)
	cam.make_current()
	r = RoncoMotor.new()
	add_child(r)
	_proximo()

func _proximo() -> void:
	if fila.is_empty():
		get_tree().quit()
		return
	quem = fila[0]
	fila.remove_at(0)
	var p := quem.split(":")
	d = Dados.carros[Dados.indice_de(p[0])]
	nivel = int(p[1])
	r.do_carro(d, nivel)
	if r._voz != "" and r._pedida != "":
		while r._pedida != "":
			OS.delay_msec(20)
			r.do_carro(d, nivel)
	r.ligado = false
	r.ligar(false)
	t = 0.0
	v = 0.0
	m_ant = 0
	tus = r.flutters
	linha = []

func _physics_process(dt: float) -> void:
	if d.is_empty():
		return
	t += dt
	var x := t
	var pe := -1.0
	for f in ROTEIRO:
		if x < f[0]:
			pe = f[1]
			break
		x -= f[0]
	if pe < 0.0:
		print("ro %-13s voz %-8s troca a %d rpm | %s | flutter %d" % [quem, r._voz, r._sobe, " ".join(linha), r.flutters - tus])
		_proximo()
		return
	var mt: Array = Dados.MOTOR[nivel]
	var vmax := float(d.get("vmax", 50)) * 0.9 * float(mt[3])
	var ac := 3400.0 * float(d.get("acc", 8.5)) / 8.5 * float(mt[2]) * 2.0 / 1150.0
	if pe > 0.0:
		v = minf(v + ac * 1.05 * r.embreagem() * dt, vmax)
	else:
		v = maxf(0.0, v - (1.2 + 0.0011 * v * v) * dt)
	r.atualizar(dt, v, vmax, pe)
	if r.marcha != m_ant:
		linha.append("%.1fs %dª %dkm/h" % [t, r.marcha + 1, v * 3.6])
		m_ant = r.marcha
