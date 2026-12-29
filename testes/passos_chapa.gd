extends RefCounted
## (29/12) chão que aparece x chão da física, de meio em meio metro nas ruas refeitas. DROPS_TESTE=chapa
var m: Node
var n := 0


func _init(main: Node) -> void:
	m = main


func passo() -> void:
	m.intro = 0.0
	n += 1
	if n < 120:
		return
	var cx = load("res://testes/passos_chao.gd").new(m)
	var esp: PhysicsDirectSpaceState3D = m.get_world_3d().direct_space_state
	for a in [["Drops rua+calçadas", 600.0, 562.0, 705.0, 582.0], ["Cid", 700.0, 380.0, 724.0, 640.0], ["Ilhabela", 565.0, 460.0, 700.0, 480.0]]:
		var dif := []
		var tot := 0
		var x: float = a[1]
		while x < a[3]:
			var z: float = a[2]
			while z < a[4]:
				var y0: float = m.mapa.altura(x, z)
				var p := Vector3(x, y0, z)
				if tot % 40 == 0:
					cx._malhas(p)
				var h: Array = cx._chao(p + Vector3.UP * 0.05)
				var hit := esp.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.3, p + Vector3.DOWN, 1, [m.carro.get_rid()]))
				tot += 1
				if h[0] > -INF and not hit.is_empty():
					var d: float = float(h[0]) - (hit["position"] as Vector3).y
					if absf(d) > 0.02:
						dif.append([snappedf(d, 0.001), snappedf(x, 0.1), snappedf(z, 0.1), h[1], str((hit["collider"] as Node).get_path()).get_file(), snappedf((hit["position"] as Vector3).y - y0, 0.001)])
				z += 0.5
			x += 0.5
		print("cp %s: %d pontos, %d com diferença > 2 cm" % [a[0], tot, dif.size()])
		dif.sort_custom(func(p, q): return absf(p[0]) > absf(q[0]))
		for i in range(0, dif.size(), maxi(1, dif.size() / 14)):
			print("cp   ", dif[i])
	m.get_tree().quit()
