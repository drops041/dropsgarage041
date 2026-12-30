class_name SuspensaoCarro
extends Node3D
## (30/12, "será que dá pra colocar essas bolsas nos carros e dar suspensão a ar") o que fica atrás da roda: disco e pinça, amortecedor
## e bandeja. Com a SUSPENSÃO A AR o amortecedor leva a BOLSA de borracha, que enche e murcha de verdade com a altura do carro; sem
## ela, é a mola comum de fábrica. Só no carro do jogador (rua, oficina e garagem). Peças: ferramentas/suspensao_ar.py; fundo da caixa
## de roda de cada carro e fundo de cada roda (pro freio nunca encostar no raio): modelos/carros/suspensao/medidas.json.

const PASTA := "res://modelos/carros/suspensao/"
# medidas das peças (m, y a partir do centro da roda): onde a bolsa/mola começa, altura dela no modelo, e o menor e o maior que ela fica
const AR := {"arq": "ar", "meio": "BOLSA", "y0": 0.125, "h": 0.14, "hmin": 0.052, "hmax": 0.215, "raio": 0.07}
const MOLA := {"arq": "mola", "meio": "MOLA", "y0": 0.082, "h": 0.203, "hmin": 0.12, "hmax": 0.24, "raio": 0.066}
const FREIO_MAX := 1.17          # até onde a pinça vai, em raios do disco
const FAIXAS := 24               # medidas.json: costas dos raios da roda e saliência do freio, por faixa de raio (ferramentas/fundo_rodas.py)

static var _med := {}
var cv: CarroVisual
var rodas: Array = []            # as rodas que aparecem (na rua: main.rodas_vis; na garagem: cv.rodas)
var _tipo := {}
var _cantos: Array = []
var _disco := [0.13, 0.13, 0.13, 0.13]
var _dx := [0.05, 0.05, 0.05, 0.05]          # do meio da roda até o disco, pra dentro
var _topo := [0.6, 0.6]
var _parede := [0.0, 0.0]


static func montar(v: CarroVisual, lista: Array) -> SuspensaoCarro:
	if not ResourceLoader.exists(PASTA + "freio.glb"):
		return null
	if _med.is_empty():
		_med = JSON.parse_string(FileAccess.get_file_as_string(PASTA + "medidas.json"))
	var s := SuspensaoCarro.new()
	s.name = "Suspensao"
	s.cv = v
	s.rodas = lista
	s.process_priority = 10      # depois de o carro e as rodas irem pro lugar
	v.add_child(s)
	s.atualizar()
	return s


## tem bolsa? (na história só depois de instalar; no modo livre o carro já sobe e desce)
func _a_ar() -> bool:
	return ResourceLoader.exists(PASTA + "ar.glb") and (Dados.modo != "historia" or bool(cv.c.get("ar", false)))


## trocou de roda, de aro ou instalou o ar
func atualizar() -> void:
	var t: Dictionary = AR if _a_ar() else MOLA
	if t != _tipo:
		_tipo = t
		_fazer()
	var ra := cv.raio_aro()
	var cor := cor_pinca(cv.d, cv.c)
	for k in _cantos:
		for mi: MeshInstance3D in (k["cubo"] as Node3D).find_children("PINCA*", "MeshInstance3D", true, false):
			for j in mi.mesh.get_surface_count():
				mi.set_surface_override_material(j, _pintada(mi.mesh.surface_get_material(j), cor))
	for i in 4:
		var e: Dictionary = (_med.get("rodas", {}) as Dictionary).get(cv.id_roda(i), {})
		var L := cv.largura(i < 2)
		_disco[i] = clampf((ra * minf(0.90, float(e.get("r", 0.85)) - 0.02) - 0.008) / FREIO_MAX, 0.08, 0.165)
		_dx[i] = _entra(e.get("b", []), ra, L, _disco[i])
	for e in 2:
		var frente := e == 0
		var arco = (cv.d.get("arcos", {}) as Dictionary).get("f" if frente else "t") if cv.d.get("arcos") is Dictionary else null
		var wy := float(cv.d["wy"])
		_topo[e] = clampf(float(arco[0]) + 0.01 if arco != null else wy + 0.31, wy + 0.27, wy + 0.36)
		_parede[e] = float(((_med.get("carros", {}) as Dictionary).get(str(cv.d["id"]), [0.0, 0.0]) as Array)[e])


## quanto o disco entra a partir do meio da roda pra nem ele nem a pinça encostarem nos raios (6 mm de folga na faixa mais apertada)
func _entra(costas: Array, ra: float, L: float, R: float) -> float:
	var fr: Array = _med.get("freio", [])
	var d := -0.01
	if costas.is_empty() or fr.is_empty():
		return L * 0.5
	for i in FAIXAS:
		if float(fr[i]) < -5.0:
			continue
		var k0 := int(float(i) / FAIXAS * 1.2 * R / ra * FAIXAS)
		var k1 := mini(ceili(float(i + 1) / FAIXAS * 1.2 * R / ra * FAIXAS), FAIXAS)
		for k in range(k0, k1):
			if float(costas[k]) < 5.0:
				d = maxf(d, float(fr[i]) * R - float(costas[k]) * L + 0.006)
	return minf(d, L * 0.5 + 0.06)


## cor da pinça: a escolhida, ou a de fábrica (ferro cinza em carro simples, vermelha nos caros, amarela na Saveiro da Drops)
static func cor_pinca(d: Dictionary, c: Dictionary) -> String:
	var v := str(c.get("cor_pinca", ""))
	if v != "":
		return v
	return "#f2b705" if d["id"] == "saveirog5" else ("#c4161c" if int(d.get("preco", 0)) >= 60000 else "#6a6d71")


static var _pintadas := {}
static func _pintada(orig: Material, cor: String) -> Material:
	var ch := "%d%s" % [orig.get_instance_id(), cor]
	if not _pintadas.has(ch):
		var m := orig.duplicate() as BaseMaterial3D
		m.albedo_color = Color(cor)
		_pintadas[ch] = m
	return _pintadas[ch]


## (30/12, 30f) as peças ficam guardadas: ler os arquivos de novo a cada troca de carro era o engasgo de 0,1 s da garagem
static var _cenas := {}
static func _cena(nome: String) -> PackedScene:
	if not _cenas.has(nome):
		_cenas[nome] = load(PASTA + nome + ".glb")
	return _cenas[nome]


func _fazer() -> void:
	for k in _cantos:
		for n in ["cubo", "amort", "torre", "braco"]:
			(k[n] as Node3D).queue_free()
	_cantos.clear()
	var am := _cena(str(_tipo["arq"]))
	var fr := _cena("freio")
	var br := _cena("braco")
	for i in 4:
		var c := {"cubo": Node3D.new(), "amort": am.instantiate(), "torre": Node3D.new(), "braco": br.instantiate()}
		var f := fr.instantiate()
		(c["cubo"] as Node3D).add_child(f)
		c["freio"] = f
		c["disco"] = f.find_child("DISCO", true, false)
		# pinça deitada, atrás do disco na frente e na frente do disco atrás (como sai de fábrica): em cima ela tampava a bolsa
		(f.find_child("PINCA", true, false) as Node3D).rotation.x = deg_to_rad(-118.0 if (i < 2) == (i % 2 == 1) else 45.0)
		for n in ["BASE", "TOPO"]:
			c[n] = (c["amort"] as Node).find_child(n, true, false)
		c["meio"] = (c["amort"] as Node).find_child(str(_tipo["meio"]), true, false)
		c["haste"] = _cilindro(c["amort"], 0.0115, _cor(Color(0.78, 0.79, 0.81), 1.0, 0.16))
		_cilindro(c["torre"], 0.05, _cor(Color(0.03, 0.03, 0.032), 0.3, 0.6))
		for n in ["cubo", "amort", "torre", "braco"]:
			add_child(c[n])
		_cantos.append(c)
	for g in find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(g as GeometryInstance3D).visibility_range_end = 22.0


static var _cil := {}
func _cilindro(pai: Node3D, raio: float, mt: Material) -> MeshInstance3D:
	if not _cil.has(raio):
		var m := CylinderMesh.new()
		m.top_radius = raio
		m.bottom_radius = raio
		m.height = 1.0
		m.radial_segments = 20
		m.rings = 1
		_cil[raio] = m
	var mi := MeshInstance3D.new()
	mi.mesh = _cil[raio]
	mi.material_override = mt
	pai.add_child(mi)
	return mi


static func _cor(c: Color, metal: float, asp: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = asp
	return m


func _process(_dt: float) -> void:
	por()


## encaixa tudo entre a roda (que fica no chão) e a lataria (que sobe e desce)
func por() -> void:
	if cv == null or rodas.size() < 4 or not is_inside_tree():
		return
	var inv := global_transform.affine_inverse()
	var corpo := inv * cv.corpo.global_transform
	for i in 4:
		var w = rodas[i]
		var k: Dictionary = _cantos[i]
		var ok: bool = is_instance_valid(w) and (w as Node3D).is_inside_tree() and (w as Node3D).get_child_count() > 0
		for n in ["cubo", "amort", "torre", "braco"]:
			(k[n] as Node3D).visible = ok
		if not ok:
			continue
		var e := 0 if i < 2 else 1
		var s := -1.0 if i % 2 == 0 else 1.0
		var cam := (w as Node3D).get_child(0) as Node3D          # cambagem (a roda pode estar saindo pro lado: o cubo fica)
		var t := (inv * (w as Node3D).global_transform).orthonormalized() * Transform3D(cam.basis.orthonormalized(), Vector3(0, cam.position.y, 0))
		var P := t.origin
		var fora := t.basis.x * s
		var D := P - fora * float(_dx[i])
		# cubo: disco e pinça, com o +x do modelo pra fora
		var b := t.basis if s > 0.0 else t.basis * Basis(Vector3.UP, PI)
		(k["cubo"] as Node3D).transform = Transform3D(b.scaled_local(Vector3.ONE * float(_disco[i])), D)
		var gira := cam.get_child(0) as Node3D
		if k["disco"] and gira:
			(k["disco"] as Node3D).rotation.x = gira.rotation.x * s
		# amortecedor: do cubo até a torre, na frente da parede da caixa de roda
		var L := cv.largura(e == 0)
		var x := maxf(absf(P.x) - L * 0.5 - 0.03 - float(_tipo["raio"]), float(_parede[e]) + 0.03)
		x = minf(x, absf(D.x) - 0.05)
		var z := float(cv.d["axF"] if e == 0 else cv.d["axR"])
		var B := Vector3(s * x, P.y, P.z)
		var T := corpo * Vector3(s * (x - 0.015), float(_topo[e]), z)
		var vai := T - B
		var dir := vai.normalized() if vai.y > 0.05 else Vector3.UP
		var y0 := float(_tipo["y0"])
		var h := vai.dot(dir) - y0 - 0.03
		var desce := maxf(0.0, float(_tipo["hmin"]) - h)          # no chão: a bolsa acaba e o conjunto inteiro desce
		h = maxf(h, float(_tipo["hmin"]))
		var hb := minf(h, float(_tipo["hmax"]))                  # bem alto: a bolsa estica até o limite e aparece a haste
		var eixo_z := Vector3.RIGHT.cross(dir).normalized() * s
		(k["amort"] as Node3D).transform = Transform3D(Basis(dir.cross(eixo_z), dir, eixo_z), B - dir * desce)
		var ky := hb / float(_tipo["h"])
		var kx := clampf(1.0 + (1.0 - ky) * 0.24, 0.93, 1.16) if _tipo["arq"] == "ar" else 1.0
		(k["meio"] as Node3D).transform = Transform3D(Basis.from_scale(Vector3(kx, ky, kx)), Vector3(0, y0 - y0 * ky, 0))
		(k["TOPO"] as Node3D).position.y = h - float(_tipo["h"])
		var hs := k["haste"] as Node3D
		hs.scale = Vector3(1, h + 0.02, 1)
		hs.position.y = y0 + h * 0.5
		var tr := k["torre"] as Node3D
		tr.transform = Transform3D((k["amort"] as Node3D).basis.scaled_local(Vector3(1, 0.05, 1)), B + dir * (y0 + h - desce + 0.06))
		# bandeja: do pivô embaixo do cubo até a lataria
		var pivo := D - fora * 0.055 - t.basis.y * minf(0.095, float(_disco[i]) * 0.72)
		var ancora := corpo * Vector3(s * maxf(0.12, x - 0.24), float(cv.d["wy"]) - 0.07, z)
		var ex := (ancora - pivo).normalized()
		var ez := ex.cross(Vector3.UP).normalized()
		(k["braco"] as Node3D).transform = Transform3D(Basis(ex, ez.cross(ex), ez), pivo)
