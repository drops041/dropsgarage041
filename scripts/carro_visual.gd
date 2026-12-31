class_name CarroVisual
extends Node3D
## Monta o carro por fora: lataria com a pintura, rodas (aro + pneu), neon e o som da caçamba/porta-malas.
## Usado na garagem (com rodas paradas) e na rua (as rodas vão dentro das rodas de física).

var d: Dictionary
var c: Dictionary
var corpo := Node3D.new()        # tudo que desce quando rebaixa
var modelo: Node3D
var rodas: Array[Node3D] = []    # rodas da garagem
var com_rodas := true
const PAINEL := preload("res://scripts/painel_carro.gd")
var painel: Node3D = null                # (30/12) mostrador com ponteiro, rádio e saídas de ar (só nos carros que vieram com o painel vazio)
var suspensao: SuspensaoCarro = null   # (30/12) disco, bolsa de ar e bandeja atrás de cada roda (só no carro do jogador)
var enfeite := false             # (29/12) carro que só enfeita (loja, rua, encontro): o motor só é montado se abrir o capô
var mat_pintura := ShaderMaterial.new()
var neon_luz: OmniLight3D
var neon_chao: MeshInstance3D
var som_no: Node3D
var piso := 0.0                  # altura do assoalho em relação ao 'corpo' (pra saber quando raspa)
var comprimento := 4.2
var frente_z := 2.0
var tras_z := -2.0
var base_y := 0.0
var partes := {}                 # "portas"/"frente"/"tras" -> {nome, lista:[[pivo, giro_aberto]], t, quer}
var pecas := {}                  # (fase 2) peça soltável: "PFL" -> pivô (porta, capô, porta-malas)
var _caixa_peca := {}            # "PFL" -> AABB da peça no espaço do pivô (pra achar o meio dela)

static var _pneus := {}          # malha do pneu guardada por medida
static var detalhe_total := false  # garagem: carro com todos os detalhes; na rua o carro muito pesado usa a versão simplificada
static var lod_extra := 1.0     # (v33) gráfico ALTO: carros pesados perdem menos detalhe
var triangulos := 0


## carro com muito triângulo (alguns modelos novos passam de 800 mil): na rua usa os níveis simplificados
## que o Godot gera na importação (LOD) — de perto quase não muda, e pesa bem menos
func _ajustar_detalhe() -> void:
	triangulos = 0
	var lista := modelo.find_children("*", "MeshInstance3D", true, false)
	for n in lista:
		var m := (n as MeshInstance3D).mesh as ArrayMesh   # (primitivas do motor genérico não contam)
		if m:
			for s in m.get_surface_count():
				triangulos += m.surface_get_array_index_len(s) / 3
	var vies := 1.0 if detalhe_total else clampf(200000.0 * lod_extra / maxf(triangulos, 1.0), 0.12, 1.0)
	for n in lista:
		(n as GeometryInstance3D).lod_bias = vies


func montar(dados: Dictionary, cfg: Dictionary, rodas_paradas := true) -> void:
	_m1(dados, cfg, rodas_paradas)
	_materiais(modelo)
	_m3(cfg)
	_m4(cfg)


## (30f) ENGASGO: carro parado na rua e na loja monta em 4 quadros, escondido, em vez de tudo num quadro só (45 a 96 ms no PC do
## dono). Devolve false se ele foi tirado no meio do caminho
static var de_uma_vez := false        # atrás da tela de carregamento (Aquecer) não precisa dividir
static func montar_devagar(cv: CarroVisual, dados: Dictionary, cfg: Dictionary, nome := "carro") -> bool:
	var arv := cv.get_tree()
	cv.visible = false
	for k in 4:
		if k > 0 and not de_uma_vez:
			await arv.process_frame
			if not is_instance_valid(cv) or cv.is_queued_for_deletion() or not cv.is_inside_tree():
				return false
		var t0 := Medidor.ja()
		match k:
			0: cv._m1(dados, cfg, true)
			1: cv._materiais(cv.modelo)
			2: cv._m3(cfg)
			3: cv._m4(cfg)
		Medidor.fim("%s %s parte %d" % [nome, dados["id"], k + 1], t0)
	cv.visible = true
	return true


func _m1(dados: Dictionary, cfg: Dictionary, rodas_paradas: bool) -> void:
	d = dados
	c = cfg   # (19/12) as peças tiradas (sem_pecas) e as cores por peça já valem na montagem (c ficava vazio até o atualizar)
	com_rodas = rodas_paradas
	add_child(corpo)
	mat_pintura.shader = load("res://scripts/pintura.gdshader")
	modelo = load(Dados.modelo("res://modelos/carros/%s.glb" % d["id"])).instantiate()
	corpo.add_child(modelo)


func _m3(cfg: Dictionary) -> void:
	_medir()
	_montar_partes()
	_ajustar_detalhe()
	_sombra_simples()
	_por_vaos()
	if not enfeite:
		painel = PAINEL.por(self, str(d["id"]))
	_registrar_repouso()
	_carregar_camada(cfg)
	_carregar_lixa()
	neon_luz = OmniLight3D.new()
	neon_luz.omni_range = 3.2
	neon_luz.omni_attenuation = 1.4
	neon_luz.position = Vector3(0, 0.12, (float(d["axF"]) + float(d["axR"])) / 2.0)
	add_child(neon_luz)
	neon_chao = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(float(d["W"]) + 1.6, float(d["axF"]) - float(d["axR"]) + 2.6)
	q.orientation = PlaneMesh.FACE_Y
	neon_chao.mesh = q
	neon_chao.position = Vector3(0, 0.015, neon_luz.position.z)
	neon_chao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(neon_chao)
	# sombra de contato embaixo do carro (o modo do celular não tem oclusão de ambiente): assenta o carro no chão
	var sombra := MeshInstance3D.new()
	sombra.name = "sombra_contato"
	var sq := QuadMesh.new()
	sq.size = Vector2(float(d["W"]) + 0.35, comprimento + 0.45)
	sq.orientation = PlaneMesh.FACE_Y
	sombra.mesh = sq
	sombra.position = Vector3(0, 0.008, (frente_z + tras_z) / 2.0)
	sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(0, 0, 0, 0.82)
	sm.albedo_texture = _sombra_tex()
	sm.render_priority = -1
	sombra.material_override = sm
	sombra.set_meta("sombra", true)
	add_child(sombra)


func _m4(cfg: Dictionary) -> void:
	atualizar(cfg)
	luz_do_farol(0.0)
	if not enfeite:
		luzes = LuzesCarro.montar(self)
		if com_rodas:                             # na rua as rodas são do jogo (main.gd): ele monta depois de pôr as rodas
			suspensao = SuspensaoCarro.montar(self, rodas)


## (24/12) SOMBRA SIMPLES: a sombra do carro sai de uma malha só por parte (ferramentas/sombra_carros.py), em vez de cada
## pedacinho dele ser redesenhado em cada lâmpada. O que aparece na tela não muda; porta aberta leva a sombra dela junto
static var _mat_sombra: ShaderMaterial
func _sombra_simples() -> void:
	var arq := "res://modelos/carros/sombra/%s.res" % d["id"]
	if not Dados.grafico_alto() or OS.has_environment("DROPS_SEM_ALIVIO") or not ResourceLoader.exists(arq):
		return
	var sc := load(arq) as SombraCarro
	if sc == null:
		return
	for n in modelo.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is ArrayMesh and range(mi.mesh.get_surface_count()).all(func(s): return faz_sombra(mi.get_active_material(s))):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # vidro fica como estava
	if _mat_sombra == null:
		# mexer no VERTEX (sem mudar nada) é de propósito: sem isso o Godot troca pelo material padrão de sombra, que só
		# desenha um lado da chapa, e a sombra sai furada
		_mat_sombra = ShaderMaterial.new()
		_mat_sombra.shader = Shader.new()
		_mat_sombra.shader.code = "shader_type spatial;\nrender_mode cull_disabled, unshaded;\nvoid vertex() {\n\tVERTEX *= 1.0;\n}\n"
	for k: String in sc.malhas:
		var pai: Node3D = modelo if k == "corpo" else pecas.get(k)
		if pai == null:
			continue
		# MultiMesh de um só: assim quem percorre as malhas do carro (tinta, amassado, espuma, kit) não encontra a sombra
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = sc.malhas[k]
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D.IDENTITY)
		var s := MultiMeshInstance3D.new()
		s.name = "SoSombra"
		s.multimesh = mm
		s.material_override = _mat_sombra
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		s.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		s.set_meta("so_sombra", true)
		pai.add_child(s)


## esse material segura a luz? (vidro e lente não)
static func faz_sombra(mt: Material) -> bool:
	if mt is BaseMaterial3D:
		return (mt as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
	if mt is ShaderMaterial and (mt as ShaderMaterial).shader:
		return not (mt as ShaderMaterial).shader.code.contains("ALPHA")
	return true


## carro que não faz sombra nenhuma (loja, barracão)
static func tirar_sombra(no: Node) -> void:
	for g in no.find_children("*", "GeometryInstance3D", true, false):
		if g.has_meta("so_sombra"):
			(g as GeometryInstance3D).visible = false
		else:
			(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## não desenha o carro quando ele está longe da câmera (deixa o jogo bem mais leve)
func alcance(metros: float) -> void:
	for n in find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).visibility_range_end = metros
		(n as GeometryInstance3D).visibility_range_end_margin = 10.0


func _medir() -> void:
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for n in modelo.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if m.mesh == null:
			continue
		var t: Transform3D = corpo.global_transform.affine_inverse() * m.global_transform if is_inside_tree() else m.transform
		var b: AABB = t * m.get_aabb()
		lo = lo.min(b.position)
		hi = hi.max(b.end)
	if lo.x == INF:
		return
	frente_z = hi.z
	tras_z = lo.z
	comprimento = hi.z - lo.z
	# assoalho: um pouco acima do ponto mais baixo (para-choque/saia)
	piso = float(d.get("fundo", lo.y + 0.02))      # "fundo" na ficha: modelo com pecinha perdida no chão enganava a conta


# ---------------------------------------------------------------- portas, capô e porta-malas
func _montar_partes() -> void:
	var pp = d.get("partes")
	if pp == null:
		return
	var filhos := modelo.find_children("*", "Node3D", true, false)
	for k in pp:
		var lista := []
		for item in pp[k]["p"]:
			var pv := Vector3(item[1][0], item[1][1], item[1][2])
			var q := Quaternion(item[2][0], item[2][1], item[2][2], item[2][3]).normalized()
			var pivo := Node3D.new()
			pivo.position = pv
			modelo.add_child(pivo)
			for f in filhos:
				if str(f.name).begins_with(str(item[0]) + "__") and not str(f.get_parent().name).begins_with(str(item[0]) + "__"):
					f.reparent(pivo, true)
			lista.append([pivo, q])
			pecas[str(item[0])] = pivo
		partes[k] = {"nome": pp[k]["nome"], "lista": lista, "t": 0.0, "quer": 0.0}
	# (19/12) cofre vazio (sem motor no modelo): põe um motor genérico embaixo do capô
	_falta_motor = pecas.has(MotorGenerico.ID_CAPO)
	if not enfeite or MotorGenerico.ID_CAPO in c.get("sem_pecas", []):
		_por_motor()
	# (fase 2) peças que o jogador tirou na oficina ficam fora (o carro anda sem elas)
	for id in c.get("sem_pecas", []):
		if pecas.has(str(id)):
			(pecas[str(id)] as Node3D).visible = false
	_aplicar_cores_pecas()


# ---------------------------------------------------------------- (fase 2) tirar e colocar peças
const NOMES_PECA := {"PFL": "PORTA ESQ. DA FRENTE", "PFR": "PORTA DIR. DA FRENTE", "PRL": "PORTA ESQ. DE TRÁS",
	"PRR": "PORTA DIR. DE TRÁS", "PCA": "CAPÔ", "PTR": "PORTA-MALAS"}

func nome_peca(id: String) -> String:
	if id == "PTR" and bool(d.get("picape", false)):
		return "TAMPA DA CAÇAMBA"
	return NOMES_PECA.get(id, id)


func tem_peca(id: String) -> bool:
	return pecas.has(id) and (pecas[id] as Node3D).visible


## (fase 2) pintura por peça: c["cores_pecas"] = {"PFL": "#d12a2a", ...}. A peça usa a mesma tinta do carro
## (acabamento, verniz, reflexo) só com outra cor. Sem cor própria, volta pra tinta do carro.
var _mats_peca := {}

## desgaste de uma parte ("carro" ou id da peça): {"f": ferrugem, "s": sujeira, "a": amassado}, 0..1
func desgaste(id: String) -> Dictionary:
	var dg: Dictionary = c.get("desgaste", {})
	var base: Dictionary = dg.get("carro", {})
	var r := {"f": float(base.get("f", 0.0)), "s": float(base.get("s", 0.0)), "a": float(base.get("a", 0.0)),
		"v": float(base.get("v", 0.0))}
	if id != "carro" and dg.has(id):
		var p: Dictionary = dg[id]
		for k in r:
			if p.has(k):
				r[k] = float(p[k])
	return r


func _usar_desgaste(mat: ShaderMaterial, dg: Dictionary, semente: Vector3) -> void:
	mat.set_shader_parameter("ferrugem", dg["f"])
	mat.set_shader_parameter("sujeira", dg["s"])
	mat.set_shader_parameter("amassado", dg["a"])
	mat.set_shader_parameter("velha", float(dg.get("v", 0.0)))
	mat.set_shader_parameter("semente", semente)


# ---------------------------------------------------------------- (18/12) tinta da pistola (simulador de pintura)
var camada: CamadaTinta
var _repouso := {}       # MeshInstance3D -> Transform3D da malha no espaço do corpo, com as peças fechadas


## malhas que têm pelo menos uma superfície com a pintura do carro
func malhas_pintadas() -> Array[MeshInstance3D]:
	var r: Array[MeshInstance3D] = []
	if modelo == null:
		return r
	for n in modelo.find_children("*", "MeshInstance3D", true, false):
		var mm := n as MeshInstance3D
		for i in mm.get_surface_override_material_count():
			var o := mm.get_surface_override_material(i)
			if o is ShaderMaterial and (o as ShaderMaterial).shader == mat_pintura.shader:
				r.append(mm)
				break
	return r


## transformação de um nó até o 'corpo' (sem precisar estar na árvore)
func _ate_corpo(n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var a: Node = n
	while a and a != corpo:
		if a is Node3D:
			t = (a as Node3D).transform * t
		a = a.get_parent()
	return t


func _registrar_repouso() -> void:
	_repouso.clear()
	for mm in malhas_pintadas():
		var t := _ate_corpo(mm)
		_repouso[mm] = t
		mm.set_instance_shader_parameter("rep0", Vector4(t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x))
		mm.set_instance_shader_parameter("rep1", Vector4(t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y))
		mm.set_instance_shader_parameter("rep2", Vector4(t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z))


func repouso(mm: MeshInstance3D) -> Transform3D:
	return _repouso.get(mm, _ate_corpo(mm))


## ponto do mundo em cima da malha 'mm' -> espaço do corpo com as peças fechadas (onde a tinta fica guardada)
func ponto_no_carro(mm: MeshInstance3D, p_mundo: Vector3) -> Vector3:
	return repouso(mm) * (mm.global_transform.affine_inverse() * p_mundo)


## caixa de toda a lataria pintável, no espaço do corpo
func caixa_lataria() -> AABB:
	var cx := AABB()
	var primeiro := true
	for mm in _repouso:
		var b: AABB = (_repouso[mm] as Transform3D) * (mm as MeshInstance3D).get_aabb()
		cx = b if primeiro else cx.merge(b)
		primeiro = false
	return cx


## (23/12) altura da chapa do teto na posição z (espaço do corpo). A caixa da lataria não serve: ela pega a antena e o
## bagageiro, e a câmera do interior saía por cima do teto
var _teto := {}
func teto_em(z: float) -> float:
	if d.has("teto"):          # teto de vinil (não é lataria pintada): a altura vem medida no carros.json
		return float(d["teto"])
	var ch := snappedf(z, 0.05)
	if _teto.has(ch):
		return _teto[ch]
	var cx := caixa_lataria()
	var ys: Array = []
	for meia: float in [0.35, 0.6, 0.9]:
		for mm in _repouso:
			var t: Transform3D = _repouso[mm]
			var malha: Mesh = (mm as MeshInstance3D).mesh
			for sf in malha.get_surface_count():
				var arr := malha.surface_get_arrays(sf)
				var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var ns = arr[Mesh.ARRAY_NORMAL]
				if ns == null:
					continue
				var tb := t.basis.inverse().transposed()
				for i in vs.size():
					var p := t * vs[i]
					if absf(p.x) < meia * 1.1 and absf(p.z - z) < meia and p.y > cx.position.y + cx.size.y * 0.62 and (tb * (ns as PackedVector3Array)[i]).normalized().y > 0.75:
						ys.append(p.y)
		if ys.size() >= 6:
			break
	ys.sort()
	_teto[ch] = float(ys[int(ys.size() / 2)]) if not ys.is_empty() else cx.end.y - 0.1
	return _teto[ch]


## onde fica a câmera do INTERIOR (espaço do corpo): no meio dos bancos da frente, um pouco atrás deles, embaixo do teto
func olhos_interior() -> Vector3:
	var aF := float(d["axF"])
	var s := signf(aF - float(d["axR"]))
	var z := aF - s * (1.72 if bool(d.get("picape", false)) else 1.85)
	return Vector3(0.0, teto_em(z) - 0.31, z)


## a camada de tinta do carro (cria vazia se ainda não tem)
func camada_tinta() -> CamadaTinta:
	if camada == null:
		camada = CamadaTinta.nova(caixa_lataria())
		camada.cor_base = str(c.get("cor", ""))
		camada.pecas_base = (c.get("cores_pecas", {}) as Dictionary).duplicate()
		_usar_camada()
	return camada


func _usar_camada() -> void:
	var mats: Array = [mat_pintura]
	mats.append_array(_mats_peca.values())
	for mt in mats:
		var sm := mt as ShaderMaterial
		sm.set_shader_parameter("tem_camada", camada != null)
		if camada:
			sm.set_shader_parameter("camada", camada.tex)
			sm.set_shader_parameter("camada_min", camada.origem)
			sm.set_shader_parameter("camada_tam", camada.tam)


func _carregar_camada(cfg: Dictionary) -> void:
	var cm := CamadaTinta.carregar(str(d["id"]))
	# só vale se o carro ainda está com a mesma cor de quando foi pintado (outro carro igual na loja não pega)
	if cm and cm.cor_base == str(cfg.get("cor", "")) and cm.pecas_base == (cfg.get("cores_pecas", {}) as Dictionary):
		camada = cm
		_usar_camada()


func descartar_camada() -> void:
	camada = null
	CamadaTinta.apagar(str(d["id"]))
	_usar_camada()


func _aplicar_cores_pecas() -> void:
	_usar_desgaste(mat_pintura, desgaste("carro"), Vector3.ZERO)
	_usar_reforma()
	if pecas.is_empty():
		return
	var cp: Dictionary = c.get("cores_pecas", {})
	var dg_carro := desgaste("carro")
	var k := 0
	for id in pecas:
		k += 1
		var mat: Material = mat_pintura
		var dg := desgaste(id)
		if cp.has(id) or dg != dg_carro:
			var m2: ShaderMaterial = mat_pintura.duplicate()
			var acab: String = c.get("acabamento", "metal")
			var cor_p := str(cp.get(id, c["cor"]))
			m2.set_shader_parameter("cor", Color(cor_p) if acab != "cromado" else Color(cor_p).lerp(Color.WHITE, 0.6))
			_usar_desgaste(m2, dg, Vector3(k * 7.3, k * 3.1, k * 5.7))
			_mats_peca[id] = m2
			mat = m2
		else:
			_mats_peca.erase(id)
		for mi in (pecas[id] as Node3D).find_children("*", "MeshInstance3D", true, false):
			var mm := mi as MeshInstance3D
			for i in mm.get_surface_override_material_count():
				var o := mm.get_surface_override_material(i)
				if o == mat_pintura or (o is ShaderMaterial and (o as ShaderMaterial).shader == mat_pintura.shader):
					mm.set_surface_override_material(i, mat)
	_usar_reforma()


# ---------------------------------------------------------------- (19/12) REFORMA: amassados, tinta velha e lixa
## Todo carro chega pra reformar: uns amassados aqui e ali (não a lataria toda), tinta velha queimada de sol,
## ferrugem e sujeira. Os amassados são pontos no espaço do corpo (cfg "amassados": [[x, y, z, raio, fundura]]):
## o shader afunda a lataria em volta (qualquer carro, sem modelo amassado de fora) e o martelinho tira um por um.
const MAX_DENTES := 12
var lixa: CamadaTinta            # quanto já foi lixado (R da grade, igual à tinta)
var polir: CamadaTinta           # (23/12) quanto já foi polido (A da grade)
var vendo_dentes := false        # contorno amarelo dos amassados (martelinho na mão)


func _usar_reforma() -> void:
	var lista: Array = c.get("amassados", [])
	var pos := PackedVector4Array()
	var fundo := PackedFloat32Array()
	for i in MAX_DENTES:
		if i < lista.size():
			var a: Array = lista[i]
			pos.append(Vector4(float(a[0]), float(a[1]), float(a[2]), float(a[3])))
			fundo.append(float(a[4]))
		else:
			pos.append(Vector4(0, 0, 0, 1))
			fundo.append(0.0)
	var mats: Array = [mat_pintura]
	mats.append_array(_mats_peca.values())
	for mt in mats:
		var sm := mt as ShaderMaterial
		sm.set_shader_parameter("n_dentes", mini(lista.size(), MAX_DENTES))
		sm.set_shader_parameter("dentes", pos)
		sm.set_shader_parameter("dentes_fundo", fundo)
		sm.set_shader_parameter("mostrar_dentes", vendo_dentes)
		sm.set_shader_parameter("tem_lixa", lixa != null)
		if lixa:
			sm.set_shader_parameter("lixa", lixa.tex)
			sm.set_shader_parameter("lixa_min", lixa.origem)
			sm.set_shader_parameter("lixa_tam", lixa.tam)
		# (23/12) polimento
		sm.set_shader_parameter("fosca", float(c.get("fosca", 0.0)))
		sm.set_shader_parameter("pele_tinta", Dados.pele_do_pintor())
		sm.set_shader_parameter("polido", bool(c.get("polido", false)))
		sm.set_shader_parameter("tem_polir", polir != null)
		if polir:
			sm.set_shader_parameter("polir", polir.tex)
			sm.set_shader_parameter("polir_min", polir.origem)
			sm.set_shader_parameter("polir_tam", polir.tam)


func mostrar_dentes(sim: bool) -> void:
	vendo_dentes = sim
	_usar_reforma()


## a grade da lixa (cria vazia se ainda não tem)
func camada_lixa() -> CamadaTinta:
	if lixa == null:
		lixa = CamadaTinta.nova(caixa_lataria())
		_usar_reforma()
	return lixa


# ---------------------------------------------------------------- (23/12) lavagem com a WAP
var lavada: CamadaTinta              # grade: onde a água já tirou a sujeira (só enquanto lava)
var espuma: Espuma

func camada_lavada() -> CamadaTinta:
	if lavada == null:
		lavada = CamadaTinta.nova(caixa_lataria())
		_usar_lavada()
	return lavada


func _usar_lavada() -> void:
	var mats: Array = [mat_pintura]
	mats.append_array(_mats_peca.values())
	for mt in mats:
		var sm := mt as ShaderMaterial
		sm.set_shader_parameter("tem_lavada", lavada != null)
		if lavada:
			sm.set_shader_parameter("lavada", lavada.tex)
			sm.set_shader_parameter("lavada_min", lavada.origem)
			sm.set_shader_parameter("lavada_tam", lavada.tam)


func descartar_lavada() -> void:
	lavada = null
	_usar_lavada()


## a espuma no carro (cria na primeira vez; precisa da colisão da PinturaMao montada)
func espuma_no_carro(mascara: int) -> Espuma:
	if espuma == null or not is_instance_valid(espuma):
		espuma = Espuma.new()
		espuma.name = "Espuma"
		corpo.add_child(espuma)
		espuma.preparar(self, mascara)
	return espuma


func tirar_espuma(tempo := 1.2) -> void:
	if espuma != null and is_instance_valid(espuma):
		espuma.sumir(tempo)
	espuma = null


func _carregar_lixa() -> void:
	lixa = CamadaTinta.carregar(str(d["id"]) + "_lixa")
	polir = CamadaTinta.carregar(str(d["id"]) + "_polir") if not bool(c.get("polido", false)) else null
	_usar_reforma()


func salvar_lixa() -> void:
	if lixa:
		if lixa.vazia():
			descartar_lixa()
		else:
			lixa.salvar(str(d["id"]) + "_lixa")


func descartar_lixa() -> void:
	lixa = null
	CamadaTinta.apagar(str(d["id"]) + "_lixa")
	_usar_reforma()


# ---------------------------------------------------------------- (23/12) polimento
## tem tinta nova esperando a politriz? (carro todo pintado agora, ou tinta da pistola guardada na grade)
func precisa_polir() -> bool:
	return not bool(c.get("polido", false)) and (float(c.get("fosca", 0.0)) > 0.01 or (camada != null and Dados.pele_do_pintor() > 0.01))


func camada_polir() -> CamadaTinta:
	if polir == null:
		polir = CamadaTinta.nova(caixa_lataria())
		_usar_reforma()
	return polir


func salvar_polir() -> void:
	if polir and not polir.vazia():
		polir.salvar(str(d["id"]) + "_polir")


func descartar_polir() -> void:
	polir = null
	CamadaTinta.apagar(str(d["id"]) + "_polir")
	_usar_reforma()


## carro novo na sua mão: ainda não passou pela regra da reforma? Chega acabado (salva no carro).
## Só pro carro do jogador (carro da rua, do encontro e da loja continua bonito).
func garantir_sucata() -> void:
	if Dados.modo == "livre" and not Dados.reforma and not (Dados.configs.get(str(d["id"]), {}) as Dictionary).has("amassados") \
			and not ((c.get("amassados", []) as Array).is_empty() and (c.get("desgaste", {}) as Dictionary).is_empty()):
		restaurar()                                   # (29/12) carro que já vem batido de fábrica (Saveiro G3), com CARRO NOVO escolhido
		Dados.mudar("amassados", [])
		Dados.mudar("desgaste", {})
		return
	if not (c.get("amassados", []) as Array).is_empty() and not c.has("dentes_ok"):
		# (23/12) carro salvo antes do conserto: tira os amassados que nasceram em lataria escondida
		var bons := (c["amassados"] as Array).filter(func(a): return dente_a_vista(Vector3(float(a[0]), float(a[1]), float(a[2])), float(a[3])))
		c["amassados"] = bons
		c["dentes_ok"] = true
		Dados.mudar("amassados", bons)
		Dados.mudar("dentes_ok", true)
		_usar_reforma()
		return
	if c.has("amassados") or (Dados.modo == "livre" and not Dados.reforma) or Dados.indice_de(str(d["id"])) < 0:
		return
	var s := gerar_sucata()
	if bool(c.get("so_tinta", false)):            # (23/12) serviço só de pintura: tinta velha, sem amassado
		s["amassados"] = []
	c["amassados"] = s["amassados"]
	c["desgaste"] = s["desgaste"]
	c["dentes_ok"] = true
	Dados.mudar("dentes_ok", true)
	Dados.mudar("amassados", s["amassados"])
	Dados.mudar("desgaste", s["desgaste"])
	_aplicar_cores_pecas()


## (23/12) o amassado tem que dar pra ver e bater: olhando de fora (do lado, da ponta ou de cima), a primeira coisa
## que aparece ali é a lataria pintada, e em volta dele também. Antes alguns nasciam na chapa de dentro da porta, atrás
## do para-choque ou debaixo de um friso: contavam no "Amassados: 1", mas não tinha como achar.
var _tri := {}                   # Mesh -> [TriangleMesh, faces até cada superfície]
var _tampam: Array = []          # [malha, espaço do corpo, caixa] de tudo que pode ficar na frente

func dente_a_vista(p: Vector3, raio := 0.12) -> bool:
	if _tampam.is_empty():
		for n in corpo.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if mi.mesh and mi.visible:
				var t := repouso(mi)
				_tampam.append([mi, t, t * mi.get_aabb()])
		var de_fora := corpo.transform.affine_inverse()   # capota da caçamba, som, kit... (fora do "corpo")
		for f in get_children():
			if f == corpo or f == neon_chao or f in rodas or not (f is Node3D) or not (f as Node3D).visible or f.has_meta("sombra"):
				continue
			var lista: Array = f.find_children("*", "MeshInstance3D", true, false)
			if f is MeshInstance3D:
				lista.append(f)
			for n in lista:
				var mi := n as MeshInstance3D
				if mi.mesh and mi.visible:
					var t := Transform3D.IDENTITY
					var a: Node = mi
					while a != self:
						if a is Node3D:
							t = (a as Node3D).transform * t
						a = a.get_parent()
					_tampam.append([mi, de_fora * t, de_fora * t * mi.get_aabb()])
	if atras_da_roda(p):
		return false
	var cx := caixa_lataria()
	var q := (p - cx.get_center()) / (cx.size * 0.5)
	var fora := Vector3(signf(q.x), 0, 0)
	if absf(q.z) > 0.84 and absf(q.x) < 0.8:
		fora = Vector3(0, 0, signf(q.z))
	elif absf(q.x) < 0.75:
		fora = Vector3.UP
	var u := Vector3(0, 0, 1) if absf(fora.z) < 0.5 else Vector3(1, 0, 0)
	var v := fora.cross(u)
	if not _lata_na_frente(p, fora, 0.012):
		return false
	var boas := 0
	for o in [u, -u, v, -v]:
		if _lata_na_frente(p + (o as Vector3) * raio * 0.55, fora, 0.07):
			boas += 1
	return boas >= 3


## lataria escondida atrás da roda (parede de dentro da caixa de roda)
func atras_da_roda(p: Vector3) -> bool:
	var cx := caixa_lataria()
	if absf(p.x - cx.get_center().x) > cx.size.x * 0.5 - 0.09:
		return false
	for z in [float(d["axF"]), float(d["axR"])]:
		if Vector2(p.y - float(d["wy"]), p.z - z).length() < float(d["ra"]) + 0.12:
			return true
	return false


## (23/12) esse ponto da lataria dá pra ver (e pintar) de fora? dir = de onde se olha. Vidro, plástico e roda tampam
func aparece(p: Vector3, dir: Vector3) -> bool:
	if _tampam.is_empty():
		dente_a_vista(p)                      # monta a lista do que pode tampar
	return not atras_da_roda(p) and _lata_na_frente(p, dir, 0.02, caixa_lataria().size.length())   # de fora do carro todo (não de dentro da cabine)


func soltar_malhas() -> void:
	_tri.clear()
	_tampam.clear()


## de 1 m pra fora até o ponto: a primeira superfície é a pintura do carro, na fundura do ponto (com a folga)?
func _lata_na_frente(p: Vector3, fora: Vector3, folga: float, longe := 1.0) -> bool:
	var de := p + fora * longe
	var perto := INF
	var pintada := false
	for x in _tampam:
		if not (x[2] as AABB).grow(0.005).intersects_segment(de, p - fora * folga):
			continue
		var mi := x[0] as MeshInstance3D
		if not _tri.has(mi.mesh):
			var ate := []
			var soma := 0
			for s in mi.mesh.get_surface_count():
				var ar := mi.mesh.surface_get_arrays(s)
				var ix = ar[Mesh.ARRAY_INDEX]
				soma += (ix.size() if ix != null and ix.size() > 0 else (ar[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
				ate.append(soma)
			_tri[mi.mesh] = [mi.mesh.generate_triangle_mesh(), ate]
		var tm := _tri[mi.mesh][0] as TriangleMesh
		if tm == null:
			continue
		var inv := (x[1] as Transform3D).affine_inverse()
		var hit := tm.intersect_ray(inv * de, (inv.basis * -fora).normalized())
		if hit.is_empty():
			continue
		var dist := de.distance_to((x[1] as Transform3D) * (hit["position"] as Vector3))
		if dist < perto:
			perto = dist
			var s := 0
			while s < (_tri[mi.mesh][1] as Array).size() - 1 and int(hit["face_index"]) >= int(_tri[mi.mesh][1][s]):
				s += 1
			var o := mi.get_surface_override_material(s) if s < mi.get_surface_override_material_count() else null
			pintada = o is ShaderMaterial and (o as ShaderMaterial).shader == mat_pintura.shader
	return pintada and absf(perto - longe) <= folga


## em que parte do carro ele está (pra achar os últimos)
func lugar_do_dente(a: Array) -> String:
	return lugar(Vector3(float(a[0]), float(a[1]), float(a[2])))


func lugar(p: Vector3) -> String:
	var cx := caixa_lataria()
	var q := (p - cx.get_center()) / (cx.size * 0.5)
	if q.y > 0.72:
		return "no teto"
	if absf(q.z) > 0.86 and absf(q.x) < 0.86:
		return "na frente do carro" if q.z > 0.0 else "na traseira"
	if absf(q.x) > 0.72:
		return ("lado esquerdo" if q.x > 0.0 else "lado direito") + (", na frente" if q.z > 0.3 else (", atrás" if q.z < -0.3 else ", no meio"))
	return "em cima do capô" if q.z > 0.0 else "em cima, atrás"


## sorteia (pelo id do carro, sempre igual) uns amassados em lugares que amassam de verdade: portas e
## para-lamas (lado), para-choques (frente/trás) e às vezes um no capô; e o desgaste da tinta
func gerar_sucata(conferir := true) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(d["id"]) + "sucata")
	var cx := caixa_lataria()
	var meio := cx.get_center()
	var lados: Array = []
	var pontas: Array = []
	var cima: Array = []
	for mm in _repouso:
		var mi := mm as MeshInstance3D
		if mi.mesh == null:
			continue
		var t: Transform3D = _repouso[mm]
		for s in mi.mesh.get_surface_count():
			var o := mi.get_surface_override_material(s)
			if not (o is ShaderMaterial and (o as ShaderMaterial).shader == mat_pintura.shader):
				continue
			var arr := mi.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			if ns.size() != vs.size():
				continue
			var passo := maxi(1, vs.size() / 1500)
			for i in range(0, vs.size(), passo):
				var p := t * vs[i]
				var n := (t.basis * ns[i]).normalized()
				var hy := (p.y - cx.position.y) / maxf(cx.size.y, 0.1)
				if absf(n.x) > 0.75 and absf(p.x - meio.x) > cx.size.x * 0.4 and hy > 0.18 and hy < 0.6:
					lados.append(p)
				elif absf(n.z) > 0.75 and absf(p.z - meio.z) > cx.size.z * 0.42 and hy > 0.12 and hy < 0.45:
					pontas.append(p)
				elif absf(n.y) > 0.85 and hy > 0.45 and p.z - meio.z > cx.size.z * 0.18:
					cima.append(p)
	var dentes: Array = []
	var escolher := func(lista: Array, quantos: int) -> void:
		var tent := 0
		while quantos > 0 and not lista.is_empty() and tent < 400:
			tent += 1
			var p: Vector3 = lista[rng.randi_range(0, lista.size() - 1)]
			var longe := true
			for dd in dentes:
				if p.distance_to(Vector3(dd[0], dd[1], dd[2])) < 0.45:
					longe = false
					break
			if not longe:
				continue
			var r := rng.randf_range(0.08, 0.17)
			if conferir and not dente_a_vista(p, r):
				continue
			dentes.append([p.x, p.y, p.z, r, rng.randf_range(0.013, 0.026) * (r / 0.12)])
			quantos -= 1
	escolher.call(lados, 5)
	escolher.call(pontas, 2)
	if rng.randf() < 0.6:
		escolher.call(cima, 1)
	_tri.clear()
	_tampam.clear()
	var dg := {"carro": {"f": rng.randf_range(0.3, 0.55), "s": rng.randf_range(0.45, 0.7), "a": 0.0,
		"v": rng.randf_range(0.6, 0.85)}}
	# uma ou duas peças piores (porta que pegou mais sol, capô descascado)
	var ids := pecas.keys()
	for k in mini(ids.size(), rng.randi_range(1, 2)):
		var id: String = ids[rng.randi_range(0, ids.size() - 1)]
		dg[id] = {"v": rng.randf_range(0.85, 1.0), "f": rng.randf_range(0.5, 0.75)}
	return {"amassados": dentes, "desgaste": dg}


## restaurado (modo livre: "deixar novo" sem fazer o serviço)
func restaurar() -> void:
	c["amassados"] = []
	c["desgaste"] = {}
	descartar_lixa()
	_aplicar_cores_pecas()


## todas as peças daquela parte ("portas", "frente", "tras") foram tiradas
func parte_fora(k: String) -> bool:
	if not partes.has(k):
		return true
	for item in partes[k]["lista"]:
		if (item[0] as Node3D).visible:
			return false
	return true


func mostrar_peca(id: String, sim: bool) -> void:
	if pecas.has(id):
		(pecas[id] as Node3D).visible = sim


## caixa da peça no espaço do pivô (calculada uma vez)
func caixa_peca(id: String) -> AABB:
	if _caixa_peca.has(id):
		return _caixa_peca[id]
	var pv: Node3D = pecas[id]
	var bb := AABB()
	var primeiro := true
	var inv := pv.global_transform.affine_inverse()
	for mi in pv.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (inv * (mi as MeshInstance3D).global_transform) * (mi as MeshInstance3D).get_aabb()
		bb = b if primeiro else bb.merge(b)
		primeiro = false
	_caixa_peca[id] = bb
	return bb


## meio da peça no mundo (serve até com a peça escondida)
func centro_peca(id: String) -> Vector3:
	var pv: Node3D = pecas[id]
	return pv.global_transform * caixa_peca(id).get_center()


## (29/12) procurar motor no cofre lê o carro inteiro de volta da placa e montar um leva 30 ms: a resposta de cada carro já vem
## pronta no carros.json ("cofre_vazio", feito por ferramentas/medir_cofre.gd) e carro de enfeite só monta se abrir
var _falta_motor := false
var _motor_no: Node3D = null         # motor da Drops no cofre (null = o carro veio com motor)
var _com_turbina := false            # (31/12) o que está montado agora no cofre


## (31/12) turbina no cofre: Estágio 3, ou carro que já sai de fábrica com turbo
func tem_turbina() -> bool:
	return MotorDados.tem_turbina(d, int(c.get("motor", 0)))


func _por_motor() -> void:
	if not _falta_motor:
		return
	_falta_motor = false
	var capo: Node3D = pecas[MotorGenerico.ID_CAPO]
	_com_turbina = tem_turbina()
	if bool(d["cofre_vazio"]) if d.has("cofre_vazio") else MotorGenerico.cofre_vazio(modelo, capo):
		_motor_no = MotorGenerico.montar(modelo, capo, _com_turbina, load("res://scripts/turbo_carro.gd").LUGAR.has(str(d["id"])))
	else:
		if OS.has_environment("DROPS_TEMPO"):
			print("cofre com motor: ", d.get("id", "?"))
	_por_turbina_avulsa()


func _por_turbina_avulsa() -> void:
	var velha := modelo.get_node_or_null("Turbina")
	if velha:
		modelo.remove_child(velha)
		velha.queue_free()
	var TC := load("res://scripts/turbo_carro.gd")
	if _com_turbina and TC.LUGAR.has(str(d["id"])):
		TC.avulsa(modelo, str(d["id"]), MotorGenerico._pontos(pecas[MotorGenerico.ID_CAPO], modelo))


## trocou só a preparação do motor (balcão, dinamômetro, computador): mexe no cofre e no ronco, sem montar as rodas de novo
func por_preparacao(cfg: Dictionary) -> void:
	c = cfg
	_conferir_turbina()


## trocou a preparação com o motor já montado: refaz só o cofre
func _conferir_turbina() -> void:
	if _falta_motor or not pecas.has(MotorGenerico.ID_CAPO) or _com_turbina == tem_turbina():
		return
	_com_turbina = tem_turbina()
	var capo: Node3D = pecas[MotorGenerico.ID_CAPO]
	var giro := capo.quaternion
	capo.quaternion = Quaternion.IDENTITY          # as medidas do cofre são com o capô fechado
	if _motor_no and is_instance_valid(_motor_no):
		modelo.remove_child(_motor_no)
		_motor_no.queue_free()
		_motor_no = MotorGenerico.montar(modelo, capo, _com_turbina, load("res://scripts/turbo_carro.gd").LUGAR.has(str(d["id"])))
	_por_turbina_avulsa()
	capo.quaternion = giro


## tudo que montar() vai ler do disco: quem monta com o jogo rodando pede antes, em segundo plano
static func arquivos(dd: Dictionary, cfg: Dictionary) -> Array:
	var r := [Dados.modelo("res://modelos/carros/%s.glb" % dd["id"])]
	var ids := [str(cfg.get("roda", "work"))]
	if cfg.get("rodas", []) is Array:
		ids.append_array(cfg.get("rodas", []))
	for i in ids:
		var a := Dados.modelo("res://modelos/rodas/%s.glb" % i)
		if str(i) != "" and not a in r:
			r.append(a)
	r.append("res://modelos/carros/sombra/%s.res" % dd["id"])
	if de_perto(dd):
		r.append("res://modelos/carros/vaos/%s.res" % dd["id"])
	if str(cfg.get("som", "off")) == "trio":
		var TG := load("res://scripts/trio_goiano.gd")
		for q in ["estampa", "tampa"]:
			r.append(TG.imagem(q, str(cfg.get("som_tabua", "fogo"))))
	elif str(cfg.get("som", "off")) != "off":        # (30f) o paredão era lido na hora de montar: 270 ms parado
		r.append("res://modelos/extras/%s.glb" % ("paredao" if str(cfg["som"]) == "on" and dd.get("bed") != null else "caixa"))
	for lado in ["t", "f", "r", "p"]:               # (30f) farol e lanterna desenhados: a imagem era aberta na hora de montar (20 ms)
		for n in ["", "_n"]:
			r.append("res://imagens/luzes/%s_%s%s.webp" % [dd["id"], lado, n])
	return r.filter(func(a): return ResourceLoader.exists(a))


func abrir(k: String) -> void:
	if partes.has(k):
		_conferir_turbina()
		if _falta_motor and (partes[k]["lista"] as Array).any(func(i): return i[0] == pecas[MotorGenerico.ID_CAPO]):
			_por_motor()
		partes[k]["quer"] = 0.0 if float(partes[k]["quer"]) > 0.5 else 1.0


func fechar_tudo() -> void:
	for k in partes:
		partes[k]["quer"] = 0.0


func aberto(k: String) -> bool:
	return partes.has(k) and float(partes[k]["quer"]) > 0.5


## carro parado com som: pula no grave e o neon pisca
## (fase 2) cone dos alto-falantes batendo no grave: [malha, posição parada, quanto anda no grave máximo]
var _cones := []

func _achar_cones() -> void:
	_cones.clear()
	if som_no == null:
		return
	for mi: MeshInstance3D in som_no.find_children("*", "MeshInstance3D", true, false):
		var nome := String(mi.name).to_lower()
		var mat := mi.get_active_material(0)
		var mn := (mat.resource_name if mat else "").to_lower()
		var tampao := nome.contains("flt_xtr") or mn.contains("flt_xtr")
		if not (tampao or nome == "cone" or mn == "cone"):
			continue
		# o cone anda na direção mais fina da malha (a "frente" do alto-falante)
		var ab := mi.get_aabb()
		var eixo := Vector3.UP
		if ab.size.x <= ab.size.y and ab.size.x <= ab.size.z:
			eixo = Vector3.RIGHT
		elif ab.size.z <= ab.size.y:
			eixo = Vector3.BACK
		var amp := float(mi.get_meta("amp", 0.012 if tampao else 0.018))  # metros de verdade no grave máximo
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF     # cone batendo não pode refazer a sombra da oficina todo quadro
		_cones.append([mi, mi.position, (mi.basis * eixo).normalized(), amp, Vector3.ZERO])
	_led_som = _trio.get("led")


var _led_som: StandardMaterial3D = null       # LED da caixa: brilha na batida

func bater(g: float) -> void:
	if _led_som:
		_led_som.emission_energy_multiplier = 0.7 + 3.2 * g * g
	for m: ShaderMaterial in _trio.get("subs", []):
		m.set_shader_parameter("anda", g * 0.024)
	for cn in _cones:
		var mi := cn[0] as Node3D
		if not is_instance_valid(mi) or not mi.is_inside_tree():
			continue
		if cn[4] == Vector3.ZERO:
			# o modelo vem em escala estranha (cm, esticado): converte o deslocamento pra metros de verdade
			var dir: Vector3 = cn[2]
			var em_metros := (mi.get_parent() as Node3D).global_basis * dir
			cn[4] = dir * (float(cn[3]) / maxf(em_metros.length(), 1e-6))
		mi.position = (cn[1] as Vector3) + (cn[4] as Vector3) * g


func pulsar() -> void:
	var g := Dados.grave
	bater(g)
	corpo.position.y = base_y        # (30j, pedido do dono) o carro não pula mais com a música: só o sub bate
	pulsar_neon(g)


func pulsar_neon(g: float) -> void:
	if neon_luz.visible:
		neon_luz.light_energy = 1.6 + g * 3.0
	if neon_chao.visible and neon_chao.material_override is ShaderMaterial:
		(neon_chao.material_override as ShaderMaterial).set_shader_parameter("grave", g)


func _process(dt: float) -> void:
	for k in partes:
		var p: Dictionary = partes[k]
		var t: float = p["t"]
		var quer: float = p["quer"]
		if is_equal_approx(t, quer):
			continue
		t = move_toward(t, quer, dt * 1.4)
		p["t"] = t
		var e := t * t * (3.0 - 2.0 * t)
		for item in p["lista"]:
			(item[0] as Node3D).quaternion = Quaternion.IDENTITY.slerp(item[1], e)
	if not _vaos.is_empty():
		_ver_vaos()


# ---------------------------------------------------------------- medidas
func raio_aro() -> float:
	return float(c["aro"]) * 0.0254 / 2.0

func raio() -> float:
	return raio_aro() + float(c["flanco"]) / 100.0

## tala e recuo separados: dianteira ("tala", "recuo") e traseira ("tala_tras", "recuo_tras")
func tala(frente := true) -> float:
	return float(c["tala"]) if frente else float(c.get("tala_tras", c["tala"]))

func largura(frente := true) -> float:
	return tala(frente) * 0.0254

func x_roda(frente := true) -> float:
	var poke: float = max(0.0, tala(frente) - 7.0) * 0.0254 * 0.6
	var recuo := float(c.get("recuo", 0.0)) if frente else float(c.get("recuo_tras", c.get("recuo", 0.0)))
	return float(d["W"]) / 2.0 - largura(frente) / 2.0 - 0.02 + poke - recuo / 100.0   # recuo: roda pra dentro do para-lama


## (v37) maior aro que cabe no para-lama sem o carro precisar subir (com o flanco dado em cm), de 15 a 28
static func aro_maximo(dd: Dictionary, flanco_cm := 3.0) -> int:
	var a = dd.get("arcos")
	if not (a is Dictionary) or a.get("f") == null or a.get("t") == null:
		return 18
	var lim: float = minf(float(a["f"][0]), float(a["t"][0])) - float(dd["wy"]) - 0.015 - flanco_cm / 100.0
	return clampi(int(floor(lim * 2.0 / 0.0254)), 15, 28)


## (v40) motorista sentado no banco da esquerda (carros do trânsito e viaturas): malha fixa, quase não pesa
static var _motoristas: Array = []
var motorista: Node3D
func por_motorista() -> void:
	if _motoristas.is_empty():
		for mo in ["mecanico", "dancarino", "mulher_a", "mulher_b"]:
			var arq := "res://modelos/personagens/motoristas/%s.glb" % mo
			if ResourceLoader.exists(arq):
				_motoristas.append(load(arq))
	if _motoristas.is_empty() or motorista != null:
		return
	motorista = (_motoristas.pick_random() as PackedScene).instantiate()
	var wb := float(d["axF"]) - float(d["axR"])
	var meio := (float(d["axF"]) + float(d["axR"])) / 2.0
	var pic := bool(d.get("picape", false))
	motorista.position = Vector3(float(d["W"]) * 0.2, float(d.get("saia", 0.25)) + (POS_MOTORISTA.y + 0.12 if pic else POS_MOTORISTA.y),
		meio + (POS_MOTORISTA.z + 0.08 if pic else POS_MOTORISTA.z) * wb)
	corpo.add_child(motorista)
	for gi in motorista.find_children("*", "GeometryInstance3D", true, false):
		(gi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(gi as GeometryInstance3D).visibility_range_end = 80.0
const POS_MOTORISTA := Vector3(0, 0.24, -0.12)   # altura do quadril acima da saia; z em fração do entre-eixos


## (v38) quanto cada carro pode baixar (cm): até a saia lateral ficar a 5 cm do chão (nunca menos que 18).
## Caminhonete e SUV saem de fábrica bem mais altas, então baixam bem mais que um Gol.
## (31/12e) caminhonete ("estribo" na ficha = altura do estribo no modelo): baixa até o estribo encostar no chão DE VERDADE, com a roda
## que ela está usando. 'cc' = configuração do carro (sem ela, a roda de fábrica)
static func rebaixo_max(dd: Dictionary, cc := {}) -> float:
	if dd.has("estribo"):
		var pd: Dictionary = dd["padrao"]
		var r := float(cc.get("aro", pd["aro"])) * 0.0127 + float(cc.get("flanco", minf(float(pd["flanco"]), 5.5))) / 100.0
		var sobe := 0.0
		var a = dd.get("arcos")
		if a is Dictionary and a.get("f") != null and a.get("t") != null:      # roda que não cabe no arco levanta o carro: desconta
			sobe = maxf(0.0, r + 0.015 + float(dd["wy"]) - maxf(float(a["f"][0]), float(a["t"][0])))
		return maxf(5.0, floorf((float(dd["estribo"]) + r - float(dd["wy"]) + sobe) * 200.0) / 2.0)
	return maxf(18.0, roundf((float(dd.get("saia", 0.23)) - 0.05) * 100.0))


## (v37) configuração "socada" dos carros de evento: no chão (rebaixo máximo), pneu fininho e o maior aro que cabe
static func socar(dd: Dictionary, cc: Dictionary) -> Dictionary:
	cc["flanco"] = 3.0
	cc["aro"] = aro_maximo(dd, 3.0)
	cc["rebaixo"] = rebaixo_max(dd, cc)
	cc["rebaixo_tras"] = cc["rebaixo"]
	cc["tala"] = 8.5 if int(cc["aro"]) >= 19 else 8.0
	cc["tala_tras"] = cc["tala"]
	return cc


## arco do para-lama de cada eixo: [altura do topo do arco, meia largura da borda do para-lama] (medido no modelo)
static var _arcos := {}
func _arcos_medir() -> void:
	var id := str(d["id"])
	if _arcos.has(id):
		return
	var pronto = d.get("arcos")   # medido antes pelo ferramentas/medir_arcos.py (não trava o jogo medindo)
	if pronto is Dictionary:
		_arcos[id] = {true: pronto.get("f"), false: pronto.get("t")}
		return
	var W := float(d["W"])
	var wy := float(d["wy"])
	var res := {}
	for frente in [true, false]:
		var ax := float(d["axF"]) if frente else float(d["axR"])
		var pts := PackedVector3Array()
		for n in modelo.find_children("*", "MeshInstance3D", true, false):
			var m := n as MeshInstance3D
			if m.mesh == null or not m.visible:
				continue
			var t := Acessorios._ate(m, modelo)
			for s in m.mesh.get_surface_count():
				var mat := m.get_active_material(s)
				if mat == _nada_mat:
					continue
				var vs: PackedVector3Array = m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
				for v in vs:
					var p := t * v
					if absf(p.z - ax) < 0.06 and absf(p.x) > W / 2.0 - 0.12 and p.y > wy + 0.05:
						pts.append(p)
		var ay := INF
		for p in pts:
			ay = minf(ay, p.y)
		var axx := 0.0
		for p in pts:
			if p.y < ay + 0.03:
				axx = maxf(axx, absf(p.x))
		res[frente] = [ay, axx] if ay < INF and axx > 0.3 else null
	_arcos[id] = res


## rebaixo de verdade do eixo (m): roda grande num carro de para-lama baixo primeiro sobe o carro até o pneu caber
## no arco (na altura 0), e daí o rebaixo desce a partir disso
var _reb_lim := 999.0            # caminhonete não entra no chão (trocou pra roda menor com ela aterrada)
func rebaixo_eixo(frente: bool, reb_cm := -999.0) -> float:
	var reb := reb_cm
	if reb_cm < -998.0:
		reb = float(c.get("rebaixo", 0.0)) if frente else float(c.get("rebaixo_tras", c.get("rebaixo", 0.0)))
	return minf(reb, _reb_lim) / 100.0 - sobe_arco(frente) - nivel(frente)


## (30/12) modelo que vinha com a lataria torta (o G4 de nariz pra baixo: o arco de trás 6 cm mais alto fazia a roda de trás parecer
## maior): "nivel" na ficha sobe a frente e desce a traseira esse tanto (m)
func nivel(frente: bool) -> float:
	var n := float(d.get("nivel", 0.0))
	return n if frente else -n


## quanto o carro precisa subir (m) pra roda escolhida caber no arco do para-lama na altura original
func sobe_arco(frente: bool) -> float:
	var a = _arcos.get(str(d["id"]), {}).get(frente)
	if a == null:
		return 0.0
	var topo0: float = float(a[0]) + raio() - float(d["wy"]) + nivel(frente)
	return maxf(0.0, raio() * 2.0 + 0.015 - topo0)


## posição da roda no eixo: se o carro está tão baixo que o pneu entra no para-lama, a roda fica por dentro
## da borda do para-lama (senão o pneu atravessa a lataria e aparece por fora)
func x_roda_eixo(frente: bool, reb_cm := -999.0) -> float:
	var x := x_roda(frente)
	if not frente and d.has("Wt"):   # carro com a traseira mais larga/estreita que a frente (bitola diferente)
		x += (float(d["Wt"]) - float(d["W"])) / 2.0
	var a = _arcos.get(str(d["id"]), {}).get(frente)
	if a == null:
		return x
	var desloc := raio() - float(d["wy"]) - rebaixo_eixo(frente, reb_cm)     # quanto o corpo fica acima/abaixo do eixo
	var topo_arco: float = float(a[0]) + desloc
	var entra := raio() * 2.0 - topo_arco                 # quanto do pneu está acima do arco
	if entra > -0.02:
		# (30/12) a lataria afina pra cima do arco: a roda entra até o ponto mais estreito que o pneu alcança (perfil medido por
		# ferramentas/medir_paralama.gd, de 2 em 2 cm). Antes só olhava a borda e, aterrado, o pneu atravessava o para-lama
		var lim := float(a[1])
		if a.size() > 2:
			var prof: Array = a[2]
			var antes := lim
			for k in prof.size():
				if entra <= 0.02 * k:
					break
				lim = minf(lim, lerpf(antes, float(prof[k]), clampf(entra / 0.02 - k, 0.0, 1.0)))
				antes = float(prof[k])
		x = lerpf(x, minf(x, lim - largura(frente) / 2.0 - 0.036), clampf((entra + 0.02) / 0.02, 0.0, 1.0))
	return x


func atualizar(cfg: Dictionary) -> void:
	c = cfg
	# (18/12) carro pintado pelo menu (garagem, cabine) depois de pintar na mão: a tinta da pistola sai
	if camada and (str(c.get("cor", "")) != camada.cor_base or (c.get("cores_pecas", {}) as Dictionary) != camada.pecas_base):
		descartar_camada()
	# pintura
	var acab: String = c.get("acabamento", "metal")
	var p: Array = {"metal": [0.6, 0.24, 1.0, 0.0], "brilho": [0.08, 0.12, 1.0, 0.0], "perola": [0.35, 0.18, 1.0, 0.45],
		"fosco": [0.2, 0.62, 0.0, 0.0], "camaleao": [0.55, 0.16, 1.0, 1.0], "cromado": [1.0, 0.04, 1.0, 0.0]}.get(acab, [0.6, 0.24, 1.0, 0.0])
	mat_pintura.set_shader_parameter("cor", Color(str(c["cor"])) if acab != "cromado" else Color(str(c["cor"])).lerp(Color.WHITE, 0.6))
	mat_pintura.set_shader_parameter("cor2", Color(str(c.get("cor2", "#c99cf0"))))
	mat_pintura.set_shader_parameter("metal", p[0])
	mat_pintura.set_shader_parameter("aspereza", p[1])
	mat_pintura.set_shader_parameter("verniz", p[2])
	mat_pintura.set_shader_parameter("flip", p[3])
	mat_pintura.set_shader_parameter("pbr", usa_pbr(d))   # (19/12) PBR em todos os carros no ALTO/ULTRA (antes só visual 2)
	_por_de_perto(mat_pintura)
	_aplicar_cores_pecas()
	# altura: o eixo do modelo encaixa no centro da roda e desce o quanto rebaixou
	_arcos_medir()
	_reb_lim = rebaixo_max(d, c) if d.has("estribo") else 999.0
	var rf := rebaixo_eixo(true)
	var rr := rebaixo_eixo(false)
	corpo.position.y = raio() - float(d["wy"]) - (rf + rr) / 2.0
	corpo.rotation.x = -atan((rr - rf) / (float(d["axF"]) - float(d["axR"])))   # dianteira e traseira separadas
	base_y = corpo.position.y
	# rodas paradas (garagem)
	for r in rodas:
		r.queue_free()
	rodas.clear()
	if com_rodas:
		for i in 4:
			var frente := i < 2
			var lado := -1.0 if i % 2 == 0 else 1.0
			var r := nova_roda(lado, i)
			r.position = Vector3(lado * x_roda_eixo(frente), raio(), float(d["axF"]) if frente else float(d["axR"]))
			add_child(r)
			rodas.append(r)
	# neon
	var n: String = Dados.NEONS.get(c.get("neon", "off"), "")
	neon_luz.visible = n != ""
	neon_chao.visible = n != ""
	if n != "":
		neon_luz.light_color = Color(n)
		neon_luz.light_energy = 2.4
		neon_luz.light_specular = 0.12      # (30/12) o brilho no chão molhado é o do contorno, não uma bola no meio do carro
		var m := neon_chao.material_override as ShaderMaterial
		if m == null:
			m = ShaderMaterial.new()
			m.shader = load("res://scripts/shaders/neon_chao.gdshader")
			neon_chao.material_override = m
		var qd: Vector2 = (neon_chao.mesh as QuadMesh).size
		m.set_shader_parameter("quadro", qd)
		m.set_shader_parameter("tubo", Vector2(float(d["W"]) * 0.5 - 0.13, qd.y * 0.5 - 0.92))
		m.set_shader_parameter("cor", Color(n))
	if suspensao:
		suspensao.atualizar()
	_som()
	_conferir_turbina()
	_aplicar_interior()
	if Acessorios.LIGADO:
		Acessorios.montar(self)   # body kit e acessórios (lip, saias, aerofólio, santo antônio, capota, rack)


## uma roda (pneu + aro), com o centro na origem e o eixo em X; lado -1 = esquerda
## qual aro vai na roda i (0 diant. esq, 1 diant. dir, 2 tras. esq, 3 tras. dir):
## o elevador da oficina pode deixar rodas diferentes ("rodas"), senão é o jogo inteiro ("roda")
func id_roda(i: int = -1) -> String:
	var rs = c.get("rodas", [])
	if i >= 0 and rs is Array and rs.size() == 4 and str(rs[i]) != "":
		return str(rs[i])
	return str(c.get("roda", "work"))


func nova_roda(lado: float, i: int = -1, frente := true) -> Node3D:
	if i >= 0:
		frente = i < 2
	var r := Node3D.new()
	var dentro := Node3D.new()       # cambagem
	dentro.rotation.z = deg_to_rad(float(c.get("camber", 0))) * (1.0 if lado > 0 else -1.0)
	r.add_child(dentro)
	# roda cambada apoia na quina de dentro do pneu: sobe um tanto pra quina não entrar no chão
	var cb := absf(dentro.rotation.z)
	dentro.position.y = maxf(0.0, (largura(frente) / 2.0 - 0.03) * sin(cb) - raio() * (1.0 - cos(cb)))
	var gira := Node3D.new()         # o giro fica DENTRO da cambagem (senão a roda fica bamba girando)
	gira.name = "gira"
	dentro.add_child(gira)
	var pneu := MeshInstance3D.new()
	pneu.mesh = _pneu(raio(), raio_aro(), largura(frente) + 0.03, not enfeite)
	gira.add_child(pneu)
	var arq := Dados.modelo("res://modelos/rodas/%s.glb" % id_roda(i))
	if ResourceLoader.exists(arq):
		var aro: Node3D = load(arq).instantiate()
		aro.scale = Vector3(largura(frente), raio_aro(), raio_aro())
		if lado < 0:
			aro.rotation.y = PI
		_cor_aro(aro)
		aro.set_meta("aro", true)
		gira.add_child(aro)
		# a sombra da roda sai do pneu: o aro (até 80 mil triângulos) era redesenhado em cada faixa da sombra do sol e, no carro do
		# jogador (30f), nos 6 lados de cada lâmpada da oficina
		for g in aro.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if enfeite:
				(g as GeometryInstance3D).lod_bias = 0.4
	return r


## (18/12) pinta de novo os aros já montados (rodas do carro no jogo, que não são refeitas no atualizar)
func recolorir_rodas(lista: Array) -> void:
	for r in lista:
		if not is_instance_valid(r):
			continue
		for n in (r as Node).find_children("*", "Node3D", true, false):
			if n.has_meta("aro"):
				_cor_aro(n)


func _cor_aro(aro: Node) -> void:
	var hx := str(c.get("cor_roda", "#c9ccd1"))
	var cor := Color(hx)
	var polida: bool = c.get("borda", "polida") == "polida"
	# (19/12) roda CROMADA (e cromo preto): raios de metal espelhado, não tinta — antes o "cromado" virava branco
	var cromada := hx.to_lower() in [Dados.RODA_CROMO, Dados.RODA_CROMO_PRETO]
	# v33: raios com tinta de roda de verdade (luz + pouco reflexo). Antes era tudo espelho cromado:
	# o branco virava cromo e as rodas ficavam escuras/estranhas dependendo do lugar
	var raio_m := _shader("res://scripts/shaders/roda.gdshader")
	raio_m.set_shader_parameter("tinta", cor)
	var sat := cor.s
	var lum := cor.get_luminance()
	if lum > 0.75 and sat < 0.12:          # branco: fosco
		raio_m.set_shader_parameter("metal", 0.0)
		raio_m.set_shader_parameter("aspereza", 0.62)
		raio_m.set_shader_parameter("brilho", 0.12)
	elif lum < 0.12:                        # preto fosco
		raio_m.set_shader_parameter("metal", 0.1)
		raio_m.set_shader_parameter("aspereza", 0.6)
		raio_m.set_shader_parameter("brilho", 0.15)
	elif sat < 0.12:                        # prata / grafite: liga metálica
		raio_m.set_shader_parameter("metal", 0.7)
		raio_m.set_shader_parameter("aspereza", 0.28)
		raio_m.set_shader_parameter("brilho", 0.6)
	else:                                   # cores (dourado, bronze, vermelho...): tinta metálica
		raio_m.set_shader_parameter("metal", 0.45)
		raio_m.set_shader_parameter("aspereza", 0.32)
		raio_m.set_shader_parameter("brilho", 0.4)
	if cromada:
		raio_m = _shader("res://scripts/shaders/cromo.gdshader")
		raio_m.set_shader_parameter("tinta", Color(0.97, 0.97, 0.99) if hx.to_lower() == Dados.RODA_CROMO else Color(0.3, 0.31, 0.34))
		raio_m.set_shader_parameter("aspereza", 0.04)
	var borda: ShaderMaterial
	if polida or cromada:
		borda = _shader("res://scripts/shaders/cromo.gdshader")
		borda.set_shader_parameter("tinta", Color(0.95, 0.95, 0.97))
		borda.set_shader_parameter("aspereza", 0.05)
	else:
		borda = raio_m
	var tambor := StandardMaterial3D.new()
	tambor.albedo_color = Color(0.35, 0.35, 0.37)
	tambor.metallic = 0.8
	tambor.roughness = 0.4
	for n in aro.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i)
			var nome := mat.resource_name if mat else ""
			if nome == "LIP" or nome == "BOLT":
				m.set_surface_override_material(i, borda)
			elif nome == "BARREL":
				m.set_surface_override_material(i, tambor)
			elif mat is BaseMaterial3D and (mat as BaseMaterial3D).albedo_texture \
					and (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				# raios desenhados em textura (BBS trançada): mesma tinta, com recorte e relevo.
				# (18/12 noite) só quando o material é transparente de verdade: nas outras a transparência da
				# textura não é recorte, e a borda do aro saía picotada em pontas (DJ 76, Calota, Volt Aero...)
				var rm := raio_m.duplicate() as ShaderMaterial
				if cromada:   # o cromo não tem recorte: na roda trançada usa a tinta de roda como metal espelhado
					rm = _shader("res://scripts/shaders/roda.gdshader")
					rm.set_shader_parameter("tinta", cor.lightened(0.1))
					rm.set_shader_parameter("metal", 1.0)
					rm.set_shader_parameter("aspereza", 0.06)
					rm.set_shader_parameter("brilho", 1.0)
				rm.set_shader_parameter("usa_mascara", true)
				rm.set_shader_parameter("mascara", (mat as BaseMaterial3D).albedo_texture)
				rm.set_shader_parameter("relevo", (mat as BaseMaterial3D).normal_texture)
				m.set_surface_override_material(i, rm)
			else:
				m.set_surface_override_material(i, raio_m)


## (18/12) INTERIOR: bancos, painel, forros, volante e carpete pintados de outra cor (c["cor_interior"], "" = original).
## O que é interior se descobre pela posição (dentro da cabine, entre os eixos e abaixo do teto), não pelo nome
## do material, que muda de modelo pra modelo. Lataria, vidro, luz e cromo ficam de fora.
var _interior: Array = []      # [MeshInstance3D, superfície, material de antes]
var _interior_pronto := false
var _mat_interior: ShaderMaterial

func superficies_interior() -> Array:
	if _interior_pronto or modelo == null:
		return _interior
	var cx := caixa_lataria()
	if cx.size.x < 0.5:
		return _interior   # lataria ainda não medida: tenta de novo depois
	_interior_pronto = true
	var aF := float(d["axF"])
	var aR := float(d["axR"])
	var s := signf(aF - aR)
	var z_frente := aF - s * 0.55
	var z_tras := aR - s * 0.45
	var zmin := minf(z_frente, z_tras)
	var zmax := maxf(z_frente, z_tras)
	# (19/12) 20 cm pra dentro da lateral: forro de porta e peças coladas na lataria ficavam de fora pintadas
	# com a cor do interior (manchas roxas na porta e na caçamba da G5)
	var xmax := cx.size.x * 0.5 - 0.2
	var ymin := cx.position.y + 0.1
	var ymax := cx.position.y + cx.size.y * 0.78
	for n in modelo.find_children("*", "MeshInstance3D", true, false):
		var mm := n as MeshInstance3D
		if mm.mesh == null:
			continue
		var t := _ate_corpo(mm)
		for i in mm.mesh.get_surface_count():
			var o := mm.get_surface_override_material(i)
			if o is ShaderMaterial and (o as ShaderMaterial).shader == mat_pintura.shader:
				continue
			var base := mm.mesh.surface_get_material(i)
			var cl := classe_material(base, mm.name)
			if cl in ["pintura", "vidro", "lanterna", "farol", "cromo", "pneu", "aro", "mascara", "refletor", "refletor_tras", "lente", "pisca", "re"]:
				continue
			if o is ShaderMaterial and cl != "interior":
				continue   # já tem um efeito próprio (plástico do para-choque, etc.)
			var nm := (base.resource_name if base else "").to_lower()
			if "carpet" in nm or "carpete" in nm or "tapete" in nm or "floor" in nm or "seatbelt" in nm:
				continue   # carpete do chão e cinto ficam como vieram
			var vs: PackedVector3Array = mm.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			if vs.size() < 12:
				continue
			var passo := maxi(1, vs.size() / 300)
			var dentro := 0
			var total := 0
			for k in range(0, vs.size(), passo):
				var p := t * vs[k]
				total += 1
				if absf(p.x) < xmax and p.y > ymin and p.y < ymax and p.z > zmin and p.z < zmax:
					dentro += 1
			if total > 0 and (float(dentro) / total > 0.85 or (cl == "interior" and float(dentro) / total > 0.5)):
				_interior.append([mm, i, o])
	return _interior


func _aplicar_interior() -> void:
	var hx := str(c.get("cor_interior", ""))
	if hx == "" and not _interior_pronto:
		return   # nunca mexeu: nem procura
	for it in superficies_interior():
		var mm: MeshInstance3D = it[0]
		if not is_instance_valid(mm):
			continue
		var i: int = it[1]
		if hx == "":
			mm.set_surface_override_material(i, it[2])
			continue
		var base := mm.mesh.surface_get_material(i)
		var sm := ShaderMaterial.new()
		sm.shader = load("res://scripts/shaders/interior.gdshader")
		sm.set_shader_parameter("cor", Color(hx))
		if base is BaseMaterial3D and (base as BaseMaterial3D).albedo_texture:
			sm.set_shader_parameter("tex", (base as BaseMaterial3D).albedo_texture)
			sm.set_shader_parameter("tem_tex", true)
		mm.set_surface_override_material(i, sm)


## pneu (eixo em X): lateral barriguda com friso e letras em relevo, ombro redondo e banda com sulcos (30/12; antes era um anel liso de
## 40 lados). Relevo: ferramentas/pneu_textura.py. "fino" = carro do jogador; os outros usam menos lados.
static func _pneu(R: float, r_aro: float, w: float, fino := true) -> ArrayMesh:
	var chave := "%.3f_%.3f_%.3f_%s" % [R, r_aro, w, fino]
	if _pneus.has(chave):
		return _pneus[chave]
	var h := R - r_aro
	var om := minf(0.022, h * 0.35)                      # raio do ombro
	var bar := clampf(h * 0.07, 0.003, 0.010)            # barriga da lateral
	# metade do perfil, do aro até a banda: (raio, x)
	var lado := [Vector2(r_aro - 0.012, w * 0.5 - 0.016), Vector2(r_aro - 0.002, w * 0.5 - 0.004), Vector2(r_aro + h * 0.10, w * 0.5 + bar * 0.5),
		Vector2(r_aro + h * 0.38, w * 0.5 + bar), Vector2(R - om - h * 0.12, w * 0.5 + bar * 0.55), Vector2(R - om * 0.72, w * 0.5 - om * 0.16)]
	var topo := [Vector2(R - om * 0.24, w * 0.5 - om * 0.50), Vector2(R - 0.002, w * 0.5 - om * 1.15), Vector2(R, w * 0.25)]
	var perfil: Array = lado + topo
	for k in range(topo.size() - 1, -1, -1):
		perfil.append(Vector2(topo[k].x, -topo[k].y))
	for k in range(lado.size() - 1, -1, -1):
		perfil.append(Vector2(lado[k].x, -lado[k].y))
	var n := perfil.size()
	var nl := lado.size()
	var nor: Array = []
	for k in n:                                          # normal de cada ponto do perfil (média dos dois lados)
		var t: Vector2 = (perfil[mini(k + 1, n - 1)] - perfil[maxi(k - 1, 0)]).normalized()
		nor.append(Vector2(-t.y, t.x))                   # (raio, x): pra fora
	var seg := 80 if fino else 44
	var malha := ArrayMesh.new()
	var volta := roundf(TAU * R / 0.115)                 # quantos ladrilhos da banda na volta
	for parte in 3:                                      # lateral +x, banda, lateral -x
		var a: int = [0, nl - 1, n - nl][parte]
		var b: int = [nl - 1, n - nl, n - 1][parte]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in seg + 1:
			var g := TAU * i / seg
			for k in range(a, b + 1):
				var p: Vector2 = perfil[k]
				var q: Vector2 = nor[k]
				st.set_normal(Vector3(q.y, cos(g) * q.x, sin(g) * q.x))
				if parte == 1:
					st.set_uv(Vector2(0.5 - p.y / w * 0.96, volta * i / seg))
				else:
					var u := float(i) / seg
					st.set_uv(Vector2(1.0 - u if parte == 0 else u, 1.0 - (p.x - r_aro) / (R - om * 0.72 - r_aro)))
				st.add_vertex(Vector3(p.y, cos(g) * p.x, sin(g) * p.x))
		var m := b - a + 1
		for i in seg:
			for k in m - 1:
				var v := i * m + k
				for x in [v, v + m, v + 1, v + 1, v + m, v + m + 1]:
					st.add_index(x)
		st.generate_tangents()
		st.set_material(_borracha(parte == 1))
		st.commit(malha)
	_pneus[chave] = malha
	return malha


static var _borr := {}
static func _borracha(banda: bool) -> StandardMaterial3D:
	if not _borr.has(banda):
		var m := StandardMaterial3D.new()
		var nome := "banda" if banda else "lateral"
		m.albedo_color = Color("1a1a1c") if banda else Color("18181a")
		m.albedo_texture = load("res://imagens/pneu/%s.png" % nome)
		m.normal_enabled = true
		m.normal_texture = load("res://imagens/pneu/%s_n.png" % nome)
		m.normal_scale = 1.0
		m.roughness = 0.95 if banda else 0.80
		m.metallic_specular = 0.16
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_borr[banda] = m
	return _borr[banda]


static var _sombra_t: Texture2D
static func _sombra_tex() -> Texture2D:
	if _sombra_t:
		return _sombra_t
	# retângulo de cantos arredondados bem esfumaçado
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var u := absf((x + 0.5) / n * 2.0 - 1.0)
			var v := absf((y + 0.5) / n * 2.0 - 1.0)
			var dx := maxf(0.0, u - 0.55) / 0.45
			var dy := maxf(0.0, v - 0.62) / 0.38
			var dd := sqrt(dx * dx + dy * dy)
			var a := clampf(1.0 - dd, 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	img.generate_mipmaps()
	_sombra_t = ImageTexture.create_from_image(img)
	return _sombra_t


static var _brilho_tex: Texture2D
static func _brilho() -> Texture2D:
	if _brilho_tex:
		return _brilho_tex
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.85))
	g.set_color(1, Color(1, 1, 1, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 128
	t.height = 128
	_brilho_tex = t
	return t


# ---------------------------------------------------------------- som (caçamba / porta-malas)
var _trio := {}
func _som() -> void:
	_cones.clear()
	for n in _trio.get("soltos", []):          # o que ficou nas portas e na tampa
		if is_instance_valid(n):
			n.queue_free()
	_trio = {}
	if som_no:
		som_no.queue_free()
		som_no = null
	var s: String = c.get("som", "off")
	if s == "off":
		return
	som_no = Node3D.new()
	corpo.add_child(som_no)
	var W := float(d["W"])
	var bed = d.get("bed")
	if s == "trio":                            # (30/12) caçamba ou porta-malas, tampa e portas (scripts/trio_goiano.gd)
		var tom: String = Dados.NEONS.get(c.get("neon", "off"), "")
		var TG := load("res://scripts/trio_goiano.gd")
		_trio = TG.montar(self, d, Color(tom if tom != "" else TG.COR_LED))
	elif s == "tampao" and d.has("tampao_forma"):
		som_no.add_child(TampaoSom.criar(d))   # (23/12) no formato da caçamba de cada picape
	elif s == "on" and bed != null:
		# paredão em pé, encostado na cabine, virado pra trás
		var x: Node3D = load("res://modelos/extras/paredao.glb").instantiate()
		var inner := Node3D.new()
		inner.add_child(x)
		x.position = Vector3(1.2, 0, 2.4)
		var rot := Node3D.new()
		rot.add_child(inner)
		var ap := TampaoSom.apoio(d, float(d.get("paredao_z", float(bed["z"]) + 0.5)), 0.36, W - 0.36)   # paredao_z: foge do santantônio
		var sc := float(ap["larg"]) / 9.62
		rot.scale = Vector3.ONE * sc
		rot.rotation.y = PI / 2.0
		rot.position = Vector3(0, float(ap["y"]) + 0.01, float(ap["z"]))
		som_no.add_child(rot)
	else:
		# caixa deitada (trio goiano na caçamba, ou no porta-malas)
		var x: Node3D = load("res://modelos/extras/caixa.glb").instantiate()
		var inner := Node3D.new()
		inner.add_child(x)
		x.position = Vector3(-2.773, -0.4, 1.312)
		inner.rotation.z = PI / 2.0
		var rot := Node3D.new()
		rot.add_child(inner)
		rot.rotation.y = PI
		if bed != null:
			var ap := TampaoSom.apoio(d, float(d.get("paredao_z", bed["z"])), 0.45, W - 0.42)
			var sc := float(ap["larg"]) / 3.0
			rot.scale = Vector3.ONE * sc
			rot.position = Vector3(0, float(ap["y"]) + 1.95 * sc / 2.0 + 0.01, float(ap["z"]))
		else:
			var g = d.get("som")
			if g == null:
				g = {"y": 0.85, "z": float(d["axR"]) - 0.3}
			var sc: float = min((W - 0.55) / 3.0, 0.5 / 1.95)
			rot.scale = Vector3.ONE * sc
			rot.position = Vector3(0, float(g["y"]), float(g["z"]))
			rot.rotation.x = -0.3
		som_no.add_child(rot)
	_achar_cones()


# ---------------------------------------------------------------- lataria lisinha
static var _lisos := {}

## junta as normais de vértices no mesmo lugar: tira o aspecto de "triângulos" da lataria
func _suavizar(m: MeshInstance3D, s: int) -> void:
	var chave := str(m.mesh.get_rid().get_id()) + "_" + str(s)
	var malha: ArrayMesh
	if _lisos.has(chave):
		malha = _lisos[chave]
	else:
		var t0 := Time.get_ticks_msec()
		var arr := m.mesh.surface_get_arrays(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if vs.is_empty() or vs.size() > 60000:
			return  # modelo detalhado já é liso: não mexe
		# normal de cada vértice = soma das faces em volta que olham pro mesmo lado (não mistura com a face de trás)
		var faces := {}
		var tri := idx if not idx.is_empty() else PackedInt32Array(range(vs.size()))
		for t in range(0, tri.size() - 2, 3):
			var a := vs[tri[t]]
			var b := vs[tri[t + 1]]
			var c2 := vs[tri[t + 2]]
			var fn := (b - a).cross(c2 - a)
			for k in 3:
				var p := vs[tri[t + k]]
				var key := Vector3i(roundi(p.x * 400.0), roundi(p.y * 400.0), roundi(p.z * 400.0))
				if not faces.has(key):
					faces[key] = PackedVector3Array()
				var lista: PackedVector3Array = faces[key]
				lista.append(fn)
				faces[key] = lista
		var tem_n := ns.size() == vs.size()
		var novas := PackedVector3Array()
		novas.resize(vs.size())
		for v in vs.size():
			var p := vs[v]
			var key := Vector3i(roundi(p.x * 400.0), roundi(p.y * 400.0), roundi(p.z * 400.0))
			var ref: Vector3 = ns[v] if tem_n else Vector3.ZERO
			var n := Vector3.ZERO
			var lista: PackedVector3Array = faces.get(key, PackedVector3Array())
			for fn in lista:
				var f: Vector3 = fn
				if tem_n:
					var al := f.normalized().dot(ref)
					if al < 0.0:
						f = -f
					if absf(al) < 0.35:
						continue  # quina viva (borda da janela, vinco): não arredonda
				n += f
			novas[v] = n.normalized() if n.length() > 1e-9 else (ref if tem_n else Vector3.UP)
		arr[Mesh.ARRAY_NORMAL] = novas
		arr[Mesh.ARRAY_TANGENT] = null
		malha = ArrayMesh.new()
		for j in m.mesh.get_surface_count():
			var aj: Array = arr if j == s else m.mesh.surface_get_arrays(j)
			for k in 4:
				aj[Mesh.ARRAY_CUSTOM0 + k] = null   # (23/12) modelo com UV extra (Monaro): sem isso a superfície sumia
			malha.add_surface_from_arrays(m.mesh.surface_get_primitive_type(j), aj)
			malha.surface_set_material(j, m.mesh.surface_get_material(j))
		_lisos[chave] = malha
		if OS.has_environment("DROPS_TEMPO"):
			print("suavizar ", d.get("id", "?"), " ", vs.size(), " vertices: ", Time.get_ticks_msec() - t0, " ms")
	m.mesh = malha
	m.set_surface_override_material(s, mat_pintura)


# ---------------------------------------------------------------- materiais (qualquer GLB)
## panorama que os carros refletem (a garagem usa o estúdio, a rua usa o fim de tarde)
static var reflexo: Texture2D

## (19/12) pintura e vidro com reflexo de verdade (verniz, luz das lâmpadas, sonda de reflexo): todos os carros
## no PC (ALTO/ULTRA). No LEVE (celular/navegador) só os carros "visual": 2 — os outros usam o reflexo desenhado.
static func usa_pbr(d: Dictionary) -> bool:
	return int(d.get("visual", 1)) >= 2 or Dados.grafico_alto()
static var forca_reflexo := 1.0

## (30i) QUALIDADE DE PERTO: lâmpadas da oficina refletidas no verniz, vidro claro, vãos escuros e amassado sem pontilhado.
## Só no PC (ALTO/ULTRA) e só nestes carros por enquanto; os outros continuam iguais
const DE_PERTO := ["saveirog5", "uno"]

static func de_perto(dd: Dictionary) -> bool:
	return str(dd["id"]) in DE_PERTO and Dados.grafico_alto()


## vãos de porta, capô e tampa: filete escuro em cima das emendas (ferramentas/vaos.gd grava em modelos/carros/vaos/; o .glb não muda)
static var _mat_vao: ShaderMaterial
var _vaos := []                  # [filete, [pivô das peças que encostam nele]]
func _por_vaos() -> void:
	var arq := "res://modelos/carros/vaos/%s.res" % d["id"]
	if not de_perto(d) or not ResourceLoader.exists(arq):
		return
	if _mat_vao == null:
		_mat_vao = ShaderMaterial.new()
		_mat_vao.shader = load("res://scripts/shaders/plastico_frente.gdshader")
		_mat_vao.set_shader_parameter("cor", Color(0.012, 0.012, 0.014))
		_mat_vao.set_shader_parameter("aspereza", 0.95)
		_mat_vao.set_shader_parameter("puxa", 0.004)
	var sc := load(arq) as SombraCarro
	if sc == null:
		return
	for k: String in sc.malhas:
		# MultiMesh de um só, como a sombra: tinta, espuma e medida do carro não enxergam o filete
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = sc.malhas[k]
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D.IDENTITY)
		var m := MultiMeshInstance3D.new()
		m.name = "Vao"
		m.multimesh = mm
		m.material_override = _mat_vao
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		m.visibility_range_end = 14.0            # de longe o filete fica mais fino que um ponto da tela e só pisca
		modelo.add_child(m)
		if k != "corpo":
			_vaos.append([m, Array(k.split("+")).filter(func(i): return pecas.has(i)).map(func(i): return pecas[i])])
	_ver_vaos()


## porta aberta ou peça tirada: o vão dela some junto
func _ver_vaos() -> void:
	for v in _vaos:
		var ver := true
		for pv: Node3D in v[1]:
			if not pv.visible or absf(pv.quaternion.w) < 0.99995:
				ver = false
		(v[0] as Node3D).visible = ver


func _por_de_perto(m: ShaderMaterial) -> void:
	if not de_perto(d):
		return
	var x := OficinaLuz.pra_dentro
	m.set_shader_parameter("de_perto", true)
	m.set_shader_parameter("drops0", Vector4(x.basis.x.x, x.basis.y.x, x.basis.z.x, x.origin.x))
	m.set_shader_parameter("drops1", Vector4(x.basis.x.y, x.basis.y.y, x.basis.z.y, x.origin.y))
	m.set_shader_parameter("drops2", Vector4(x.basis.x.z, x.basis.y.z, x.basis.z.z, x.origin.z))

static func usar_reflexo(arq: String, forca: float) -> void:
	reflexo = load(arq) if ResourceLoader.exists(arq) else null
	forca_reflexo = forca


## (30/12) mudou a hora do dia com o carro já montado: a foto que ele reflete muda junto
func trocar_reflexo() -> void:
	mat_pintura.set_shader_parameter("reflexo", reflexo)
	mat_pintura.set_shader_parameter("forca_reflexo", forca_reflexo)
	for n: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null:
			continue
		for i in n.mesh.get_surface_count():
			var m := n.get_active_material(i) as ShaderMaterial
			if m and m.get_shader_parameter("reflexo") is Texture2D:
				m.set_shader_parameter("reflexo", reflexo)
				m.set_shader_parameter("forca_reflexo", forca_reflexo)


const _CHAVES := [
	["pintura", ["paint", "carpaint", "car_paint", "body", "lataria", "carroceria", "karosserie", "exterior_color", "bodycolor"]],
	["vidro", ["glass", "window", "vidro", "janela", "windshield", "parabrisa", "windscreen"]],
	["lanterna", ["tail", "lanterna", "rear_light", "rearlight", "brake", "freio", "stop"]],
	["farol", ["luz", "headlight", "head_light", "farol", "lamp", "light", "pisca", "indicator", "blinker"]],
	["cromo", ["chrome", "cromo", "cromado", "mirror", "espelho", "polished"]],
	["pneu", ["tire", "tyre", "pneu", "rubber"]],
	["aro", ["rim", "wheel", "aro", "llanta", "felge", "roda"]],
	["interior", ["interior", "seat", "banco", "dash", "painel", "carpet", "couro", "leather"]],
]

## descobre o que é cada material: primeiro pela etiqueta do importador (PAINT, GLASS, TAIL, LUZ, CROMO, PNEU, ARO),
## depois por palavras no nome (inglês/português/espanhol) e por último pelas propriedades (transparente = vidro, metal liso = cromo)
static func classe_material(mat: Material, nome_no := "") -> String:
	var nome := (mat.resource_name if mat else "")
	var etiqueta := nome.get_slice("__", 0)
	match etiqueta:
		"PAINT": return "pintura"
		"GLASS", "LENS": return "vidro"
		"TAIL", "TAILGLASS": return "lanterna"
		"CROMO": return "cromo"
		"PNEU": return "pneu"
		"ARO": return "aro"
		"INTERIOR": return "interior"
		# (visual 2) peças do farol/lanterna separadas pelo ferramentas/luzes.py
		"MASCARA": return "mascara"
		"REFLETOR": return "refletor_tras" if "lanterna" in nome else "refletor"
		"LENTE": return "lente"
		"PISCA": return "pisca"
		"RE": return "re"
	if etiqueta.begins_with("LUZ") or nome == "Gol_headlight":
		return "farol"
	var n := (nome + " " + nome_no).to_lower()
	if "steering" in n or "volante" in n:
		return "interior"
	for par in _CHAVES:
		# lataria só pelo nome do MATERIAL: peça chamada "Body" tem plástico preto, borracha, forro... que não pintam
		var onde := nome.to_lower() if par[0] == "pintura" else n
		for k in par[1]:
			if k in onde:
				return par[0]
	var sm := mat as BaseMaterial3D
	if sm:
		if sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and sm.albedo_color.a < 0.9 and sm.albedo_texture == null:
			return "vidro"
		if sm.metallic > 0.85 and sm.roughness < 0.3:
			return "cromo"
	return "outro"


func _shader(arq: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(arq)
	m.set_shader_parameter("reflexo", reflexo)
	m.set_shader_parameter("forca_reflexo", forca_reflexo)
	if arq.ends_with("cromo.gdshader") or arq.ends_with("roda.gdshader"):
		m.set_shader_parameter("pbr", Dados.grafico_alto())   # (19/12) metal de verdade no PC
	return m


func _materiais(raiz: Node) -> void:
	mat_pintura.set_shader_parameter("reflexo", reflexo)
	mat_pintura.set_shader_parameter("forca_reflexo", forca_reflexo)
	var classes := {}      # material etiquetado (PAINT__, GLASS__...): não depende do nome da peça, olha uma vez só
	var cache := {}   # o mesmo material original vira o mesmo material novo (menos troca de estado = mais leve)
	for n in raiz.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if m.mesh == null:
			continue
		var escondidas := 0
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i)
			if mat and mat.resource_name in d.get("plastico_na_frente", []):
				if not cache.has(mat):
					cache[mat] = _plastico_na_frente(mat)
				m.set_surface_override_material(i, cache[mat])
				continue
			var cls: String = classes.get(mat, "")
			if cls == "":
				cls = classe_material(mat, str(m.name))
				if mat and "__" in mat.resource_name:
					classes[mat] = cls if classe_material(mat, "") == cls else ""
			if cls == "pintura":
				m.set_surface_override_material(i, mat_pintura)
				if not (mat and "__liso" in mat.resource_name):
					_suavizar(m, i)   # modelo que não passou pelo importador: alisa aqui (perde o LOD da lataria)
				continue
			if cls == "pneu" or cls == "aro":
				# roda que veio grudada no modelo: some (as rodas do jogo entram no lugar)
				m.set_surface_override_material(i, _nada())
				escondidas += 1
				continue
			if cls == "interior" or cls == "outro":
				# material original (texturas PBR do modelo) fica como veio — só o "espelho preto" é corrigido:
				# vários modelos vêm com plástico/banco de aspereza 0 (painel e banco viravam espelho com o reflexo novo)
				var sm0 := mat as StandardMaterial3D
				var cp: Color = PAINEL.cor_de(str(d["id"]), mat)
				if sm0 and cp.a > 0.0:                    # (30/12) plástico do painel que veio branco: vira a cor de verdade
					if not cache.has([mat, "painel"]):
						var pl := sm0.duplicate() as StandardMaterial3D
						pl.albedo_color = cp
						pl.roughness = 0.62
						pl.metallic_specular = 0.35
						cache[[mat, "painel"]] = pl
					m.set_surface_override_material(i, cache[[mat, "painel"]])
					continue
				if sm0 and cls == "interior" and de_perto(d) and sm0.albedo_color.get_luminance() < 0.3 and sm0.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
					# (30i) interior preto some dentro do carro fechado, mesmo com o vidro claro: vira cinza-chumbo
					if not cache.has([mat, "claro"]):
						var cz := sm0.duplicate() as StandardMaterial3D
						cz.albedo_color = sm0.albedo_color.lightened(0.2)
						cz.roughness = maxf(sm0.roughness, 0.6)
						cache[[mat, "claro"]] = cz
					m.set_surface_override_material(i, cache[[mat, "claro"]])
					continue
				if sm0 and sm0.metallic < 0.5 and sm0.roughness < 0.3 and sm0.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
					if not cache.has([mat, "fosco"]):
						var fz := sm0.duplicate() as StandardMaterial3D
						fz.roughness = 0.55 if cls == "interior" else 0.42
						fz.metallic_specular = 0.35
						cache[[mat, "fosco"]] = fz
					m.set_surface_override_material(i, cache[[mat, "fosco"]])
				continue
			var chave := [mat, cls]
			if not cache.has(chave):
				cache[chave] = _material_para(cls, mat)
			if cache[chave] != null:
				m.set_surface_override_material(i, cache[chave])
		if escondidas == m.mesh.get_surface_count():
			m.visible = false


## (v41) plástico (alargador do para-lama) que a lataria atravessa no modelo: desenha ele um pouco à frente
## (carros.json "plastico_na_frente": nomes dos materiais)
func _plastico_na_frente(orig: Material) -> ShaderMaterial:
	var m := _shader("res://scripts/shaders/plastico_frente.gdshader")
	var sm := orig as BaseMaterial3D
	if sm:
		m.set_shader_parameter("cor", sm.albedo_color)
		if sm.albedo_texture:
			m.set_shader_parameter("textura", sm.albedo_texture)
	return m


var luzes: LuzesCarro = null                 # (29/12) farol, milha, seta e barra limpa (só no carro que se dirige)
var _farois: Array = []                      # [material, brilho de antes] do farol e do refletor que vieram no modelo
var _luz_farol := -1.0
var _farois_des: Array[ShaderMaterial] = []  # (30/12) faróis desenhados
var _lanternas: Array[ShaderMaterial] = []   # (visual 2) lentes vermelhas: acendem mais no freio


## (29/12) o farol do modelo vinha aceso o tempo todo (branco chapado). Agora apagado ele é vidro com refletor, e só acende
## quando liga. 0 = apagado, 1 = ligado
func luz_do_farol(n: float) -> void:
	if is_equal_approx(n, _luz_farol):
		return
	_luz_farol = n
	for e in _farois:
		(e[0] as StandardMaterial3D).emission_energy_multiplier = lerpf(0.05, float(e[1]), n)
	for l in _farois_des:
		l.set_shader_parameter("aceso", 2.2 * n)
	_acender_lanternas()


## lanterna traseira: apagada, posição (farol ligado) ou freio
func _acender_lanternas() -> void:
	for m in _lanternas:
		m.set_shader_parameter("freio", 1.0 if _freando else 0.13 * maxf(_luz_farol, 0.0))
	for e in _lanternas_std:                      # (29/12) os outros carros também acendem a luz de freio
		(e[0] as StandardMaterial3D).emission_energy_multiplier = float(e[1]) * (7.0 if _freando else 1.0 + 1.6 * maxf(_luz_farol, 0.0))


## (visual 2) luz de freio: as lanternas vermelhas acendem forte
var _freando := false
func frear(sim: bool) -> void:
	if sim == _freando:
		return
	_freando = sim
	_acender_lanternas()


var _lanternas_std: Array = []            # [material, brilho apagado]
## (29/12) lente vermelha/laranja da lanterna: vinha como "vidro" e virava vidro fumê (RS6, Golf GTI, Fortuner, Ranger com a
## lanterna branca ou cinza). null = é vidro de janela mesmo
func _lente_vermelha(sm: BaseMaterial3D) -> StandardMaterial3D:
	if sm == null:
		return null
	var c := sm.albedo_color
	if c.r < 0.15 or c.b > c.r * 0.35 or c.g > c.r * 0.35:
		return null
	var laranja := c.g > c.r * 0.15
	var l := StandardMaterial3D.new()
	l.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	l.albedo_color = Color(0.85, 0.3, 0.02, 0.6) if laranja else Color(0.62, 0.01, 0.015, 0.72)
	l.roughness = 0.06
	l.metallic_specular = 0.6
	l.emission_enabled = true
	l.emission = Color(1.0, 0.4, 0.05) if laranja else Color(1.0, 0.05, 0.04)
	l.emission_energy_multiplier = 0.06 if laranja else 0.2
	if not laranja:
		_lanternas_std.append([l, 0.2])
	return l


func _lente_cor(cor: Color, luz: Color, aceso: float, claro := 0.0) -> ShaderMaterial:
	var l := _shader("res://scripts/shaders/lanterna.gdshader")
	l.set_shader_parameter("cor", cor)
	l.set_shader_parameter("cor_luz", luz)
	l.set_shader_parameter("aceso", aceso)
	l.set_shader_parameter("claro", claro)
	return l


## (30/12) farol/lanterna com o desenho do carro de verdade (ferramentas/lentes.py)
func _lente_desenhada(lado: String) -> ShaderMaterial:
	var l := _shader("res://scripts/shaders/lente_desenho.gdshader")
	l.set_shader_parameter("desenho", load("res://imagens/luzes/%s_%s.webp" % [d["id"], lado]))
	l.set_shader_parameter("relevo", load("res://imagens/luzes/%s_%s_n.webp" % [d["id"], lado]))
	if lado == "f" or lado == "p":
		l.set_shader_parameter("dianteiro", true)
		l.set_shader_parameter("cor_luz", Color(1.0, 0.95, 0.85))
		l.set_shader_parameter("aceso", 0.0)
		_farois_des.append(l)
	else:
		_lanternas.append(l)
	return l


func _material_para(cls: String, orig: Material) -> Material:
	var sm := orig as BaseMaterial3D
	if sm and sm.resource_name.ends_with("__lente_d"):
		var partes := sm.resource_name.split("__")   # TAIL__lente_d, LUZ__lente_d, TAIL__r__lente_d (ré), LUZ__p__lente_d (pisca)
		return _lente_desenhada(partes[1] if partes.size() > 2 else ("t" if partes[0] == "TAIL" else "f"))
	match cls:
		"mascara":   # fundo do farol: preto brilhante (máscara negra)
			var mk := StandardMaterial3D.new()
			mk.albedo_color = Color(0.018, 0.018, 0.022)
			mk.metallic = 0.8
			mk.roughness = 0.24
			return mk
		"refletor", "refletor_tras":   # parábola cromada; a do farol fica um pouco acesa (luz de posição)
			var rf := StandardMaterial3D.new()
			rf.albedo_color = Color(0.93, 0.94, 0.96)
			rf.metallic = 1.0
			rf.roughness = 0.07
			if cls == "refletor":
				rf.emission_enabled = true
				rf.emission = Color(1.0, 0.97, 0.92)
				rf.emission_energy_multiplier = 0.18
				_farois.append([rf, 0.9])
			return rf
		"lente":
			return _shader("res://scripts/shaders/lente.gdshader")
		"pisca":
			return _lente_cor(Color(1.0, 0.45, 0.02), Color(1.0, 0.5, 0.05), 0.04)
		"re":
			return _lente_cor(Color(0.9, 0.9, 0.92), Color(1.0, 1.0, 1.0), 0.0, 1.0)
		"lanterna" when int(d.get("visual", 1)) >= 2 or (sm != null and sm.albedo_texture == null and sm.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and sm.albedo_color.a > 0.95 and sm.albedo_color.g < 0.3):
			# (30/12) lente vermelha com desenho por dentro em todo carro sem foto na lanterna (era uma chapa laranja)
			var tl := _lente_cor(Color(0.75, 0.02, 0.03), Color(1.0, 0.06, 0.04), 0.10)
			_lanternas.append(tl)
			return tl
		"vidro":
			var verm := _lente_vermelha(sm)
			if verm:
				return verm
			var v := _shader("res://scripts/shaders/vidro.gdshader")
			v.set_shader_parameter("pbr", usa_pbr(d))
			if sm and sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and sm.albedo_color.a < 0.95:
				var c := sm.albedo_color
				v.set_shader_parameter("tinta", Color(c.r, c.g, c.b) * 0.35)
				v.set_shader_parameter("opacidade", clampf(c.a, 0.4, 0.82))
			_por_de_perto(v)
			return v
		"cromo":
			var cr := _shader("res://scripts/shaders/cromo.gdshader")
			if sm:
				var c := sm.albedo_color
				cr.set_shader_parameter("tinta", Color(c.r, c.g, c.b).lerp(Color.WHITE, 0.25))
				cr.set_shader_parameter("aspereza", clampf(sm.roughness, 0.03, 0.35))
				if sm.albedo_texture:
					cr.set_shader_parameter("textura", sm.albedo_texture)
					cr.set_shader_parameter("usa_textura", true)
			return cr
		"farol", "lanterna":
			# mantém a textura original do farol/lanterna e acende por cima
			var l: StandardMaterial3D = sm.duplicate() if sm is StandardMaterial3D else StandardMaterial3D.new()
			var cor := Color(1.0, 0.97, 0.9) if cls == "farol" else Color(1.0, 0.08, 0.1)
			if sm == null or (sm.albedo_texture == null and cls == "lanterna"):
				l.albedo_color = Color(0.5, 0.02, 0.03) if cls == "lanterna" else Color(0.95, 0.95, 1.0)
			elif cls == "lanterna" and sm.resource_name.begins_with("TAIL__TRAS_"):      # foto de farol usada atrás: pinta de vermelho
				l.albedo_color = Color(0.85, 0.1, 0.1, maxf(sm.albedo_color.a, 0.8))
			l.emission_enabled = true
			l.emission = cor
			if l.albedo_texture:
				l.emission_texture = l.albedo_texture
				l.emission_energy_multiplier = 0.9 if cls == "farol" else 1.3
			else:
				l.emission_energy_multiplier = 1.2 if cls == "farol" else 1.4
			l.roughness = minf(l.roughness, 0.15)
			if cls == "farol":
				_farois.append([l, l.emission_energy_multiplier])
				if sm and sm.resource_name in ["Gol_headlight", "Gol_cornerlight"]:
					l.albedo_color = Color(1.0, 1.0, 0.60)      # a foto do farol do G2 é azulada
				if l.albedo_texture == null:      # sem foto no farol: vidro com refletor atrás (era branco puro)
					l.albedo_color = Color(0.70, 0.72, 0.75)
					l.metallic = 0.75
					l.roughness = 0.16
			if cls == "lanterna":
				l.emission = Color(1.0, 0.03, 0.03)
				l.emission_energy_multiplier *= 0.22
				_lanternas_std.append([l, l.emission_energy_multiplier])
			return l
	return null


static var _nada_mat: ShaderMaterial
static func _nada() -> ShaderMaterial:
	if _nada_mat == null:
		_nada_mat = ShaderMaterial.new()
		var s := Shader.new()
		s.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled;\nvoid fragment() { discard; }\n"
		_nada_mat.shader = s
	return _nada_mat
