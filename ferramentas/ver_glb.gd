extends SceneTree
## (29/12) fotografa um .glb solto (sem importar), pra conferir carro novo.
## Uso: ARQ=/pasta/x.glb SAI=/tmp/x COR=1 VISTAS=f,t,l,fd,td godot --path . -s res://ferramentas/ver_glb.gd     (COR=1: cada material de uma cor + legenda no terminal)
var fila: Array = []
var cam: Camera3D
var q := 0
var alvo: Node3D
var C := Vector3.ZERO
var T := Vector3.ONE

func _initialize() -> void:
	root.size = Vector2i(960, 540)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.6, 0.66)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE
	e.ambient_light_energy = 0.75
	we.environment = e
	root.add_child(we)
	var s := DirectionalLight3D.new()
	s.rotation_degrees = Vector3(-50, 35, 0)
	s.light_energy = 0.9
	root.add_child(s)
	cam = Camera3D.new()
	root.add_child(cam)
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(OS.get_environment("ARQ"), st) != OK:
		print("nao abriu")
		quit()
		return
	alvo = doc.generate_scene(st)
	root.add_child(alvo)
	var cores := {}
	var so := OS.get_environment("SO").split(",", false)
	for mi: MeshInstance3D in alvo.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m: Material = mi.mesh.surface_get_material(i)
			var n := m.resource_name if m else "-"
			if OS.get_environment("COR") == "1":
				if not cores.has(n):
					var k := StandardMaterial3D.new()
					k.albedo_color = Color.from_hsv(fmod(cores.size() * 0.381966, 1.0), 0.55 + 0.45 * (cores.size() % 2), 1.0 - 0.35 * (cores.size() % 3) / 2.0)
					k.cull_mode = BaseMaterial3D.CULL_DISABLED
					k.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
					cores[n] = k
				mi.set_surface_override_material(i, cores[n])
			if so.size() > 0 and not n in so:
				var o := StandardMaterial3D.new()
				o.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				o.albedo_color = Color(0.5, 0.5, 0.5, 0.06)
				mi.set_surface_override_material(i, o)
	for n in cores:
		print("COR ", n, " #", (cores[n] as StandardMaterial3D).albedo_color.to_html(false))
	fila = Array((OS.get_environment("VISTAS") if OS.has_environment("VISTAS") else "fd,td,f,t,l").split(","))

func _medir() -> void:
	var lo := Vector3.ONE * 1e9
	var hi := -lo
	for mi: MeshInstance3D in alvo.find_children("*", "MeshInstance3D", true, false):
		var ab: AABB = mi.global_transform * mi.get_aabb()
		lo = lo.min(ab.position)
		hi = hi.max(ab.end)
	C = (lo + hi) / 2.0
	T = hi - lo
	for c in root.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	_mira(fila[0])

func _mira(v: String) -> void:
	var L := maxf(T.x, T.z)
	var eixo_x := T.x > T.z * 1.15
	var dirs := {"fd": Vector3(0.75, 0.42, 1.0), "td": Vector3(-0.75, 0.45, -1.0), "f": Vector3(0, 0.12, 1), "t": Vector3(0, 0.12, -1),
		"l": Vector3(1, 0.05, 0.0), "c": Vector3(0.0, 1.0, 0.001), "b": Vector3(0.3, -0.6, 0.6)}
	var dd: Vector3 = dirs[v]
	if eixo_x:
		dd = Vector3(dd.z, dd.y, -dd.x)
	cam.fov = 30
	var dist := L * (1.45 if v in ["fd", "td", "l", "c", "b"] else 1.05)
	cam.position = C + dd.normalized() * dist
	cam.near = 0.02 * L
	cam.far = 20.0 * L
	cam.look_at(C)

func _process(_d: float) -> bool:
	q += 1
	if T == Vector3.ONE:
		if q == 6:
			_medir()
			q = 0
		return false
	if q < 4:
		return false
	q = 0
	root.get_texture().get_image().save_jpg(OS.get_environment("SAI") + "_" + str(fila[0]) + ".jpg", 0.9)
	fila.pop_front()
	if fila.is_empty():
		return true
	_mira(fila[0])
	return false
