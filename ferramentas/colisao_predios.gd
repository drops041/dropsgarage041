extends SceneTree
## (24/12) assa a colisão dos prédios de longe num arquivo só, com a malha simplificada (erro de até 4 cm). Montar isso na hora
## travava o jogo mais de 1 segundo ao chegar perto do posto (355 mil triângulos, a maior parte num carro parado na bomba).
## Uso: godot --headless --path . -s res://ferramentas/colisao_predios.gd      (rodar de novo se trocar o modelo ou a escala)
const LISTA := [["posto", 0.65, true]]    # nome, escala (a mesma do main), chão também colide
const ERRO := 0.04
const GRADE := 0.08            # móvel cheio de detalhe (mais de 10 mil triângulos, menor que 8 m): pontos numa grade de 8 cm
var _feito := false

func _process(_d: float) -> bool:
	if _feito:
		return true
	_feito = true
	for e in LISTA:
		var n: Node3D = load("res://modelos/cenario/%s.glb" % e[0]).instantiate()
		get_root().add_child(n)
		n.scale = Vector3.ONE * float(e[1])
		var faces := PackedVector3Array()
		var antes := 0
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null:
				continue
			var x := mi.global_transform
			var b: AABB = x * mi.get_aabb()
			if b.size.length() < 0.5 or (b.size.y < 0.12 and b.position.y < 0.2 and not e[2]):
				continue
			var im := ImporterMesh.new()
			for s in mi.mesh.get_surface_count():
				im.add_surface(Mesh.PRIMITIVE_TRIANGLES, mi.mesh.surface_get_arrays(s))
			im.generate_lods(60.0, 25.0, [])
			var esc := x.basis.get_scale().x
			for s in im.get_surface_count():
				var v: PackedVector3Array = im.get_surface_arrays(s)[Mesh.ARRAY_VERTEX]
				var ids = im.get_surface_arrays(s)[Mesh.ARRAY_INDEX]
				antes += ids.size() / 3
				for l in im.get_surface_lod_count(s):
					if im.get_surface_lod_size(s, l) * esc <= ERRO:
						ids = im.get_surface_lod_indices(s, l)
				var movel: bool = ids.size() > 30000 and b.size.length() < 8.0
				var ja := {}
				for i in range(0, ids.size(), 3):
					var t := [x * v[ids[i]], x * v[ids[i + 1]], x * v[ids[i + 2]]]
					if movel:
						t = t.map(func(p): return (p as Vector3).snapped(Vector3.ONE * GRADE))
						if t[0] == t[1] or t[1] == t[2] or t[0] == t[2]:
							continue
						var k := t.duplicate()
						k.sort()
						if ja.has(k):
							continue
						ja[k] = true
					faces.append_array(t)
		var f := ConcavePolygonShape3D.new()
		f.set_faces(faces)
		f.set_meta("escala", float(e[1]))
		var arq := "res://modelos/cenario/%s_colisao.res" % e[0]
		ResourceSaver.save(f, arq, ResourceSaver.FLAG_COMPRESS)
		print(e[0], ": ", antes, " -> ", faces.size() / 3, " triângulos, ", FileAccess.get_file_as_bytes(arq).size() / 1024, " KB")
		n.free()
	return true
