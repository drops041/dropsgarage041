extends RefCounted
## (30/12) faísca e flutter: anda baixo, médio e alto e conta quando raspa; passa na lombada; mede o custo. DROPS_TESTE=faisca
var m: Node
var n := 0
var soma := {}
var fase := 0
var t0 := 0
var gasto := 0
var vezes := 0
const FASES := [["saveirog5", 12.0], ["saveirog5", 18.0], ["saveirog5", 0.0], ["uno", 18.0], ["uno", 6.0], ["corsa", 21.0], ["corsa", 10.0], ["hilux", 0.0]]

func _init(main: Node) -> void:
	m = main

func passo() -> void:
	n += 1
	if n == 5: m.intro = 0.0
	if n < 30: return
	var k := (n - 30) % 420
	if k == 0:
		if fase >= FASES.size():
			print("fa custo médio da conta: %.0f us por passo" % (float(gasto) / maxf(1.0, vezes)))
			_flutter()
			m.get_tree().quit()
			return
		Dados.idx = Dados.indice_de(FASES[fase][0])
		m._criar_carro(m.carro.global_position, m.carro.rotation.y)
		var r: float = minf(FASES[fase][1], m.AR_MAX)
		m.rebaixo = r; m.rebaixo_t = r; m.ar_alvo = r; m.ar_alvo_t = r
		soma = {"raspa": 0, "maior": 0.0, "q": 0, "trechos": 0, "antes": false}
	if k > 60 and k < 400:                       # faz de conta que anda: 12 m/s, sem depender da rua
		var a := Time.get_ticks_usec()
		m.faisca.passo(1.0 / 60.0, 12.0 if k < 330 else maxf(0.0, 12.0 - (k - 330) * 0.17), 0.0, 0.0)
		gasto += Time.get_ticks_usec() - a
		vezes += 1
		soma["q"] += 1
		if m.faisca.emitting:
			soma["raspa"] += 1
			if not soma["antes"]: soma["trechos"] += 1
		soma["antes"] = m.faisca.emitting
		soma["maior"] = maxf(soma["maior"], m.faisca.forca)
	if k == 405:
		print("fa %-10s rebaixo %4.1f: raspando %3d%% do tempo, %d trechos, força até %.2f" % [FASES[fase][0], m.rebaixo, 100 * soma["raspa"] / soma["q"], soma["trechos"], soma["maior"]])
		fase += 1

func _flutter() -> void:
	for par in [["golfgti", 0], ["saveirog5", 0], ["saveirog5", 3], ["hilux", 0], ["id4", 0], ["rs6", 2]]:
		var d: Dictionary = Dados.carros[Dados.indice_de(par[0])]
		var r := RoncoMotor.new()
		m.add_child(r)
		r.do_carro(d, par[1])
		r.ligar(false)
		var v := 0.0
		var txt := []
		var antes := 0
		for q in 60 * 14:                         # acelera 12 s (as trocas) e solta o pé
			var gas := 1.0 if q < 60 * 12 else 0.0
			v = minf(v + 3.4 / 60.0, 42.0) if gas > 0.0 else v - 0.05
			r.atualizar(1.0 / 60.0, v, 45.0, gas)
			if r.flutters > antes:
				antes = r.flutters
				txt.append("%.1fs %d km/h" % [q / 60.0, int(v * 3.6)])
		print("fa flutter %-10s estágio %d turbo=%s tamanho %.2f: %s" % [par[0], par[1], r.turbo, r.turbina, ", ".join(txt)])
		r.queue_free()
	# (31/12f) soltar o pé: [nome, velocidade, lista de (segundos, pé)], quantos flutters tem que dar
	for c in [["acelera 3 s e solta", 18.0, [[3.0, 1.0], [2.0, 0.0]], 1], ["toquinhos de 0,25 s", 18.0, [[1.0, 0.0], [0.25, 1.0], [0.4, 0.0], [0.25, 1.0], [0.4, 0.0], [0.25, 1.0], [0.4, 0.0], [0.25, 1.0], [1.0, 0.0]], 0],
			["solta e pisa 3 vezes", 18.0, [[2.0, 1.0], [1.5, 0.0], [2.0, 1.0], [1.5, 0.0], [2.0, 1.0], [2.0, 0.0]], 3], ["solta 0,3 s depois da troca", -1.0, [], 1], ["parado sem andar", 0.0, [[2.0, 1.0], [2.0, 0.0]], 0]]:
		var r := RoncoMotor.new()
		m.add_child(r)
		r.do_carro(Dados.carros[Dados.indice_de("saveirog5")], 3)
		r.ligar(false)
		var v: float = c[1]
		if v < 0.0:                              # acelera até trocar, segura 0,3 s e solta
			v = 8.0
			while r.flutters == 0 and v < 40.0:
				v += 3.4 / 60.0
				r.atualizar(1.0 / 60.0, v, 45.0, 1.0)
			for q in 18: r.atualizar(1.0 / 60.0, v, 45.0, 1.0)
			for q in 90: r.atualizar(1.0 / 60.0, v, 45.0, 0.0)
		else:
			for q in 30: r.atualizar(1.0 / 60.0, v, 45.0, 0.0)
			for p in c[2]:
				for q in int(p[0] * 60.0): r.atualizar(1.0 / 60.0, v, 45.0, p[1])
		print("fa soltar %-28s flutters %d (certo %d) %s" % [c[0], r.flutters, c[3], "ok" if r.flutters == c[3] else "RUIM"])
		r.queue_free()
