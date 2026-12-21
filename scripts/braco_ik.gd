class_name BracoIK
extends SkeletonModifier3D
## (20/12) BRAÇO DO PRÓPRIO BONECO segurando a pistola na primeira pessoa (no lugar do braço de luva solto).
## Um TwoBoneIK3D leva o pulso da mão direita até o punho da pistola (o cotovelo aponta pra um "polo" embaixo
## e pro lado), e este modificador, que roda depois dele, gira a mão pra pegar no cabo do jeito certo
## e esconde a cabeça (escala ~0: cabelo e óculos vão junto), pra câmera ficar nos olhos sem ver o rosto por dentro.
## Funciona com o esqueleto Mixamo (avatar do Avaturn) e com o do kit UAL.

const NOMES := {
	"braco": ["RightArm", "upperarm_r"], "antebraco": ["RightForeArm", "lowerarm_r"], "mao": ["RightHand", "hand_r"],
	"cabeca": ["Head", "head"], "pescoco": ["Neck", "neck_01"], "medio": ["RightHandMiddle1", "middle_01_r"], "indicador": ["RightHandIndex1", "index_01_r"],
	"mindinho": ["RightHandPinky1", "pinky_01_r"],
	"braco_e": ["LeftArm", "upperarm_l"], "antebraco_e": ["LeftForeArm", "lowerarm_l"], "mao_e": ["LeftHand", "hand_l"],
}

var alvo: Node3D          # marcador no punho da pistola: origem = onde fica o pulso, +Y = pra onde vão os dedos,
						  # +Z = lado do indicador (subindo o cabo)
var esconder_cabeca := true
var _mao := -1
var _cabeca := -1
var _ombro := -1
var alcance := 0.5          # braço + antebraço (m, já na escala do boneco)
var mao_global := Vector3.ZERO   # onde o pulso ficou depois do IK (último quadro)
var _base_rest := Basis()  # mão no descanso, escrita na base (lado do indicador, dedos, palma)


static func _osso(sk: Skeleton3D, chave: String) -> int:
	for n in NOMES[chave]:
		var i := sk.find_bone(n)
		if i >= 0:
			return i
	for i in sk.get_bone_count():   # "mixamorig:RightHand" e parecidos
		var b := sk.get_bone_name(i)
		for n in NOMES[chave]:
			if b.ends_with(":" + n) or b.ends_with("_" + n):
				return i
	return -1


## monta no esqueleto do modelo. Devolve os nós criados (pra tirar depois) ou [] se o esqueleto não serve.
static func montar(modelo: Node3D, alvo_no: Node3D, polo: Node3D, alvo_esq: Node3D = null, polo_esq: Node3D = null) -> Array:
	var sk := modelo.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null:
		return []
	var ib := _osso(sk, "braco")
	var ia := _osso(sk, "antebraco")
	var im := _osso(sk, "mao")
	var imd := _osso(sk, "medio")
	var iin := _osso(sk, "indicador")
	var ipi := _osso(sk, "mindinho")
	if ib < 0 or ia < 0 or im < 0 or imd < 0 or iin < 0 or ipi < 0:
		return []
	var ik := TwoBoneIK3D.new()
	ik.name = "IKBracoPistola"
	sk.add_child(ik)
	ik.setting_count = 1
	ik.set_root_bone(0, ib)
	ik.set_middle_bone(0, ia)
	ik.set_end_bone(0, im)
	ik.set_target_node(0, ik.get_path_to(alvo_no))
	if polo:
		ik.set_pole_node(0, ik.get_path_to(polo))
	var b := BracoIK.new()
	b.name = "MaoNaPistola"
	b.alvo = alvo_no
	b._mao = im
	b._cabeca = _osso(sk, "cabeca")
	b._ombro = ib
	var esc := sk.global_basis.get_scale().x
	b.alcance = (sk.get_bone_global_rest(ia).origin.distance_to(sk.get_bone_global_rest(ib).origin)
		+ sk.get_bone_global_rest(im).origin.distance_to(sk.get_bone_global_rest(ia).origin)) * esc
	# a mão no descanso: dedos = pulso → nó do médio; lado = mindinho → indicador
	var r_mao := sk.get_bone_global_rest(im)
	var dedos := (sk.get_bone_global_rest(imd).origin - r_mao.origin).normalized()
	var lado := (sk.get_bone_global_rest(iin).origin - sk.get_bone_global_rest(ipi).origin)
	lado = (lado - dedos * lado.dot(dedos)).normalized()
	b._base_rest = Basis(lado, dedos, lado.cross(dedos)).inverse() * r_mao.basis.orthonormalized()
	sk.add_child(b)   # depois do IK: roda em seguida
	var nos := [ik, b]
	# a cabeça some pra câmera; uma "cabeça" invisível que só faz sombra fica no lugar (a sombra no chão continua inteira)
	var ip := _osso(sk, "pescoco")
	if ip >= 0:
		var ba := BoneAttachment3D.new()
		ba.name = "SombraCabeca"
		ba.bone_idx = ip
		sk.add_child(ba)
		var s := SphereMesh.new()
		s.radius = 0.105
		s.height = 0.25
		var mi := MeshInstance3D.new()
		mi.mesh = s
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		mi.position = Vector3(0, 0.15, 0.01) / maxf(sk.global_basis.get_scale().x, 0.001)
		mi.scale = Vector3.ONE / maxf(sk.global_basis.get_scale().x, 0.001)
		ba.add_child(mi)
		nos.append(ba)
	# braço esquerdo: desce do lado do corpo (a pose de mira deixava ele levantado na frente da câmera)
	var ie := [_osso(sk, "braco_e"), _osso(sk, "antebraco_e"), _osso(sk, "mao_e")]
	if alvo_esq and ie.min() >= 0:
		var ik2 := TwoBoneIK3D.new()
		ik2.name = "IKBracoEsquerdo"
		sk.add_child(ik2)
		sk.move_child(ik2, ik.get_index())
		ik2.setting_count = 1
		ik2.set_root_bone(0, ie[0])
		ik2.set_middle_bone(0, ie[1])
		ik2.set_end_bone(0, ie[2])
		ik2.set_target_node(0, ik2.get_path_to(alvo_esq))
		if polo_esq:
			ik2.set_pole_node(0, ik2.get_path_to(polo_esq))
		nos.append(ik2)
	return nos


## onde está o ombro direito agora (no mundo): o pintura_mao puxa a pistola pra perto se o braço não alcança
func ombro_global() -> Vector3:
	var sk := get_skeleton()
	if sk == null or _ombro < 0:
		return Vector3.ZERO
	return sk.global_transform * sk.get_bone_global_pose(_ombro).origin


func _process_modification_with_delta(_dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or _mao < 0 or alvo == null or not is_instance_valid(alvo):
		return
	if esconder_cabeca and _cabeca >= 0:
		sk.set_bone_pose_scale(_cabeca, Vector3.ONE * 0.001)
	# base pedida no espaço do esqueleto (sem escala e sem o espelho da pistola)
	var g := sk.global_transform.affine_inverse().basis * alvo.global_basis
	var dedos := g.y.normalized()
	var lado := g.z.normalized()
	lado = (lado - dedos * lado.dot(dedos)).normalized()
	var quer := Basis(lado, dedos, lado.cross(dedos)) * _base_rest
	var atual := sk.get_bone_global_pose(_mao)
	mao_global = sk.global_transform * atual.origin
	sk.set_bone_global_pose(_mao, Transform3D(quer.orthonormalized().scaled(atual.basis.get_scale()), atual.origin))
