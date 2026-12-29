extends RefCounted
## (29/12) "cliquei pra ir a pé e travou tudo": desce e entra em cada carro e mede o quadro mais demorado. DROPS_TESTE=desce DROPS_SO=id,id
var m: Node
var ids: Array = []
var k := 0
var n := 0
var ult := 0
var pior := [0.0, 0]
var lugares := [Vector3(597, 11, 569), Vector3(652, 9, 597)]


func _init(main: Node) -> void:
	m = main
	var so := OS.get_environment("DROPS_SO")
	for d in Dados.carros:
		if so == "" or str(d["id"]) in so.split(","):
			ids.append(str(d["id"]))


func passo() -> void:
	m.intro = 0.0
	var ag := Time.get_ticks_usec()
	var ms := (ag - ult) / 1000.0
	ult = ag
	n += 1
	if n > 3 and ms > pior[0]:
		pior = [ms, n]
	if n == 1:
		Dados.idx = Dados.indice_de(ids[k])
		var p: Vector3 = lugares[k % 2]
		m._criar_carro(p + Vector3.UP * 0.6, 1.2)
		pior = [0.0, 0]
	elif n == 100:
		print("ds %-10s parado: pior quadro %.0f ms (passo %d) y %.2f vel %.2f" % [ids[k], pior[0], pior[1], m.carro.global_position.y, m.carro.linear_velocity.length()])
		pior = [0.0, 0]
		m.descer()
	elif n == 200:
		var pe: Vector3 = m.pessoa.global_position if m.pessoa else Vector3.ZERO
		print("ds %-10s DESCEU %s: pior quadro %.0f ms (passo %d) eu a %.1f m, y %.2f" % [ids[k], m.pe, pior[0], pior[1], pe.distance_to(m.carro.global_position), pe.y])
		pior = [0.0, 0]
		m.entrar_carro()
	elif n == 240:
		print("ds %-10s entrou %s: pior %.0f ms" % [ids[k], not m.pe, pior[0]])
		n = 0
		k += 1
		if k >= ids.size():
			print("ds fim")
			m.get_tree().quit()
