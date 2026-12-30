extends Node
## (30/12, 30f) troca de carro na garagem de verdade, 12 vezes, esperando 1,5 s entre uma e outra: quanto trava cada troca
func _ready() -> void:
	var g = load("res://cenas/garagem.tscn").instantiate()
	add_child(g)
	for i in 90:
		await get_tree().process_frame
	Dados.idx = 5
	var soma := 0.0
	var pior := 0.0
	for i in 14:
		for q in 90:
			await get_tree().process_frame
			OS.delay_msec(12)
		var t0 := Time.get_ticks_usec()
		g._trocar_carro(1)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		print("gt %-14s troca %6.1f ms  guardados %d" % [Dados.carro()["id"], ms, g.get("_lidos").size() if g.get("_lidos") is Dictionary else -1])
		if i > 0:
			soma += ms
			pior = maxf(pior, ms)
	print("gt media %.1f ms, pior %.1f ms" % [soma / 13.0, pior])
	get_tree().quit()
