class_name Motorista
extends Node
## (29/12) O DONO DIRIGINDO, ENTRANDO E SAINDO DO CARRO ("o carro tá andando sem uma alma vazia", "tá brotando do além").
## O boneco é o MESMO de quando está a pé (a Pessoa): no carro ele senta no banco de verdade de cada carro (medida "motorista"
## do carros.json: v = meio do volante, g = inclinação, r = raio, b = canto entre o encosto e o assento, tudo no espaço do corpo),
## com as mãos no volante (viram junto com a direção), os pés no assoalho e a cabeça olhando pra curva.
## SAIR: abre a porta, vira pra fora, põe os pés no chão, levanta, dá um passo pra trás e fecha a porta.
## ENTRAR: anda até a porta, abre, senta de costas, vira pra dentro, fecha a porta e pega no volante.
## Como ele já está na cena desde o carregamento, o jogo não precisa preparar o boneco na hora de clicar.

const ALTURA := 1.78          # as medidas da pose abaixo são deste tamanho
const Q_DIRIGE := Vector3(0, 0.52, -0.25)   # quadril em relação ao pé (raiz) na animação Driving
const Q_SENTA := Vector3(0, 0.52, -0.27)    # e na Sitting_Idle
const CABECA := 0.87          # do quadril até o topo da cabeça, sentado (com o fone)

var m                         # main
var ik: MembrosIK
var fase := ""                # "" (a pé) | "dirige" | saindo: "abre" "vira" "levanta" "afasta" | entrando: "vai" "abre_e" "chega" "senta" "vira_e"
var t := 0.0
var lado := 1.0               # porta usada: 1 = motorista (+x), -1 = passageiro
var _p: Pessoa
var _ao_fim := Callable()
var _k := 1.0                 # escala do boneco dentro do carro (carro muito baixo: até 10% menor)
var _s := {}                  # lugares calculados quando troca de carro: quadril, volante, inclinação, raio, piso, porta
var _g := {}                  # lugares desta saída/entrada, no mundo
var _esc := Vector3.ONE       # escala normal do modelo do boneco
var _porta_ja := false        # a porta já estava aberta (o dono abriu pelo botão): não mexe nela
var _e_porta := 0.0
var _olha := 0.0
var _joga := 0.0
var _vel_ant := 0.0
var _som: AudioStreamPlayer3D
var _preso_t := 0.0


func _init(main = null) -> void:
	m = main
	name = "Motorista"


# ---------------------------------------------------------------- medidas do carro
## onde fica o quadril, o volante e o assoalho (espaço do corpo do carro)
static func lugares(cv: CarroVisual, dd: Dictionary) -> Dictionary:
	var W := float(dd["W"])
	var mt: Dictionary = dd.get("motorista", {})
	var saia := float(dd.get("saia", 0.22))
	var meio := (float(dd["axF"]) + float(dd["axR"])) / 2.0
	var b: Array = mt.get("b", [W * 0.2, saia + 0.23, meio - 0.06])
	var banco := Vector3(b[0], b[1], b[2])
	var v: Array = mt.get("v", [banco.x, banco.y + 0.43, banco.z + 0.52])
	var vol := Vector3(v[0], v[1], v[2])
	var q := banco + Vector3(0, 0.11, 0.13)
	q.z = clampf(q.z, vol.z - 0.465, vol.z - 0.34)        # nem de braço esticado nem com o volante na barriga
	var teto := cv.teto_em(q.z) - 0.045
	var k := clampf((teto - banco.y) / (CABECA + 0.11), 0.9, 1.0)
	q.y = minf(q.y, teto - CABECA * k)
	return {"quadril": q, "vol": vol, "g": deg_to_rad(minf(float(mt.get("g", 20.0)), 55.0)), "r": float(mt.get("r", 0.185)), "k": k,
		"piso": clampf(banco.y - 0.27, saia + 0.05, saia + 0.32), "tem_vol": mt.has("v")}


## a porta de um lado: {pivo, giro, borda (canto de trás da porta, no espaço do pivô), compr} ou {} se o carro não tem porta solta
static func porta_de(cv: CarroVisual, ld: float) -> Dictionary:
	if not cv.partes.has("portas"):
		return {}
	for item in cv.partes["portas"]["lista"]:
		var pv: Node3D = item[0]
		if not is_instance_valid(pv) or not pv.visible:
			continue
		var id := ""
		for k in cv.pecas:
			if cv.pecas[k] == pv:
				id = k
		if not id.begins_with("PF"):
			continue
		var x := cv._ate_corpo(pv)
		if signf(x.origin.x) != ld:
			continue
		var cx := cv.caixa_peca(id)
		var tr := 1.0e9
		var canto := Vector3.ZERO
		for i in 8:                      # canto mais pra trás da porta fechada, na altura da maçaneta
			var c := x * cx.get_endpoint(i)
			if c.z < tr:
				tr = c.z
				canto = c
		canto = Vector3(x.origin.x + ld * 0.02, x.origin.y + 0.18, tr + 0.05)
		return {"id": id, "pivo": pv, "giro": item[1], "borda": x.affine_inverse() * canto, "compr": x.origin.z - tr, "z": x.origin.z, "ztras": tr}
	return {}


## carro novo na cena: mede o banco dele e, se o dono está dirigindo, senta nele
func carro_novo() -> void:
	_s = Motorista.lugares(m.visual, m.dados)
	if ocupado():
		_encerrar()
	if not m.pe:
		sentar()


func ocupado() -> bool:
	return fase != "" and fase != "dirige"


func _boneco() -> bool:
	if m.pessoa == null:
		m.pessoa = Pessoa.new()
		m.add_child(m.pessoa)
	_p = m.pessoa
	if _p.modelo == null:
		return false
	if ik == null or not is_instance_valid(ik):
		ik = MembrosIK.montar(_p.modelo)
		_esc = _p.modelo.scale
		_p.modelo.process_mode = Node.PROCESS_MODE_PAUSABLE     # a animação continua com a Pessoa desligada
	return true


## boneco no banco, dirigindo (sem animação de entrar)
func sentar() -> void:
	if not _boneco():
		return
	_soltar_porta()
	fase = "dirige"
	t = 0.0
	_p.dancar(false)
	_p.segurar("")
	_p.visible = true
	_p.travado = true
	_p.process_mode = Node.PROCESS_MODE_DISABLED
	_sombra(false)
	_p._tocar("Driving")
	_p.ritmo(1.0)
	_e_porta = 0.0
	quadro(0.0)


func _sombra(sim: bool) -> void:
	for n in _p.modelo.find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sim else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------- contas de lugar
func _corpo() -> Transform3D:
	return (m.visual.corpo as Node3D).global_transform.orthonormalized()


## carro no plano do chão (sem a inclinação da suspensão): serve pros pontos do lado de fora
func _plano() -> Transform3D:
	var b: Basis = m.carro.global_basis
	return Transform3D(Basis(Vector3.UP, atan2(b.z.x, b.z.z)), _corpo().origin)


func _chao(p: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.3, p + Vector3.DOWN * 2.2)
	q.exclude = [m.carro.get_rid(), _p.get_rid()]
	var h: Dictionary = m.get_world_3d().direct_space_state.intersect_ray(q)
	return h["position"] if not h.is_empty() else Vector3(p.x, _plano().origin.y, p.z)


func _cabe(p: Vector3) -> bool:
	var f := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.26
	c.height = 1.3
	f.shape = c
	f.transform = Transform3D(Basis(), _chao(p) + Vector3.UP * 1.02)
	f.exclude = [m.carro.get_rid(), _p.get_rid()]
	return m.get_world_3d().direct_space_state.intersect_shape(f, 1).is_empty()


## livre do meio do carro até o ponto (não sai do outro lado da parede)
func _sem_parede(z: float, x: float) -> bool:
	var pl := _plano()
	var q := PhysicsRayQueryParameters3D.create(pl * Vector3(0, 0.95, z), pl * Vector3(x, 0.95, z))
	q.exclude = [m.carro.get_rid(), _p.get_rid()]
	return m.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## escolhe a porta e calcula onde ele pisa. false = não tem lugar pra sair por nenhum lado
func _preparar() -> bool:
	var pl := _plano()
	var W := float(m.dados["W"])
	var qz: float = _s["quadril"].z
	var bx := absf(float(_s["quadril"].x))
	for ld: float in [1.0, -1.0]:
		var pt := Motorista.porta_de(m.visual, ld)
		var x_pe := W / 2.0 + 0.40
		if not _sem_parede(qz, ld * (x_pe + 0.28)) or not _cabe(pl * Vector3(ld * x_pe, 0, qz)):
			continue
		var z_tras: float = (float(pt["ztras"]) - 0.36) if not pt.is_empty() else qz - 0.45
		z_tras = minf(z_tras, qz - 0.3)
		var tras := _cabe(pl * Vector3(ld * (x_pe + 0.03), 0, z_tras)) and _sem_parede(z_tras, ld * (x_pe + 0.28))
		# quanto a porta abre: até a parede ou o carro do lado
		var abre := 1.0
		if not pt.is_empty():
			var ang := 2.0 * acos(clampf(absf((pt["giro"] as Quaternion).w), 0.0, 1.0))
			for zz: float in [0.25, 0.6, 0.9]:
				var a := pl * Vector3(ld * (W / 2.0 - 0.1), 0.8, float(pt["z"]) - float(pt["compr"]) * zz)
				var q := PhysicsRayQueryParameters3D.create(a, a + pl.basis.x * ld * 1.3)
				q.exclude = [m.carro.get_rid(), _p.get_rid()]
				var h: Dictionary = m.get_world_3d().direct_space_state.intersect_ray(q)
				if not h.is_empty():
					var folga: float = a.distance_to(h["position"]) - 0.16
					abre = minf(abre, asin(clampf(folga / float(pt["compr"]), 0.05, 1.0)) / maxf(ang, 0.1))
		if abre < 0.42:
			continue
		lado = ld
		_g = {"porta": pt, "abre": abre, "tras": tras,
			"p1": Vector3(ld * (bx + 0.22 + 0.27), 0, qz + 0.04),                  # raiz do boneco sentado de lado, pé pra fora
			"p2": _chao(pl * Vector3(ld * x_pe, 0, qz)),
			"p3": _chao(pl * Vector3(ld * (x_pe + 0.03), 0, z_tras if tras else qz)),
			"yaw_fora": ld * PI / 2.0, "yaw_fim": ld * 0.42}
		_g["y1"] = _chao(pl * Vector3(ld * (W / 2.0 + 0.12), 0, qz)).y
		return true
	return false


# ---------------------------------------------------------------- começar
## sai do carro com animação; devolve false se não dá (sem espaço): aí quem chamou põe ele do lado do carro de uma vez
func sair(ao_fim: Callable) -> bool:
	if not _boneco() or not _preparar():
		return false
	_ao_fim = ao_fim
	_porta_ja = m.visual.partes.has("portas") and m.visual.aberto("portas")
	_e_porta = 1.0 if _porta_ja else 0.0
	_fase("abre")
	return true


func entrar(ao_fim: Callable) -> bool:
	if not _boneco() or not _preparar():
		return false
	_ao_fim = ao_fim
	_porta_ja = m.visual.partes.has("portas") and m.visual.aberto("portas")
	_e_porta = 1.0 if _porta_ja else 0.0
	_p.dancar(false)
	_preso_t = 0.0
	_fase("vai")
	_p.travado = true
	return true


## aperta de novo no meio da animação: termina na hora
func pular() -> void:
	if not ocupado():
		return
	var entrando := fase in ["vai", "abre_e", "chega", "senta", "vira_e"]
	_encerrar()
	if entrando:
		sentar()
	var f := _ao_fim
	_ao_fim = Callable()
	if f.is_valid():
		f.call()


func _fase(f: String) -> void:
	fase = f
	t = 0.0
	match f:
		"abre":
			if not _g["porta"].is_empty() and not _porta_ja:
				_tocar_som("abre")
			elif _g["porta"].is_empty():
				_tocar_som("abre")
		"vira":
			_p._tocar("Sitting_Idle")
		"levanta":
			_p._tocar("Sitting_Exit")
			_p.ritmo(1.3)
			_sombra(true)
		"abre_e":
			_p.desejo = Vector3.ZERO
			_p.process_mode = Node.PROCESS_MODE_DISABLED
			_p._tocar("parado")
			_p.ritmo(1.0)
			_g["yaw0"] = _p.modelo.global_rotation.y
			_g["pos0"] = _p.modelo.global_position - _p._base_modelo
			_tocar_som("abre")
		"senta":
			_p._tocar("Sitting_Enter")
			_p.ritmo(1.55)
		"vira_e":
			_p._tocar("Driving")
			_p.ritmo(1.0)


## acaba a animação e devolve o boneco pra Pessoa, em pé do lado do carro
func _encerrar() -> void:
	_soltar_porta()
	if ik:
		ik.soltar()
	fase = ""
	if _p == null or _p.modelo == null:
		return
	var yaw: float = _p.modelo.global_rotation.y
	if _g.has("p3"):
		_p.global_position = _g["p3"] + Vector3.UP * 0.02
	_p.modelo.scale = _esc
	_p.modelo.position = _p._base_modelo
	_p.modelo.rotation = Vector3(0, yaw, 0)
	_p._yaw_alvo = yaw
	_p._girar = false
	_p._giro_ant = yaw
	_p._tem_p = false
	_p.velocity = Vector3.ZERO
	_p.desejo = Vector3.ZERO
	_p.travado = false
	_p.visible = true
	_p.process_mode = Node.PROCESS_MODE_INHERIT
	_p._tocar("parado")
	_p.ritmo(1.0)
	_sombra(true)


## a pé sem animação (testes, sem espaço, teleporte): só garante o boneco solto e inteiro
func levantar_ja() -> void:
	if not _boneco():
		return
	_g = {}
	_encerrar()


func _soltar_porta() -> void:
	var pt: Dictionary = _g.get("porta", {})
	if not pt.is_empty() and is_instance_valid(pt["pivo"]) and not _porta_ja:
		_por_porta(0.0)
	if not _porta_ja:
		_e_porta = 0.0


func _por_porta(e: float) -> void:
	_e_porta = e
	var pt: Dictionary = _g.get("porta", {})
	if pt.is_empty() or not is_instance_valid(pt["pivo"]) or _porta_ja:
		return
	var s := e * e * (3.0 - 2.0 * e)
	(pt["pivo"] as Node3D).quaternion = Quaternion.IDENTITY.slerp(pt["giro"], s * float(_g["abre"]))


func _tocar_som(qual: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _som == null:
		_som = AudioStreamPlayer3D.new()
		_som.bus = &"Efeitos"
		_som.unit_size = 5.0
		_som.max_distance = 45.0
		_som.volume_db = -3.0
		add_child(_som)
	var arq := "res://audio/carro/porta_%s.wav" % qual
	if ResourceLoader.exists(arq):
		_som.stream = load(arq)
		_som.pitch_scale = randf_range(0.96, 1.04)
		_som.global_position = _corpo() * Vector3(lado * float(m.dados["W"]) / 2.0, 0.6, _s["quadril"].z)
		_som.play()


# ---------------------------------------------------------------- cada quadro
## raiz do boneco sentado no banco, no mundo
func _raiz_banco(ld := 1.0) -> Transform3D:
	var q: Vector3 = _s["quadril"]
	q.x *= ld
	return _corpo() * Transform3D(Basis(), q - Q_DIRIGE * float(_s["k"]))


func _por(x: Transform3D, k: float) -> void:
	_p.modelo.global_transform = Transform3D(x.basis.orthonormalized().scaled(_esc * k), x.origin + _p._base_modelo * k)


static func _macio(x: float) -> float:
	var c := clampf(x, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)


func quadro(dt: float) -> void:
	if fase == "" or _p == null or m.carro == null or m.visual == null or _s.is_empty():
		return
	t += dt
	_vida(dt)
	match fase:
		"dirige":
			_por(_raiz_banco(), _s["k"])
			_volante(1.0)
			_pes_dentro(1.0)
		"abre":       # porta abre, a mão da porta sai do volante e ele já olha pra fora
			var troca := 0.42 if lado < 0.0 else 0.0      # sai pelo passageiro: escorrega pro outro banco
			var dur := 0.45 + troca
			var x := _raiz_banco()
			if troca > 0.0:
				x.origin = x.origin.lerp(_raiz_banco(-1.0).origin, _macio(t / dur))
			_por(x, _s["k"])
			_por_porta(maxf(_e_porta, clampf((t - 0.12 - troca * 0.5) / 0.75, 0.0, 1.0)))
			_volante(1.0 - _macio(t / 0.35), troca == 0.0)
			_mao_porta(_macio(t / 0.3) * 0.9, true)
			_pes_dentro(1.0)
			if t >= dur:
				_g["ini"] = x
				_fase("vira")
		"vira", "vira_e":
			var dur := 0.52
			var u := clampf(t / dur, 0.0, 1.0)
			if fase == "vira_e":
				u = 1.0 - u
			_por_porta(maxf(_e_porta, clampf(_e_porta + dt / 0.75, 0.0, 1.0)) if fase == "vira" else 1.0 - _macio((t - 0.28) / 0.5))
			var e := _macio(u)
			var x0 := _raiz_banco(lado if lado < 0.0 else 1.0)
			var x1 := _raiz_lado()
			var x := Transform3D(Basis(x0.basis.get_rotation_quaternion().slerp(x1.basis.get_rotation_quaternion(), e)), x0.origin.lerp(x1.origin, e))
			_por(x, lerpf(_s["k"], 1.0, e))
			# os pés passam por cima da soleira
			_pes_giro(u)
			_mao_porta((1.0 - _macio(u / 0.7)) * 0.9, true)
			if fase == "vira_e":
				_volante(_macio((t - 0.25) / 0.27), lado > 0.0)
				if t >= dur and _e_porta > 0.0 and not _porta_ja:
					_por_porta(maxf(0.0, 1.0 - _macio((t - 0.28) / 0.5)))
				if t >= 0.80:
					_tocar_som("fecha")
					_acabou_entrar()
			elif u >= 1.0:
				_fase("levanta")
		"levanta", "senta":
			var dur := 0.78 if fase == "levanta" else 0.84
			var u := clampf(t / dur, 0.0, 1.0)
			if fase == "senta":
				u = 1.0 - u
			if fase == "levanta":
				_por_porta(minf(1.0, _e_porta + dt / 0.75))
			var x1 := _raiz_lado()
			var e := _macio((u - 0.08) / 0.72)
			var fim: Vector3 = _g["p2"]
			_por(Transform3D(Basis(Vector3.UP, _yaw_carro() + float(_g["yaw_fora"])), x1.origin.lerp(fim, e)), 1.0)
			_pes_chao((1.0 - _macio((u - 0.35) / 0.5)))
			if t >= dur:
				_fase("afasta" if fase == "levanta" else "vira_e")
		"afasta", "chega":     # um passo pra trás, saindo da frente da porta (e o contrário na entrada)
			var dur := 0.62 if _g["tras"] else 0.4
			var u := clampf(t / dur, 0.0, 1.0)
			var e := _macio(u) if fase == "afasta" else 1.0 - _macio(u)
			var a: Vector3 = _g["p2"]
			var b: Vector3 = _g["p3"]
			var yaw := _yaw_carro() + lerp_angle(float(_g["yaw_fora"]), float(_g["yaw_fim"]), e)
			_por(Transform3D(Basis(Vector3.UP, yaw), a.lerp(b, e)), 1.0)
			_passo(sin(u * PI) * a.distance_to(b) / dur * 1.5, fase == "afasta")
			if fase == "afasta":
				var fecha := clampf((t - dur * 0.45) / 0.55, 0.0, 1.0)
				_por_porta(1.0 - fecha)
				_mao_porta(_macio((t - dur * 0.35) / 0.25) * (1.0 - _macio((t - dur * 0.45 - 0.55) / 0.15)), false)
				if fecha >= 1.0 and not _g.has("bateu"):
					_g["bateu"] = true
					_tocar_som("fecha")
				if t >= dur * 0.45 + 0.72:
					_acabou_sair()
			else:
				_por_porta(minf(1.0, _e_porta + dt / 0.75))
				_mao_porta(1.0 - _macio(u / 0.35), false)
				if u >= 1.0:
					_fase("senta")
		"vai":
			_andar_ate(dt)
		"abre_e":     # chegou: ajeita o corpo, pega na maçaneta e puxa
			var dur := 0.55
			var u := clampf(t / dur, 0.0, 1.0)
			var e := _macio(u / 0.5)
			var yaw := lerp_angle(float(_g["yaw0"]), _yaw_carro() + float(_g["yaw_fim"]), e)
			_por(Transform3D(Basis(Vector3.UP, yaw), (_g["pos0"] as Vector3).lerp(_g["p3"], e)), 1.0)
			_passo(0.0, false)
			_por_porta(maxf(_e_porta, clampf((t - 0.22) / 0.75, 0.0, 1.0)))
			_mao_porta(_macio(u / 0.4), false)
			if u >= 1.0:
				_fase("chega")


func _acabou_sair() -> void:
	_encerrar()
	var f := _ao_fim
	_ao_fim = Callable()
	if f.is_valid():
		f.call()


func _acabou_entrar() -> void:
	sentar()
	var f := _ao_fim
	_ao_fim = Callable()
	if f.is_valid():
		f.call()


func _yaw_carro() -> float:
	var b: Basis = m.carro.global_basis
	return atan2(b.z.x, b.z.z)


## raiz do boneco sentado de lado no banco, com as pernas pra fora
func _raiz_lado() -> Transform3D:
	var c := _corpo()
	var q: Vector3 = _s["quadril"]
	var p := c * Vector3((_g["p1"] as Vector3).x, q.y - Q_SENTA.y, (_g["p1"] as Vector3).z)
	return Transform3D(Basis(Vector3.UP, _yaw_carro() + float(_g["yaw_fora"])), p)


## a perna anda na velocidade pedida (a Pessoa está desligada, então a árvore de animação é daqui)
func _passo(v: float, pra_tras: bool) -> void:
	if _p.arvore == null or _p._metros.is_empty():
		_p._tocar("anda" if v > 0.2 else "parado")
		return
	if not (_p.atual in Pessoa.LOCO):
		_p.arvore.set("parameters/tr/transition_request", "loco")
		_p.atual = "anda"
	_p.arvore.set("parameters/ts/scale", 1.0)
	_p.arvore.set("parameters/passos/blend_position", _p._metros[0][0])
	_p.arvore.set("parameters/ritmo/scale", (-1.0 if pra_tras else 1.0) * maxf(v, 0.4) / float(_p._metros[0][1]))
	_p.arvore.set("parameters/loco/blend_amount", clampf(v / 0.7, 0.0, 1.0))


## anda até o lado da porta dando a volta no carro (a física dele continua ligada)
func _andar_ate(dt: float) -> void:
	_preso_t += dt
	var pl := _plano()
	var eu := pl.affine_inverse() * _p.global_position
	var alvo: Vector3 = pl.affine_inverse() * (_g["p3"] as Vector3)
	var hw := float(m.dados["W"]) / 2.0 + 0.42
	var zf: float = float(m.visual.frente_z) + 0.45
	var zt: float = float(m.visual.tras_z) - 0.45
	if zf < zt:
		var o := zf
		zf = zt
		zt = o
	var ir := alvo
	if eu.x * lado < hw - 0.22:                     # não está do lado da porta: vai pelos cantos
		var volta_f := absf(zf - eu.z) + absf(zf - alvo.z)
		var volta_t := absf(zt - eu.z) + absf(zt - alvo.z)
		var z := zf if volta_f < volta_t else zt
		if eu.z > zf - 0.2: z = zf
		elif eu.z < zt + 0.2: z = zt
		if absf(eu.z - z) > 0.3 and (eu.z < zf - 0.2 and eu.z > zt + 0.2):
			ir = Vector3(signf(eu.x) * maxf(absf(eu.x), hw), 0, z)
		else:
			ir = Vector3(lado * (hw + 0.1), 0, z)
	var d := pl.basis * Vector3(ir.x - eu.x, 0, ir.z - eu.z)
	var falta := Vector2(alvo.x - eu.x, alvo.z - eu.z).length()
	if falta < 0.32 or _preso_t > 4.5:
		_fase("abre_e")
		return
	_p.desejo = d.normalized() * (1.0 if falta > 0.8 else 0.7)
	_p.correndo = falta > 2.2


# ---------------------------------------------------------------- mãos, pés e cabeça
func _volante(peso: float, esquerda := true) -> void:
	if ik == null:
		return
	var c := _corpo()
	var g: float = _s["g"]
	var cima := Vector3(0, cos(g), sin(g))
	var frente := Vector3(0, -sin(g), cos(g))
	var r: float = _s["r"]
	var gira: float = clampf(-_dir(), -1.0, 1.0) * 0.95
	for par in [["mao_e", 0.30, 1.0], ["mao_d", PI - 0.30, -1.0]]:
		var a: Dictionary = ik.alvo[par[0]]
		var w := peso if par[0] == "mao_d" or esquerda else 0.0
		if w <= 0.0:
			if float(a.get("dono", 0.0)) == 1.0:
				a["peso"] = 0.0
				a["dono"] = 0.0
			continue
		var fi: float = par[1] + gira
		var sinal: float = par[2]
		var raio := Vector3(cos(fi), 0, 0) + cima * sin(fi)
		var tang := (Vector3(-sin(fi), 0, 0) + cima * cos(fi)) * sinal
		var dedos := (frente * 0.86 + Vector3(0, 0.12, 0.35) - raio * 0.22).normalized()
		var aro: Vector3 = (_s["vol"] as Vector3) + raio * r
		a["peso"] = w
		a["dono"] = 1.0
		a["giro"] = 1.0
		a["ponto"] = c * (aro - dedos * 0.07 + raio * 0.028)
		a["polo"] = c.basis * Vector3(sinal * 0.55, -1.0, -0.15)
		a["dedos"] = c.basis * dedos
		a["lado"] = c.basis * tang


func _dir() -> float:
	return clampf(m.carro.steering / 0.5, -1.0, 1.0) if fase == "dirige" else 0.0


func _pes_dentro(w: float) -> void:
	if ik == null:
		return
	var c := _corpo()
	var q: Vector3 = _s["quadril"]
	var x := q.x * (lado if lado < 0.0 and fase == "abre" and t > 0.4 else 1.0)
	var z: float = minf(q.z + 0.76, (_s["vol"] as Vector3).z + 0.42)
	for par in [["pe_e", 0.13, 0.04], ["pe_d", -0.07, 0.0]]:
		_pe(par[0], c * Vector3(x + par[1], float(_s["piso"]) + 0.10, z - par[2]), c.basis * Vector3(par[1] * 1.6, 1.0, 0.25), w, c.basis.x, -0.35)


func _pe(k: String, p: Vector3, polo: Vector3, w: float, eixo := Vector3.ZERO, ang := 0.0) -> void:
	var a: Dictionary = ik.alvo[k]
	a["peso"] = w
	a["ponto"] = p
	a["polo"] = polo
	a["dedos"] = null
	a["lado"] = eixo if eixo != Vector3.ZERO else null
	a["giro"] = ang


## pés no chão, do lado de fora, com ele sentado no banco (o banco do rebaixado é mais baixo que uma cadeira: o joelho sobe)
func _ponto_pe(k: float) -> Vector3:
	var pl := _plano()
	var p := pl * Vector3((_g["p1"] as Vector3).x + lado * 0.13, 0, (_g["p1"] as Vector3).z + k)
	p.y = float(_g["y1"]) + 0.085
	return p


func _pes_chao(w: float) -> void:
	if ik == null:
		return
	# de lado pra fora (yaw 90°), a esquerda dele fica pro lado de trás do carro na porta do motorista
	var fora: Vector3 = _plano().basis * Vector3(lado * 0.5, 1.0, 0)
	_pe("pe_e", _ponto_pe(-0.13 * lado), fora, w)
	_pe("pe_d", _ponto_pe(0.13 * lado), fora, w)


func _pes_giro(u: float) -> void:
	if ik == null:
		return
	var c := _corpo()
	var q: Vector3 = _s["quadril"]
	var x := q.x * (lado if lado < 0.0 else 1.0)
	var z: float = minf(q.z + 0.76, (_s["vol"] as Vector3).z + 0.42)
	# o pé do lado da porta vai primeiro
	for par in [["pe_e", 0.13, -0.13 * lado, 0.0 if lado > 0.0 else 0.28], ["pe_d", -0.07, 0.13 * lado, 0.28 if lado > 0.0 else 0.0]]:
		var e := _macio((u - par[3]) / 0.72)
		var a := c * Vector3(x + par[1], float(_s["piso"]) + 0.10, z)
		var b := _ponto_pe(par[2])
		var p := a.lerp(b, e)
		p += c.basis * Vector3(0, sin(e * PI) * 0.17, 0)
		_pe(par[0], p, (c.basis * Vector3(par[1] * 1.6, 1.0, 0.25)).lerp(_plano().basis * Vector3(lado * 0.5, 1.0, 0), e), 1.0)


## a mão acompanha a porta: por dentro (puxador) ou por fora (borda/maçaneta), só enquanto alcança
func _mao_porta(w: float, dentro: bool) -> void:
	if ik == null:
		return
	var k := "mao_e" if (lado > 0.0) == dentro else "mao_d"
	if not dentro:
		k = "mao_d" if lado < 0.0 else "mao_e"
	var a: Dictionary = ik.alvo[k]
	var pt: Dictionary = _g.get("porta", {})
	if w <= 0.01 or pt.is_empty() or not is_instance_valid(pt["pivo"]) or _porta_ja:
		if float(a.get("dono", 0.0)) == 2.0:
			a["peso"] = 0.0
			a["dono"] = 0.0
		return
	var pv: Node3D = pt["pivo"]
	var x := (pv.global_transform as Transform3D)
	var b: Vector3 = pt["borda"]
	var p: Vector3
	var cb := _corpo().basis
	if dentro:
		p = x * (b.lerp(Vector3(0, b.y, 0), 0.45)) + Vector3.DOWN * 0.06
	else:
		p = x * b + Vector3.UP * 0.06
	var ombro := _p.modelo.global_position + Vector3.UP * (1.30 if not dentro else 0.98)
	var alc := 1.0 - _macio((ombro.distance_to(p) - 0.56) / 0.24)
	a["peso"] = w * alc
	a["dono"] = 2.0
	a["ponto"] = p
	a["polo"] = Vector3.DOWN + cb.x * lado * 0.2
	a["dedos"] = null
	a["giro"] = 0.0


func _vida(dt: float) -> void:
	if _p.vivo == null or dt <= 0.0:
		return
	var v := _p.vivo
	v.ponto = null
	v.curva = 0.0
	v.olhar_alto = 0.0
	match fase:
		"dirige":
			var vel: float = m.carro.linear_velocity.dot(m.carro.global_basis.z)
			var ac := clampf((vel - _vel_ant) / maxf(dt, 0.004), -14.0, 14.0)
			_vel_ant = vel
			_joga = lerpf(_joga, ac, 1.0 - exp(-dt * 5.0))
			_olha = lerpf(_olha, _dir() * 0.75, 1.0 - exp(-dt * 4.0))
			v.forca = 1.0
			v.olhar = _olha
			v.tomba = clampf(-0.05 - _joga * 0.012, -0.18, 0.12)      # encostado no banco; freou, vai pra frente
		"abre":
			v.forca = 1.0
			v.olhar = 0.9 * lado
			v.tomba = -0.02
		"vira", "vira_e":
			v.forca = 1.0
			v.olhar = 0.2 * lado if fase == "vira" else -0.35 * lado
			v.tomba = 0.30                                      # abaixa a cabeça pra passar no batente
		"levanta", "senta":
			v.forca = 1.0
			v.olhar = 0.0
			var u := clampf(t / 0.8, 0.0, 1.0)
			v.tomba = 0.32 * (1.0 - u if fase == "levanta" else u)
		"afasta", "chega", "abre_e":
			v.forca = 0.8
			v.olhar = 0.0
			v.tomba = 0.05
		_:
			return
	v.passo(dt)


# ---------------------------------------------------------------- câmera
## câmera de lado, um pouco atrás, mostrando a porta. Carro de chapa única (a porta do modelo não abre): filma de trás, e a
## traseira do próprio carro esconde a porta: ele aparece saindo do lado do carro
func camera(dt: float) -> bool:
	if not ocupado():
		return false
	var pl := _plano()
	var W := float(m.dados["W"])
	var q: Vector3 = _s["quadril"]
	var tem_porta := not (_g["porta"] as Dictionary).is_empty()
	var foco: Vector3
	if fase == "vai":
		foco = _p.lisa() + Vector3.UP * 1.1
	else:
		foco = pl * Vector3(lado * (W / 2.0 + 0.15), 0.0, q.z - 0.12)
		foco.y = float((_g["p2"] as Vector3).y) + 0.92
	var alvo := pl * Vector3(lado * (W / 2.0 + 2.5), 0, q.z - 2.7)
	alvo.y = foco.y + 0.75
	if not tem_porta:
		alvo = pl * Vector3(lado * 0.15, 0, minf(float(m.visual.tras_z), float(m.visual.frente_z)) - 2.9)
		alvo.y = foco.y + 0.95
	var ray := PhysicsRayQueryParameters3D.create(foco, alvo)
	ray.exclude = [m.carro.get_rid(), _p.get_rid()]
	var hit: Dictionary = m.get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		alvo = foco + (Vector3(hit["position"]) - foco) * 0.88
	if not _g.has("foco"):
		var cam: Camera3D = m.cam
		_g["foco"] = cam.global_position - cam.global_basis.z * cam.global_position.distance_to(foco)
	_g["foco"] = (_g["foco"] as Vector3).lerp(foco, 1.0 - exp(-dt * 5.0))
	m.cam_pos = (m.cam_pos as Vector3).lerp(alvo, 1.0 - exp(-dt * (2.2 if fase in ["vai", "abre"] else 3.6)))
	m.cam.global_position = m.cam_pos
	m.cam.look_at(_g["foco"], Vector3.UP)
	return true


# ---------------------------------------------------------------- foto de conferência (testes/fotos_motorista.gd)
static func montar_foto(cv: CarroVisual) -> Motorista:
	var falso := FalsoMain.new()
	falso.visual = cv
	falso.dados = cv.d
	cv.add_child(falso)
	falso.carro = VehicleBody3D.new()
	falso.carro.freeze = true
	falso.add_child(falso.carro)
	var mt := Motorista.new(falso)
	falso.add_child(mt)
	mt.carro_novo()
	falso.mot = mt
	return mt


class FalsoMain extends Node3D:
	var visual: CarroVisual
	var dados: Dictionary
	var carro: VehicleBody3D
	var pessoa: Pessoa
	var pe := false
	var cam: Camera3D
	var cam_pos := Vector3.ZERO
	var mot: Motorista
	func _process(dt: float) -> void:
		if mot:
			mot.quadro(dt)
			if cam:
				mot.camera(dt)
