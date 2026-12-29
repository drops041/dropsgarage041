class_name MembrosIK
extends SkeletonModifier3D
## (29/12) leva mão e pé do boneco até um ponto: mãos no volante, na porta, pé no pedal e no chão.
## Conta de dois ossos (braço/antebraço, coxa/canela) com PESO: de 0 (a animação manda) até 1 (o alvo manda), então a mão
## sai do volante e volta pra animação sem pulo. Roda depois do CorpoVivo.

const OSSOS := {
	"mao_e": ["LeftArm", "LeftForeArm", "LeftHand"], "mao_d": ["RightArm", "RightForeArm", "RightHand"],
	"pe_e": ["LeftUpLeg", "LeftLeg", "LeftFoot"], "pe_d": ["RightUpLeg", "RightLeg", "RightFoot"]}
const OSSOS_KIT := {
	"mao_e": ["upperarm_l", "lowerarm_l", "hand_l"], "mao_d": ["upperarm_r", "lowerarm_r", "hand_r"],
	"pe_e": ["thigh_l", "calf_l", "foot_l"], "pe_d": ["thigh_r", "calf_r", "foot_r"]}

var _b := {}
var _quadro_mao := {}       # base da mão no descanso, escrita em (lado do indicador, dedos, resto)
## por membro: {peso, ponto (mundo), polo (direção do cotovelo/joelho, mundo), dedos, lado (direções no mundo, só mão), giro (peso da mão)}
var alvo := {}


static func montar(modelo: Node3D) -> MembrosIK:
	var sk := modelo.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null:
		return null
	var r := MembrosIK.new()
	r.name = "MembrosIK"
	for k in OSSOS:
		var ids := []
		for i in 3:
			var o := sk.find_bone(OSSOS[k][i])
			ids.append(o if o >= 0 else sk.find_bone(OSSOS_KIT[k][i]))
		if ids.min() < 0:
			r.free()
			return null
		r._b[k] = ids
		r.alvo[k] = {"peso": 0.0, "ponto": Vector3.ZERO, "polo": Vector3.UP, "dedos": null, "lado": null, "giro": 1.0}
	for par in [["mao_e", "Left", "l"], ["mao_d", "Right", "r"]]:
		var med := _acha(sk, [par[1] + "HandMiddle1", "middle_01_" + par[2]])
		var ind := _acha(sk, [par[1] + "HandIndex1", "index_01_" + par[2]])
		var mim := _acha(sk, [par[1] + "HandPinky1", "pinky_01_" + par[2]])
		if med < 0 or ind < 0 or mim < 0:
			continue
		var m := sk.get_bone_global_rest(r._b[par[0]][2])
		var dedos := (sk.get_bone_global_rest(med).origin - m.origin).normalized()
		r._quadro_mao[par[0]] = _base(dedos, sk.get_bone_global_rest(ind).origin - sk.get_bone_global_rest(mim).origin).inverse() * m.basis.orthonormalized()
	sk.add_child(r)
	return r


static func _acha(sk: Skeleton3D, nomes: Array) -> int:
	for n in nomes:
		if sk.find_bone(n) >= 0:
			return sk.find_bone(n)
	return -1


static func _base(dedos: Vector3, lado: Vector3) -> Basis:
	var d := dedos.normalized()
	var l := (lado - d * lado.dot(d)).normalized()
	return Basis(l, d, l.cross(d))


func soltar() -> void:
	for k in alvo:
		alvo[k]["peso"] = 0.0


func _process_modification_with_delta(_dt: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var inv := sk.global_transform.affine_inverse()
	var inv_b := inv.basis.orthonormalized()
	for k in _b:
		var a: Dictionary = alvo[k]
		var w: float = a["peso"]
		if w < 0.004:
			continue
		var ids: Array = _b[k]
		var pa := sk.get_bone_global_pose(ids[0])
		var pb := sk.get_bone_global_pose(ids[1])
		var pc := sk.get_bone_global_pose(ids[2])
		var l1 := pa.origin.distance_to(pb.origin)
		var l2 := pb.origin.distance_to(pc.origin)
		var t := pc.origin.lerp(inv * (a["ponto"] as Vector3), w)
		var linha := t - pa.origin
		var dist := clampf(linha.length(), absf(l1 - l2) + 0.001, (l1 + l2) * 0.998)
		if linha.length() < 0.0001:
			continue
		var dir := linha.normalized()
		var quer: Vector3 = inv_b * (a["polo"] as Vector3)
		quer = (quer - dir * quer.dot(dir)).normalized()
		var tem := pb.origin - pa.origin
		tem = (tem - dir * tem.dot(dir)).normalized()
		var polo := tem.slerp(quer, w) if tem.length() > 0.5 and quer.length() > 0.5 and tem.dot(quer) > -0.98 else quer
		polo = (polo - dir * polo.dot(dir)).normalized()
		var x := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
		var h := sqrt(maxf(l1 * l1 - x * x, 0.0))
		var b_novo := pa.origin + dir * x + polo * h
		var c_novo := pa.origin + dir * dist
		var antes := pc.basis
		pa.basis = Basis(Quaternion((pb.origin - pa.origin).normalized(), (b_novo - pa.origin).normalized())) * pa.basis
		sk.set_bone_global_pose(ids[0], pa)
		pb = sk.get_bone_global_pose(ids[1])
		pc = sk.get_bone_global_pose(ids[2])
		pb.basis = Basis(Quaternion((pc.origin - pb.origin).normalized(), (c_novo - pb.origin).normalized())) * pb.basis
		sk.set_bone_global_pose(ids[1], pb)
		pc = sk.get_bone_global_pose(ids[2])
		# mão e pé: na direção pedida, ou a mesma da animação (não vira junto com o antebraço)
		var gira := antes
		if a["dedos"] != null and _quadro_mao.has(k):
			var q := _base(inv_b * (a["dedos"] as Vector3), inv_b * (a["lado"] as Vector3)) * (_quadro_mao[k] as Basis)
			gira = Basis(antes.orthonormalized().get_rotation_quaternion().slerp(q.orthonormalized().get_rotation_quaternion(), w * float(a["giro"])))
		elif a["lado"] != null:      # pé: giro extra (Quaternion no mundo) por cima da animação
			gira = Basis(Quaternion.IDENTITY.slerp(Quaternion((inv_b * (a["lado"] as Vector3)).normalized(), float(a["giro"])), w)) * antes.orthonormalized()
		pc.basis = gira.orthonormalized().scaled(antes.get_scale())
		sk.set_bone_global_pose(ids[2], pc)
