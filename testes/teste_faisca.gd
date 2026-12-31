extends Node3D
## (30/12) foto da faísca: carro andando de verdade (sem física) na rua da Drops, à noite, câmera atrás e do lado.
## DROPS_FOTO=/tmp/x/%s.png  DROPS_SO=saveirog5  DROPS_VEL=14
class Falso extends Node:
	var carro: VehicleBody3D
	var visual: Node3D
	var corpo_vis: Node3D
	var dados: Dictionary
	var mapa: Node3D
	var rebaixo := 14.0
	var rebaixo_t := 14.0
	var AR_MAX := 18.0
	var elev_y := 0.0
	var rolo_vel := 0.0
	var rodas: Array = []
	var _y_solta: Array[float] = [0.0, 0.0, 0.0, 0.0]
	var _susp := {"y": [0.0, 0.0, 0.0, 0.0]}
class RodaFalsa extends RefCounted:
	func is_in_contact() -> bool: return true

func _ready() -> void:
	get_window().size = Vector2i(1360, 768)
	Dados.graficos = "alto"
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	Graficos.ceu_real(env)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a8a097")
	env.ambient_light_energy = 0.72
	env.fog_enabled = true
	env.fog_density = 0.0009
	we.environment = env
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-16, -62, 0)
	add_child(sol)
	Graficos.ajustar(env, sol, false)
	var mapa := MapaCIC.new()
	mapa.luzes_dos_postes = false
	mapa.so_blocos = ["bloco_6_7", "bloco_5_7"]
	mapa.raio_carregar = 300.0
	var cam := Camera3D.new()
	cam.fov = 62
	add_child(cam)
	cam.global_position = Vector3(656, 9, 571)
	mapa.alvo = cam
	add_child(mapa)
	cam.make_current()
	Hora.postes(mapa)
	CarroVisual.usar_reflexo(Hora.reflexo(), Hora.forca_reflexo())
	env.tonemap_exposure = Hora.expo_rua()
	var id := OS.get_environment("DROPS_SO") if OS.has_environment("DROPS_SO") else "saveirog5"
	var i := Dados.indice_de(id)
	var f := Falso.new()
	add_child(f)
	f.mapa = mapa
	f.dados = Dados.carros[i]
	var c: Dictionary = Dados.cfg(i).duplicate()
	c["amassados"] = []
	c["desgaste"] = {}
	f.AR_MAX = CarroVisual.rebaixo_max(f.dados)
	f.rebaixo = minf(8.0 if id == "saveirog5" else f.AR_MAX, f.AR_MAX)
	f.rebaixo_t = f.rebaixo
	c["rebaixo"] = f.rebaixo
	c["rebaixo_tras"] = f.rebaixo
	f.carro = VehicleBody3D.new()
	f.carro.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	f.carro.freeze = true
	add_child(f.carro)
	f.corpo_vis = f.carro
	var cv := CarroVisual.new()
	cv.enfeite = not OS.has_environment("DROPS_DENTRO")
	f.visual = cv
	f.carro.add_child(cv)
	cv.montar(f.dados, c, true)
	Hora.movel(cv)
	if cv.luzes: cv.luzes.farol = true
	cv.luz_do_farol(1.0)
	f.rodas = [RodaFalsa.new()]
	f._susp["y"] = [cv.raio(), cv.raio(), cv.raio(), cv.raio()]
	var fa: Node3D = load("res://scripts/faiscas.gd").new()
	add_child(fa)
	fa.iniciar(f)
	for q in 12: await get_tree().process_frame
	fa._aquece = 0
	var vel := float(OS.get_environment("DROPS_VEL")) if OS.has_environment("DROPS_VEL") else 14.0
	var x := 700.0
	var dt := 1.0 / 30.0
	var fotos := {38: "tras", 40: "tras2", 52: "lado", 60: "perto"}
	for q in (0 if OS.has_environment("DROPS_DENTRO") else 62):
		x -= vel * dt
		f.carro.global_position = mapa.no_chao(Vector3(x, 0, 571.6), 0.0)
		f.carro.rotation.y = -PI / 2.0
		fa.passo(dt, vel, 0.03 if q > 8 else 0.0, float(f.dados["axR"]) - 0.34)
		if q < 46:
			cam.global_position = f.carro.global_position + Vector3(6.6, 2.1, 0.5)
			cam.look_at(f.carro.global_position + Vector3(-1, 0.7, 0))
		elif q < 56:
			cam.global_position = f.carro.global_position + Vector3(3.8, 0.9, 4.6)
			cam.look_at(f.carro.global_position + Vector3(1.2, 0.35, 0))
		else:
			cam.global_position = f.carro.global_position + Vector3(4.4, 0.55, -1.9)
			cam.look_at(f.carro.global_position + Vector3(0.8, 0.3, 0))
		await get_tree().process_frame
		if fotos.has(q):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % (id + "_" + fotos[q]))
			print("foto ", fotos[q], " força ", snappedf(fa.forca, 0.01), " emitindo ", fa.emitting)
	if OS.has_environment("DROPS_DENTRO"):         # os olhos do motorista, na rua, à noite
		var CD = load("res://scripts/camera_dentro.gd")
		var mt: Motorista = load("res://scripts/motorista.gd").montar_foto(cv)
		for q in 20: await get_tree().process_frame
		CD.tirar_vidros(cv)
		for sk: Skeleton3D in mt._p.modelo.find_children("*", "Skeleton3D", true, false):
			for b in sk.get_bone_count():
				if sk.get_bone_name(b).to_lower().trim_prefix("mixamorig_").trim_prefix("mixamorig:") == "head":
					sk.set_bone_pose_scale(b, Vector3.ONE * 0.001)
		f.carro.global_position = mapa.no_chao(Vector3(690, 0, 571.6), 0.25)
		f.carro.rotation.y = -PI / 2.0
		for q in 3: await get_tree().process_frame
		var co: Transform3D = cv.corpo.global_transform.orthonormalized()
		cam.near = 0.03
		cam.fov = CD.FOV
		cam.global_transform = Transform3D(co.basis * (Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.12)), co * CD.olhos(mt._s, id))
		if cv.painel:
			cv.painel.ligar(true); cv.painel.ponteiros(3200, 64)
		for q in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % (id + "_dentro"))
	get_tree().quit()
