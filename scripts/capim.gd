class_name Capim
extends Node3D
## (29/12, "dá uma melhorada na qualidade visual") capim 3D em volta da câmera, nos quintais, terrenos e canteiros. A grade de
## tufos anda com a câmera; quem decide lugar, altura e cor é a placa de vídeo (scripts/shaders/capim.gdshader).
## Onde nasce: mapa_cic/capim.png (feito por mapa_cic/gerador/capim.py).
## (29/12, revisão) duas grades: até 9 m a folha inteira (3 triângulos), dali pra fora folha de 1 triângulo só. O tufo é o mesmo
## (mesmo lugar, altura e cor), então a troca não aparece, e o capim caiu de 590 mil pra 300 mil triângulos.
const PERTO := 9.0
var _mats: Array[ShaderMaterial] = []


static func criar(mapa: MapaCIC, alt: PackedFloat32Array, nx: int, nz: int, x0: float, z0: float) -> Capim:
	var arq := mapa.pasta + "capim.png"
	if alt.is_empty() or not ResourceLoader.exists(arq):
		return null
	var c := Capim.new()
	c.name = "Capim"
	var terreno := ImageTexture.create_from_image(Image.create_from_data(nx, nz, false, Image.FORMAT_RF, alt.to_byte_array()))
	const PASSO := 0.38
	for anel in [[ceili((PERTO + 1.0) * 2.0 / PASSO) + 2, false], [128, true]]:
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shaders/capim.gdshader")
		m.set_shader_parameter("altura", terreno)
		m.set_shader_parameter("onde", load(arq))
		m.set_shader_parameter("origem", Vector2(x0, z0))
		m.set_shader_parameter("passo", PASSO)
		m.set_shader_parameter("raio", 64.0 * PASSO)
		m.set_shader_parameter("troca", PERTO)
		m.set_shader_parameter("de_longe", anel[1])
		var lado: int = anel[0]
		m.set_shader_parameter("lado", lado)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _tufo(anel[1])
		mm.instance_count = lado * lado
		for i in lado * lado:
			mm.set_instance_transform(i, Transform3D.IDENTITY)
		var g := MultiMeshInstance3D.new()
		g.multimesh = mm
		g.material_override = m
		g.custom_aabb = AABB(Vector3(x0, -20, z0), Vector3(2400, 160, 3600))
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		g.ignore_occlusion_culling = true
		c.add_child(g)
		c._mats.append(m)
	return c


func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam:
		for m in _mats:
			m.set_shader_parameter("centro", Vector2(cam.global_position.x, cam.global_position.z))


## um tufo: 12 folhas, cada uma com 3 triângulos, ou 1 na grade de longe (UV = pé da folha; cor = altura, 0 no pé e 1 na ponta)
static func _tufo(simples: bool) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var c := PackedColorArray()
	for k in 12:
		var pe := Vector2(r.randf_range(-0.21, 0.21), r.randf_range(-0.21, 0.21))
		var a := r.randf() * TAU
		var dir := Vector2(cos(a), sin(a))
		var lado := Vector2(-dir.y, dir.x) * r.randf_range(0.009, 0.017)
		var h := r.randf_range(0.08, 0.23)
		var cai := r.randf_range(0.04, 0.17)
		var b0 := Vector3(pe.x - lado.x, 0, pe.y - lado.y)
		var b1 := Vector3(pe.x + lado.x, 0, pe.y + lado.y)
		var meio := pe + dir * cai * 0.35
		var m0 := Vector3(meio.x - lado.x * 0.8, h * 0.6, meio.y - lado.y * 0.8)
		var m1 := Vector3(meio.x + lado.x * 0.8, h * 0.6, meio.y + lado.y * 0.8)
		var pt := Vector3(pe.x + dir.x * cai, h, pe.y + dir.y * cai)
		for q in ([[b0, 0.0], [b1, 0.0], [pt, 1.0]] if simples else [[b0, 0.0], [b1, 0.0], [m1, 0.6], [b0, 0.0], [m1, 0.6], [m0, 0.6], [m0, 0.6], [m1, 0.6], [pt, 1.0]]):
			v.append(q[0])
			n.append(Vector3(dir.x, 0.4, dir.y).normalized())
			u.append(pe)
			c.append(Color(q[1], 0, 0))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = u
	arr[Mesh.ARRAY_COLOR] = c
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return me
