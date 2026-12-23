class_name CorpoVivo
extends SkeletonModifier3D
## (23/12) camada de vida por cima da animação: a cabeça olha pra onde a câmera olha, o peito puxa a curva antes do
## quadril e o tronco sente a arrancada e a freada. Tudo com mola (começa e termina macio), nada de giro seco.
## Roda por último no esqueleto; a Pessoa só diz os alvos em graus de giro em relação ao corpo.

const OSSOS := {"peito": ["Spine2", "spine_03"], "meio": ["Spine1", "spine_02"], "baixo": ["Spine", "spine_01"], "pescoco": ["Neck", "neck_01"], "cabeca": ["Head", "head"]}

var olhar := 0.0        # giro da cabeça (rad, + = esquerda) em relação ao corpo
var olhar_alto := 0.0   # cabeça pra cima (+) ou pra baixo (-)
var curva := 0.0        # quanto o peito puxa a curva (rad)
var tomba := 0.0        # tronco pra frente (+) / pra trás (-)
var forca := 1.0        # 0 desliga tudo (dançando, trabalhando, primeira pessoa)
var ponto = null        # (trabalhando) Vector3 no mundo: a cabeça olha exatamente pra lá, seja qual for a animação
var _mira := 0.0
var _b := {}
var _v := {"olhar": [0.0, 0.0], "alto": [0.0, 0.0], "curva": [0.0, 0.0], "tomba": [0.0, 0.0], "forca": [0.0, 0.0]}


static func montar(modelo: Node3D) -> CorpoVivo:
	var sk := modelo.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null:
		return null
	var c := CorpoVivo.new()
	c.name = "CorpoVivo"
	for k in OSSOS:
		for n in OSSOS[k]:
			if sk.find_bone(n) >= 0:
				c._b[k] = sk.find_bone(n)
	if c._b.size() < OSSOS.size():
		c.free()
		return null
	sk.add_child(c)
	return c


## mola sem balanço (criticamente amortecida): [valor, velocidade]
static func mola(par: Array, alvo: float, w: float, dt: float) -> void:
	var x: float = par[0] - alvo
	var t: float = (par[1] + w * x) * dt
	var e := exp(-w * dt)
	par[1] = (par[1] - w * t) * e
	par[0] = alvo + (x + t) * e


func passo(dt: float) -> void:
	mola(_v["olhar"], olhar, 6.5, dt)
	mola(_v["alto"], olhar_alto, 6.0, dt)
	mola(_v["curva"], curva, 9.0, dt)
	mola(_v["tomba"], tomba, 8.0, dt)
	mola(_v["forca"], forca, 7.0, dt)


func _process_modification() -> void:
	var f: float = _v["forca"][0]
	if f < 0.01:
		return
	var sk := get_skeleton()
	var inv := sk.global_basis.orthonormalized().inverse()
	var cima := (inv * Vector3.UP).normalized()
	var lado := (inv * (sk.get_parent_node_3d().global_basis.orthonormalized() * Vector3.RIGHT)).normalized()
	var modelo := owner_modelo
	if modelo:
		lado = (inv * (modelo.global_basis.orthonormalized() * Vector3.RIGHT)).normalized()
	var cur: float = _v["curva"][0] * f
	var tom: float = _v["tomba"][0] * f
	var olh: float = _v["olhar"][0] * f
	var alt: float = _v["alto"][0] * f
	_gira(sk, "baixo", Quaternion(cima, cur * 0.3) * Quaternion(lado, tom * 0.5))
	_gira(sk, "meio", Quaternion(cima, cur * 0.35 + olh * 0.06) * Quaternion(lado, tom * 0.5))
	_gira(sk, "peito", Quaternion(cima, cur * 0.35 + olh * 0.12))
	_gira(sk, "pescoco", Quaternion(cima, olh * 0.32 - cur * 0.3) * Quaternion(lado, -alt * 0.4 - tom * 0.4))
	_gira(sk, "cabeca", Quaternion(cima, olh * 0.5 - cur * 0.3) * Quaternion(lado, -alt * 0.6 - tom * 0.4))
	if ponto != null and modelo:
		# pra onde o rosto aponta agora -> pra onde devia apontar (metade no pescoço, o resto na cabeça)
		for par in [["pescoco", 0.4], ["cabeca", 0.85]]:
			var ic: int = _b["cabeca"]
			var gc := sk.get_bone_global_pose(ic)
			var frente_osso := (sk.get_bone_global_rest(ic).basis.orthonormalized().inverse() * (inv * (modelo.global_basis.orthonormalized() * Vector3.BACK))).normalized()
			var olha_agora := (gc.basis.orthonormalized() * frente_osso).normalized()
			var quer := ((sk.global_transform.affine_inverse() * (ponto as Vector3)) - gc.origin).normalized()
			var ang := olha_agora.angle_to(quer)
			if ang > 0.01 and ang < 3.0:      # no máximo uns 40° de pescoço + cabeça (senão parece quebrado)
				_gira(sk, par[0], Quaternion.IDENTITY.slerp(Quaternion(olha_agora, quer), minf(float(par[1]), 0.36 / ang) * f))


var owner_modelo: Node3D


func _gira(sk: Skeleton3D, k: String, q: Quaternion) -> void:
	var i: int = _b[k]
	var t := sk.get_bone_global_pose(i)
	t.basis = Basis(q) * t.basis
	sk.set_bone_global_pose(i, t)
