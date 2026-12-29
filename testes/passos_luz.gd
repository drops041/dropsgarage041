extends RefCounted
## (29/12) farol, milha e barra limpa: cliques de verdade no botão, todos os efeitos, contagem de piscadas por segundo de
## cada lâmpada (nada acima de 5 por segundo) e as luzes com o dono a pé. DROPS_TESTE=luz DROPS_SO=id,id
var m: Node
var ids: Array = []
var k := 0
var n := 0
var ef := 0
var t0 := 0
var sobe := {}
var ant := {}
var pico := {}


func _init(main: Node) -> void:
	m = main
	var so := OS.get_environment("DROPS_SO")
	ids = Array(so.split(",")) if so != "" else ["saveirog5", "bora", "opala"]


func _clique(vezes: int) -> void:
	for i in vezes:
		(m.botoes["luz"] as Button).pressed.emit()


func _est(o: String) -> void:
	var l: LuzesCarro = m.visual.luzes
	print("lu %-9s %-26s farol %s barra %s efeito %s | %s | aviso '%s'" % [ids[k], o, l.farol, l.barra, LuzesCarro.EFEITOS[l.efeito], l.niveis.values().map(func(v): return snappedf(v, 0.01)), m.toast_l.text])


func passo() -> void:
	m.intro = 0.0
	n += 1
	if n == 1:
		Dados.idx = Dados.indice_de(ids[k])
		m._criar_carro(Vector3(597, 11.6, 569), 1.2)
	var l: LuzesCarro = m.visual.luzes
	match n:
		60: _est("apagado"); _clique(1)
		100: _est("1 clique"); _clique(1)
		160: _est("desligou"); _clique(2)
		200: _est("2 cliques"); m._luz_t = -9.0; m.descer()
		230: _est("a pé"); m.entrar_carro_ja()
		235: _clique(2)
		280: _est("2 cliques de novo"); _clique(1)
		330: _est("farol"); _clique(2)
		380: _est("barra com farol"); _clique(2)
		430: _est("voltou pro farol"); l.apagar(); ef = 0; t0 = n
	if n > 430:
		var e := n - t0
		if e == 1:
			ef += 1
			l.barra = true
			l.efeito = ef
			l._t = 0.0
			for c in LuzesCarro.CANAIS:
				sobe[c] = 0; ant[c] = 0.0; pico[c] = 0.0
		for c in LuzesCarro.CANAIS:
			var v: float = l.niveis[c]
			if v > 0.5 and float(ant[c]) <= 0.5: sobe[c] += 1
			ant[c] = v
			pico[c] = maxf(pico[c], v)
		if e >= 600:
			print("lu %-9s %-22s piscadas/s %s pico %s" % [ids[k], LuzesCarro.EFEITOS[ef], sobe.values().map(func(v): return snappedf(v / 10.0, 0.1)), pico.values().map(func(v): return snappedf(v, 0.01))])
			t0 = n
			if ef >= LuzesCarro.EFEITOS.size() - 1:
				n = 0
				k += 1
				if k >= ids.size():
					print("lu fim")
					m.get_tree().quit()
