class_name RuaReal
## (28/12) RUAS REAIS: a frente das casas refeita pelas fotos de rua e pela planta das construções
## (mapa_cic/gerador/rua_real.py grava blocos/real_<rua>.glb e real.json). Aqui entram os materiais, a colisão dos
## postes e a altura da calçada (gente e carro pisam na calçada de verdade).
const PASTA := "res://mapa_cic/blocos/tex/real/"
## material: [metros por repetição, média da foto (linear), contraste, relevo, aspereza, brilho, sujeira, escorrido]
const MAT := {
	"pintura": [2.0, Vector3(0.4073, 0.3661, 0.3509), 0.8, 0.7, 0.9, 0.35, 0.9, 0.9],
	"grafiato": [2.0, Vector3(0.4356, 0.3919, 0.3343), 1.0, 1.3, 1.0, 0.3, 1.0, 1.0],
	"cimento": [3.0, Vector3(0.2551, 0.2338, 0.1937), 0.85, 1.0, 1.05, 0.3, 1.0, 1.0],
	"calcada": [4.5, Vector3(0.0667, 0.0453, 0.028), 0.45, 0.8, 0.98, 0.3, 1.0, 0.0],
	"calcada2": [2.23, Vector3(0.1182, 0.0929, 0.0687), 0.6, 1.2, 0.98, 0.3, 1.2, 0.0],
	"pedra": [1.1, Vector3(0.119, 0.0619, 0.0311), 0.6, 1.0, 1.0, 0.35, 0.6, 0.6],
	"telhado": [2.5, Vector3(0.3109, 0.0865, 0.0269), 0.7, 1.2, 1.0, 0.3, 0.8, 0.0],
	"telhado_cinza": [3.0, Vector3(0.1261, 0.1131, 0.0791), 0.7, 1.2, 1.2, 0.4, 0.6, 0.0],
	"fibro": [1.8, Vector3(0.1935, 0.1882, 0.1816), 0.65, 1.0, 1.25, 0.35, 0.9, 0.0],
	"enrolar": [2.0, Vector3(0.2181, 0.2317, 0.2426), 0.8, 1.0, 0.8, 0.45, 0.8, 0.5],
	"asfalto": [3.0, Vector3(0.112, 0.1104, 0.0983), 0.8, 1.0, 1.0, 0.4, 0.5, 0.0],
	"paver": [2.5, Vector3(0.1632, 0.1409, 0.1151), 0.8, 1.1, 1.0, 0.3, 0.8, 0.0],
	"madeira": [1.5, Vector3(0.0638, 0.0608, 0.0531), 0.7, 1.0, 1.0, 0.3, 0.6, 0.3],
	"tijolo": [1.24, Vector3.ONE, 1.0, 1.2, 1.0, 0.25, 0.7, 0.7],
	"chapa": [1.0, Vector3(0.7187, 0.7187, 0.7187), 1.0, 1.0, 0.85, 0.5, 0.7, 0.5],
	"ladrilho": [0.8, Vector3(0.40, 0.36, 0.30), 0.75, 0.8, 0.95, 0.45, 0.9, 0.0],
}
## os que usam a foto de outro: [foto, contraste, relevo, aspereza, brilho, sujeira, metal]
const IGUAL := {
	"telha": ["pintura", 1.0, 0.5, 0.95, 0.3, 0.7, 0.0], "metal": ["pintura", 0.35, 0.25, 0.55, 0.5, 0.25, 0.0], "terra": ["cimento", 1.4, 1.6, 1.15, 0.2, 1.0, 0.0],
	"tapume": ["madeira", 0.5, 0.6, 1.0, 0.3, 0.8, 0.0], "barro": ["cimento", 0.8, 1.0, 1.05, 0.25, 0.6, 0.0], "lona": ["pintura", 0.3, 0.3, 0.32, 0.6, 0.3, 0.0],
	"respingo": ["cimento", 1.0, 1.0, 1.05, 0.25, 0.8, 0.0], "ferro": ["cimento", 0.9, 1.0, 0.75, 0.5, 0.6, 0.35],
}
static var _mats := {}


static func material(nome: String) -> Material:
	if _mats.has(nome):
		return _mats[nome]
	var m: Material
	if nome == "vidro":
		var s := ShaderMaterial.new()
		s.shader = load("res://scripts/shaders/rua_vidro.gdshader")
		m = s
	elif nome == "letreiro":
		var l := StandardMaterial3D.new()
		l.albedo_texture = load(PASTA + "letreiros.png")
		l.roughness = 0.55
		m = l
	elif nome == "fio":
		var f := StandardMaterial3D.new()
		f.vertex_color_use_as_albedo = true
		f.roughness = 0.7
		m = f
	elif nome == "lampada":
		var e := StandardMaterial3D.new()
		e.albedo_color = Color("ffe2b2")
		e.emission_enabled = true
		e.emission = Color("ffd49a")
		e.emission_energy_multiplier = 1.6
		m = e
	else:
		var s2 := ShaderMaterial.new()
		s2.shader = load("res://scripts/shaders/rua_real.gdshader")
		var foto: String = IGUAL[nome][0] if IGUAL.has(nome) else nome
		if not MAT.has(foto):
			foto = "pintura"
		var v: Array = MAT[foto].duplicate()
		if IGUAL.has(nome):
			var q: Array = IGUAL[nome]
			v[2] = q[1]; v[3] = q[2]; v[4] = q[3]; v[5] = q[4]; v[6] = q[5]; v[7] = 0.0
			s2.set_shader_parameter("metal", q[6])
		s2.set_shader_parameter("tex", load(PASTA + foto + "_diff.jpg"))
		s2.set_shader_parameter("nor", load(PASTA + foto + "_nor.jpg"))
		s2.set_shader_parameter("arm", load(PASTA + foto + "_arm.jpg"))
		s2.set_shader_parameter("sujo", load(PASTA + "sujeira.png"))
		for par in [["metros", 0], ["media", 1], ["contraste", 2], ["relevo", 3], ["rug", 4], ["brilho", 5], ["sujeira", 6], ["escorre", 7]]:
			s2.set_shader_parameter(par[0], v[par[1]])
		if nome in ["calcada", "calcada2", "paver", "ladrilho", "terra"]:
			s2.set_shader_parameter("pisado", 1.0)
		elif nome == "asfalto":
			s2.set_shader_parameter("pisado", 2.0)
		m = s2
	m.resource_name = nome
	_mats[nome] = m
	return m


## (28/12) as casas do resto do mapa ganham os mesmos materiais: reboco com relevo e sujeira, tijolo de 6 furos, telha de
## verdade, vidro que reflete. [material daqui, metros por UV (do gerador), foto antiga com a janela desenhada]
const ANTIGO := {
	"reboco": ["grafiato", Vector2(4, 4), ""], "parede": ["grafiato", Vector2(3.5, 2.9), "parede"], "parede2": ["grafiato", Vector2(3.5, 2.9), "parede2"],
	"tijolo": ["tijolo", Vector2(2, 2), ""], "telha": ["telhado", Vector2(2, 2), ""], "fibro": ["fibro", Vector2(2, 2), ""],
	"galpao": ["fibro", Vector2(4, 4), ""], "cor": ["pintura", Vector2(1, 1), "mundo"], "laje": ["cimento", Vector2(4, 4), ""], "bloco": ["cimento", Vector2(2, 2), "bloco"],
}
static var _antigos := {}
static func antigo(nome: String) -> Material:
	if not ANTIGO.has(nome) or not ResourceLoader.exists(PASTA + "sujeira.png"):
		return null
	if _antigos.has(nome):
		return _antigos[nome]
	var a: Array = ANTIGO[nome]
	var m: ShaderMaterial = (material(a[0]) as ShaderMaterial).duplicate()
	m.resource_name = nome
	m.set_shader_parameter("antigo", true)
	m.set_shader_parameter("uv_m", a[1])
	m.set_shader_parameter("escorre", 0.0)
	m.set_shader_parameter("vivo", 0.55)      # (29/12) cor de brinquedo -> tinta de casa tomando sol há anos
	if a[2] == "mundo":
		m.set_shader_parameter("mundo", true)
	elif nome == "bloco":        # bloco de concreto: o desenho das juntas vem da foto antiga
		m.set_shader_parameter("tex", load("res://mapa_cic/blocos/tex/bloco.png"))
		m.set_shader_parameter("metros", 2.0)
		m.set_shader_parameter("media", Vector3(0.62, 0.62, 0.62))
	elif a[2] != "":
		m.set_shader_parameter("tem_janela", true)
		m.set_shader_parameter("janela", load("res://mapa_cic/blocos/tex/%s.png" % a[2]))
	if nome == "tijolo":
		m.set_shader_parameter("media", Vector3(0.9, 0.9, 0.9))
	_antigos[nome] = m
	return m


## (29/12) grade e plaquinha do bloco com recorte que não fica preto perto da oficina
static func recorte(velho: StandardMaterial3D) -> Material:
	var nome := "recorte_" + velho.resource_name
	if not _antigos.has(nome):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shaders/recorte.gdshader")
		m.set_shader_parameter("tex", velho.albedo_texture)
		_antigos[nome] = m
	return _antigos[nome]


## (29/12) pintura de rua gasta no mapa inteiro (faixa, PARE, linha amarela)
static func faixa(velho: StandardMaterial3D) -> Material:
	var nome := "faixa_" + velho.resource_name
	if _antigos.has(nome):
		return _antigos[nome]
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/shaders/faixa_gasta.gdshader")
	m.set_shader_parameter("sujo", load(PASTA + "sujeira.png"))
	m.set_shader_parameter("asfalto", load(PASTA + "asfalto_diff.jpg"))
	if velho.albedo_texture:
		m.set_shader_parameter("foto", velho.albedo_texture)
		m.set_shader_parameter("tem_foto", true)
	_antigos[nome] = m
	return m


## monta a rua (casas, calçada, postes) dentro do mapa
static func montar(mapa: Node3D, nome: String, d: Dictionary) -> Node3D:
	var arq := "res://mapa_cic/blocos/real_%s.glb" % nome
	if not ResourceLoader.exists(arq):
		return null
	var no: Node3D = load(arq).instantiate()
	no.name = "Rua_" + nome
	for mi in no.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var base := m.mesh.surface_get_material(i)
			if base:
				m.set_surface_override_material(i, material(base.resource_name))
		if String(m.name).begins_with("Fios"):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# (29/12) metade das calçadas foi gravada virada pra baixo e a física não via: carro e roda afundavam 8 cm nelas
	for cs in no.find_children("*", "CollisionShape3D", true, false):
		if (cs as CollisionShape3D).shape is ConcavePolygonShape3D:
			((cs as CollisionShape3D).shape as ConcavePolygonShape3D).backface_collision = true
	mapa.add_child(no)
	_tapar(no, d.get("tapa", []))
	var corpo := StaticBody3D.new()
	corpo.name = "Postes"
	for o in d.get("obst", []):
		var cs := CollisionShape3D.new()
		var cil := CylinderShape3D.new()
		cil.radius = float(o[2])
		cil.height = 5.0
		cs.shape = cil
		cs.position = Vector3(o[0], float(o[3]) + 2.5, o[1])
		corpo.add_child(cs)
	no.add_child(corpo)
	_plantar(no, d.get("plantas", {}))
	return no


## (29/12) os prédios refeitos avisam a placa do que eles tapam: o que está atrás nem é desenhado
static func _tapar(no: Node3D, caixas: Array) -> void:
	if caixas.is_empty():
		return
	var vs := PackedVector3Array()
	var idx := PackedInt32Array()
	for c in caixas:
		var b := vs.size()
		for y in [c[8], c[9]]:
			for k in 4:
				vs.append(Vector3(c[k * 2], y, c[k * 2 + 1]))
		for k in 4:
			var n := (k + 1) % 4
			idx.append_array(PackedInt32Array([b + k, b + n, b + 4 + n, b + k, b + 4 + n, b + 4 + k]))
		idx.append_array(PackedInt32Array([b + 4, b + 5, b + 6, b + 4, b + 6, b + 7]))
	var o := ArrayOccluder3D.new()
	o.set_arrays(vs, idx)
	var oi := OccluderInstance3D.new()
	oi.occluder = o
	no.add_child(oi)


## arquivos do carro estacionado (AosPoucos lê em segundo plano)
static func carro_arquivos(id: String) -> Array:
	for c in Dados.carros:
		if c["id"] == id:
			return CarroVisual.arquivos(c, (c["padrao"] as Dictionary).merged({"som": "off"}, true))
	return []


## carro estacionado na rua (cor discreta, original, com duas rodas na calçada)
static func carro(pai: Node3D, q: Array) -> Node3D:
	var d: Dictionary = {}
	for c in Dados.carros:
		if c["id"] == q[0]:
			d = c
	if d.is_empty():
		return null
	var cfg: Dictionary = (d["padrao"] as Dictionary).duplicate(true)
	cfg["cor"] = q[7]
	cfg["acabamento"] = "brilho"
	cfg["cor2"] = q[7]
	cfg["rebaixo"] = 0.0
	cfg["rebaixo_tras"] = 0.0
	cfg["neon"] = ""
	cfg["som"] = "off"
	var cv := CarroVisual.new()
	cv.enfeite = true
	pai.add_child(cv)
	cv.global_transform = Transform3D(Basis(Vector3.UP, float(q[4])) * Basis(Vector3.RIGHT, -float(q[6])) * Basis(Vector3.BACK, float(q[5])), Vector3(q[1], q[2], q[3]))
	if not await CarroVisual.montar_devagar(cv, d, cfg, "carro da rua"):
		return null
	cv.alcance(140.0)
	var corpo := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(float(d["W"]), 1.3, cv.comprimento)
	col.shape = box
	col.position = Vector3(0, 0.75, (cv.frente_z + cv.tras_z) / 2.0)
	corpo.add_child(col)
	cv.add_child(corpo)
	return cv


static var _malhas := {}
static func _malha_planta(tipo: String) -> Mesh:
	if _malhas.is_empty():
		var arq := "res://modelos/cenario/plantas/plantas.glb"
		if not ResourceLoader.exists(arq):
			return null
		var c: Node = load(arq).instantiate()
		var mats := {}
		for mi in c.find_children("*", "MeshInstance3D", true, false):
			var me: Mesh = mi.mesh.duplicate()
			var nm: String = me.surface_get_material(0).resource_name
			if not mats.has(nm):
				var s := StandardMaterial3D.new()
				s.albedo_texture = load("res://modelos/cenario/plantas/%s.png" % nm)
				s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				s.alpha_scissor_threshold = 0.4
				s.cull_mode = BaseMaterial3D.CULL_DISABLED
				s.vertex_color_use_as_albedo = true
				s.albedo_color = Color(1.0, 0.96, 0.8) if nm == "capim" else Color(0.85, 0.9, 0.75)
				s.roughness = 0.9
				s.metallic_specular = 0.2
				s.backlight_enabled = true
				s.backlight = Color(0.16, 0.18, 0.06)
				mats[nm] = s
			me.surface_set_material(0, mats[nm])
			_malhas[String(mi.name)] = me
		c.free()
	return _malhas.get(tipo)


## mato, moita e árvore: um MultiMesh por tipo e por pedaço de 25 m (o que está longe nem é desenhado)
static func _plantar(no: Node3D, plantas: Dictionary) -> void:
	for tipo in plantas:
		var malhas: Array = MapaCIC._variantes_arvore().slice(0, 3) if tipo == "arvore" else [_malha_planta(tipo)]
		if malhas.is_empty() or malhas[0] == null:
			continue
		var grupos := {}
		for q in plantas[tipo]:
			var k := Vector3i(int(floorf(float(q[0]) / 25.0)), int(fmod(absf(float(q[0]) * 7.3 + float(q[2])), malhas.size())), int(floorf(float(q[2]) / 25.0)))
			if not grupos.has(k):
				grupos[k] = []
			(grupos[k] as Array).append(q)
		for k in grupos:
			var g: Array = grupos[k]
			var c := Vector3(g[0][0], g[0][1], g[0][2])
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = malhas[(k as Vector3i).y]
			mm.instance_count = g.size()
			for i in g.size():
				var q: Array = g[i]
				mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, float(q[3])).scaled(Vector3.ONE * float(q[4])), Vector3(q[0], q[1], q[2]) - c))
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.position = c
			mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			mi.visibility_range_end = 400.0 if tipo == "arvore" else (90.0 if tipo == "moita" else 42.0)
			mi.visibility_range_end_margin = 5.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			if tipo != "arvore" and tipo != "moita":
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			no.add_child(mi)


## quanto a calçada está acima do chão do mapa neste ponto (0 na rua e nas ruas que ainda não foram refeitas)
static func degrau(ruas: Dictionary, x: float, z: float) -> float:
	for nome in ruas:
		var d: Dictionary = ruas[nome]
		var e: Array = d["eixo"]
		var v := (x - float(e[0])) * -float(e[3]) + (z - float(e[1])) * float(e[2])   # distância do eixo: + pro sul (ou oeste), - pro norte (ou leste)
		var u := x if absf(float(e[2])) > absf(float(e[3])) else z                   # posição ao longo da rua
		var lado := "S" if v > 0.0 else "N"
		var a := absf(v)
		if a < float(d["meia"]) or a > float(d["frente"][0 if lado == "S" else 1]) + 0.3:
			continue
		for c in d["calcadas"]:
			if c[2] == lado and u >= float(c[0]) and u <= float(c[1]) and a < (float(c[3]) if c.size() > 3 else 99.0) + 0.1:
				return 0.085 * smoothstep(float(d["meia"]), float(d["meia"]) + 0.2, a)
	return 0.0


## este ponto ficou dentro de um trecho refeito? (árvore, poste e luz antigos de lá saem)
static func refeito(ruas: Dictionary, x: float, z: float) -> bool:
	for nome in ruas:
		for r in ruas[nome].get("tira", []):
			if x > float(r[0]) and z > float(r[1]) and x < float(r[2]) and z < float(r[3]):
				return true
	return false
