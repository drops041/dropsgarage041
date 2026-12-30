extends Node3D
class_name MapaCIC
## Mapa da Cidade Industrial (Curitiba) gerado do OpenStreetMap.
## Carrega só os blocos perto do jogador (streaming) pra rodar liso no celular,
## coloca a Drops Garage no endereço real e cria colisão de postes e árvores.

@export var alvo: Node3D
@export var pasta := "res://mapa_cic/"
@export var raio_carregar := 600.0
var so_blocos: Array = []   # (19/12) pré-teste da oficina: só esses blocos (os outros nem vêm no pacote)
@export var raio_descarregar := 800.0
@export var distancia_construcoes := 650.0
@export var distancia_arvores := 340.0
@export var distancia_postes := 230.0
@export var colocar_alvo_no_spawn := false
@export_group("Noite")
@export var luzes_dos_postes := true
@export var max_luzes := 8
@export var energia_luz := 2.2

var dados: Dictionary = {}
var drops_xf := Transform3D.IDENTITY     # frente do lote da Drops (fachada virada pra -Z local)
var drops: Node3D
var portao_e: Node3D
var portao_d: Node3D
var portao_aberto := 0.0                 # 0 fechado, 1 aberto
var portao_alvo := 0.0
var auto_portao := true
var _carregados := {}   # nome -> Node3D
var _pedidos := {}      # nome -> caminho
var _fila: Array = []   # trabalho de montar bloco, picado em pedaços (Callable) pra não travar o jogo
@export var sombras_cidade := false   # casas/árvores/postes sem sombra do sol (só o carro e as pessoas fazem sombra)
const ORCAMENTO_US := 3500
const ORCAMENTO_PERTO_US := 9000   # (v38) bloco perto do jogador ainda faltando: monta mais rápido
const MAX_PEDIDOS := 3             # (v38) quantos blocos lendo do disco ao mesmo tempo (os mais perto primeiro)
var _montando := ""                # bloco que está na fila sendo montado
var _vel := Vector3.ZERO           # velocidade do jogador (pra carregar antes o que vem pela frente)
var _p_ult := Vector3.INF
var _falta_perto := false
var _perf := OS.has_environment("DROPS_PERF")
var _perf_ult := 0
var _perf_max := 0             # tempo máximo por quadro montando blocos (3,5 ms)
var _t := 0.0
var _luzes: Array[OmniLight3D] = []
var _shader_chao: Shader
var _grao: Texture2D
var _asf_pbr: Texture2D
var _asf_grao: Texture2D
var _detalhe: Texture2D        # asfalto (R), calçada de pedrinha (G) e grama (B) de perto
var _grama: Texture2D          # (v41) foto de grama (Grass, textura que o usuário mandou)
@export var distancia_sinalizacao := 170.0
@export var distancia_nomes := 55.0
# terreno real (curvas de nível do IPPUC): grade de alturas
var _alt := PackedFloat32Array()
var _t_nx := 0
var _t_nz := 0
var _t_x0 := 0.0
var _t_z0 := 0.0
var _t_res := 2.0
var ruas_reais := {}       # (28/12) trechos refeitos pelas fotos de rua (real.json) e o que já foi montado
var _ruas_no := {}
var _asf_grande: Texture2D
var capim: Capim           # (29/12) capim 3D em volta da câmera


func _ready() -> void:
	var f := FileAccess.open(pasta + "mapa_cic.json", FileAccess.READ)
	if f == null:
		push_error("MapaCIC: não achei " + pasta + "mapa_cic.json")
		return
	dados = JSON.parse_string(f.get_as_text())
	_carregar_terreno()
	_ler_arvores()
	_ler_ruas_reais()
	_shader_chao = _criar_shader()
	if ResourceLoader.exists(pasta + "blocos/tex/grao.png"):
		_grao = load(pasta + "blocos/tex/grao.png")
	if ResourceLoader.exists(pasta + "blocos/tex/detalhe.png"):
		_detalhe = load(pasta + "blocos/tex/detalhe.png")
	if ResourceLoader.exists(pasta + "blocos/tex/asfalto_pbr.png") and Dados.grafico_alto():
		_asf_pbr = load(pasta + "blocos/tex/asfalto_pbr.png")
		_asf_grao = load(pasta + "blocos/tex/asfalto_grao.jpg")
	if ResourceLoader.exists(pasta + "blocos/tex/real/asfalto_grande.jpg"):
		_asf_grande = load(pasta + "blocos/tex/real/asfalto_grande.jpg")
	if ResourceLoader.exists(pasta + "blocos/tex/grama.jpg"):
		_grama = load(pasta + "blocos/tex/grama.jpg")
	_criar_chao_e_bordas()
	if Dados.grafico_alto() and not Dados.leve():
		capim = Capim.criar(self, _alt, _t_nx, _t_nz, _t_x0, _t_z0)
		if capim:
			add_child(capim)
	_criar_drops()
	_variantes_arvore()   # monta as árvores 3D já no carregamento (antes travava na primeira vez)
	if luzes_dos_postes:
		for i in max_luzes:
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.8, 0.55)
			l.light_energy = energia_luz
			l.omni_range = 17.0
			l.omni_attenuation = 1.3
			l.visible = false
			add_child(l)
			_luzes.append(l)
	if alvo and colocar_alvo_no_spawn:
		alvo.global_position = posicao_spawn()
	var t0 := Time.get_ticks_msec()
	_atualizar(true)
	if OS.has_environment("DROPS_TEMPO"):
		print("tempo blocos iniciais: ", Time.get_ticks_msec() - t0, " ms, ", _carregados.size(), " blocos")


# ------------------------------------------------------------------ terreno
func _carregar_terreno() -> void:
	if not dados.has("terreno"):
		return
	var t: Dictionary = dados["terreno"]
	var f := FileAccess.open(pasta + str(t["arquivo"]), FileAccess.READ)
	if f == null:
		push_warning("MapaCIC: sem terreno.bin (o chão fica plano)")
		return
	_t_nx = int(t["nx"])
	_t_nz = int(t["nz"])
	_t_x0 = float(t["x0"])
	_t_z0 = float(t["z0"])
	_t_res = float(t["res"])
	_alt = f.get_buffer(_t_nx * _t_nz * 4).to_float32_array()


## altura do chão (y) em x,z
func altura(x: float, z: float) -> float:
	if _alt.is_empty():
		return 0.0
	var fx := clampf((x - _t_x0) / _t_res, 0.0, _t_nx - 1.001)
	var fz := clampf((z - _t_z0) / _t_res, 0.0, _t_nz - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - ix
	var tz := fz - iz
	var i := iz * _t_nx + ix
	var a := lerpf(_alt[i], _alt[i + 1], tx)
	var b := lerpf(_alt[i + _t_nx], _alt[i + _t_nx + 1], tx)
	return lerpf(a, b, tz) + (0.0 if ruas_reais.is_empty() else RuaReal.degrau(ruas_reais, x, z))


func no_chao(p: Vector3, acima := 0.0) -> Vector3:
	return Vector3(p.x, altura(p.x, p.z) + acima, p.z)


# ------------------------------------------------------------------ ruas refeitas pelas fotos
func _ler_ruas_reais() -> void:
	var arq := pasta + "real.json"
	if not FileAccess.file_exists(arq):
		return
	ruas_reais = JSON.parse_string(FileAccess.get_file_as_string(arq))
	# as listas antigas (tronco, poste e luz) desses trechos saem; entram as luzes dos postes novos
	for nome in dados["blocos"]:
		var b: Dictionary = dados["blocos"][nome]
		b["obst"] = (b.get("obst", []) as Array).filter(func(o): return not RuaReal.refeito(ruas_reais, float(o[0]), float(o[1])))
		b["arvores"] = (b.get("arvores", []) as Array).filter(func(o): return not RuaReal.refeito(ruas_reais, float(o[0]), float(o[2])))
		b["luzes"] = (b.get("luzes", []) as Array).filter(func(o): return not RuaReal.refeito(ruas_reais, float(o[0]), float(o[2])))
		if ruas_reais.has("cid"):      # a Cid Campelo já tem as placas de esquina dela
			b["nomes"] = (b.get("nomes", []) as Array).filter(func(o): return not RuaReal.refeito({"cid": ruas_reais["cid"]}, float(o[0]), float(o[2])))
	for nome in ruas_reais:
		for l in ruas_reais[nome]["luzes"]:
			var q := "bloco_%d_%d" % [int((float(l[0]) - float(dados["origem"][0])) / 300.0), int((float(l[2]) - float(dados["origem"][1])) / 300.0)]
			if dados["blocos"].has(q):
				(dados["blocos"][q]["luzes"] as Array).append(l)


func _ruas_perto(p: Vector3, inicio: bool) -> void:
	for nome in ruas_reais:
		var d: Dictionary = ruas_reais[nome]
		var dist := Vector2(p.x - float(d["centro"][0]), p.z - float(d["centro"][2])).length() - float(d["raio"])
		if _ruas_no.has(nome):
			if _ruas_no[nome] != null:
				(_ruas_no[nome] as Node3D).visible = dist < distancia_construcoes
			continue
		if dist > raio_carregar:
			continue
		var arq := "res://mapa_cic/blocos/real_%s.glb" % nome
		if not ResourceLoader.exists(arq):
			_ruas_no[nome] = null
			continue
		if inicio:
			_ruas_no[nome] = RuaReal.montar(self, nome, d)
		elif ResourceLoader.load_threaded_get_status(arq) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_request(arq)
		elif ResourceLoader.load_threaded_get_status(arq) == ResourceLoader.THREAD_LOAD_LOADED:
			var tr := Medidor.ja()
			_ruas_no[nome] = RuaReal.montar(self, nome, d)
			Medidor.fim("rua " + str(nome), tr)


# ------------------------------------------------------------------ pontos do mapa
func posicao_spawn() -> Vector3:
	var sp: Dictionary = dados["spawn"]
	return Vector3(sp["pos"][0], sp["pos"][1], sp["pos"][2])


func tem(chave: String) -> bool:
	return dados.has(chave)


## transforma uma posição dada no JSON (pos + yaw) num Transform3D
func xf(chave: String) -> Transform3D:
	var d: Dictionary = dados[chave]
	return Transform3D(Basis(Vector3.UP, float(d["yaw"])), Vector3(d["pos"][0], d["pos"][1], d["pos"][2]))


# ------------------------------------------------------------------ streaming
## (29/12) a luz global da oficina só fica ligada com a câmera lá dentro ou no pátio: ligada de longe ela apagava a luz do
## céu de tudo que tem recorte e encosta nela (bloco inteiro de grade, faixa, folha), e custava placa à toa
var _gi: VoxelGI
var _gi_viu := false
func _luz_da_oficina() -> void:
	if not _gi_viu and drops:
		_gi_viu = true
		_gi = drops.find_child("LuzGlobal", true, false) as VoxelGI
	if _gi == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam:
		var l := _gi.to_local(cam.global_position).abs()
		var perto := l.x < _gi.size.x / 2.0 + 9.0 and l.z < _gi.size.z / 2.0 + 15.0 and l.y < 12.0
		if _gi.visible != perto:
			_gi.visible = perto


func _process(delta: float) -> void:
	if dados.is_empty():
		return
	_luz_da_oficina()
	var feitos := 0
	var t0 := Time.get_ticks_usec()
	if _perf:
		_perf_max = maxi(_perf_max, _perf_ult)
	var pa := _pos_alvo()
	if _p_ult != Vector3.INF and delta > 0.0:
		var v := (pa - _p_ult) / delta
		if v.length() < 120.0:   # teleporte não conta
			_vel = _vel.lerp(Vector3(v.x, 0, v.z), clampf(delta * 2.0, 0.0, 1.0))
	_p_ult = pa
	var orc := ORCAMENTO_PERTO_US if _falta_perto else ORCAMENTO_US
	while not _fila.is_empty() and Time.get_ticks_usec() - t0 < orc:
		var tf := Medidor.ja()
		(_fila.pop_front() as Callable).call()
		Medidor.fim("pedaço de %s (faltam %d)" % [_montando, _fila.size()], tf)
	if _fila.is_empty():
		_montando = ""
	# o bloco já lido mais perto do jogador é o próximo a montar (um por vez)
	var melhor := ""
	var dm := INF
	for nome in _pedidos.keys():
		var caminho: String = _pedidos[nome]
		var st := ResourceLoader.load_threaded_get_status(caminho)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			var d := _dist_bloco(nome, pa)
			if d < dm:
				dm = d
				melhor = nome
		elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			push_warning("MapaCIC: falhou " + caminho)
			_pedidos.erase(nome)
	if melhor != "" and _fila.is_empty() and feitos == 0:
		var ti := Medidor.ja()
		_instanciar(melhor, ResourceLoader.load_threaded_get(_pedidos[melhor]), true)
		Medidor.fim("bloco " + melhor, ti)
		_pedidos.erase(melhor)
		_montando = melhor
		_pedir()
	if _perf:
		_perf_ult = Time.get_ticks_usec() - t0
	_portao(delta)
	_t += delta
	if _t > 0.25:
		_t = 0.0
		_atualizar(false)
		_atualizar_luzes()


func _pos_alvo() -> Vector3:
	return alvo.global_position if is_instance_valid(alvo) else posicao_spawn()


## distância do jogador até o bloco, olhando um pouco pra frente (pra onde ele está indo)
func _dist_bloco(nome: String, p: Vector3) -> float:
	var c: Array = dados["blocos"][nome]["centro"]
	var frente := p + _vel.limit_length(45.0) * 4.0   # até ~180 m à frente
	return minf(Vector2(p.x - c[0], p.z - c[1]).length(), Vector2(frente.x - c[0], frente.z - c[1]).length() + 40.0)


var _faltando: Array = []   # blocos dentro do raio que ainda não foram pedidos, do mais perto pro mais longe

## pede pro disco os blocos que faltam, os mais perto primeiro, poucos de cada vez
func _pedir() -> void:
	var lendo := 0
	for nome in _pedidos:
		if ResourceLoader.load_threaded_get_status(_pedidos[nome]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			lendo += 1
	while lendo < MAX_PEDIDOS and not _faltando.is_empty():
		var nome: String = _faltando.pop_front()
		if _carregados.has(nome) or _pedidos.has(nome):
			continue
		var caminho: String = pasta + "blocos/" + nome + ".glb"
		ResourceLoader.load_threaded_request(caminho)
		_pedidos[nome] = caminho
		lendo += 1


func _atualizar(inicio: bool) -> void:
	var p := _pos_alvo()
	var blocos: Dictionary = dados["blocos"]
	if not ruas_reais.is_empty():
		_ruas_perto(p, inicio)
	var falta := []
	_falta_perto = false
	for nome in blocos:
		if not so_blocos.is_empty() and not so_blocos.has(nome):
			continue
		var b: Dictionary = blocos[nome]
		var d := Vector2(p.x - b["centro"][0], p.z - b["centro"][1]).length()
		var dp := _dist_bloco(nome, p)
		if minf(d, dp) < raio_carregar and not _carregados.has(nome):
			var caminho: String = pasta + "blocos/" + nome + ".glb"
			if inicio and d < 260.0:
				_instanciar(nome, load(caminho))   # (v38) só o bloco onde nasce e os colados nele: o resto vem logo depois, do mais perto pro mais longe
				continue
			if d < 260.0:
				_falta_perto = true   # o jogador já está chegando nele
			if not _pedidos.has(nome):
				falta.append([dp, nome])
		elif nome == _montando and d < 260.0:
			_falta_perto = true
		if d > raio_descarregar and _carregados.has(nome) and nome != _montando:
			var velho: Node = _carregados[nome]
			if velho.is_inside_tree():
				velho.queue_free()
			else:
				velho.free()
			_carregados.erase(nome)
	falta.sort_custom(func(x, y): return x[0] < y[0])
	_faltando = []
	for f in falta:
		_faltando.append(f[1])
	_pedir()


## espera os blocos em volta de um ponto ficarem prontos (teleporte)
func carregar_perto(p: Vector3) -> void:
	while not _fila.is_empty():
		(_fila.pop_front() as Callable).call()
	_montando = ""
	_p_ult = Vector3.INF
	_vel = Vector3.ZERO
	var blocos: Dictionary = dados["blocos"]
	for nome in blocos:
		var b: Dictionary = blocos[nome]
		var d := Vector2(p.x - b["centro"][0], p.z - b["centro"][1]).length()
		if d < 320.0 and not _carregados.has(nome):
			_instanciar(nome, load(pasta + "blocos/" + nome + ".glb"))
			_pedidos.erase(nome)


var camada_fora := 0          # (30f) camada dos blocos da rua (Leveza.FORA): as lâmpadas de dentro da Drops não olham pra eles
func _instanciar(nome: String, cena: PackedScene, aos_poucos := false) -> void:
	if cena == null or _carregados.has(nome):
		return
	var formas: Array[PackedVector3Array] = []
	var no := _do_arquivo(cena, formas)
	no.name = nome
	_carregados[nome] = no
	var b: Dictionary = dados["blocos"][nome]
	if not aos_poucos:
		add_child(no)
		for f in formas:
			_colisao(no, f)
		_preparar(no)
		_obstaculos(no, b.get("obst", []))
		_placas_nomes(no, b.get("nomes", []))
		_arvores_reais(no, b.get("arvores", []))
		return
	# longe do jogador: monta em pedaços, um pouco por quadro, e só aparece quando estiver pronto
	no.visible = false
	_fila.append(func(): if is_instance_valid(no): add_child(no))
	for f in formas:
		for k in range(0, f.size(), FACES_POR_VEZ * 3):
			_fila.append(func(): if is_instance_valid(no): _colisao(no, f.slice(k, k + FACES_POR_VEZ * 3)))
	_fila.append(func(): if is_instance_valid(no): _preparar(no))
	var obst: Array = b.get("obst", [])
	for k in range(0, obst.size(), 80):
		var parte := obst.slice(k, k + 80)
		_fila.append(func(): if is_instance_valid(no): _obstaculos(no, parte))
	_fila.append(func(): if is_instance_valid(no): _placas_nomes(no, b.get("nomes", [])))
	var arv: Array = b.get("arvores", [])
	for k in range(0, arv.size(), 150):
		var parte2 := arv.slice(k, k + 150)
		_fila.append(func(): if is_instance_valid(no): _arvores_reais(no, parte2))
	_fila.append(func(): if is_instance_valid(no): no.visible = true)


## (29/12) ENGASGO: instanciar o bloco montava a colisão inteira dele (40 mil triângulos) num quadro só, 40 ms parado. Aqui as
## malhas saem direto do arquivo e a colisão entra em pedaços, um por quadro. As árvores antigas nem são criadas
const FACES_POR_VEZ := 2500
static func _do_arquivo(cena: PackedScene, formas: Array[PackedVector3Array]) -> Node3D:
	var no := Node3D.new()
	var st := cena.get_state()
	for i in st.get_node_count():
		var nm := String(st.get_node_name(i))
		var v := {}
		for p in st.get_node_property_count(i):
			v[String(st.get_node_property_name(i, p))] = st.get_node_property_value(i, p)
		if v.has("mesh") and not nm.begins_with("Arvores"):
			var mi := MeshInstance3D.new()
			mi.name = nm
			mi.mesh = v["mesh"]
			if v.has("transform"):
				mi.transform = v["transform"]
			no.add_child(mi)
		elif v.get("shape") is ConcavePolygonShape3D:
			formas.append((v["shape"] as ConcavePolygonShape3D).get_faces())
	return no


static func _colisao(no: Node3D, faces: PackedVector3Array) -> void:
	var f := ConcavePolygonShape3D.new()
	f.set_faces(faces)
	var cs := CollisionShape3D.new()
	cs.shape = f
	var corpo := StaticBody3D.new()
	corpo.add_child(cs)
	no.add_child(corpo)


func _preparar(no: Node) -> void:
	for filho in no.find_children("*", "MeshInstance3D", true, false):
		var mi := filho as MeshInstance3D
		var n := String(mi.name)
		if camada_fora:
			mi.layers = camada_fora
		if not sombras_cidade:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if n.begins_with("Arvores"):      # (29/12) as árvores antigas do bloco (cartão e araucária) saíram: ver _arvores_reais
			mi.free()
			continue
		if n.begins_with("Postes"):
			mi.visibility_range_end = distancia_postes
			mi.visibility_range_end_margin = 20.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif n.begins_with("Construcoes"):
			mi.visibility_range_end = distancia_construcoes
		elif n.begins_with("Chao"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif n.begins_with("Sinalizacao"):
			mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED   # (29/12) o que tem recorte pegava a luz global da oficina (VoxelGI) e ficava PRETO na sombra
			mi.visibility_range_end = distancia_sinalizacao
			mi.visibility_range_end_margin = 20.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if m == null:
				continue
			if n.begins_with("Chao"):
				# chão: textura do bloco + grão fino de perto (asfalto/calçada não ficam borrados)
				var sm := ShaderMaterial.new()
				sm.shader = _shader_chao
				sm.set_shader_parameter("mapa", m.albedo_texture)
				if _grao:
					sm.set_shader_parameter("grao", _grao)
				if _detalhe:
					sm.set_shader_parameter("detalhe", _detalhe)
				if _asf_pbr:
					sm.set_shader_parameter("asfalto_pbr", _asf_pbr)
					sm.set_shader_parameter("asfalto_grao", _asf_grao)
					sm.set_shader_parameter("tem_asfalto", true)
				if _asf_grande:
					sm.set_shader_parameter("asfalto_grande", _asf_grande)
					sm.set_shader_parameter("tem_grande", true)
					sm.set_shader_parameter("asfalto_dif", load(RuaReal.PASTA + "asfalto_diff.jpg"))
					sm.set_shader_parameter("asfalto_nor", load(RuaReal.PASTA + "asfalto_nor.jpg"))
					sm.set_shader_parameter("calcada_dif", load(RuaReal.PASTA + "calcada_diff.jpg"))
					sm.set_shader_parameter("calcada_nor", load(RuaReal.PASTA + "calcada_nor.jpg"))
				if _grama:
					sm.set_shader_parameter("grama", _grama)
					sm.set_shader_parameter("tem_grama", true)
				if tem("drops_garage"):
					sm.set_shader_parameter("furo_a", Projection(xf("drops_garage").affine_inverse()))
					sm.set_shader_parameter("lim_a", Vector4(-5.15, 0.3, 4.55, 28.45))   # oficina (piso de epóxi/concreto)
					sm.set_shader_parameter("lim_a2", Vector4(4.4, 13.3, 8.15, 28.45))   # anexo (18/12 noite)
				if tem("barracao"):
					sm.set_shader_parameter("furo_b", Projection(xf("barracao").affine_inverse()))
					sm.set_shader_parameter("lim_b", Vector4(-7.9, -29.9, 7.9, -0.1))
				mi.set_surface_override_material(i, sm)
			else:
				m.vertex_color_use_as_albedo = true
				var novo: Material = null
				if not Dados.leve():
					if m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and not n.begins_with("Sinalizacao"):
						novo = RuaReal.recorte(m)
					else:
						novo = RuaReal.antigo(m.resource_name) if n.begins_with("Construcoes") else (RuaReal.faixa(m) if n.begins_with("Sinalizacao") else null)
				if novo:
					mi.set_surface_override_material(i, novo)


func _obstaculos(no: Node, lista: Array) -> void:
	if lista.is_empty():
		return
	var corpo := StaticBody3D.new()
	corpo.name = "Obstaculos"
	for o in lista:
		if _na_loja(float(o[0]), float(o[1])):
			continue
		var cs := CollisionShape3D.new()
		var cil := CylinderShape3D.new()
		cil.radius = float(o[2])
		cil.height = 5.0
		cs.shape = cil
		var yb: float = float(o[3]) if o.size() > 3 else 0.0
		cs.position = Vector3(o[0], yb + 2.5, o[1])
		corpo.add_child(cs)
	no.add_child(corpo)


## (29/12) ÁRVORES LEVES (pedido do dono: as antigas estavam bugadas): 4 espécies feitas de árvore escaneada (Poly Haven, CC0)
## por ferramentas/arvores_leves.py, ~650 triângulos cada, o mesmo modelo de perto e de longe (não troca, não pisca)
const ESPECIES := ["ficus", "sibipiruna", "extremosa", "araucaria"]
static var _variantes: Array = []
static var _variantes_feitas := false
static func _variantes_arvore() -> Array:
	if _variantes_feitas:
		return _variantes
	_variantes_feitas = true
	var pas := "res://modelos/cenario/plantas/arvores/"
	if not ResourceLoader.exists(pas + "arvores.glb"):
		return _variantes
	var cena: Node = load(pas + "arvores.glb").instantiate()
	for esp in ESPECIES:
		var mi := cena.find_child(esp, true, false) as MeshInstance3D
		if mi == null:
			continue
		var me: Mesh = mi.mesh.duplicate()
		for i in me.get_surface_count():
			if String(me.surface_get_material(i).resource_name).begins_with("folha"):
				var f := ShaderMaterial.new()
				f.shader = load("res://scripts/shaders/arvore.gdshader")
				f.set_shader_parameter("tex", load(pas + "folha_%s.png" % esp))
				f.set_shader_parameter("clara", {"ficus": 1.5, "sibipiruna": 1.45, "extremosa": 1.25, "araucaria": 1.25}[esp])
				f.set_shader_parameter("vento", 0.05 if esp == "araucaria" else 0.07)
				me.surface_set_material(i, f)
			else:
				var c := StandardMaterial3D.new()
				c.albedo_texture = load(pas + "casca_%s.jpg" % esp)
				c.albedo_color = Color(0.95, 0.9, 0.86) if esp != "araucaria" else Color(0.72, 0.6, 0.5)
				c.roughness = 0.95
				c.metallic_specular = 0.2
				me.surface_set_material(i, c)
		_variantes.append(me)
	cena.free()
	return _variantes


## põe as árvores 3D nas células do bloco (uma MultiMesh por célula e variação = poucas chamadas de desenho)
## (23/12) terreno da loja do Drafael (prédio + pátio): nem árvore nem tronco invisível lá dentro
func _na_loja(x: float, z: float) -> bool:
	if not dados.has("concessionaria"):
		return false
	var t := xf("concessionaria")
	var l := t.affine_inverse() * Vector3(x, t.origin.y, z)
	return absf(l.x) < 17.5 and l.z > -19.0 and l.z < 12.0


func _arvores_reais(no: Node, lista: Array) -> void:
	var vars := _variantes_arvore()
	if lista.is_empty() or vars.size() < ESPECIES.size():
		return
	var grupos := {}
	for q in lista:
		if _na_loja(float(q[0]), float(q[2])):
			continue
		var chave := Vector3i(int(floorf(float(q[0]) / 40.0)), int(floorf(float(q[2]) / 40.0)), int(q[5]))
		if not grupos.has(chave):
			grupos[chave] = []
		(grupos[chave] as Array).append(q)
	var raiz := Node3D.new()
	raiz.name = "ArvoresReais"
	no.add_child(raiz)
	for chave in grupos:
		var itens: Array = grupos[chave]
		var c := Vector3(itens[0][0], itens[0][1], itens[0][2])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = vars[(chave as Vector3i).z]
		mm.instance_count = itens.size()
		for i in itens.size():
			var q: Array = itens[i]
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, float(q[4])).scaled(Vector3.ONE * float(q[3])), Vector3(q[0], q[1], q[2]) - c))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.position = c
		if drops and Vector2(c.x - drops_xf.origin.x, c.z - drops_xf.origin.z).length() < 90.0:      # perto da luz global da oficina: ver _copa_sem_alfa
			mm.mesh = _copa_sem_alfa((chave as Vector3i).z)
		mmi.visibility_range_end = distancia_arvores
		mmi.visibility_range_end_margin = 15.0
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombras_cidade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(mmi)


## (29/12) o que era o defeito das árvores perto da oficina: material com ALPHA que encosta na luz global (VoxelGI) da Drops
## perde a luz do céu e fica PRETO. Essas aqui usam o mesmo desenho com discard, que não passa por isso
static var _sem_alfa := {}
static func _copa_sem_alfa(i: int) -> Mesh:
	if not _sem_alfa.has(i):
		var me: Mesh = (_variantes_arvore()[i] as Mesh).duplicate()
		for s in me.get_surface_count():
			var v := me.surface_get_material(s) as ShaderMaterial
			if v:
				var sh := Shader.new()
				var cod: String = v.shader.code
				cod = cod.replace(", alpha_to_coverage", "").replace("ALPHA = c.a * (1.0 + max(m, 0.0) * 0.28);", "if (c.a * (1.0 + max(m, 0.0) * 0.28) < 0.42) discard;")
				for l in ["ALPHA_SCISSOR_THRESHOLD = 0.42;", "ALPHA_ANTIALIASING_EDGE = 0.25;", "ALPHA_TEXTURE_COORDINATE = px;"]:
					cod = cod.replace(l, "")
				sh.code = cod
				var n := v.duplicate() as ShaderMaterial
				n.shader = sh
				me.surface_set_material(s, n)
		_sem_alfa[i] = me
	return _sem_alfa[i]


## lê onde ficam as árvores (mapa_cic/gerador/arvores.py) e tira as antigas: posição, tronco invisível e malha do bloco
func _ler_arvores() -> void:
	var arq := pasta + "arvores.json"
	var novas: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(arq)) as Dictionary)["blocos"] if FileAccess.file_exists(arq) else {}
	for nome in dados["blocos"]:
		var b: Dictionary = dados["blocos"][nome]
		var velhas := {}
		for a in b.get("arvores", []):
			velhas[Vector2i(int(roundf(float(a[0]) * 20.0)), int(roundf(float(a[2]) * 20.0)))] = true
		# tronco antigo: o que bate com uma árvore da lista ou é grosso demais pra poste (as araucárias)
		var ob: Array = (b.get("obst", []) as Array).filter(func(o): return not velhas.has(Vector2i(int(roundf(float(o[0]) * 20.0)), int(roundf(float(o[1]) * 20.0)))) and float(o[2]) < 0.2)
		var lista: Array = novas.get(nome, [])
		for a in lista:
			ob.append([a[0], a[2], [0.2, 0.14, 0.1, 0.28][int(a[5])] * float(a[3]), a[1]])
		b["arvores"] = lista
		b["obst"] = ob


## postes com placa azul de nome de rua (padrão de Curitiba), em cima da placa de PARE
static var _placa_malha: BoxMesh
static var _placa_mat: StandardMaterial3D
func _placas_nomes(no: Node, lista: Array) -> void:
	if lista.is_empty():
		return
	if _placa_malha == null:
		_placa_malha = BoxMesh.new()
		_placa_malha.size = Vector3(0.95, 0.24, 0.025)
		_placa_mat = StandardMaterial3D.new()
		_placa_mat.albedo_color = Color("14408f")
		_placa_mat.roughness = 0.4
	var raiz := Node3D.new()
	raiz.name = "NomesDeRua"
	no.add_child(raiz)
	for q in lista:
		var base := Vector3(float(q[0]), float(q[1]), float(q[2]))
		for k in 2:
			var yaw: float = float(q[3 + k * 2]) + PI / 2.0
			var nome: String = _abreviar(str(q[4 + k * 2]))
			var pl := Node3D.new()
			raiz.add_child(pl)
			pl.position = base + Vector3(0, 2.72 - k * 0.27, 0)
			pl.rotation.y = yaw
			var m := MeshInstance3D.new()
			m.mesh = _placa_malha
			m.material_override = _placa_mat
			m.position.x = 0.42
			m.visibility_range_end = distancia_nomes + 15.0
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pl.add_child(m)
			for lado in [1.0, -1.0]:
				var t := Label3D.new()
				t.text = nome
				t.font_size = 40 if nome.length() <= 22 else maxi(22, int(40.0 * 22.0 / nome.length()))
				t.pixel_size = 0.0028
				t.outline_size = 0
				t.modulate = Color.WHITE
				t.double_sided = false
				t.width = 320.0
				t.autowrap_mode = TextServer.AUTOWRAP_OFF
				t.position = Vector3(0.42, 0, 0.014 * lado)
				if lado < 0:
					t.rotation.y = PI
				t.visibility_range_end = distancia_nomes
				pl.add_child(t)


## "Rua Engenheiro Luiz Gastão Mendes Lima" -> "R. ENG. LUIZ GASTÃO MENDES LIMA" (cabe na plaquinha)
static func _abreviar(n: String) -> String:
	var t := " " + n + " "
	for par in [["Rua ", "R. "], ["Avenida ", "AV. "], ["Travessa ", "TV. "], ["Engenheiro ", "ENG. "], ["Doutor ", "DR. "],
			["Professor ", "PROF. "], ["Professora ", "PROFA. "], ["General ", "GAL. "], ["Coronel ", "CEL. "], ["Capitão ", "CAP. "],
			["Padre ", "PE. "], ["Senador ", "SEN. "], ["Deputado ", "DEP. "], ["Presidente ", "PRES. "], ["Marechal ", "MAL. "]]:
		t = t.replace(" " + par[0], " " + par[1])
	return t.strip_edges().to_upper()


func _criar_shader() -> Shader:
	var s := Shader.new()
	s.code = """
shader_type spatial;
render_mode cull_back;
#include "res://scripts/shaders/molhado.gdshaderinc"
uniform sampler2D mapa : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grao : filter_linear_mipmap, repeat_enable;
uniform sampler2D detalhe : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grama : source_color, filter_linear_mipmap_anisotropic, repeat_enable;   // (v41) foto de grama de verdade
uniform bool tem_grama = false;
// (22/12) asfalto de verdade (foto escaneada, Poly Haven): relevo da brita (RG), aspereza (B) e o grão
uniform sampler2D asfalto_pbr : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asfalto_grao : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool tem_asfalto = false;
// (28/12) asfalto velho de bairro: cinza-claro gasto, com manchas e emendas grandes (foto aérea, Poly Haven)
uniform sampler2D asfalto_grande : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool tem_grande = false;
uniform sampler2D asfalto_dif : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asfalto_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// (29/12) calçada das ruas que ainda não foram refeitas: cimento com relevo no lugar do borrão
uniform sampler2D calcada_dif : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D calcada_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// (v35) dentro da Drops e do barracão o chão do bloco some (o piso de lá fica 2-3 cm acima e brigava com ele)
uniform mat4 furo_a = mat4(0.0);
uniform vec4 lim_a = vec4(0.0);
uniform vec4 lim_a2 = vec4(0.0);
uniform mat4 furo_b = mat4(0.0);
uniform vec4 lim_b = vec4(0.0);
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
bool no_furo(mat4 f, vec4 l) {
	vec3 q = (f * vec4(wpos, 1.0)).xyz;
	return l.z > l.x && q.x > l.x && q.x < l.z && q.z > l.y && q.z < l.w;
}
void fragment() {
	if (no_furo(furo_a, lim_a) || no_furo(furo_a, lim_a2) || no_furo(furo_b, lim_b)) discard;
	vec3 c = texture(mapa, UV).rgb;
	// o que é cada pedaço do chão, pela cor da textura do bloco
	vec3 s = pow(c, vec3(1.0 / 2.2));
	float lum = dot(s, vec3(0.299, 0.587, 0.114));
	float sat = max(s.r, max(s.g, s.b)) - min(s.r, min(s.g, s.b));
	float cinza = 1.0 - smoothstep(0.035, 0.085, sat);
	float m_asf = cinza * (1.0 - smoothstep(0.30, 0.42, lum));
	float m_cal = cinza * smoothstep(0.45, 0.58, lum);
	float m_gra = smoothstep(0.015, 0.06, s.g - max(s.r, s.b));
	float dist = length(VERTEX);
	float perto = 1.0 - smoothstep(25.0, 90.0, dist);
	float medio = 1.0 - smoothstep(60.0, 220.0, dist);
	vec3 d1 = texture(detalhe, wpos.xz * 0.45).rgb;           // a cada ~2,2 m
	vec3 d2 = texture(detalhe, wpos.xz * 0.11 + vec2(0.41, 0.13)).rgb;
	float asf = mix(0.62 + d1.r * 0.76, 1.0, 0.25) * mix(0.9, 1.1, d2.r);
	float cal = 0.7 + texture(detalhe, wpos.xz * 1.1).g * 0.6;
	float gra = tem_grama ? 1.0 : 0.66 + d1.b * 0.7;
	float k = 1.0;
	k = mix(k, asf, m_asf * medio);
	k = mix(k, cal, m_cal * perto);
	k = mix(k, gra, m_gra * medio);
	float g1 = texture(grao, wpos.xz * 0.55).r;
	float g2 = texture(grao, wpos.xz * 0.11 + vec2(0.37, 0.71)).r;
	c *= mix(1.0, mix(0.86, 1.1, g1), perto * (1.0 - m_asf)) * mix(0.95, 1.04, g2) * k;
	if (tem_grama) {
		// grama de verdade: as folhinhas da foto, na cor que o bloco já tinha (a média da foto vira 1)
		vec3 gt = texture(grama, wpos.xz * 0.32).rgb / vec3(0.365, 0.454, 0.204);
		vec3 gt2 = texture(grama, wpos.xz * 0.07 + vec2(0.3, 0.6)).rgb / vec3(0.365, 0.454, 0.204);
		c = mix(c, c * clamp(mix(gt, gt2, 0.35), 0.4, 1.8), m_gra * medio);
	}
	float asp = mix(0.93, 0.8, m_asf);
	if (tem_grande && m_cal > 0.01 && dist < 120.0) {
		vec2 gc = mat2(vec2(0.6, 0.8), vec2(-0.8, 0.6)) * wpos.xz;
		float s1 = dot(texture(calcada_dif, wpos.xz / 4.5).rgb, vec3(0.333)) / 0.0467;
		float s2 = dot(texture(calcada_dif, gc / 7.9).rgb, vec3(0.333)) / 0.0467;
		c *= mix(1.0, clamp(mix(s1, s2, 0.4), 0.35, 1.7), 0.55 * m_cal * medio) * mix(1.0, 0.82, m_cal);
		vec2 rc = (texture(calcada_nor, wpos.xz / 4.5).rg * 2.0 - 1.0) * m_cal * (1.0 - smoothstep(20.0, 80.0, dist));
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(rc.x * 0.7, 0.0, -rc.y * 0.7, 0.0)).xyz);
	}
	if (tem_grande && m_asf > 0.01) {
		float mg = dot(texture(asfalto_grande, wpos.xz / 27.0, 4.6).rgb, vec3(0.333)) / 0.128;
		vec2 gi = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * wpos.xz;
		float mm = dot(texture(asfalto_grande, gi / 9.7 + vec2(0.3, 0.1), 4.0).rgb, vec3(0.333)) / 0.128;
		vec3 velho = vec3(0.200, 0.192, 0.177) * mix(1.0, mg, 1.1) * mix(1.0, mm, 0.45);
		// brita miúda e rachadura (duas escalas giradas, pra não repetir)
		float a1 = dot(texture(asfalto_dif, wpos.xz / 3.1).rgb, vec3(0.333)) / 0.107;
		float a2 = dot(texture(asfalto_dif, gi / 4.7).rgb, vec3(0.333)) / 0.107;
		velho *= mix(1.0, mix(a1, a2, 0.45), 0.5 * medio);
		c = mix(c, max(velho, vec3(0.03)), m_asf);
	}
	if (tem_asfalto && m_asf > 0.01 && dist < 70.0) {
		vec2 ua = wpos.xz * 0.42;
		vec3 pb = texture(asfalto_pbr, ua).rgb;
		float some = (1.0 - smoothstep(18.0, 70.0, dist)) * m_asf;
		c *= mix(1.0, texture(asfalto_grao, ua).r * 1.99, some * (tem_grande ? 0.0 : 0.6)) * (tem_grande ? 1.0 : mix(1.0, 1.35, m_asf));   // asfalto gasto de sol, não preto
		vec2 rel = (pb.rg * 2.0 - 1.0) * some * (tem_grande ? 0.5 : 0.85);
		if (tem_grande) {
			rel = (texture(asfalto_nor, wpos.xz / 3.1).rg * 2.0 - 1.0) * some * 0.55;
		}
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(rel.x, 0.0, -rel.y, 0.0)).xyz);
		// onde os pneus passam o asfalto é mais liso: com o sol baixo ele brilha de leve, como na rua de verdade
		asp = mix(asp, clamp(pb.b * 0.95 - (d2.r - 0.5) * 0.35, 0.42, 0.95), some);
	}
	float esp = mix(0.25, 0.42, m_asf);
	vec3 cima = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float nivel = smoothstep(0.985, 0.997, abs(dot(normalize(cross(dFdx(VERTEX), dFdy(VERTEX))), cima)));      // em ladeira a água escorre
	sujar(wpos.xz, dist, max(m_asf, m_cal), m_asf, c, asp);
	molhar(wpos.xz, (1.0 - m_gra) * mix(0.6, 1.0, m_asf), nivel * max(m_asf, 0.35), cima, c, asp, esp, NORMAL);
	ALBEDO = c;
	ROUGHNESS = asp;
	SPECULAR = esp;
}
"""
	return s


func _atualizar_luzes() -> void:
	if _luzes.is_empty():
		return
	var p := _pos_alvo()
	var perto: Array = []
	for nome in _carregados:
		for l in dados["blocos"][nome]["luzes"]:
			var v := Vector3(l[0], l[1], l[2])
			var d := v.distance_squared_to(p)
			if d < 130.0 * 130.0:
				perto.append([d, v])
	perto.sort_custom(func(a, b): return a[0] < b[0])
	var centro_drops := drops_xf * Vector3(1.5, 2.0, 21.0)
	for i in _luzes.size():
		if i < perto.size():
			_luzes[i].global_position = perto[i][1]
			_luzes[i].visible = true
			# (19/12) poste perto da Drops: a luz da rua atravessava a parede (luz sem sombra) e fazia um "sol"
			# no chão de dentro da oficina. Esses fazem sombra (a parede segura a luz); os outros continuam sem
			_luzes[i].shadow_enabled = Vector3(perto[i][1]).distance_to(centro_drops) < 26.0 and not Dados.celular()
			if Dados.celular() and Vector3(perto[i][1]).distance_to(centro_drops) < 26.0:
				_luzes[i].visible = false          # celular: sem sombra ela vazaria pra dentro da oficina
		else:
			_luzes[i].visible = false


# ------------------------------------------------------------------ Drops Garage (fachada real)
func _criar_drops() -> void:
	if not dados.has("drops_garage") or not ResourceLoader.exists(pasta + "blocos/drops_garage.glb"):
		return
	drops_xf = xf("drops_garage")
	drops = load(pasta + "blocos/drops_garage.glb").instantiate()
	drops.name = "DropsGarage"
	add_child(drops)
	drops.global_transform = drops_xf
	for mi in drops.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		# (19/12) parede de uma face só não segurava a luz que vem de fora (sombra pelos dois lados)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i) as StandardMaterial3D
			if mat:
				mat.vertex_color_use_as_albedo = true
				var real := _drops_real(mat.resource_name)
				if real:
					m.set_surface_override_material(i, real)
	# (18/12 noite) anexo: a oficina cresceu pro terreno da esquerda e ficou mais alta (gerador/drops_anexo.py)
	# (24/12) e o segundo andar (gerador/drops_andar2.py): laje, paredes, janelas, telhado e luminárias
	for arq in ["drops_anexo", "drops_andar2"]:
		if not ResourceLoader.exists(pasta + "blocos/%s.glb" % arq):
			continue
		var anexo: Node3D = load(pasta + "blocos/%s.glb" % arq).instantiate()
		anexo.name = "DropsAnexo" if arq == "drops_anexo" else "DropsAndar2"
		drops.add_child(anexo)
		for mi in anexo.find_children("*", "MeshInstance3D", true, false):
			var m2 := mi as MeshInstance3D
			if m2.mesh == null:
				continue
			m2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
			for i in m2.mesh.get_surface_count():
				var mat2 := m2.mesh.surface_get_material(i) as StandardMaterial3D
				if mat2:
					mat2.vertex_color_use_as_albedo = true
					var real2: Material = _drops_vidro() if mat2.resource_name == "vidro" else _drops_real(mat2.resource_name)
					if real2:
						m2.set_surface_override_material(i, real2)
	portao_e = drops.find_child("PortaoEsquerdo", true, false) as Node3D
	portao_d = drops.find_child("PortaoDireito", true, false) as Node3D
	# luzes da oficina (tubos brancos), da cabine e do corredor
	# (18/12 noite) pé-direito 4,5 m: luzes da oficina mais altas, com mais alcance, e 2 no anexo
	for lz in [[Vector3(1.6, 3.9, 16.8), 2.0, 10.0, Color(0.92, 0.97, 1.0)], [Vector3(3.6, 3.9, 20.5), 1.7, 9.0, Color(0.92, 0.97, 1.0)],
			[Vector3(-3.4, 2.5, 18.0), 1.4, 7.0, Color(1, 1, 1)], [Vector3(2.0, 2.6, 8.0), 0.9, 8.0, Color(1.0, 0.9, 0.75)],
			[Vector3(0.5, 3.9, 25.8), 1.7, 9.5, Color(0.92, 0.97, 1.0)],   # fundo da oficina
			[Vector3(6.4, 3.9, 18.0), 1.8, 9.0, Color(0.92, 0.97, 1.0)], [Vector3(6.4, 3.9, 24.5), 1.8, 9.0, Color(0.92, 0.97, 1.0)]]:   # anexo
		var l := OmniLight3D.new()
		l.position = lz[0]
		l.light_energy = lz[1]
		if Dados.grafico_alto() and lz[0].y > 3.0:
			# (19/12) PC: com a luz rebatida (VoxelGI) as luzes do teto ficavam fortes demais e faziam um "sol" no
			# chão logo embaixo delas. Mais fracas, sem brilho espelhado forte no epóxi e caindo mais devagar
			# (ilumina mais por igual, sem a bola clara embaixo)
			l.light_energy = lz[1] * 0.6
			l.light_specular = 0.0   # o brilho espelhado de uma luz "ponto" no piso brilhante era a bola de sol;
			# o reflexo das lâmpadas no chão e na lataria vem das sondas (com o formato de tubo de verdade)
			l.omni_attenuation = 0.7
		if Dados.grafico_alto() and lz[0] == Vector3(-3.4, 2.5, 18.0):
			l.visible = false   # (19/12) a cabine agora tem os painéis de LED: essa fazia uma bola de luz na parede
		l.omni_range = lz[2]
		l.light_color = lz[3]
		# (19/12) PC: as luzes principais do salão e a da cabine fazem sombra (macia no ULTRA)
		l.shadow_enabled = Dados.grafico_alto() and not Dados.celular() and lz[0] in [Vector3(1.6, 3.9, 16.8), Vector3(0.5, 3.9, 25.8), Vector3(-3.4, 2.5, 18.0), Vector3(6.4, 3.9, 18.0)]
		l.shadow_blur = 1.4
		l.light_size = 0.25 if Dados.grafico_ultra() else 0.0
		drops.add_child(l)
		if lz[0].y > 3.0:
			l.add_to_group("luz_salao")   # (24/12) apaga aos poucos quando a câmera está no segundo andar (não vaza pela laje)
	OficinaLuz.montar(drops)   # (19/12) lâmpadas brilhando, cabine com painéis, sondas de reflexo e luz global


## (17/12) materiais "de verdade" pra Drops: piso de epóxi com reflexo, paredes pretas de concreto pintado,
## corredor de placas de concreto. Fotos PBR em texturas/ (painted_concrete_02 da Poly Haven; concreto_parede e
## placas_concreto do pacote Auto Workshop). UVS = metros por unidade de UV de cada material no gerador.
const DROPS_UVS := {"epoxi": Vector2(3, 3), "cor": Vector2(1, 1), "reboco": Vector2(4, 4), "parede": Vector2(3.5, 2.9), "laje": Vector2(4, 4)}
## média (linear) das texturas antigas de cada material: a foto nova fica no mesmo tom
const DROPS_TOM := {"epoxi": Vector3(0.36, 0.365, 0.375), "reboco": Vector3(0.52, 0.51, 0.49), "parede": Vector3(0.677, 0.672, 0.641), "laje": Vector3(0.406, 0.393, 0.364)}
var _drops_cache := {}


## (24/12) vidro das janelas do segundo andar: dá pra ver dos dois lados e reflete um pouco
func _drops_vidro() -> StandardMaterial3D:
	var v := StandardMaterial3D.new()
	v.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	v.albedo_color = Color(0.55, 0.68, 0.72, 0.14)
	v.metallic = 0.0
	v.metallic_specular = 0.7
	v.roughness = 0.06
	return v


func _drops_real(nome: String) -> Material:
	if not DROPS_UVS.has(nome) or not ResourceLoader.exists("res://texturas/concreto_parede_diff.jpg"):
		return null
	if _drops_cache.has(nome):
		return _drops_cache[nome]
	var sm := ShaderMaterial.new()
	sm.shader = load("res://scripts/shaders/drops_real.gdshader")
	var foto := func(lado: String, arq: String, media: Vector3, metros: float, rug: float) -> void:
		sm.set_shader_parameter("tex_" + lado, load("res://texturas/%s_diff.jpg" % arq))
		sm.set_shader_parameter("arm_" + lado, load("res://texturas/%s_arm.jpg" % arq))
		sm.set_shader_parameter("nor_" + lado, load("res://texturas/%s_nor.jpg" % arq))
		sm.set_shader_parameter("media_" + lado, media)
		sm.set_shader_parameter("m_" + lado, metros)
		sm.set_shader_parameter("rug_" + lado, rug)
	var parede_m := Vector3(0.354, 0.354, 0.354)
	match nome:
		"epoxi":   # piso da oficina: epóxi cinza com brilho (reflete as luzes) e marcas de uso
			foto.call("chao", "garage_floor", Vector3(0.18, 0.18, 0.18), 3.6, 0.5)   # manchas de uso, pneu, óleo
			foto.call("par", "concreto_parede", parede_m, 2.5, 1.0)
			sm.set_shader_parameter("contraste", 0.75)
			sm.set_shader_parameter("relevo", 0.3)
		"cor":     # só as paredes/teto pretos: grafite de concreto pintado (o resto da "cor" fica igual)
			foto.call("chao", "concreto_parede", parede_m, 2.5, 1.6)
			foto.call("par", "concreto_parede", parede_m, 2.5, 1.6)
			sm.set_shader_parameter("so_escuro", true)
			sm.set_shader_parameter("contraste", 0.7)
			sm.set_shader_parameter("relevo", 0.9)
		_:         # corredor e paredes de reboco: placas de concreto no chão, concreto nas paredes
			foto.call("chao", "placas_concreto", Vector3(0.1, 0.096, 0.091), 2.4, 1.0)
			foto.call("par", "concreto_parede", parede_m, 2.5, 1.0)
			sm.set_shader_parameter("contraste", 0.8)
			sm.set_shader_parameter("relevo", 0.8)
	sm.set_shader_parameter("uvs", DROPS_UVS[nome])
	sm.set_shader_parameter("tom", DROPS_TOM.get(nome, Vector3.ONE))
	_drops_cache[nome] = sm
	return sm


## ponto local da Drops (x pra esquerda de quem olha da rua, z pra dentro do lote) -> mundo
func drops_ponto(local: Vector3) -> Vector3:
	return drops_xf * local


func drops_local(mundo: Vector3) -> Vector3:
	return drops_xf.affine_inverse() * mundo


func abrir_portao(abrir: bool) -> void:
	portao_alvo = 1.0 if abrir else 0.0


func _portao(dt: float) -> void:
	if portao_e == null:
		return
	if auto_portao and is_instance_valid(alvo):
		var lp := drops_local(alvo.global_position)
		var perto := Vector2(lp.x - 2.3, lp.z + 1.0).length() < 13.0
		portao_alvo = 1.0 if perto else 0.0
	portao_aberto = move_toward(portao_aberto, portao_alvo, dt * 0.8)
	var a := smoothstep(0.0, 1.0, portao_aberto) * deg_to_rad(96.0)
	portao_e.rotation.y = a
	portao_d.rotation.y = -a


# ------------------------------------------------------------------ chão e bordas
func _criar_chao_e_bordas() -> void:
	# o chão de verdade é a malha de cada bloco (com morro); este aqui é só uma rede de segurança lá embaixo
	var chao := StaticBody3D.new()
	chao.name = "ChaoFisico"
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	chao.add_child(cs)
	chao.position.y = -25.0 if not _alt.is_empty() else 0.0
	add_child(chao)
	var lim: Array = dados["limites"]
	var x0: float = lim[0]
	var z0: float = lim[1]
	var x1: float = lim[2]
	var z1: float = lim[3]
	var cx := (x0 + x1) / 2.0
	var cz := (z0 + z1) / 2.0
	var lx := x1 - x0
	var lz := z1 - z0
	for w in [[Vector3(cx, 50, z0 - 1), Vector3(lx + 4, 200, 2)], [Vector3(cx, 50, z1 + 1), Vector3(lx + 4, 200, 2)],
			[Vector3(x0 - 1, 50, cz), Vector3(2, 200, lz + 4)], [Vector3(x1 + 1, 50, cz), Vector3(2, 200, lz + 4)]]:
		var sb := StaticBody3D.new()
		var c := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = w[1]
		c.shape = bx
		sb.add_child(c)
		sb.position = w[0]
		add_child(sb)
