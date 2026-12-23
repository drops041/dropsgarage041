extends "res://testes/teste_visual.gd"
## (23/12) LOJA DO DRAFAEL (3 andares): fotos de fora e de cada andar, tempo de carga e o boneco subindo a escada.
## DROPS_FOTO=/tmp/l_%s.png  DROPS_L_VISTAS="nome:andar:x,y,z>x,y,z;..." (coordenadas da loja)  sem DROPS_FOTO = só os testes
class Mapa extends Node:
	func tem(_k: String) -> bool: return true
	func xf(_k: String) -> Transform3D: return Transform3D.IDENTITY
	func no_chao(p: Vector3, y: float) -> Vector3: return Vector3(p.x, y, p.z)
class Eu extends Node3D:
	var mapa: Node
	var pe := true
	var pessoa: Node3D
	var carro: Node3D
	var historia = null

var eu: Eu
var loja: Concessionaria
var p: Pessoa

func _ready() -> void:
	if OS.has_environment("DROPS_GRAF"):
		Dados.graficos = OS.get_environment("DROPS_GRAF")
	cam = Camera3D.new(); cam.far = 1500.0; cam.fov = 70.0
	add_child(cam)
	sol = DirectionalLight3D.new()
	sol.light_cull_mask = 0xFFFFF & ~2
	add_child(sol)
	amb = WorldEnvironment.new()
	add_child(amb)
	_ambiente_do_jogo()
	Graficos.ajustar(amb.environment, sol, false)
	var ch := StaticBody3D.new()                       # rua
	var cs := CollisionShape3D.new(); cs.shape = WorldBoundaryShape3D.new(); ch.add_child(cs)
	ch.position.y = -0.4
	add_child(ch)
	var pm := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(300, 300); pm.mesh = pl
	var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.2, 0.2, 0.21); mt.roughness = 0.9; pm.material_override = mt
	pm.position.y = -0.2
	add_child(pm)
	eu = Eu.new()
	eu.mapa = Mapa.new()
	eu.add_child(eu.mapa)
	add_child(eu)
	p = Pessoa.new()
	add_child(p)
	eu.pessoa = p
	p.global_position = Vector3(0, 0.2, 9)
	loja = Concessionaria.new()
	loja.m = eu
	var t0 := Time.get_ticks_msec()
	add_child(loja)
	print("tl prédio em ", Time.get_ticks_msec() - t0, " ms; vagas ", loja.vagas.size())
	for k in 3:
		print("tl andar ", k, ": ", loja.vagas.filter(func(v): return v["andar"] == k).map(func(v): return "%s %d" % [v["id"], int(Dados.carros[v["i"]]["preco"]) / 1000]))
	set_process(false)
	get_viewport().disable_3d = OS.has_environment("DROPS_FOTO")   # carrega sem desenhar (aqui o desenho é por software)
	t0 = Time.get_ticks_msec()
	var marcos := {}
	while marcos.size() < 3:
		await get_tree().process_frame
		for k in 3:
			var q := loja.prontos(k)
			if q[0] == q[1] and not marcos.has(k):
				marcos[k] = Time.get_ticks_msec() - t0
				print("tl andar ", k, " completo em ", marcos[k], " ms (", q[1], " carros)")
		if Time.get_ticks_msec() - t0 > 200000:
			break
	if OS.has_environment("DROPS_FOTO"):
		p.visible = false
		for v in OS.get_environment("DROPS_L_VISTAS").split(";"):
			var a := v.split(":")
			var q := a[2].split(">")
			var o := q[0].split_floats(","); var d := q[1].split_floats(",")
			p.global_position = Vector3(0, loja.PE * int(a[1]) + 0.1, -7.0) if int(a[1]) >= 0 else Vector3(0, 0.2, 9)
			p.velocity = Vector3.ZERO
			cam.global_position = Vector3(o[0], o[1], o[2])
			cam.look_at(Vector3(d[0], d[1], d[2]))
			amb.environment.tonemap_exposure = Graficos.EXPO_RUA
			for k in 4: await get_tree().process_frame
			get_viewport().disable_3d = false
			for k in 3: await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % a[0])
			get_viewport().disable_3d = true
			print("tl foto ", a[0])
		OS.kill(OS.get_process_id())
	# sobe as duas escadas andando sozinho; confere altura e solavanco
	for pto: Vector3 in [Vector3(-13.9, 0, -12.6), Vector3(-13.9, 0, -14.6), Vector3(-6.0, 0, -14.6), Vector3(0, 0, -14.6), Vector3(0, 0, -7.0), Vector3(11, 0, -7.0), Vector3(13.9, 0, -9.0), Vector3(13.9, 0, -14.6), Vector3(6.0, 0, -14.6), Vector3(0, 0, -14.6), Vector3(0, 0, -7.0)]:
		if pto == Vector3(-13.9, 0, -12.6):
			p.global_position = Vector3(-13.9, 0.2, -7.0)
		var n := 0
		var pulos := 0
		var ya := p.global_position.y
		while Vector2(p.global_position.x - pto.x, p.global_position.z - pto.z).length() > 0.25 and n < 1500:
			var o: Vector3 = pto - p.global_position
			p.desejo = Vector3(o.x, 0, o.z).normalized()
			await get_tree().physics_frame
			if absf(p.global_position.y - ya) > 0.12: pulos += 1
			ya = p.global_position.y
			n += 1
		p.desejo = Vector3.ZERO
		print("tl foi até ", pto, " em ", snappedf(n / 60.0, 0.1), " s; altura ", snappedf(p.global_position.y, 0.01), " andar ", loja.andar_de(p.global_position), " solavancos ", pulos, " visíveis ", loja._expo.map(func(g): return g.visible), " perto: ", loja.carro_perto(p.global_position).get("id", "-"))
	get_tree().quit()
