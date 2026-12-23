class_name Mangueira
extends Node3D
## (23/12) mangueira da WAP: sai da máquina, corre pelo chão e sobe até o cabo da lança. Só visual (curva + cilindros)

const N := 26
var maquina: Node3D                  # de onde sai (ponto no mundo = origem)
var ponta: Node3D                    # cabo da lança
var chao := 0.0                      # altura do piso (mundo)
var _mm: MultiMesh


static func criar(pai: Node, de: Node3D, ate: Node3D, piso: float) -> Mangueira:
	var g := Mangueira.new()
	g.top_level = true
	g.maquina = de
	g.ponta = ate
	g.chao = piso + 0.014
	pai.add_child(g)
	return g


func _ready() -> void:
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	var c := CapsuleMesh.new()
	c.radius = 0.0125
	c.height = 1.0 + 0.025
	c.radial_segments = 8
	c.rings = 2
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.06, 0.06, 0.065)
	mt.roughness = 0.55
	c.material = mt
	_mm.mesh = c
	_mm.instance_count = N
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.custom_aabb = AABB(Vector3(-8, -3, -8), Vector3(16, 6, 16))
	add_child(mi)


func _process(_dt: float) -> void:
	if maquina == null or ponta == null or not is_instance_valid(maquina) or not is_instance_valid(ponta):
		return
	global_transform = Transform3D(Basis(), maquina.global_position)
	var a := maquina.global_position
	var b := ponta.global_position - ponta.global_basis.z.normalized() * 0.1
	var plano := Vector3(b.x - a.x, 0, b.z - a.z)
	var lado := plano.cross(Vector3.UP).normalized() if plano.length() > 0.05 else Vector3.RIGHT
	# quatro pontos de controle: cai da máquina, faz uma barriga no chão e sobe na mão
	var p1 := Vector3(a.x, chao, a.z) + plano * 0.12 + lado * 0.35
	var p2 := Vector3(b.x, chao, b.z) - plano * 0.18 + lado * 0.45
	var p3 := Vector3(b.x, lerpf(chao, b.y, 0.25), b.z) + lado * 0.05
	var ant := a
	for i in N:
		var t := float(i + 1) / N
		var u := 1.0 - t
		var p := a * pow(u, 4) + p1 * 4.0 * pow(u, 3) * t + p2 * 6.0 * u * u * t * t + p3 * 4.0 * u * pow(t, 3) + b * pow(t, 4)
		p.y = maxf(p.y, chao)
		var y := p - ant
		var c := y.length()
		if c > 0.0005:
			var yn := y / c
			var x := yn.cross(Vector3.UP if absf(yn.y) < 0.95 else Vector3.RIGHT).normalized()
			_mm.set_instance_transform(i, Transform3D(Basis(x, yn * c, x.cross(yn)), (p + ant) * 0.5 - global_position))
		ant = p
