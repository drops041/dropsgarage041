extends RefCounted
## (31/12) TURBINA EM TODOS OS CARROS: em cada um dos carros, original e no Estágio 3, acelera (com as trocas), solta o pé e conta o
## "stu-tu-tu"; depois no rolo do dinamômetro. No fim pega a turbina direto no balcão do 2º andar e instala. DROPS_TESTE=turbina
var m: Node
var n := 0
var passos: Array = []
var t := 0


func _init(main: Node) -> void:
	m = main


func passo() -> void:
	n += 1
	if n < 40:
		return
	if n == 40:
		m.intro = 0.0
		_todos()
		if not OS.has_environment("DROPS_CARRO"):
			OS.set_environment("DROPS_CARRO", "chevette")
		var A = load("res://testes/passos_andar.gd").new(m)
		var p: Array = A.jogo().slice(0, 9)                       # sobe com o carro no elevador
		passos = p + [
			[30, func(): m.descer()],
			[60, func(): A.pe_em(Vector3(-1.05, SegundoAndar.Y + 0.05, 27.2)); A.virar(0.0)],
			[30, func(): A.diz("balcão, lado da próxima"); A.pe_em(Vector3(-2.05, SegundoAndar.Y + 0.05, 27.2))],
			[30, func(): A.diz("balcão, lado da turbina"); print("tu etiquetas: ", m.oficina.cima._etiqueta.text.replace("\n", " / "), " | ", m.oficina.cima._etiqueta2.text.replace("\n", " / ")); m.oficina.interagir()],
			[20, func(): print("tu na mão: ", m.oficina.cima.na_mao, " nível ", m.oficina.cima._nivel_mao); A.perto_carro(str(m.dados["id"]) != "fusca")],
			[20, func(): A.diz("no carro"); m.oficina.interagir()],
			[340, func(): print("tu instalou: motor ", Dados.cfg().get("motor", 0), " turbina no cofre ", m.visual.find_child("Turbina", true, false) != null, " capô fecha ", not m.visual.aberto("frente")); A.pe_em(Vector3(-2.05, SegundoAndar.Y + 0.05, 27.2))],
			[30, func(): A.diz("balcão depois"); print("tu fim"); m.get_tree().quit()]]
	if passos.is_empty():
		return
	t += 1
	if t >= int(passos[0][0]):
		t = 0
		(passos.pop_front()[1] as Callable).call()


func _todos() -> void:
	var ruins := 0
	var com := 0
	for d in Dados.carros:
		for nivel in [0, 3]:
			var r := RoncoMotor.new()
			m.add_child(r)
			r.do_carro(d, nivel)
			r.ligar(false)
			var teto: float = maxf(10.0, float(d.get("vmax", 50)) * 0.9 * float(Dados.MOTOR[nivel][3]))
			var ac: float = float(d.get("acc", 6.0)) * 0.5 * float(Dados.MOTOR[nivel][2])
			var v := 0.0
			for q in 60 * 9:
				var gas := 1.0 if q < 60 * 8 else 0.0
				v = minf(v + ac / 60.0, teto) if gas > 0.0 else v - 0.05
				r.atualizar(1.0 / 60.0, v, teto, gas)
			var rua: int = r.flutters
			for q in 60 * 7:
				r.no_rolo(1.0 / 60.0, lerpf(1500.0, 5500.0, minf(1.0, q / 300.0)), 1.0 if q < 360 else 0.0, minf(1.0, q / 300.0))
			var rolo: int = r.flutters - rua
			var deve: bool = MotorDados.tem_turbina(d, nivel)
			var certo := (rua > 0 and rolo == 1) if deve else (rua == 0 and rolo == 0)
			com += 1 if deve else 0
			if not certo:
				ruins += 1
				print("tu RUIM ", d["id"], " estágio ", nivel, " deve ", deve, " rua ", rua, " rolo ", rolo)
			r.queue_free()
	print("tu %d carros, %d combinações com turbina, %d erradas" % [Dados.carros.size(), com, ruins])
