extends Control
## (24/12) desenha a tela do dinamômetro de vários carros e preparações, e confere os números. DROPS_FOTO=/tmp/dg.png
func _ready() -> void:
	size = Vector2(1980, 1290)
	var i := 0
	for par in [["saveirog5", 0, -1], ["saveirog5", 1, 0], ["saveirog5", 2, 1], ["saveirog5", 3, 0], ["golfgti", 3, 0], ["rs6", 1, 0], ["hilux", 3, 0], ["id4", 1, 0], ["monaro", 2, 0]]:
		var d: Dictionary = Dados.carros[Dados.indice_de(par[0])]
		var g := DinaGrafico.new()
		g.tv = true
		g.position = Vector2((i % 3) * 660, (i / 3) * 430)
		g.size = Vector2(650, 420)
		add_child(g)
		var n := MotorDados.nome(d, par[1])
		g.mostrar({"nome": d["nome"], "preparo": n[0] + " · " + n[1], "agora": MotorDados.curva(d, par[1]), "ate": 99999.0, "fim": true,
			"antes": MotorDados.curva(d, par[2]) if par[2] >= 0 else {}, "rot_antes": "original" if par[2] == 0 else "o estágio %d" % par[2]})
		i += 1
	var ruim := 0
	for d in Dados.carros:
		for n in 4:
			var c := MotorDados.curva(d, n)
			var alvo := float(MotorDados.ficha(d)["cv"]) * float(Dados.MOTOR[n][2])
			if absf(float(c["cv"]) - alvo) > 0.6 or float(c["giro_cv"]) > float(c["corte"]):
				ruim += 1
				print("dg RUIM ", d["id"], " ", n, " ", c["cv"], " alvo ", alvo)
			for v: Vector3 in c["pontos"]:
				if v.y < 0.0 or v.z < 0.0 or is_nan(v.y):
					ruim += 1
		if d["id"] in ["saveirog5", "rs6", "hilux", "id4"]:
			print("dg ", d["nome"], " ", range(4).map(func(k): var c := MotorDados.curva(d, k); return "%d cv@%d %.1f kgfm@%d" % [roundi(c["cv"]), c["giro_cv"], c["kgfm"], c["giro_torque"]]))
	print("dg ruins: ", ruim)
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	if OS.has_environment("DROPS_FOTO"):
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO"))
	get_tree().quit()
