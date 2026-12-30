class_name Hora
## (30/12) HORA DO DIA: "tarde" (como sempre foi), "noite" e "molhada" (noite, acabou de chover). O dono quer cara de encontro à noite.
## Tudo por valor (globais "noite" e "molhado", cor e força de luz): nenhum material troca de shader no meio do jogo, então não trava.
##   chão e casas: scripts/shaders/molhado.gdshaderinc   céu: ceu_noite.gdshader   brilho das lâmpadas: halo.gdshader, poca_luz.gdshader
##   postes: os 1.500 do mapa brilham; os mais perto têm luz de verdade (e os 3 primeiros fazem sombra)
const NOMES := {"tarde": "FIM DE TARDE", "noite": "NOITE", "molhada": "NOITE MOLHADA"}
const COR_POSTE := Color(1.0, 0.74, 0.46)
const MOVEL := 1 << 15           # camada do que se mexe (carro e gente): só ela faz sombra do poste

static var _dia := {}            # valores do fim de tarde, pra voltar
static var _ceu: Sky


static func noite() -> bool:
	return Dados.hora != "tarde"


static func expo_rua() -> float:
	return 1.55 if noite() else Graficos.EXPO_RUA


static func expo_dentro() -> float:
	return 0.90 if noite() else Graficos.EXPO_DENTRO


static func reflexo() -> String:
	return "res://imagens/reflexo/%s.png" % ("noite" if noite() else "rua")


static func forca_reflexo() -> float:
	return 0.9 if noite() else 0.75


static func proxima() -> void:
	Dados.hora = {"tarde": "noite", "noite": "molhada"}.get(Dados.hora, "tarde")


static func globais(ligar := true) -> void:
	RenderingServer.global_shader_parameter_set("noite", 1.0 if ligar and noite() else 0.0)
	RenderingServer.global_shader_parameter_set("molhado", 1.0 if ligar and Dados.hora == "molhada" else 0.0)


const _ENV := ["sky", "background_mode", "ambient_light_source", "ambient_light_color", "ambient_light_energy", "ambient_light_sky_contribution", "reflected_light_source",
	"tonemap_exposure", "glow_intensity", "glow_bloom", "glow_hdr_threshold", "fog_light_color", "fog_sun_scatter", "fog_density", "fog_sky_affect", "fog_aerial_perspective",
	"adjustment_contrast", "adjustment_saturation", "ssao_intensity"]
const _SOL := ["light_color", "light_energy", "light_volumetric_fog_energy"]


static func voltar(env: Environment, sol: DirectionalLight3D) -> void:
	var g: Dictionary = _dia.get(env.get_instance_id(), {})
	if g.is_empty():
		return
	for k in _ENV:
		env.set(k, g[k])
	if sol:
		for k in _SOL:
			sol.set(k, g["sol_" + k])
	_dia.erase(env.get_instance_id())


## depois do Graficos.ajustar (que mexe no que depende da qualidade)
static func ajustar(env: Environment, sol: DirectionalLight3D) -> void:
	globais()
	if env == null or not noite():
		return
	var g := {}
	for k in _ENV:
		g[k] = env.get(k)
	if sol:
		for k in _SOL:
			g["sol_" + k] = sol.get(k)
	_dia[env.get_instance_id()] = g
	if _ceu == null:
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shaders/ceu_noite.gdshader")
		_ceu = Sky.new()
		_ceu.sky_material = m
		_ceu.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky = _ceu
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.55
	env.ambient_light_color = Color("4a5878")
	env.ambient_light_energy = 0.52 if Dados.forward() else 0.62      # no LEVE cada peça só aceita 8 luzes: o chão pega o clarão desenhado
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.glow_intensity = 0.55
	env.glow_bloom = 0.10
	env.glow_hdr_threshold = 1.0
	env.fog_light_color = Color("241f2b")
	env.fog_sun_scatter = 0.0
	env.fog_density = 0.0016
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.25
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.08
	env.sdfgi_enabled = false            # à noite quem ilumina são as lâmpadas: a luz global do sol não faz falta e a placa agradece
	if env.volumetric_fog_enabled:       # ULTRA: cone de luz embaixo do poste e na frente do farol
		env.volumetric_fog_density = 0.016 if Dados.hora == "molhada" else 0.010
		env.volumetric_fog_albedo = Color(0.85, 0.88, 0.95)
		env.volumetric_fog_ambient_inject = 0.0
		env.volumetric_fog_sky_affect = 0.0
		env.volumetric_fog_length = 90.0
	if sol:                              # lua: no lugar do sol (o Leveza já separou o que fica na sombra do prédio nessa direção)
		sol.light_volumetric_fog_energy = 0.0
		# (30/12) medido no PC do dono (GTX 1070): com a sombra da lua e a dos postes a rua ia de 812 pra 3.800 desenhos por quadro e
		# caía de 96 pra 42 fps. A lua é fraca demais pra sombra dela aparecer; dentro da oficina ela apaga (main._adaptar_olho)
		sol.shadow_enabled = false
		sol.light_color = Color("9db4e6")
		sol.light_energy = 0.10


# ---------------------------------------------------------------- postes
## fica dentro do mapa; só existe quando é noite
class Postes extends Node3D:
	var mapa: MapaCIC
	var lampadas: PackedVector3Array = []
	var quadras := {}                    # (30f) quadrado de 125 m -> lâmpadas dele: só olha as 9 quadras em volta, não as 1.556
	var luzes: Array[SpotLight3D] = []
	var dono: Array[int] = []            # qual lâmpada cada luz está acendendo
	var _t := 9.0

	func montar(m: MapaCIC) -> void:
		mapa = m
		name = "PostesNoite"
		for b in m.dados["blocos"].values():
			for l in b.get("luzes", []):
				var cel := Vector2i(floori(float(l[0]) / 125.0), floori(float(l[2]) / 125.0))
				if not quadras.has(cel):
					quadras[cel] = PackedInt32Array()
				quadras[cel].append(lampadas.size())
				lampadas.append(Vector3(l[0], l[1], l[2]))
		var hm := QuadMesh.new()
		hm.size = Vector2(1, 1)
		var mat := ShaderMaterial.new()
		mat.shader = load("res://scripts/shaders/halo.gdshader")
		hm.material = mat
		var pm := PlaneMesh.new()
		pm.size = Vector2(1, 1)
		var mat2 := ShaderMaterial.new()
		mat2.shader = load("res://scripts/shaders/poca_luz.gdshader")
		pm.material = mat2
		var mh := MultiMesh.new()
		mh.transform_format = MultiMesh.TRANSFORM_3D
		mh.use_custom_data = true
		mh.mesh = hm
		mh.instance_count = lampadas.size()
		var mp := MultiMesh.new()
		mp.transform_format = MultiMesh.TRANSFORM_3D
		mp.mesh = pm
		mp.instance_count = lampadas.size()
		for i in lampadas.size():
			var p := lampadas[i]
			mh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 2.4), p))
			mh.set_instance_custom_data(i, Color(Hora.COR_POSTE.r, Hora.COR_POSTE.g, Hora.COR_POSTE.b, 1.0))
			var y := m.altura(p.x, p.z)
			var nx := m.altura(p.x - 3.0, p.z) - m.altura(p.x + 3.0, p.z)
			var nz := m.altura(p.x, p.z - 3.0) - m.altura(p.x, p.z + 3.0)
			var n := Vector3(nx, 6.0, nz).normalized()
			var ex := n.cross(Vector3.BACK).normalized()
			mp.set_instance_transform(i, Transform3D(Basis(ex, n, ex.cross(n)).scaled_local(Vector3(17, 1, 17)), Vector3(p.x, y + 0.14, p.z)))
		for mm in [mh, mp]:
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			mi.custom_aabb = AABB(Vector3(-4000, -100, -4000), Vector3(8000, 400, 8000))
			add_child(mi)
		for i in (6 if Dados.leve() else (16 if Dados.grafico_ultra() else 12)):
			var l := SpotLight3D.new()
			l.rotation.x = -PI / 2.0
			l.light_color = Hora.COR_POSTE
			l.light_energy = 9.0
			l.light_specular = 1.0
			l.light_volumetric_fog_energy = 0.7
			l.light_size = 0.12
			l.spot_range = 17.0
			l.spot_angle = 68.0
			l.spot_attenuation = 1.15
			l.spot_angle_attenuation = 0.75
			l.distance_fade_enabled = true
			l.distance_fade_begin = 95.0
			l.distance_fade_length = 30.0
			l.shadow_blur = 1.6
			l.shadow_caster_mask = Hora.MOVEL
			l.visible = false
			add_child(l)
			luzes.append(l)
			dono.append(-1)
		set_process(true)

	func _process(dt: float) -> void:
		_t += dt
		if _t < 0.2 or not is_instance_valid(mapa):
			return
		_t = 0.0
		var p := mapa._pos_alvo()
		var perto: Array = []
		var aqui := Vector2i(floori(p.x / 125.0), floori(p.z / 125.0))
		for cx in 3:
			for cz in 3:
				for i: int in quadras.get(aqui + Vector2i(cx - 1, cz - 1), PackedInt32Array()):
					var d := lampadas[i].distance_squared_to(p)
					if d < 125.0 * 125.0:
						perto.append(Vector2(d, i))
		perto.sort_custom(func(a, b): return a.x < b.x)
		perto = perto.slice(0, luzes.size())
		var quer := {}
		for v in perto:
			quer[int(v.y)] = true
		var livres: Array[int] = []
		for k in luzes.size():
			if quer.has(dono[k]):
				quer.erase(dono[k])
			else:
				dono[k] = -1
				livres.append(k)
		for i in quer:                       # só troca de lugar a luz que sobrou: as outras ficam (não pisca)
			var k: int = livres.pop_back()
			dono[k] = i
			luzes[k].global_position = lampadas[i] + Vector3.DOWN * 0.12
		var sombra := 0 if Dados.leve() or not Dados.grafico_alto() else (3 if Dados.grafico_ultra() else 2)
		var ordem := {}
		for j in perto.size():
			ordem[int(perto[j].y)] = j
		for k in luzes.size():
			luzes[k].visible = dono[k] >= 0
			if dono[k] >= 0:
				# (os postes perto da Drops ficam a mais de 17 m do salão: não vazam pra dentro nem sem sombra da parede)
				luzes[k].shadow_enabled = int(ordem.get(dono[k], 99)) < sombra
		_marca -= 1
		if _marca <= 0:
			_marca = 5
			var j := mapa.get_parent()
			if j:
				Hora.movel(j.get("carro"))
				Hora.movel(j.get("pessoa"))

	var _marca := 0


## carro e gente entram na camada que faz sombra do poste
static func movel(n) -> void:
	if not (n is Node) or not is_instance_valid(n):
		return
	for g: GeometryInstance3D in (n as Node).find_children("*", "GeometryInstance3D", true, false):
		if not (g.layers & MOVEL) and g.layers & 1:
			g.layers |= MOVEL


static func postes(mapa: MapaCIC) -> void:
	var n := mapa.get_node_or_null("PostesNoite")
	if noite() and n == null:
		var p := Postes.new()
		mapa.add_child(p)
		p.montar(mapa)
	elif not noite() and n:
		n.queue_free()
		n.name = "saindo"
	_fachada(mapa)
	if mapa.is_inside_tree():
		for x in mapa.get_tree().get_nodes_in_group("so_noite"):
			(x as Node3D).visible = noite()
	for nome in ["letreiro"]:              # placa de comércio acesa
		var m := RuaReal.material(nome) as StandardMaterial3D
		if m:
			m.emission_enabled = true
			m.emission_texture = m.albedo_texture
			m.emission = Color.BLACK
			m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			m.emission = Color.WHITE
			m.emission_energy_multiplier = 0.85 if noite() else 0.0


## o que só existe à noite entra no grupo "so_noite" (some de dia)
static func so_noite(n: Node3D) -> void:
	n.add_to_group("so_noite")
	n.visible = noite()


static func _spot(cor: Color, forca: float, alcance: float, abre: float, some: float) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_color = cor
	l.light_energy = forca
	l.spot_range = alcance
	l.spot_angle = abre
	l.spot_attenuation = 0.9
	l.light_volumetric_fog_energy = 0.8
	l.distance_fade_enabled = true
	l.distance_fade_begin = some
	l.distance_fade_length = some * 0.25
	return l


static func _mira(de: Vector3, para: Vector3) -> Transform3D:
	return Transform3D(Basis.looking_at(para - de, Vector3.UP), de)


## galpão do encontro: fita de LED nas vigas, parede lavada de cor e refletor no pátio
static func festa(raiz: Node3D, gx: float, gz: float, beiral: float, piso: float) -> void:
	var no := Node3D.new()
	no.name = "Festa"
	raiz.add_child(no)
	so_noite(no)
	var cores := [Color(0.62, 0.16, 1.0), Color(0.05, 0.55, 1.0), Color(1.0, 0.10, 0.50)]
	for k in 3:
		var bm := BoxMesh.new()
		bm.size = Vector3(0.05, 0.07, 1.0)
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.albedo_color = cores[k] * 2.6
		bm.material = mt
		var comp := gz * 2.0 / 3.0 - 0.6
		for s: float in [-1.0, 1.0]:
			var mi := MeshInstance3D.new()
			mi.mesh = bm
			mi.scale.z = comp
			mi.position = Vector3(s * (gx - 0.30), beiral - 0.34, -gz + (k + 0.5) * gz * 2.0 / 3.0)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			no.add_child(mi)
			var l := _spot(cores[(k + (1 if s > 0.0 else 0)) % 3], 22.0, 19.0, 66.0, 130.0)      # lava a parede e o carro de cor
			l.position = Vector3(s * (gx - 10.0), beiral - 0.5, mi.position.z)
			no.add_child(l)
			l.transform = _mira(l.position, Vector3(s * gx, piso + 2.6, mi.position.z))
	for x: float in [-10.0, 10.0]:                         # em cima dos carros: branco, pra ver a pintura
		for z: float in [-gz * 0.62, 0.0, gz * 0.62]:
			var l2 := _spot(Color(0.96, 0.97, 1.0), 15.0, 15.0, 64.0, 120.0)
			l2.position = Vector3(x, beiral - 0.3, z)
			l2.rotation.x = -PI / 2.0
			no.add_child(l2)
	for s: float in [-1.0, 1.0]:                             # refletor na frente, virado pro pátio
		var l3 := _spot(Color(0.92, 0.96, 1.0), 14.0, 34.0, 52.0, 160.0)
		no.add_child(l3)
		l3.transform = _mira(Vector3(s * gx * 0.6, beiral + 0.4, gz + 0.6), Vector3(s * gx * 0.45, piso, gz + 13.0))


## frente da Drops: duas arandelas no muro amarelo, uma em cima do portão, e luz acesa nas janelas da casa
static func _fachada(mapa: MapaCIC) -> void:
	if mapa.drops == null:
		return
	for mi: MeshInstance3D in mapa.drops.find_children("*", "MeshInstance3D", false, true) + mapa.drops.find_children("Casa*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as StandardMaterial3D
			if m and m.resource_name == "drops_fachada":
				m.emission_enabled = true
				m.emission = Color.BLACK
				m.emission_texture = load("res://mapa_cic/blocos/tex/drops_fachada_luz.png")
				m.emission_energy_multiplier = 0.9 if noite() else 0.0
	var no := mapa.drops.get_node_or_null("LuzFachada")
	if noite() == (no != null):
		return
	if no:
		no.name = "saindo"
		no.queue_free()
		return
	no = Node3D.new()
	no.name = "LuzFachada"
	mapa.drops.add_child(no)
	var caixa := BoxMesh.new()
	caixa.size = Vector3(0.16, 0.09, 0.14)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.03, 0.03, 0.035)
	mat.roughness = 0.5
	caixa.material = mat
	var vidro := BoxMesh.new()
	vidro.size = Vector3(0.13, 0.015, 0.11)
	var ac := StandardMaterial3D.new()
	ac.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ac.albedo_color = Color(2.2, 1.75, 1.15)
	vidro.material = ac
	for x in [2.3, -1.1, -3.9]:
		for par in [[caixa, 2.62], [vidro, 2.568]]:
			var mi := MeshInstance3D.new()
			mi.mesh = par[0]
			mi.position = Vector3(x, par[1], -0.11)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 60.0
			no.add_child(mi)
		var l := SpotLight3D.new()
		l.position = Vector3(x, 2.55, -0.30)
		l.rotation = Vector3(deg_to_rad(-90.0), 0, 0)
		l.light_color = Color(1.0, 0.80, 0.55)
		l.light_energy = 3.2
		l.light_specular = 0.4
		l.light_volumetric_fog_energy = 0.6
		l.spot_range = 4.6
		l.spot_angle = 58.0
		l.spot_attenuation = 0.9
		l.distance_fade_enabled = true
		l.distance_fade_begin = 55.0
		l.distance_fade_length = 15.0
		no.add_child(l)


# ---------------------------------------------------------------- farol dos outros carros
## brilho de farol e lanterna nos carros do trânsito (sem luz de verdade: seriam 2 por carro)
static func farois(cv: CarroVisual) -> void:
	if cv.get_node_or_null("BrilhoNoite") or cv.enfeite == false:
		return
	var pts: Array = []
	var cx := cv.caixa_lataria()
	var W := float(cv.d["W"])
	var zf := cx.position.z + cx.size.z if cx.size.z > 1.0 else float(cv.d["axF"]) + 0.75
	var zt := cx.position.z if cx.size.z > 1.0 else float(cv.d["axR"]) - 0.75
	for s in [-1.0, 1.0]:
		pts.append([Vector3(s * W * 0.36, 0.66, zf - 0.03), Color(1.0, 0.95, 0.85, 1.5), 1.5])
		pts.append([Vector3(s * W * 0.39, 0.80, zt + 0.02), Color(1.0, 0.07, 0.04, 0.8), 0.9])
	var hm := QuadMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/shaders/halo.gdshader")
	hm.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = hm
	mm.instance_count = pts.size()
	for i in pts.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * float(pts[i][2])), pts[i][0]))
		mm.set_instance_custom_data(i, pts[i][1])
	var mi := MultiMeshInstance3D.new()
	mi.name = "BrilhoNoite"
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-3, -1, -5), Vector3(6, 4, 10))
	cv.add_child(mi)
