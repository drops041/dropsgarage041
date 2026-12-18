extends Node3D
## fotografa o protagonista andando e correndo (de lado). DROPS_FOTO=/tmp/a_%d.png
var p: Pessoa
var cam: Camera3D
var t := 0.0
var k := 0
func _ready() -> void:
	var chao := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(400, 1, 40)
	cs.shape = bs
	cs.position.y = -0.5
	chao.add_child(cs)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 40)
	mi.mesh = pm
	chao.add_child(mi)
	add_child(chao)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-45, 30, 0)
	add_child(l)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.ambient_light_color = Color(0.6, 0.6, 0.6)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.35, 0.4, 0.5)
	add_child(e)
	p = Pessoa.new()
	add_child(p)
	p.global_position = Vector3(-150, 0.1, 0)
	cam = Camera3D.new()
	cam.fov = 40
	add_child(cam)
	cam.current = true
func _physics_process(dt: float) -> void:
	t += dt
	# 0-1 parado, 1-4 andando, 4-7 correndo, 7-8 parando
	p.desejo = Vector3.ZERO if t < 1.0 or t > 7.0 else Vector3(1, 0, 0)
	p.correndo = t > 4.0
	cam.global_position = p.global_position + Vector3(0, 1.0, 4.2)
	cam.look_at(p.global_position + Vector3(0, 0.9, 0))
	var fotos := [0.5, 2.5, 2.62, 2.74, 2.86, 2.98, 3.1, 5.5, 5.6, 5.7, 5.8, 5.9, 6.0, 7.3]
	if k < fotos.size() and t >= fotos[k]:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % k)
		print("foto ", k, " vel ", snappedf(Vector2(p.velocity.x, p.velocity.z).length(), 0.01), " atual ", p.atual)
		k += 1
	if t > 7.6:
		get_tree().quit()
