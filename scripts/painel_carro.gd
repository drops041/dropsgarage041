extends Node3D
## (30/12, pedido do dono) PAINEL BONITO nos carros em que o modelo veio com o painel vazio: mostrador com ponteiro de giro e de
## velocidade que mexe, rádio com ar e saídas de ar. O desenho é nosso, no jeito do painel de verdade de cada carro, sem marca.
## Arte: ferramentas/painel_arte.py -> imagens/painel/. Medidas no espaço da lataria (x+ é o lado do motorista, z+ é a frente).
## Cada peça: [arte, centro, largura em metros, normal (pra onde ela olha)].
## "cores": nome do material do modelo -> cor nova (plástico que veio branco ou cinza-claro)
const ARTES := {        # tamanho em pontos, ponteiro do giro, ponteiro da velocidade, giro máximo, velocidade máxima
	"dois_relogios": {"tam": Vector2(1152, 540), "r1": Vector4(292, 288, 196, 1), "r2": Vector4(860, 288, 196, 1), "giro": 8000.0, "vel": 220.0},
	"meia_lua": {"tam": Vector2(960, 560), "r1": Vector4(480, 516, 215, 1), "r2": Vector4(480, 516, 440, 1), "giro": 7000.0, "vel": 220.0,
		"arco": Vector4(-82, 82, -82, 82), "comeco": Vector2(0.5, 0.54)},      # os ponteiros saem de trás do visor
	"quadro_antigo": {"tam": Vector2(1200, 440), "r1": Vector4(246, 222, 178, 1), "r2": Vector4(954, 222, 178, 1), "giro": 7000.0, "vel": 200.0,
		"arco": Vector4(-128, 128, -128, 128), "ponteiro": "#ff5a1e"},
	"tres_relogios": {"tam": Vector2(1200, 470), "r1": Vector4(262, 264, 168, 1), "r2": Vector4(610, 246, 200, 1), "giro": 8000.0, "vel": 220.0,
		"arco": Vector4(-130, 130, -130, 130)},
	"radio_ar": {"tam": Vector2(896, 900)},
	"radio_antigo": {"tam": Vector2(720, 430)},
	"tela_grande": {"tam": Vector2(900, 520)},
	"saida_reta": {"tam": Vector2(600, 230)},
	"frente_inteira": {"tam": Vector2(2048, 520)},
	"saida_redonda": {"tam": Vector2(384, 384)},
}
const PAINEIS := {
	"saveirog5": {
		"pecas": [
			["dois_relogios", Vector3(0.303, 0.829, 0.7775), 0.272, Vector3(0, 0.49, -0.87)],
			["radio_ar", Vector3(-0.053, 0.632, 0.7335), 0.222, Vector3(0, -0.127, -1)],
			["saida_redonda", Vector3(0.022, 0.831, 0.722), 0.112, Vector3(0, 0.30, -0.95)],
			["saida_redonda", Vector3(-0.128, 0.831, 0.722), 0.112, Vector3(0, 0.30, -0.95)],
			["saida_redonda", Vector3(0.535, 0.801, 0.716), 0.098, Vector3(0, 0.1, -1)],
			["saida_redonda", Vector3(-0.545, 0.806, 0.710), 0.098, Vector3(0, 0.1, -1)],
		],
		"cores": {"material": "2e2f33", "gol03__spec_1": "232427", "preto__spec_1": "141416"},
	},
	"cerato": {
		"pecas": [
			["dois_relogios", Vector3(0.407, 0.9347, 0.705), 0.342, Vector3(-0.0, 0.307, -0.952)],
			["tela_grande", Vector3(0.0076, 0.8894, 0.6866), 0.197, Vector3(0.0, 0.488, -0.873)],
		],
	},
	"golg5": {
		"pecas": [
			["dois_relogios", Vector3(0.3444, 0.9472, 0.6669), 0.263, Vector3(0.0, 0.376, -0.927)],
		],
	},
	"golg4": {
		"pecas": [
			["meia_lua", Vector3(0.2886, 0.8109, 0.7151), 0.236, Vector3(0.0, 0.375, -0.927)],
		],
	},
	"golg4p4": {
		"pecas": [
			["meia_lua", Vector3(0.2886, 0.8109, 0.7151), 0.236, Vector3(0.0, 0.375, -0.927)],
		],
	},
	"astrag": {
		"pecas": [
			["dois_relogios", Vector3(0.3374, 0.7222, 0.7031), 0.316, Vector3(0.0, -0.0, -1.0)],
			["radio_ar", Vector3(-0.006, 0.5895, 0.6167), 0.178, Vector3(-0.0, 0.172, -0.985)],
		],
	},
	"sandero": {
		"pecas": [
			["dois_relogios", Vector3(0.3285, 0.9213, 0.6809), 0.328, Vector3(-0.0, 0.493, -0.87)],
		],
	},
	"logan": {
		"pecas": [
			["dois_relogios", Vector3(0.3357, 0.9321, 0.7305), 0.333, Vector3(0.0, 0.529, -0.849)],
		],
		"cores": {"Misc1Mtl": "2b2b2e", "INTERIOR__Interior1Mtl": "1f1f22"},
	},
	"uno": {
		"pecas": [
			["quadro_antigo", Vector3(0.2766, 0.8888, 0.7855), 0.309, Vector3(-0.0, 0.393, -0.92)],
		],
	},
	"f147": {
		"pecas": [
			["quadro_antigo", Vector3(0.2686, 0.8308, 0.6842), 0.304, Vector3(-0.0, 0.403, -0.915)],
		],
	},
	"voyage": {
		"pecas": [
			["quadro_antigo", Vector3(0.3284, 0.8716, 0.6035), 0.261, Vector3(0.0, 0.084, -0.996)],
		],
		"cores": {"INTERIOR__plastico": "2b2928", "INTERIOR__relogios": "161617", "INTERIOR__direcao": "1b1b1d"},
	},
	"s10": {
		"pecas": [
			["dois_relogios", Vector3(0.3987, 1.1302, 0.891), 0.285, Vector3(-0.0, 0.415, -0.91)],
			["radio_ar", Vector3(0.0407, 1.0269, 0.8453), 0.141, Vector3(-0.0, 0.434, -0.901)],
		],
	},
	"saveiro": {
		"pecas": [
			["dois_relogios", Vector3(0.3512, 0.9276, 0.8491), 0.282, Vector3(-0.0, 0.345, -0.939)],
		],
		"cores": {"interior.png|ffffff": "2c2c30", "volante.png|cccccc": "1c1c1f"},
	},
	"corsa": {
		"pecas": [
			["dois_relogios", Vector3(0.335, 0.9182, 0.4832), 0.232, Vector3(0.0, 0.301, -0.954)],
		],
		"cores": {"interior": "303135"},
	},
	"polar": {
		"pecas": [
			["dois_relogios", Vector3(0.36, 1.0014, 0.5683), 0.165, Vector3(0.0, 0.349, -0.937)],
		],
	},
	"kadett": {
		"pecas": [
			["dois_relogios", Vector3(0.28, 0.8134, 0.6643), 0.22, Vector3(0.0, 0.349, -0.937)],
		],
	},
	"civic98": {
		"pecas": [
			["tres_relogios", Vector3(0.34, 0.8187, 0.651), 0.26, Vector3(0.0, 0.39, -0.921)],
		],
	},
	"e36": {
		"pecas": [
			["tres_relogios", Vector3(0.33, 0.792, 0.581), 0.25, Vector3(0.0, 0.503, -0.865)],
		],
	},
	"raposa": {
		"pecas": [
			["meia_lua", Vector3(0.343, 0.9337, 0.6723), 0.165, Vector3(0.0, 0.622, -0.783)],
		],
	},
	"bora": {
		"pecas": [
			["dois_relogios", Vector3(0.41, 0.8944, 0.4963), 0.235, Vector3(0.0, 0.361, -0.933)],
		],
	},
	"golg2": {
		"pecas": [
			["quadro_antigo", Vector3(0.3, 0.872, 0.834), 0.17, Vector3(0.0, 0.0, -1.0)],
			["frente_inteira", Vector3(0.0, 0.84, 0.6648), 1.18, Vector3(0.0, 0.995, -0.1)],
		],
	},
}
const VER_ATE := 9.0             # metros: de mais longe não dá pra ver
static var _mats := {}
var _mostrador: ShaderMaterial
var _acesos: Array[ShaderMaterial] = []
var _giro_max := 8000.0
var _vel_max := 220.0


static func tem(id: String) -> bool:
	return PAINEIS.has(id)


## cor nova do plástico do painel, ou o próprio material
static func cor_de(id: String, mat: Material) -> Color:
	var cs: Dictionary = PAINEIS.get(id, {}).get("cores", {})
	return Color(cs[mat.resource_name]) if mat and cs.has(mat.resource_name) else Color(0, 0, 0, 0)


static func por(cv: Node3D, id: String) -> Node3D:
	if not PAINEIS.has(id):
		return null
	var p: Node3D = load("res://scripts/painel_carro.gd").new()
	p.name = "Painel"
	cv.corpo.add_child(p)
	p._montar(PAINEIS[id]["pecas"])
	return p


static func _material(arte: String) -> ShaderMaterial:
	var a: Dictionary = ARTES[arte]
	var sm := ShaderMaterial.new()
	sm.shader = load("res://scripts/shaders/painel.gdshader")
	sm.set_shader_parameter("cor", load("res://imagens/painel/%s_cor.webp" % arte))
	sm.set_shader_parameter("luz", load("res://imagens/painel/%s_luz.webp" % arte))
	sm.set_shader_parameter("tam", a["tam"])
	if a.has("r1"):
		sm.set_shader_parameter("r1", a["r1"])
		sm.set_shader_parameter("r2", a.get("r2", Vector4()))
		if a.has("arco"):
			sm.set_shader_parameter("arco", a["arco"])
		if a.has("comeco"):
			sm.set_shader_parameter("comeco", a["comeco"])
		if a.has("ponteiro"):
			sm.set_shader_parameter("cor_ponteiro", Color(a["ponteiro"]))
	return sm


func _montar(pecas: Array) -> void:
	var por_arte := {}                    # peças com a mesma arte vão numa malha só
	for pc: Array in pecas:
		if not por_arte.has(pc[0]):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			por_arte[pc[0]] = st
		var t: Vector2 = ARTES[pc[0]]["tam"]
		var n: Vector3 = (pc[3] as Vector3).normalized()
		var lado := Vector3.UP.cross(n).normalized()         # direita de quem olha
		var cima := n.cross(lado)
		var u: Vector3 = lado * float(pc[2]) * 0.5
		var v: Vector3 = cima * float(pc[2]) * 0.5 * t.y / t.x
		var c: Vector3 = pc[1]
		var st2: SurfaceTool = por_arte[pc[0]]
		for q: Array in [[-1, 1, 0, 0], [1, 1, 1, 0], [1, -1, 1, 1], [-1, 1, 0, 0], [1, -1, 1, 1], [-1, -1, 0, 1]]:
			st2.set_normal(n)
			st2.set_uv(Vector2(q[2], q[3]))
			st2.add_vertex(c + u * q[0] + v * q[1])
	var malha := ArrayMesh.new()
	for a: String in por_arte:
		(por_arte[a] as SurfaceTool).commit(malha)
		var sm := _material(a)                 # um por carro: o ponteiro de um não mexe no do outro
		malha.surface_set_material(malha.get_surface_count() - 1, sm)
		_acesos.append(sm)
		if ARTES[a].has("r1"):
			_mostrador = sm
			_giro_max = float(ARTES[a]["giro"])
			_vel_max = float(ARTES[a]["vel"])
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.visibility_range_end = VER_ATE
	add_child(mi)


## carro ligado: a luz do painel acende
var _ligado := false
func ligar(sim: bool) -> void:
	if sim == _ligado:
		return
	_ligado = sim
	for sm in _acesos:
		sm.set_shader_parameter("ligado", 1.0 if sim else 0.0)


func ponteiros(rpm: float, kmh: float) -> void:
	if _mostrador:
		_mostrador.set_shader_parameter("giro", clampf(rpm / _giro_max, 0.0, 1.03))
		_mostrador.set_shader_parameter("vel", clampf(kmh / _vel_max, 0.0, 1.03))
