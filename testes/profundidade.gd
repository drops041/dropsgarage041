extends Node3D
## (29/12) mapa de distância da frente e da traseira de cada carro (vista reta), pra encaixar as luzes na lente: ferramentas/luzes_carros.py.
## DROPS_FOTO=/pasta/%s.png  escala: 2,4 m na largura (1280); centro em y=0,75 do corpo; distância = (R*256+G)/65535*5 + 2 m da câmera (a 6 m)
const SH := """shader_type spatial; render_mode unshaded, depth_test_disabled, fog_disabled, cull_disabled;
uniform sampler2D prof : hint_depth_texture, filter_nearest;
vec3 lin(vec3 c){ return mix(pow((c+vec3(0.055))/1.055, vec3(2.4)), c/12.92, lessThan(c, vec3(0.04045))); }
void vertex(){ POSITION = vec4(VERTEX.xy*2.0, 1.0, 1.0); }
void fragment(){ float d = texture(prof, SCREEN_UV).r; vec4 v = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0, d, 1.0); float z = -v.z/v.w;
	float k = floor(clamp((z-2.0)/5.0, 0.0, 1.0)*65535.0+0.5); ALBEDO = lin(vec3(floor(k/256.0), mod(k,256.0), 0.0)/255.0); ALPHA = 1.0; }"""
func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED; get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	var env := WorldEnvironment.new(); var e := Environment.new(); env.environment = e; add_child(env)
	e.background_mode = Environment.BG_COLOR; e.background_color = Color.BLACK; e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var cam := Camera3D.new(); add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 2.4 * 9.0 / 16.0; cam.near = 0.5; cam.far = 9.0
	var q := MeshInstance3D.new(); var qm := QuadMesh.new(); q.mesh = qm; q.extra_cull_margin = 16384.0; cam.add_child(q); q.position.z = -1.0
	var sm := ShaderMaterial.new(); sm.shader = Shader.new(); sm.shader.code = SH; sm.render_priority = 100; q.material_override = sm
	var op := StandardMaterial3D.new(); op.cull_mode = BaseMaterial3D.CULL_DISABLED
	var so := OS.get_environment("DROPS_SO")
	await get_tree().create_timer(2.0).timeout
	for d in Dados.carros:
		if so != "" and not (str(d["id"]) in so.split(",")):
			continue
		var cv := CarroVisual.new(); cv.enfeite = true; add_child(cv)
		var cfg: Dictionary = (d["padrao"] as Dictionary).duplicate(true); cfg["neon"] = "off"
		cv.montar(d, cfg, false)
		for mi: MeshInstance3D in cv.modelo.find_children("*", "MeshInstance3D", true, false):
			for i in mi.get_surface_override_material_count():
				if mi.get_surface_override_material(i) != CarroVisual._nada():
					mi.set_surface_override_material(i, op)
		for k in [["f", 1.0], ["t", -1.0]]:
			cam.position = Vector3(0, cv.corpo.position.y + 0.75, k[1] * 6.0); cam.look_at(Vector3(0, cv.corpo.position.y + 0.75, 0))
			for i in 3: await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % (str(d["id"]) + "_" + k[0]))
		cv.free()
	get_tree().quit()
