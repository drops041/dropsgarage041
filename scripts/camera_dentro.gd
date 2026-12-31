extends RefCounted
## (30/12) PRIMEIRA PESSOA DIRIGINDO: a câmera fica nos olhos do motorista, presa na lataria (inclina e balança junto com o carro).
## Enquanto está dentro: some a cabeça do boneco (o corpo e as mãos no volante ficam) e os vidros, que de dentro escureciam a rua.
const FOV := 74.0
const VOLANTE_DIREITO := ["hilux", "fortuner", "monaro"]      # modelo de fora, com o volante na direita: olha de lá, sem o boneco (a mão ficava no ar)
const VIDRO_PRETO := {"s10": ["material_20"]}                  # o vidro deste modelo é chapa preta, não é o material de vidro do jogo
var m: Node
var ligada := false
var _vidros: Array = []          # malhas de vidro escondidas
var _sk: Skeleton3D
var _cab := -1
var _baixo := 0.0                # olhar pra cima/baixo
var _mola := Vector3.ZERO        # o corpo vai pra frente na freada e pro lado na curva
var _v := Vector3.ZERO
var _sem_maos := false


func _init(main: Node) -> void:
	m = main


## posição dos olhos no espaço da lataria
static func olhos(s: Dictionary, id := "") -> Vector3:
	var q: Vector3 = s["quadril"]
	var k := float(s["k"])
	return Vector3(-q.x if id in VOLANTE_DIREITO else q.x, q.y + (Motorista.CABECA - 0.145) * k, q.z + 0.14 * k)


static func _e_vidro(mt: Material) -> bool:
	var sm := mt as ShaderMaterial
	return sm != null and sm.shader != null and sm.shader.resource_path.ends_with("vidro.gdshader")


## tira os vidros da frente dos olhos. Devolve o que mexeu: [malha, -1] escondida inteira, [malha, i, material] só um pedaço dela
static func tirar_vidros(cv: Node) -> Array:
	var res := []
	var pretos: Array = VIDRO_PRETO.get(str(cv.d["id"]), [])
	var nada: StandardMaterial3D = null
	for n: MeshInstance3D in cv.find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null or not n.visible:
			continue
		var quais := []
		for i in n.mesh.get_surface_count():
			var de_fabrica := n.mesh.surface_get_material(i)
			if _e_vidro(n.get_active_material(i)) or (de_fabrica and de_fabrica.resource_name in pretos):
				quais.append(i)
		if quais.is_empty():
			continue
		if quais.size() == n.mesh.get_surface_count():
			res.append([n, -1])
			n.visible = false
			continue
		if nada == null:                       # vidro na mesma malha da lataria: só ele fica transparente
			nada = StandardMaterial3D.new()
			nada.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			nada.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			nada.albedo_color = Color(0, 0, 0, 0)
		for i in quais:
			res.append([n, i, n.get_surface_override_material(i)])
			n.set_surface_override_material(i, nada)
	return res


static func por_vidros(lista: Array) -> void:
	for v in lista:
		if is_instance_valid(v[0]):
			if v[1] < 0:
				(v[0] as Node3D).visible = true
			else:
				(v[0] as MeshInstance3D).set_surface_override_material(v[1], v[2])
	lista.clear()


func entrar() -> void:
	if ligada:
		return
	ligada = true
	_vidros = tirar_vidros(m.visual)
	var p = m.pessoa
	_sem_maos = p != null and str(m.dados["id"]) in VOLANTE_DIREITO
	if _sem_maos:
		p.visible = false
	if p and p.modelo:
		for sk: Skeleton3D in p.modelo.find_children("*", "Skeleton3D", true, false):
			for i in sk.get_bone_count():
				if sk.get_bone_name(i).to_lower().trim_prefix("mixamorig_").trim_prefix("mixamorig:") == "head":
					_sk = sk
					_cab = i
	_mola = Vector3.ZERO
	_v = m.carro.linear_velocity if m.get("carro") else Vector3.ZERO


func sair() -> void:
	if not ligada:
		return
	ligada = false
	por_vidros(_vidros)
	if _sem_maos and is_instance_valid(m.pessoa):
		m.pessoa.visible = true
	_sem_maos = false
	if is_instance_valid(_sk) and _cab >= 0:
		_sk.set_bone_pose_scale(_cab, Vector3.ONE)
	_sk = null
	_cab = -1
	m.cam.near = 0.05


func olhar(dy: float) -> void:
	_baixo = clampf(_baixo - dy, -0.7, 0.5)


func quadro(dt: float) -> void:
	entrar()
	if is_instance_valid(_sk) and _cab >= 0:
		_sk.set_bone_pose_scale(_cab, Vector3.ONE * 0.001)
	var corpo: Transform3D = m.visual.corpo.global_transform.orthonormalized()
	var v: Vector3 = m.carro.linear_velocity
	var ac: Vector3 = corpo.basis.inverse() * ((v - _v) / maxf(dt, 0.004))
	_v = v
	var quer := Vector3(clampf(-ac.x * 0.004, -0.05, 0.05), 0.0, clampf(-ac.z * 0.005, -0.05, 0.06))
	_mola = _mola.lerp(quer, 1.0 - exp(-dt * 5.0))
	var treme: float = m.tremor
	m.tremor = maxf(0.0, treme - dt * 1.5)
	var pos := olhos(m.motorista._s, str(m.dados["id"])) + _mola + Vector3(0, randf_range(-1, 1) * treme * 0.03, 0)
	var cam: Camera3D = m.cam
	cam.near = 0.03
	cam.fov = FOV
	var giro := Basis(Vector3.UP, PI + m.cam_yaw) * Basis(Vector3.RIGHT, _baixo - 0.12)
	cam.global_transform = Transform3D(corpo.basis * giro, corpo * pos)
	if m.visual.painel:
		m.visual.painel.ponteiros(m.ronco.rpm if m.ronco else 0.0, m.carro.linear_velocity.length() * 3.6)
	m.cam_pos = m.xf_liso.origin - m.xf_liso.basis.z * 6.8 + Vector3.UP * 2.4      # voltou pra câmera de fora: começa atrás do carro
