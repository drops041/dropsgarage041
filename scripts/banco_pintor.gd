class_name BancoPintor
extends Node3D
## (22/12) BANCO DE PINTOR de verdade (pedido do dono): fica guardado no canto da cabine; a pessoa vai lá, pega (B),
## leva e coloca onde precisar. Pra subir é só andar pra cima dele (tem um degrau). Só o boneco esbarra nele: o carro
## não (e se você entra no carro com o banco encostado nele, o banco volta pro canto).
## Pintando/martelando/lixando: ESPAÇO puxa o banco pra sua frente, se ele estiver por perto.

const CAMADA := 1 << 17                                # só a pessoa colide com o banco
const CANTO := Vector3(-4.82, 0.0, 14.42)              # canto da frente da cabine, comprido na parede do fundo
const DIST_PEGAR := 1.5
const DIST_PUXAR := 3.5
const FUNDO := 0.21                                    # metade da profundidade da plataforma
const DEGRAU := 0.26                                   # quanto o degrau sai pra fora

var of: Oficina
var m: Node
var na_mao := false
var _corpo: StaticBody3D
var _suporte: Node3D                                   # na frente do peito, gira com o boneco


func _init(oficina: Oficina) -> void:
	of = oficina
	m = oficina.m
	name = "BancoPintor"


func _ready() -> void:
	add_child(BracoPintor.plataforma())
	_corpo = StaticBody3D.new()
	_corpo.collision_layer = CAMADA
	_corpo.collision_mask = 0
	add_child(_corpo)
	var h := BracoPintor.ALTURA
	for q in [[Vector3(BracoPintor.COMPRIMENTO, h, FUNDO * 2.0), Vector3(0, h / 2.0, 0)],
			[Vector3(BracoPintor.COMPRIMENTO, h / 2.0, DEGRAU), Vector3(0, h / 4.0, FUNDO + DEGRAU / 2.0)],
			# guarda-corpo invisível atrás: sem ele a pessoa passava do banco pra cima do carro
			[Vector3(BracoPintor.COMPRIMENTO, 1.6, 0.02), Vector3(0, h + 0.85, -FUNDO - 0.01)]]:
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = q[0]
		cs.shape = b
		cs.position = q[1]
		_corpo.add_child(cs)
	voltar_canto()


func voltar_canto() -> void:
	_soltar_da_mao()
	transform = Transform3D(Basis(Vector3.UP, PI / 2.0), CANTO)   # degrau virado pra dentro da cabine


func _dist() -> float:
	var d: Vector3 = m.pessoa.global_position - global_position
	return Vector2(d.x, d.z).length()


## a pessoa está em pé na plataforma?
func em_cima() -> bool:
	return m.pessoa.global_position.y - of.xf.origin.y > BracoPintor.ALTURA * 0.65 and _dist() < 1.2


func perto() -> bool:
	return m.pessoa != null and _dist() < DIST_PEGAR


func _process(_dt: float) -> void:
	if m.pessoa == null or not m.pe:
		# entrou no carro: banco na mão ou encostado no carro volta pro canto
		if na_mao or (m.carro and not m.pe and global_position.distance_to(m.carro.global_position) < 3.2 and position != CANTO):
			voltar_canto()
		return
	m.pessoa.collision_mask |= CAMADA
	m.pessoa.sem_degrau = not na_mao and _dist() < 1.6 and em_cima()
	_corpo.collision_layer = 0 if na_mao or m.pessoa.ocupado() else CAMADA   # o boneco trabalhando sozinho não tropeça nele
	if na_mao and _suporte and m.pessoa.modelo:
		_suporte.rotation.y = m.pessoa.modelo.rotation.y


## tecla B / botão: pega, coloca, ou (com ferramenta na mão) puxa pra frente
func tecla() -> void:
	if m.pessoa == null or m.pessoa.ocupado():
		return
	if of.mao and of.mao.ativo:
		puxar()
	elif na_mao:
		colocar()
	elif not perto():
		m.toast("O BANCO FICA NO CANTO DA CABINE DE PINTURA: chega nele e aperta B", 2.4)
	elif of.segurando != "" or (of.desm and of.desm.carregando != ""):
		m.toast("MÃO OCUPADA: guarda a peça primeiro", 1.8)
	else:
		pegar()


func pegar() -> void:
	if na_mao:
		return
	na_mao = true
	if m.pessoa.global_position.y - of.xf.origin.y > BracoPintor.ALTURA * 0.4:
		m.pessoa.global_position.y = of.xf.origin.y + 0.02   # estava em cima dele: desce
	_suporte = Node3D.new()
	m.pessoa.add_child(_suporte)
	_suporte.rotation.y = m.pessoa.modelo.rotation.y if m.pessoa.modelo else 0.0
	reparent(_suporte, false)
	# na frente da barriga, degrau virado pra pessoa
	transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.62, 0.46))
	m.pessoa.carregando = true
	m.toast("PEGOU O BANCO: leva até o carro e aperta B (ou E) pra colocar", 2.4)


func colocar() -> bool:
	var y: float = m.pessoa.modelo.global_rotation.y if m.pessoa.modelo else 0.0
	return _por(Vector3(sin(y), 0, cos(y)))


## com a ferramenta na mão: o banco vem pra sua frente (virado pra onde você olha)
func puxar() -> void:
	if _dist() > DIST_PUXAR:
		m.toast("O BANCO TÁ LONGE: ESC, pega ele no canto da cabine (B) e traz pra perto do carro", 2.6)
		return
	if em_cima():
		m.toast("DESCE DO BANCO PRA MUDAR ELE DE LUGAR", 1.6)
		return
	_por(Vector3(-sin(m.ape_yaw), 0, -cos(m.ape_yaw)))


## acha lugar na frente da pessoa (o mais perto possível do carro/parede sem entrar neles) e, se precisar,
## a pessoa dá um passo pra trás pra caber o degrau
func _por(frente: Vector3) -> bool:
	if not of.dentro(m.pessoa.global_position):
		m.toast("O BANCO É DA OFICINA: coloca ele lá dentro", 2.0)
		return false
	var esp: PhysicsDirectSpaceState3D = m.get_world_3d().direct_space_state
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(BracoPintor.COMPRIMENTO, 0.28, FUNDO * 2.0)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = caixa
	q.collision_mask = 1
	q.exclude = [m.pessoa.get_rid()]
	var chao: float = m.pessoa.global_position.y
	var base := Basis(Vector3.UP, atan2(-frente.x, -frente.z))   # degrau (+Z) virado pra pessoa
	var livre: float = FUNDO + DEGRAU + 0.3                       # do meio do banco até a pessoa
	var d := livre + 0.1
	while d > -0.3:
		var c: Vector3 = m.pessoa.global_position + frente * d
		q.transform = Transform3D(base, c + Vector3.UP * 0.32)
		if esp.intersect_shape(q, 1).is_empty() and not _no_carro(q.transform):
			var recuo := livre - d
			if recuo > 0.0 and m.pessoa.test_move(m.pessoa.global_transform, -frente * recuo):
				break   # não tem espaço pra trás
			if recuo > 0.0:
				m.pessoa.global_position -= frente * recuo
			_soltar_da_mao()
			global_transform = Transform3D(base, Vector3(c.x, chao, c.z))
			m.toast("BANCO NO LUGAR: anda pra cima dele pra subir", 1.8)
			return true
		d -= 0.04
	m.toast("NÃO CABE AQUI: escolhe um lugar com mais espaço", 1.8)
	return false


## o banco entraria na lataria? (a caixa de física do carro é menor que o carro: aqui vale a lataria de verdade)
func _no_carro(t: Transform3D) -> bool:
	if m.carro == null or m.visual == null or m.visual.corpo == null:
		return false
	var cx: AABB = m.visual.caixa_lataria().grow(0.05)
	var inv: Transform3D = m.visual.corpo.global_transform.affine_inverse()
	for i in 7:
		for z in [-FUNDO, 0.0, FUNDO]:
			var p: Vector3 = inv * (t * Vector3((i / 6.0 - 0.5) * BracoPintor.COMPRIMENTO, 0, z))
			if p.x > cx.position.x and p.x < cx.end.x and p.z > cx.position.z and p.z < cx.end.z:
				return true
	return false


func _soltar_da_mao() -> void:
	if get_parent() != of.raiz and of.raiz and get_parent() != null:
		reparent(of.raiz, false)
	if _suporte and is_instance_valid(_suporte):
		_suporte.queue_free()
	_suporte = null
	if na_mao and m.pessoa:
		m.pessoa.carregando = false
	na_mao = false
