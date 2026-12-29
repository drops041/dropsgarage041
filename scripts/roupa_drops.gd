class_name RoupaDrops
## (23/12) guarda-roupa do DROPS (avatar do dono): moletom, calça, detalhe da manga, tênis, cabelo e fone, sempre com a logo.
## As escolhas ficam em Dados.visual com as chaves "dr_...". Os materiais são um só pra todos os bonecos DROPS da cena.
const PASTA := "res://modelos/personagens/avaturn/"
## (24/12) o dono escolheu: a principal é a TODA PRETA
const PADRAO := {"dr_moletom": "#202023", "dr_detalhe": "#202023", "dr_calca": "#1d1d20", "dr_tenis": "#1a1a1d", "dr_cabelo": "castanho", "dr_fone": true}
const CONJUNTOS := {
	"noite": ["TODO PRETO", {"dr_moletom": "#202023", "dr_detalhe": "#202023", "dr_calca": "#1d1d20", "dr_tenis": "#1a1a1d"}],
	"classico": ["CLÁSSICO", {"dr_moletom": "#1a1a1d", "dr_detalhe": "#ffd400", "dr_calca": "#212126", "dr_tenis": "#6b6d72"}],
	"amarelo": ["AMARELO", {"dr_moletom": "#ffc800", "dr_detalhe": "#1a1a1d", "dr_calca": "#212126", "dr_tenis": "#1a1a1d"}],
	"branco": ["BRANCO", {"dr_moletom": "#e6e6e2", "dr_detalhe": "#ffd400", "dr_calca": "#38465c", "dr_tenis": "#e6e6e2"}],
	"cinza": ["CINZA", {"dr_moletom": "#74767c", "dr_detalhe": "#1a1a1d", "dr_calca": "#212126", "dr_tenis": "#b3202a"}],
	"vinho": ["VINHO", {"dr_moletom": "#5c1220", "dr_detalhe": "#e6e6e2", "dr_calca": "#212126", "dr_tenis": "#5c1220"}],
}
const CABELO := {"preto": Color(0.24, 0.22, 0.23), "castanho": Color(0.52, 0.46, 0.44), "original": Color(1, 1, 1), "loiro": Color(1.9, 1.75, 1.35)}
static var _mats := {}


static func visual(v: Dictionary) -> Dictionary:
	var o := PADRAO.duplicate()
	for k in o:
		if v.has(k):
			o[k] = v[k]
	return o


## qual conjunto pronto está no corpo ("" = o jogador misturou)
static func conjunto(v: Dictionary) -> String:
	var o := visual(v)
	for id in CONJUNTOS:
		var igual := true
		for k in CONJUNTOS[id][1]:
			igual = igual and str(o[k]).to_lower() == str(CONJUNTOS[id][1][k]).to_lower()
		if igual:
			return id
	return ""


static func vestir(mod: Node, vis: Dictionary) -> void:
	var o := visual(vis)
	for mi: MeshInstance3D in mod.find_children("avaturn_*", "MeshInstance3D", true, false):
		var n := String(mi.name)
		if n.begins_with("avaturn_shoes_0"):
			mi.visible = false      # o modelo vinha com DOIS pares de tênis, um atravessando o outro (e com marca de verdade)
		elif n.begins_with("avaturn_look_0"):
			var m := _roupa(mi)
			m.set_shader_parameter("cor_moletom", Color(str(o["dr_moletom"])))
			m.set_shader_parameter("cor_calca", Color(str(o["dr_calca"])))
			m.set_shader_parameter("cor_detalhe", Color(str(o["dr_detalhe"])))
			mi.set_surface_override_material(0, m)
		elif n.begins_with("avaturn_look_1"):
			var t := _tenis(mi)
			t.set_shader_parameter("cor", Color(str(o["dr_tenis"])))
			mi.set_surface_override_material(0, t)
		elif n.begins_with("avaturn_look_2"):
			mi.visible = bool(o["dr_fone"])
			mi.set_surface_override_material(0, _fone(mi))
		elif n.begins_with("avaturn_hair"):
			var h := _padrao("cabelo_" + n.substr(0, 14), mi)
			h.albedo_color = CABELO.get(str(o["dr_cabelo"]), CABELO["castanho"])
			h.metallic_specular = 0.35
			mi.set_surface_override_material(0, h)
		elif n.begins_with("avaturn_body"):
			mi.set_surface_override_material(0, _pele(mi))


static func _padrao(k: String, mi: MeshInstance3D) -> StandardMaterial3D:
	if not _mats.has(k):
		_mats[k] = (mi.mesh.surface_get_material(0) as StandardMaterial3D).duplicate()
	return _mats[k]


static func _roupa(mi: MeshInstance3D) -> ShaderMaterial:
	if not _mats.has("roupa"):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shaders/roupa_drops.gdshader")
		m.set_shader_parameter("mascara", load(PASTA + "roupa_mascara.png"))
		m.set_shader_parameter("malha", load(PASTA + "malha_pano.png"))
		m.set_shader_parameter("logo", load(PASTA + "logo_roupa.png"))
		m.set_shader_parameter("dobras", (mi.mesh.surface_get_material(0) as StandardMaterial3D).normal_texture)
		_mats["roupa"] = m
	return _mats["roupa"]


static func _tenis(mi: MeshInstance3D) -> ShaderMaterial:
	if not _mats.has("tenis"):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shaders/tenis_drops.gdshader")
		m.set_shader_parameter("foto", (mi.mesh.surface_get_material(0) as StandardMaterial3D).albedo_texture)
		_mats["tenis"] = m
	return _mats["tenis"]


## fone preto com o amarelo da casa
static func _fone(mi: MeshInstance3D) -> ShaderMaterial:
	if not _mats.has("fone"):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shaders/fone_drops.gdshader")
		m.set_shader_parameter("foto", (mi.mesh.surface_get_material(0) as StandardMaterial3D).albedo_texture)
		_mats["fone"] = m
	return _mats["fone"]


## pele: a luz entra um pouco e sai avermelhada (orelha, nariz, dedo) em vez de parecer plástico
static func _pele(mi: MeshInstance3D) -> StandardMaterial3D:
	var m := _padrao("pele", mi)
	# (29/12) era "subsurface scattering": bastava o boneco aparecer pra placa refazer o efeito de TUDO que estava na
	# cena (1.863 de uma vez, medido no PC do dono: clicava em A PÉ e o jogo travava). A luz por trás dá quase o mesmo tom
	m.backlight_enabled = true
	m.backlight = Color(0.11, 0.03, 0.02)
	m.metallic = 0.0
	m.metallic_texture = null
	m.metallic_specular = 0.38
	return m
