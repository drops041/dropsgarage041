class_name LuzesCarro
extends Node3D
## (29/12) FAROL, MILHA, SETA E BARRA LIMPA. Cada lâmpada é uma película de luz curva, encaixada na lente do carro (medida "luzes"
## do carros.json, feita por ferramentas/luzes_carros.py), mais um clarão e, no farol e na milha, a luz que ilumina a rua.
## BARRA LIMPA: o módulo que alterna farol, milha e seta (jogo de luz de carro rebaixado e caminhão). Efeitos em EFEITOS;
## a APRESENTAÇÃO passa por todos sozinha. A lâmpada acende e apaga com a inércia do filamento, não seco.

const CANAIS := ["FE", "FD", "ME", "MD", "SE", "SD"]          # farol, milha e seta: esquerda / direita
const EFEITOS := ["APRESENTAÇÃO", "FARÓIS ALTERNADOS", "MILHAS ALTERNADAS", "SETAS ALTERNADAS", "FAROL E MILHA CRUZADOS",
	"CORRE-CORRE", "BATIDA DUPLA", "LADO A LADO", "ESTROBO DOS FARÓIS", "NO GRAVE DO SOM", "PISCA-ALERTA"]
const T_APRESENTA := 4.2                                      # segundos de cada efeito na apresentação
const COR_FAROL := Color(1.0, 0.93, 0.80)
const COR_MILHA := Color(1.0, 0.86, 0.60)
const COR_SETA := Color(1.0, 0.42, 0.04)

var cv: CarroVisual
var farol := false
var barra := false
var efeito := 0
var tem_milha := false
var niveis := {"FE": 0.0, "FD": 0.0, "ME": 0.0, "MD": 0.0, "SE": 0.0, "SD": 0.0}
var _quer := {}
var _peliculas := {}         # canal -> [[malha, material, força]]
var _spots := {}             # canal -> [SpotLight3D]
var _pos: Array = []         # lanterna traseira acesa junto com o farol: [malha, material]
var _t := 0.0
var _batida := false
var _lado_batida := 0
var _cala := 0.0
var _aquece := 6             # quadros com tudo aceso no zero: a placa prepara os efeitos durante o carregamento, não no clique
var _nivel_pos := 0.0

static var _sh_luz: Shader
static var _sh_halo: Shader

const CODIGO_LUZ := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 cor : source_color = vec4(1.0);
uniform float forca = 0.0;
uniform float forma = 4.0;      // 2 = redonda, 6 = quase retângulo
uniform float miolo = 1.0;      // quanto o meio estoura
void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	float r = pow(pow(p.x, forma) + pow(p.y, forma), 1.0 / forma);
	float borda = 1.0 - smoothstep(0.74, 1.0, r);
	float m = exp(-dot(p, p) * 3.2);
	vec3 c = mix(cor.rgb, vec3(1.0, 0.98, 0.94), clamp(m * miolo, 0.0, 1.0));
	ALBEDO = c * (0.55 + 2.6 * m * miolo) * borda * forca;
}"""
const CODIGO_HALO := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
uniform vec4 cor : source_color = vec4(1.0);
uniform float forca = 0.0;
uniform float raio = 0.4;
uniform sampler2D prof : hint_depth_texture, filter_nearest;
varying float vis;
void vertex() {
	// de frente pra câmera; some quando a lâmpada olha pro outro lado
	vec3 c = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 n = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	float d = length(c);
	float frente = dot(n, normalize(-c));
	vis = smoothstep(0.05, 0.75, frente) * (0.35 + 0.65 * smoothstep(3.0, 14.0, d));
	float k = raio * (0.8 + min(d, 60.0) * 0.022);
	vec3 p = c + vec3(VERTEX.xy * 2.0 * k, 0.0) + normalize(-c) * 0.10;
	POSITION = PROJECTION_MATRIX * vec4(p, 1.0);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float g = exp(-r * r * 9.0) * 0.55 + exp(-r * r * 60.0) * 0.8 + pow(max(0.0, 1.0 - r), 3.0) * 0.12;
	g += exp(-abs(p.y) * 42.0) * pow(max(0.0, 1.0 - abs(p.x)), 4.0) * 0.18;     // risco fino, como na foto de celular
	ALBEDO = cor.rgb * g * vis * forca * smoothstep(1.0, 0.7, r);
}"""


## monta as lâmpadas do carro (só no carro que se dirige; os de enfeite não têm)
static func montar(visual: CarroVisual) -> LuzesCarro:
	var tb: Dictionary = visual.d.get("luzes", {})
	if tb.is_empty():
		return null
	var l := LuzesCarro.new()
	l.name = "Luzes"
	l.cv = visual
	visual.corpo.add_child(l)
	l._fazer(tb)
	return l


func _fazer(tb: Dictionary) -> void:
	tem_milha = tb.has("milha")
	for k: String in CANAIS:
		_peliculas[k] = []
		_spots[k] = []
		_quer[k] = 0.0
	for ld: float in [1.0, -1.0]:
		var e := "E" if ld > 0.0 else "D"
		_lampadas(tb.get("farol", []), ld, "F" + e, COR_FAROL, 1.0, 0.42)
		_lampadas(tb.get("milha", []), ld, "M" + e, COR_MILHA, 0.85, 0.30)
		_lampadas(tb.get("seta", []), ld, "S" + e, COR_SETA, 1.0, 0.22)
		_lampadas(tb.get("seta_tras", []), ld, "S" + e, COR_SETA, 0.9, 0.26, true)
		for q in tb.get("tras", []):
			var mi := _pelicula(q, ld, Color(1.0, 0.05, 0.03), true, 5.0, 0.10)
			_pos.append([mi, mi.material_override])
		var f: Array = tb.get("farol", [])
		if not f.is_empty():
			_spots["F" + e].append(_facho(f[0], ld, COR_FAROL, 34.0, 27.0, 7.0, -5.0))
		var mm: Array = tb.get("milha", [])
		if not mm.is_empty():
			_spots["M" + e].append(_facho(mm[0], ld, COR_MILHA, 12.0, 46.0, 2.6, -11.0))


func _lampadas(lista: Array, ld: float, canal: String, cor: Color, forca: float, halo: float, tras := false) -> void:
	for i in lista.size():
		var q: Array = lista[i]
		var redonda := absf(float(q[2]) - float(q[3])) < 0.25 * maxf(float(q[2]), float(q[3]))
		var mi := _pelicula(q, ld, cor, tras, 2.0 if redonda else 4.5, 1.0 if canal[0] != "S" else 0.25)
		_peliculas[canal].append([mi, mi.material_override, forca])
		if i == 0:
			var h := MeshInstance3D.new()
			var qm := QuadMesh.new()
			h.mesh = qm
			h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			h.extra_cull_margin = 2.0
			h.position = Vector3(ld * float(q[0]), float(q[1]), float(q[4]))
			h.rotation.y = PI if tras else 0.0
			h.material_override = _mat(1, cor)
			(h.material_override as ShaderMaterial).set_shader_parameter("raio", halo)
			add_child(h)
			_peliculas[canal].append([h, h.material_override, forca * 0.9])


func _mat(qual: int, cor: Color) -> ShaderMaterial:
	if _sh_luz == null:
		_sh_luz = Shader.new()
		_sh_luz.code = CODIGO_LUZ
		_sh_halo = Shader.new()
		# (o Compatibility do celular não lê a profundidade do mesmo jeito: lá o clarão usa o teste normal)
		_sh_halo.code = CODIGO_HALO.replace(", depth_test_disabled", "").replace("uniform sampler2D prof : hint_depth_texture, filter_nearest;\n", "")
	var m := ShaderMaterial.new()
	m.shader = _sh_luz if qual == 0 else _sh_halo
	m.render_priority = 3 + qual
	m.set_shader_parameter("cor", cor)
	return m


## película curva em cima da lente: z = a + b.dx + c.dy + d.dx² + e.dx.dy + f.dy²
func _pelicula(q: Array, ld: float, cor: Color, tras: bool, forma: float, miolo: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 6
	var fora := -0.004 if tras else 0.004
	for j in n + 1:
		for i in n + 1:
			var u := float(i) / n
			var v := float(j) / n
			var dx := (u * 2.0 - 1.0) * float(q[2])
			var dy := (v * 2.0 - 1.0) * float(q[3])
			var z: float = float(q[4]) + float(q[5]) * dx + float(q[6]) * dy + float(q[7]) * dx * dx + float(q[8]) * dx * dy + float(q[9]) * dy * dy
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3(ld * (float(q[0]) + dx), float(q[1]) + dy, z + fora))
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			for k in [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]:
				st.add_index(k)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := _mat(0, cor)
	m.set_shader_parameter("forma", forma)
	m.set_shader_parameter("miolo", miolo)
	mi.material_override = m
	add_child(mi)
	return mi


func _facho(q: Array, ld: float, cor: Color, alcance: float, abre: float, energia: float, baixa: float) -> SpotLight3D:
	var s := SpotLight3D.new()
	s.position = Vector3(ld * float(q[0]), float(q[1]), float(q[4]) + 0.12)
	s.rotation = Vector3(deg_to_rad(baixa), PI, 0)      # a luz sai pro -Z dela; a frente do carro é +Z
	s.light_color = cor
	s.spot_range = alcance
	s.spot_angle = abre
	s.spot_attenuation = 1.1
	s.spot_angle_attenuation = 0.9
	s.light_energy = 0.0
	s.set_meta("forca", energia)
	s.light_specular = 0.28
	s.light_volumetric_fog_energy = 0.0
	s.shadow_enabled = false
	s.visible = false
	add_child(s)
	return s


# ---------------------------------------------------------------- botão
## um clique: farol e milha
func alternar_farol() -> void:
	farol = not farol


## dois cliques: barra limpa
func alternar_barra() -> void:
	barra = not barra
	_t = 0.0


func proximo_efeito() -> String:
	efeito = (efeito + 1) % EFEITOS.size()
	if not tem_milha and efeito == 2:
		efeito = 3
	_t = 0.0
	return EFEITOS[efeito]


func apagar() -> void:
	farol = false
	barra = false


func acesa() -> bool:
	return farol or barra


## (foto de conferência) liga tudo de uma vez no máximo: "farol", "milha", "seta", "tudo"
func fixo(quais: String) -> void:
	set_process(false)
	for k: String in CANAIS:
		var n: String = {"F": "farol", "M": "milha", "S": "seta"}[k[0]]
		niveis[k] = 1.0 if quais == "tudo" or n in quais else 0.0
	_nivel_pos = 1.0
	_aquece = 0
	_aplicar()


# ---------------------------------------------------------------- efeitos
## pulso: aceso na fração 'liga' de cada volta
static func _p(t: float, volta: float, de: float, ate: float) -> float:
	var x := fposmod(t, volta) / volta
	return 1.0 if x >= de and x < ate else 0.0


func _efeito(i: int, t: float) -> Dictionary:
	var r := {"FE": 0.0, "FD": 0.0, "ME": 0.0, "MD": 0.0, "SE": 0.0, "SD": 0.0}
	match i:
		1:      # faróis alternados
			r["FE"] = _p(t, 0.52, 0.0, 0.5); r["FD"] = _p(t, 0.52, 0.5, 1.0)
		2:
			r["ME"] = _p(t, 0.46, 0.0, 0.5); r["MD"] = _p(t, 0.46, 0.5, 1.0)
		3:
			r["SE"] = _p(t, 0.60, 0.0, 0.5); r["SD"] = _p(t, 0.60, 0.5, 1.0)
		4:      # farol de um lado com a milha do outro
			r["FE"] = _p(t, 0.56, 0.0, 0.5); r["MD"] = r["FE"]
			r["FD"] = _p(t, 0.56, 0.5, 1.0); r["ME"] = r["FD"]
		5:      # a luz corre de um lado pro outro e volta
			var fila := ["SE", "FE", "ME", "MD", "FD", "SD"] if tem_milha else ["SE", "FE", "FD", "SD"]
			var ida: Array = fila + fila.slice(1, fila.size() - 1).duplicate()
			for k in range(fila.size() - 2):
				ida[fila.size() + k] = fila[fila.size() - 2 - k]
			r[ida[int(t / 0.115) % ida.size()]] = 1.0
		6:      # duas batidas de um lado, duas do outro
			var e := maxf(_p(t, 1.0, 0.0, 0.11), _p(t, 1.0, 0.2, 0.31))
			var d := maxf(_p(t, 1.0, 0.5, 0.61), _p(t, 1.0, 0.7, 0.81))
			r["FE"] = e; r["ME"] = e; r["SE"] = _p(t, 1.0, 0.0, 0.42)
			r["FD"] = d; r["MD"] = d; r["SD"] = _p(t, 1.0, 0.5, 0.92)
		7:
			for k: String in ["FE", "ME", "SE"]: r[k] = _p(t, 0.72, 0.0, 0.5)
			for k: String in ["FD", "MD", "SD"]: r[k] = _p(t, 0.72, 0.5, 1.0)
		8:      # rajada curta e pausa (no máximo 5 piscadas por segundo)
			var x := fposmod(t, 1.5)
			var on := _p(x, 0.20, 0.0, 0.45) if x < 0.8 else 0.0
			r["FE"] = on; r["FD"] = on
			r["ME"] = 1.0 if x >= 0.9 and x < 1.4 else 0.0; r["MD"] = r["ME"]
		9:      # cada batida do grave acende um lado (sem música: lado a lado)
			var g := Dados.grave
			if not Dados.som_ligado() or _cala > 2.5:
				return _efeito(7, t)
			if g > 0.52 and not _batida:
				_batida = true
				_lado_batida = 1 - _lado_batida
			elif g < 0.36:
				_batida = false
			var L := "E" if _lado_batida == 0 else "D"
			for k in ["F", "M", "S"]: r[k + L] = clampf((g - 0.3) * 2.2, 0.0, 1.0)
		10:
			r["SE"] = _p(t, 0.70, 0.0, 0.5); r["SD"] = r["SE"]
	if not tem_milha:
		r["ME"] = 0.0; r["MD"] = 0.0
	return r


func _process(dt: float) -> void:
	if _aquece > 0:
		_aquece -= 1
		_aplicar()
		return
	_t += dt
	_cala = 0.0 if Dados.grave > 0.2 else _cala + dt
	var alvo := {"FE": 0.0, "FD": 0.0, "ME": 0.0, "MD": 0.0, "SE": 0.0, "SD": 0.0}
	if barra:
		var i := efeito
		if i == 0:
			var ordem := [1, 4, 3, 5, 6, 7, 2, 8] if tem_milha else [1, 3, 5, 6, 7, 8]
			i = ordem[int(_t / T_APRESENTA) % ordem.size()]
		alvo = _efeito(i, _t)
	elif farol:
		for k in ["FE", "FD", "ME", "MD"]:
			alvo[k] = 1.0
	var muda := false
	for k: String in CANAIS:
		var a: float = alvo[k]
		var n: float = niveis[k]
		if n == a:
			continue
		muda = true
		n = lerpf(n, a, 1.0 - exp(-dt * (34.0 if a > n else 17.0)))     # filamento: acende rápido, apaga esfriando
		niveis[k] = a if absf(n - a) < 0.01 else n
	var p := 1.0 if acesa() else 0.0
	if _nivel_pos != p:
		_nivel_pos = move_toward(_nivel_pos, p, dt * 6.0)
		muda = true
	if muda:
		_aplicar()


func _aplicar() -> void:
	for k: String in CANAIS:
		var n: float = niveis[k]
		for x: Array in _peliculas[k]:
			(x[0] as MeshInstance3D).visible = n > 0.004 or _aquece > 0
			(x[1] as ShaderMaterial).set_shader_parameter("forca", n * float(x[2]))
		for s: SpotLight3D in _spots[k]:
			s.visible = n > 0.004
			s.light_energy = float(s.get_meta("forca")) * n
	for x in _pos:
		(x[0] as MeshInstance3D).visible = _nivel_pos > 0.004 or _aquece > 0
		(x[1] as ShaderMaterial).set_shader_parameter("forca", _nivel_pos * 0.30)
	if cv:
		cv.luz_do_farol(maxf(niveis["FE"], niveis["FD"]) if farol and not barra else 0.0)
