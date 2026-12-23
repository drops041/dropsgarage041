extends "res://testes/teste_visual.gd"
## (23/12) ABERTURA DO JOGO filmada com o próprio jogo: cada cena é uma função do tempo (sempre sai igual).
## Grava um JPG por quadro (com sub-quadros nas cenas de velocidade, pra fazer o borrão de movimento) e o
## ferramentas/montar_abertura.py junta tudo com a música da Drops, os roncos e a logo.
## DROPS_FILME=/pasta  DROPS_CENAS=1,2,3 (opcional)  DROPS_PROVA=1: só 3 quadros de cada cena, sem sub-quadro
## Rodar com --fixed-fps 30
const FPS := 30.0
const TAM := Vector2i(1280, 608)
# [nome, duração, sub-quadros] — os cortes caem nas batidas da música (87 bpm, grave aos 3,07 s)
const CENAS := [["roda", 1.55, 1], ["farol", 1.52, 1], ["passa", 1.73, 4], ["rodando", 1.05, 4], ["pinta", 1.71, 1],
	["troca", 1.04, 2], ["socada", 1.71, 1], ["role", 1.05, 3], ["final", 3.2, 1]]

var pasta := ""
var g5: CarroVisual
var velha: CarroVisual
var amigos: Array[CarroVisual] = []
var _alt := {}                  # carro -> altura base do corpo
var _luzes := {}                # carro -> [SpotLight3D..., materiais]
var pessoa = null               # (a PinturaMao pergunta)
var pintor: Node3D
var arma: Node3D
var nevoa: CPUParticles3D
var camada_f: CamadaTinta
var roda_voa: Node3D
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	Dados.graficos = OS.get_environment("DROPS_GRAF") if OS.has_environment("DROPS_GRAF") else "alto"
	pasta = OS.get_environment("DROPS_FILME")
	get_window().size = TAM
	cam = Camera3D.new()
	cam.far = 1500.0
	cam.near = 0.05
	add_child(cam)
	sol = DirectionalLight3D.new()
	add_child(sol)
	amb = WorldEnvironment.new()
	add_child(amb)
	_ambiente_do_jogo()
	mapa = MapaCIC.new()
	var sem_mapa := OS.has_environment("DROPS_SEM_MAPA")   # prova rápida: só carro e boneco
	mapa.alvo = cam
	mapa.raio_carregar = 130.0
	mapa.raio_descarregar = 400.0
	mapa.so_blocos = ["bloco_6_7"]
	mapa.colocar_alvo_no_spawn = false
	mapa.luzes_dos_postes = false
	mapa.sombras_cidade = true
	if sem_mapa:
		mapa.drops_xf = Transform3D.IDENTITY
	else:
		add_child(mapa)
	cam.global_position = mapa.drops_ponto(Vector3(0, 1.7, 15))
	info = Label.new()
	add_child(info)
	info.visible = false
	of = Oficina.new()
	of.m = self
	of.xf = mapa.drops_xf
	of.raiz = Node3D.new()
	add_child(of.raiz)
	of.raiz.global_transform = of.xf
	of._elevador()
	of._rack()
	of._enfeitar()
	var po := PostoFerramentas.new(of)
	of.raiz.add_child(po)
	po.set_process(false)
	# só os carros das cenas pedidas (memória: rodar em partes 1-4, 5, 6-7, 8-9)
	var pede := OS.get_environment("DROPS_CENAS") if OS.has_environment("DROPS_CENAS") else "1,2,3,4,5,6,7,8,9"
	if pede != "5":
		g5 = _novo("saveirog5", {})
	if "5" in pede:
		velha = _novo("saveirog3", {"cor": "#8f9296", "acabamento": "metal", "rebaixo": 9, "rebaixo_tras": 9, "roda": "work", "cor_roda": "#c9ccd1"})
		velha.visible = false
	if "8" in pede or "9" in pede:
		amigos.append(_novo("golg2", {"cor": "#c9a400", "acabamento": "metal", "rebaixo": 9}))
		amigos.append(_novo("bora", {"cor": "#3a0f6b", "acabamento": "metal", "rebaixo": 9}))
		for v in amigos:
			v.visible = false
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_4X
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	Graficos.ajustar(amb.environment, sol, false)
	# espera o quarteirão carregar sem desenhar (desenhar aqui é o que demora)
	vp.disable_3d = true
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < (500 if sem_mapa else 14000):
		OS.delay_msec(30)
		await get_tree().process_frame
	vp.disable_3d = false
	Carregando._fundo.visible = false
	print("filme: carregou em ", Time.get_ticks_msec(), " ms")
	var prova := OS.has_environment("DROPS_PROVA")
	var quais: Array = Array(OS.get_environment("DROPS_CENAS").split(",")) if OS.has_environment("DROPS_CENAS") else []
	for k in CENAS.size():
		if not quais.is_empty() and not quais.has(str(k + 1)):
			continue
		var c: Array = CENAS[k]
		var dur: float = c[1]
		var sub: int = 1 if prova else int(c[2])
		var n := roundi(dur * FPS)
		call("_prep_" + str(c[0]))
		await RenderingServer.frame_post_draw
		var quadros: Array = range(n)
		if prova:
			quadros = [int(n * 0.1), int(n * 0.5), n - 2]
		if prova and c[0] == "pinta":
			quadros = range(0, n, 2)
		var ti := Time.get_ticks_msec()
		for f in quadros:
			for s in sub:
				var t: float = (f + (s / float(sub)) * 0.55) / FPS
				call("_cena_" + str(c[0]), t, dur)
				await RenderingServer.frame_post_draw
				var img := get_viewport().get_texture().get_image()
				img.save_jpg("%s/c%d_%03d_%d.jpg" % [pasta, k + 1, f, s], 0.95)
		print("filme: cena ", c[0], " ", quadros.size() * sub, " quadros em ", (Time.get_ticks_msec() - ti) / 1000.0, " s")
	OS.kill(OS.get_process_id())   # sair do jeito normal leva minutos aqui (sem placa de vídeo)


func _process(_dt: float) -> void:
	pass


# ---------------------------------------------------------------- ajudas
func _novo(id: String, extra: Dictionary) -> CarroVisual:
	var dd: Dictionary
	var i0 := 0
	for i in Dados.carros.size():
		if Dados.carros[i]["id"] == id:
			dd = Dados.carros[i]
			i0 = i
	var cc: Dictionary = (dd.get("padrao", {}) as Dictionary).duplicate()
	var base: Dictionary = Dados.cfg(i0)
	for k in base:
		if not cc.has(k):
			cc[k] = base[k]
	cc["desgaste"] = {}
	cc["cores_pecas"] = {}
	cc["amassados"] = []
	cc.merge(extra, true)
	var v := CarroVisual.new()
	add_child(v)
	v.montar(dd, cc, true)
	v.atualizar(cc)
	_alt[v] = v.corpo.position.y
	# faróis: dois fachos e o clarão da lente
	var fz := v.frente_z
	var fs := []
	for lado in [-1.0, 1.0]:
		var sp := SpotLight3D.new()
		sp.position = Vector3(lado * 0.6, 0.55, fz + 0.05)
		sp.rotation = Vector3(-0.06, PI, 0)
		sp.spot_range = 22.0
		sp.spot_angle = 26.0
		sp.spot_attenuation = 0.8
		sp.light_color = Color(1.0, 0.95, 0.85)
		sp.light_energy = 0.0
		v.add_child(sp)
		fs.append(sp)
	for mi: MeshInstance3D in v.modelo.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var mt := mi.get_surface_override_material(s)
			var sm := mt as StandardMaterial3D
			if sm and sm.emission_enabled and sm.emission.r > 0.9 and sm.emission.b > 0.8:
				var d2 := sm.duplicate() as StandardMaterial3D
				mi.set_surface_override_material(s, d2)
				fs.append(d2)
	_luzes[v] = fs
	return v


func _farois(v: CarroVisual, k: float) -> void:
	for x in _luzes[v]:
		if x is SpotLight3D:
			(x as SpotLight3D).light_energy = 7.0 * k
		else:
			(x as StandardMaterial3D).emission_energy_multiplier = 0.18 + 5.0 * k


## carro na rua: x, z em coordenadas da Drops; anda e gira a roda conforme anda
func _na_rua(v: CarroVisual, x: float, z: float, giro := 90.0) -> void:
	var a := mapa.no_chao(mapa.drops_xf * Vector3(x, 0, z))
	var dir := Vector3(sin(deg_to_rad(giro)), 0, cos(deg_to_rad(giro)))
	var f := mapa.no_chao(mapa.drops_xf * (Vector3(x, 0, z) + dir * 1.4))
	var b := mapa.no_chao(mapa.drops_xf * (Vector3(x, 0, z) - dir * 1.4))
	v.global_position = (a + f + b) / 3.0 + Vector3.UP * 0.012
	v.look_at(v.global_position + (b - f), Vector3.UP)     # a frente do carro é +Z
	for r in v.rodas:
		var gi := (r as Node3D).find_child("gira", true, false) as Node3D
		gi.rotation.x = x / v.raio()


func _dentro(v: CarroVisual, p: Vector3, giro: float) -> void:
	v.global_transform = mapa.drops_xf * Transform3D(Basis(Vector3.UP, deg_to_rad(giro)), p)


func _cam(p: Vector3, alvo: Vector3, fov: float, rua := true, treme := 0.0, t := 0.0) -> void:
	var a := mapa.drops_xf * p
	var b := mapa.drops_xf * alvo
	if rua:
		a = mapa.no_chao(mapa.drops_xf * Vector3(p.x, 0, p.z), p.y)
		b = mapa.no_chao(mapa.drops_xf * Vector3(alvo.x, 0, alvo.z), alvo.y)
	# câmera na mão: balanço suave + tremida
	var m1 := Vector3(sin(t * 1.9) + 0.6 * sin(t * 3.7 + 1.0), sin(t * 2.3 + 2.0) + 0.5 * sin(t * 4.1), 0) * 0.004
	a += Vector3(sin(t * 61.0), sin(t * 73.0 + 1.0), sin(t * 67.0 + 2.0)) * treme * 0.02
	cam.global_position = a
	cam.look_at(b + m1 * a.distance_to(b), Vector3.UP)
	cam.fov = fov
	amb.environment.tonemap_exposure = Graficos.EXPO_RUA if rua else Graficos.EXPO_DENTRO


func _suave(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


# ---------------------------------------------------------------- 1) roda e lateral, sol nas costas
func _prep_roda() -> void:
	g5.visible = true
	_farois(g5, 0.0)
	_na_rua(g5, 1.5, -7.0)

func _cena_roda(t: float, d: float) -> void:
	var k := t / d
	# lado do sol: ele vem rasante de trás e acende a pérola da lateral
	_cam(Vector3(4.6 - 1.0 * k, 0.38 + 0.04 * k, -5.0 - 0.1 * k), Vector3(2.0 - 1.0 * k, 0.50, -6.5), 40.0, true, 0.0, t)


# ---------------------------------------------------------------- 2) farol acende na partida
func _prep_farol() -> void:
	_na_rua(g5, 1.5, -7.0)

func _cena_farol(t: float, d: float) -> void:
	var k := t / d
	var ac := 0.0
	if t > 0.42:
		ac = 1.0 if t > 0.62 else (0.8 if fmod(t, 0.09) > 0.04 else 0.12)
	_farois(g5, ac)
	# o motor pegou: a carroceria dá uma sacudida
	var s := exp(-maxf(t - 0.42, 0.0) * 5.0) * (1.0 if t > 0.42 else 0.0)
	g5.corpo.rotation.z = sin(t * 55.0) * 0.006 * s + sin(t * 90.0) * 0.0009
	_cam(Vector3(7.2 - 1.3 * _suave(k), 0.42, -8.35 + 0.35 * k), Vector3(3.4, 0.62, -7.0), 36.0, true, 0.25 * s, t)


# ---------------------------------------------------------------- 3) passa rasgando na frente da oficina
func _prep_passa() -> void:
	g5.corpo.rotation.z = 0.0
	_farois(g5, 1.0)

func _cena_passa(t: float, _d: float) -> void:
	var x := -17.0 + 10.7 * t + 5.0 * t * t      # chega na câmera (x 9) em 1,45 s
	_na_rua(g5, x, -6.6)
	g5.corpo.rotation.x += 0.0
	var olha := x + 0.6
	var dist := absf(x - 9.0)
	_cam(Vector3(9.0, 0.36, -9.0), Vector3(olha, 0.68, -6.7), lerpf(17.0, 58.0, pow(clampf(1.0 - dist / 26.0, 0.0, 1.0), 1.6)), true, clampf(1.0 - dist / 7.0, 0.0, 1.0), t)


# ---------------------------------------------------------------- 4) colada na roda, asfalto correndo
func _prep_rodando() -> void:
	_farois(g5, 1.0)

func _cena_rodando(t: float, d: float) -> void:
	var x := -34.0 + 25.0 * t
	_na_rua(g5, x, -6.9)
	_cam(Vector3(x + 3.35 - 0.3 * t / d, 0.33, -8.75), Vector3(x - 0.2, 0.52, -7.2), 58.0, true, 0.35, t)


# ---------------------------------------------------------------- 5) pintura: o Drops na pistola, a G3 mudando de cor
func _prep_pinta() -> void:
	velha.visible = true
	_farois(velha, 0.0)
	_dentro(velha, Oficina.ELEV + Vector3(0, 0.0, 0), 0.0)
	camada_f = velha.camada_tinta()
	for mm in velha.malhas_pintadas():
		var b := StaticBody3D.new()
		b.collision_layer = PinturaMao.COLISAO
		b.collision_mask = 0
		b.set_meta("malha", mm)
		var cs := CollisionShape3D.new()
		var sh := mm.mesh.create_trimesh_shape()
		sh.backface_collision = true
		cs.shape = sh
		b.add_child(cs)
		mm.add_child(b)
	rng.seed = 11
	pintor = Pessoa.criar("res://modelos/personagens/avaturn/drops.glb", 1.78)
	add_child(pintor)
	var ap := pintor.find_child("AnimationPlayer", true, false) as AnimationPlayer
	ap.play("drops/Idle")
	arma = Node3D.new()
	add_child(arma)
	var f := Ferramenta.criar("pistola", Color("#5a18e0"), false)
	arma.add_child(f)
	f.position = Vector3.ZERO
	var pt := f.find_child("particulas", true, false) as CPUParticles3D
	if pt: pt.queue_free()
	var punho := f.find_child("punho", true, false) as Node3D
	var alvo := Node3D.new()
	punho.add_child(alvo)
	alvo.transform = PinturaMao.PEGADA["pistola"]
	var nos := []
	for p in [Vector3(-0.75, 0.7, -0.35), Vector3(0.28, 0.85, 0.06), Vector3(0.6, 1.0, -0.6)]:   # cotovelo dir., mão esq., cotovelo esq.
		var n := Node3D.new()
		pintor.add_child(n)
		n.position = p / pintor.scale.x
		nos.append(n)
	for n in BracoIK.montar(pintor, alvo, nos[0], nos[1], nos[2]):
		if n is BracoIK:
			(n as BracoIK).esconder_cabeca = false
	var pm := PinturaMao.new(of)
	pm.cor = Color("#5a18e0")
	var sup := Node3D.new()
	sup.top_level = true
	add_child(sup)
	nevoa = pm._nevoa(sup)
	pm._jato = nevoa
	pm._cor_da_nevoa()
	nevoa.amount = 1800                            # nuvem mais cheia: aqui a câmera está longe
	nevoa.lifetime = 0.42
	nevoa.scale_amount_min = 1.0
	nevoa.scale_amount_max = 2.6
	var gr := Gradient.new()
	gr.set_color(0, Color(0.42, 0.22, 1.0, 0.0))
	gr.add_point(0.1, Color(0.42, 0.22, 1.0, 0.36))
	gr.set_color(gr.get_point_count() - 1, Color(0.55, 0.4, 1.0, 0.0))
	nevoa.color_ramp = gr
	nevoa.emitting = true

func _cena_pinta(t: float, d: float) -> void:
	# passada de lado a lado na lateral direita da G3 (x+), duas demãos; o boneco acompanha
	var k := t / d
	var lado := float(velha.d["W"]) / 2.0
	var vai := 0.5 - 0.5 * cos(k * PI * 2.0)
	var z := Oficina.ELEV.z - 1.15 + 1.5 * vai
	var y := lerpf(1.13, 0.97, k)
	var ponta := mapa.drops_ponto(Vector3(Oficina.ELEV.x + lado + 0.25, y, z))
	var ax: Vector3 = (mapa.drops_xf.basis * Vector3(-1, 0, 0)).normalized()
	var ay := Vector3.UP
	var az := ax.cross(ay).normalized()
	# pistola: +Y pra frente (bico), +Z pra cima (caneca)
	arma.global_transform = Transform3D(Basis(ay.cross(ax) * -1.0, ax, ay).orthonormalized() if false else Basis(ax.cross(ay), ax, ay), ponta - ax * 0.16 - ay * 0.03)
	nevoa.global_transform = Transform3D(Basis(ax, ay.cross(ax).normalized(), ay), ponta)
	pintor.global_transform = Transform3D((mapa.drops_xf.basis * Basis(Vector3.UP, -PI / 2.0 - 0.12)).scaled(Vector3.ONE * pintor.scale.x), mapa.drops_ponto(Vector3(Oficina.ELEV.x + lado + 0.73, 0.0, z + 0.14)))
	# tinta de verdade: várias rajadas por quadro cobrindo o caminho todo (é um trecho acelerado)
	var esp := get_world_3d().direct_space_state
	for q in 26:
		var zz := z + rng.randf_range(-0.16, 0.16)
		for yy in [0.98, 0.8, 0.62, 0.45]:
			if yy < y - 0.35:
				continue
			PinturaMao.borrifar(esp, velha, camada_f, mapa.drops_ponto(Vector3(Oficina.ELEV.x + lado + 0.26, yy + rng.randf_range(-0.05, 0.05), zz)), [ax, ay, az], 1.0 / 30.0, Color("#5a18e0"), rng)
	camada_f.enviar()
	_cam(Vector3(-1.12 + 0.1 * k, 1.3 - 0.08 * k, 20.35 - 0.3 * k), Vector3(-1.58, 1.02, 18.35), 46.0, false, 0.0, t)


# ---------------------------------------------------------------- 6) roda voa pro cubo (parede de rodas no fundo)
func _prep_troca() -> void:
	if pintor: pintor.visible = false
	if arma: arma.visible = false
	if nevoa: nevoa.emitting = false; nevoa.visible = false
	g5.visible = true
	_farois(g5, 0.0)
	_dentro(g5, Oficina.ELEV + Vector3(0, 0.62, 0), 0.0)
	for i in 4:
		(g5.rodas[i] as Node3D).visible = i != 1
	roda_voa = g5.nova_roda(1.0, 1)
	g5.add_child(roda_voa)

func _cena_troca(t: float, d: float) -> void:
	var fim: Vector3 = (g5.rodas[1] as Node3D).position
	var k := clampf(t / 0.52, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - k, 3.0)
	roda_voa.position = fim + Vector3(1.55, 0.12, 0.3) * (1.0 - e)
	(roda_voa.find_child("gira", true, false) as Node3D).rotation.x = -7.0 * (1.0 - e) - 0.0 + (sin(t * 70.0) * 0.012 if t > 0.52 and t < 0.8 else 0.0)
	roda_voa.rotation.y = 0.5 * (1.0 - e)
	_cam(Vector3(-0.35, 0.92, 21.55 - 0.3 * t / d), Vector3(-1.95, 0.98, 19.85), 42.0, false, 0.5 * exp(-absf(t - 0.52) * 16.0), t)


# ---------------------------------------------------------------- 7) suspensão: levanta e soca no chão
func _prep_socada() -> void:
	if roda_voa: roda_voa.queue_free()
	for r in g5.rodas: (r as Node3D).visible = true
	_farois(g5, 1.0)
	_dentro(g5, Vector3(3.3, 0.0, 20.2), 180.0)

func _cena_socada(t: float, d: float) -> void:
	# começa alta; solta o ar da frente, depois o de trás, e encosta com um repique
	var f := _solta(t - 0.12)
	var r := _solta(t - 0.42)
	var cf := lerpf(0.135, 0.0, f)
	var cr := lerpf(0.135, 0.0, r)
	g5.corpo.position.y = float(_alt[g5]) + (cf + cr) / 2.0
	g5.corpo.rotation.x = -atan((cf - cr) / 2.826)
	_cam(Vector3(1.2 + 0.5 * t / d, 0.32, 15.45), Vector3(2.3, 0.74, 18.6), 47.0, false, 0.6 * exp(-absf(t - 0.86) * 14.0), t)

func _solta(t: float) -> float:
	if t <= 0.0: return 0.0
	var k := t / 0.44
	if k < 1.0: return k * k
	return 1.0 - 0.13 * exp(-(t - 0.44) * 9.0) * absf(sin((t - 0.44) * 17.0))


# ---------------------------------------------------------------- 8) o rolê: três na rua, sol atrás
func _prep_role() -> void:
	g5.corpo.position.y = float(_alt[g5])
	g5.corpo.rotation.x = 0.0
	for v in amigos: v.visible = true
	for v in [g5] + amigos: _farois(v, 1.0)

func _cena_role(t: float, d: float) -> void:
	var x := -30.0 + 17.0 * t
	_na_rua(g5, x, -5.5)
	_na_rua(amigos[0], x - 4.6 + 0.6 * t, -3.0)
	_na_rua(amigos[1], x - 5.3 + 0.4 * t, -7.9)
	_cam(Vector3(x + 6.6, 0.7 + 0.45 * t / d, -5.9), Vector3(x - 1.5, 0.72, -5.45), 48.0, true, 0.2, t)


# ---------------------------------------------------------------- 9) final: G5 na frente da oficina (a logo entra na montagem)
func _prep_final() -> void:
	_na_rua(amigos[0], -6.6, -3.3, 96.0)
	_na_rua(amigos[1], -6.9, -8.0, 84.0)
	_na_rua(g5, 0.4, -5.9, 82.0)

func _cena_final(t: float, d: float) -> void:
	var k := t / d
	_cam(Vector3(6.6 - 0.8 * k, 0.62 + 0.22 * k, -8.6 + 0.7 * k), Vector3(-0.6, 1.1, -5.6), 50.0, true, 0.0, t)
