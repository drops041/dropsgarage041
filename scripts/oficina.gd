class_name Oficina
extends Node
## Oficina "de verdade" dentro da Drops (a pé, estilo RP):
##  - CABINE DE PINTURA: entrou na sala branca -> botão PINTAR -> menu de cores (o carro fica onde está)
##  - ELEVADOR PANTOGRÁFICO: estaciona o carro em cima -> SUBIR ELEVADOR
##  - PAREDE DAS RODAS: pega um jogo de rodas na parede, leva até o carro e instala roda por roda
## Coordenadas "locais" = da Drops (mapa.drops_ponto): x pra esquerda de quem olha da rua, z pra dentro do lote.

const AMARELO := Color("ffd400")
const ELEV := Vector3(-2.7, 0.0, 18.5)          # centro do elevador. (19/12) no meio da cabine e DE FRENTE: o carro
                                                 # fica comprido da rua pro fundo (antes ficava atravessado e não cabia)
const ELEV_EIXO := Vector3(0, 0, 1)              # direção do comprimento do carro em cima do elevador
const CAB_MIN := Vector2(-5.05, 13.7)            # cabine de pintura (sala branca): x, z
const CAB_MAX := Vector2(-0.35, 23.3)            # (fase 2) cabine aumentada: a parede foi 1,4 m pra dentro da oficina
const PAREDE_X := 8.18                           # parede preta da esquerda (a das rodas). (18/12 noite) era 4,58: a oficina cresceu pro terreno do lado
const RACK_Z0 := 14.2
const RACK_Z1 := 26.4                           # v31: oficina mais funda -> prateleira mais comprida
const CAIXA_SOM := Vector3(4.80, 1.42, 28.16)    # (24/12) em cima do gaveteiro vermelho, os dois na parede do fundo (no canto agora é a escada caracol)
# (antes ficava na estante da parede velha da esquerda, que saiu quando a oficina aumentou: ficava no ar no meio)
const SALA_RECUO := 0.32                         # (22/11) sala gamer 32 cm pro fundo (o sofá passava da parede da cabine)
const RAIO_RACK := 0.25
const BOTOEIRA := Vector3(-0.13, 0.0, 13.95)      # (fase 2) botoeira do elevador na parede da cabine, do lado do vão (não fica mais no meio)
## (23/12) áreas pintadas no chão (pedido do dono): cada serviço no seu lugar. [centro, tamanho x/z, nome]
const AREAS := {"funilaria": [Vector3(1.45, 0.0, 7.5), Vector2(3.0, 5.6), "FUNILARIA"],     # corredor, do lado da bancada vermelha
	"polimento": [Vector3(2.8, 0.0, 20.3), Vector2(3.1, 5.6), "POLIMENTO"]}                   # embaixo da bolinha e do triângulo
const AREA_DE := {"lixa": "funilaria", "martelo": "funilaria", "politriz": "polimento", "pistola": "cabine", "wap": "cabine"}
const SUBIDA := 0.85                             # quanto o carro sobe
const T_INSTALAR := 2.4           # (30/12) era 1,5: agora a velha sai, aparece a suspensão, e a nova entra

var m: Node                                      # main.gd
var xf := Transform3D.IDENTITY
var raiz: Node3D
var aros_rack: Array = []                        # [Node3D, id, nome, Label3D, pos_local]
var sapatas: Array[Node3D] = []
var bracos: Array = []                           # [MeshInstance3D, lado, sinal]
var altura := 0.0                                # altura atual das sapatas (0 = no chão)
var subindo := 0                                 # +1 subindo, -1 descendo, 0 parado
var carro_alto := false
var rapido: ServicoRapido        # (23/12) serviço NA MÃO ou INSTANTÂNEO (ceninha de 5 s)
var _base_carro := Transform3D.IDENTITY
var segurando := ""                              # id da roda na mão
var _na_mao: Node3D
var _mao: Node3D
var instaladas := ["", "", "", ""]
var _instalando := -1
var _t_inst := 0.0
var fora := [false, false, false, false]         # (30/12) roda tirada: fica deitada no chão do lado, e dá pra ver a bolsa e o freio
var _no_chao: Array = [null, null, null, null]
var _prev: Node3D                                # a roda nova entrando no lugar
var _mexendo_roda := false
var _acao := ""                                  # o que o botão faz agora
var _alvo_rack := -1
var _alvo_roda := -1
var _som_motor: AudioStreamPlayer3D
var _som_chave: AudioStreamPlayer3D
var barra: ProgressBar
# pintura
var pintando := false
var laje: Laje
var dina: Dinamometro                # (24/12) dinamômetro: mede os cavalos do carro
var elev: ElevadorCarro              # (24/12) plataforma que sobe com o carro pro segundo andar
var cima: SegundoAndar               # (24/12) segundo andar: luz, escada caracol e tunagem
var banco: BancoPintor
var posto: PostoFerramentas          # (23/12) pistola, lixadeira e martelinho nos cantos da cabine
var barra_aberta := false            # (23/12) barra de serviços só aparece quando chama (M)
var desm: Desmontagem                            # (fase 2) tirar/colocar portas, capô e porta-malas
var _cam_ang := 0.0
var painel_pintura: PanelContainer
var mao: PinturaMao                              # (18/12) simulador de pintura: pistola na mão
var _alvo_pintura := ""                          # (fase 2) "" = carro todo; "PFL", "PCA"... = só aquela peça
var _conteudo: VBoxContainer


func _ready() -> void:
	xf = m.mapa.drops_xf
	raiz = Node3D.new()
	raiz.name = "OficinaRP"
	add_child(raiz)
	raiz.global_transform = xf
	_elevador()
	_rack()
	_sons()
	_caixa_som()
	_sala_gamer()
	_enfeitar()
	_ui()
	# (v40) laje em cima da casa, com sinuca
	laje = Laje.new()
	laje.m = m
	laje.of = self
	raiz.add_child(laje)
	# (fase 2) desmontagem: cavalete de peças do lado do elevador
	desm = Desmontagem.new()
	desm.m = m
	desm.of = self
	raiz.add_child(desm)
	banco = BancoPintor.new(self)      # (22/12) banco de pintor, guardado no canto da cabine
	raiz.add_child(banco)
	mao = PinturaMao.new(self)
	add_child(mao)
	posto = PostoFerramentas.new(self)
	raiz.add_child(posto)
	dina = Dinamometro.new(self)
	raiz.add_child(dina)
	elev = ElevadorCarro.new(self)
	raiz.add_child(elev)
	cima = SegundoAndar.new(self)
	raiz.add_child(cima)
	rapido = ServicoRapido.new(self)
	add_child(rapido)
	_areas()


# ======================================================================= montagem
func _mat(cor: Color, metal := 0.0, aspereza := 0.6, brilho := 0.0) -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.albedo_color = cor
	s.metallic = metal
	s.roughness = aspereza
	if brilho > 0.0:
		s.emission_enabled = true
		s.emission = cor
		s.emission_energy_multiplier = brilho
	return s


func _caixa(pai: Node3D, tam: Vector3, pos: Vector3, mat: Material, giro := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = giro
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mi


func _elevador() -> void:
	var e := Node3D.new()
	e.name = "Elevador"
	e.position = ELEV
	e.rotation.y = atan2(ELEV_EIXO.x, ELEV_EIXO.z)   # o "z" do elevador vira o eixo do carro
	raiz.add_child(e)
	var aco := _mat(Color(0.16, 0.17, 0.19), 0.6, 0.45)
	var azul := _mat(Color(0.08, 0.25, 0.62), 0.3, 0.45)       # pintura do elevador
	var borracha := _mat(Color(0.05, 0.05, 0.05), 0.0, 0.9)
	var faixa := _mat(Color(1.0, 0.8, 0.05), 0.0, 0.6)
	var preto := _mat(Color(0.03, 0.03, 0.03), 0.0, 0.8)
	# faixa de segurança amarela e preta no chão em volta
	for s in [-1.0, 1.0]:
		_caixa(e, Vector3(0.1, 0.006, 4.6), Vector3(s * 1.45, 0.03, 0), faixa)
		_caixa(e, Vector3(2.9, 0.006, 0.1), Vector3(0, 0.03, s * 2.3), faixa)
	for lado in [-1.0, 1.0]:
		var x: float = lado * 0.52
		# trilho no chão (embutido: o carro passa por cima)
		_caixa(e, Vector3(0.62, 0.012, 2.1), Vector3(x, 0.03, 0), preto)
		var sap := Node3D.new()
		sap.position = Vector3(x, 0.04, 0)
		e.add_child(sap)
		_caixa(sap, Vector3(0.5, 0.07, 1.95), Vector3(0, 0.0, 0), azul)
		for z in [-0.75, 0.75]:
			_caixa(sap, Vector3(0.16, 0.05, 0.2), Vector3(0, 0.06, z), borracha)   # calços de borracha
		sapatas.append(sap)
		# tesoura (dois braços cruzados de cada lado da sapata)
		for sx in [-1.0, 1.0]:
			for sinal in [-1.0, 1.0]:
				var b := _caixa(e, Vector3(0.06, 0.07, 1.7), Vector3(x + sx * 0.2, 0.04, 0), aco)
				bracos.append([b, x + sx * 0.2, sinal])
	# comando (botoeira) preso na parede da cabine, do lado do vão por onde o carro entra; botões virados pra oficina
	var cmd := Node3D.new()
	cmd.position = BOTOEIRA
	cmd.rotation.y = PI / 2.0
	raiz.add_child(cmd)
	_caixa(cmd, Vector3(0.3, 0.42, 0.04), Vector3(0, 1.25, -0.05), aco)                      # chapa na parede
	_caixa(cmd, Vector3(0.24, 0.32, 0.12), Vector3(0, 1.25, 0.03), _mat(Color(1.0, 0.82, 0.05), 0.1, 0.5))
	_caixa(cmd, Vector3(0.05, 0.05, 0.02), Vector3(0.0, 1.32, 0.095), _mat(Color(0.1, 0.9, 0.2), 0, 0.4, 1.5))
	_caixa(cmd, Vector3(0.05, 0.05, 0.02), Vector3(0.0, 1.2, 0.095), _mat(Color(0.95, 0.1, 0.1), 0, 0.4, 1.5))
	_caixa(cmd, Vector3(0.025, 1.2, 0.025), Vector3(0.08, 0.6, -0.04), _mat(Color(0.08, 0.08, 0.08), 0.2, 0.6))   # conduíte até o chão
	_posicionar_elevador()


func _posicionar_elevador() -> void:
	for s in sapatas:
		s.position.y = 0.04 + altura
	var L := 1.7
	for b in bracos:
		var mi: MeshInstance3D = b[0]
		var h := clampf(altura, 0.0, L * 0.95)
		var ang := asin(h / L)
		mi.position = Vector3(float(b[1]), 0.04 + h / 2.0, 0)
		mi.rotation = Vector3(float(b[2]) * ang, 0, 0)


## (19/12) PAREDE DE RODAS no estilo da loja de rodas (2 Irmãos): grade de quadrados pretos, uma roda em cada.
## (29/12, "tá com muita roda repetida") agora é UMA de cada: as rodas do jogo, todas dá pra pegar, em cinco linhas ao alcance da
## mão. A grade se ajeita sozinha quando entrar roda nova; o que sobra da parede é o painel da Drops.
const GRADE_CEL := 0.70          # tamanho do quadrado
const GRADE_LINHAS := 5
const GRADE_Z0 := 14.05          # primeira coluna (centro = GRADE_Z0 + GRADE_CEL/2)
const GRADE_COMP := 11.78        # comprimento da parede que dá pra usar
const GRADE_FUNDO := 0.28        # profundidade dos quadrados
const RACK_Y0 := 0.46            # altura do meio da linha de baixo

func _rack() -> void:
	var r := Node3D.new()
	r.name = "ParedeDasRodas"
	raiz.add_child(r)
	var lista: Array = Dados.rodas()
	var preto := _mat(Color(0.025, 0.025, 0.03), 0.0, 0.55)
	var grade := _mat(Color(0.05, 0.05, 0.055), 0.35, 0.4)
	var colunas := ceili(lista.size() / float(GRADE_LINHAS))
	var cel := minf(GRADE_CEL, GRADE_COMP / colunas)
	var y0 := RACK_Y0 - cel / 2.0
	var alto := cel * GRADE_LINHAS
	var comp := cel * colunas
	var zc := GRADE_Z0 + comp / 2.0
	# fundo preto e as barras da grade (verticais e horizontais, saindo da parede)
	_caixa(r, Vector3(0.03, alto, comp), Vector3(PAREDE_X - 0.02, y0 + alto / 2.0, zc), preto)
	for i in colunas + 1:
		var z := GRADE_Z0 + i * cel
		_caixa(r, Vector3(GRADE_FUNDO, alto + 0.03, 0.03), Vector3(PAREDE_X - GRADE_FUNDO / 2.0, y0 + alto / 2.0, z), grade)
	for j in GRADE_LINHAS + 1:
		var y := y0 + j * cel
		_caixa(r, Vector3(GRADE_FUNDO, 0.03, comp + 0.03), Vector3(PAREDE_X - GRADE_FUNDO / 2.0, y, zc), grade)
	# letreiro em cima da grade
	var t := Label3D.new()
	t.text = "RODAS DROPS — ESCOLHA O JOGO"
	t.font_size = 72
	t.outline_size = 10
	t.pixel_size = 0.004
	t.modulate = AMARELO
	t.position = Vector3(PAREDE_X - 0.10, y0 + alto + 0.17, zc)
	t.rotation.y = -PI / 2.0
	r.add_child(t)
	_caixa(r, Vector3(0.05, 0.30, 5.4), Vector3(PAREDE_X - 0.055, y0 + alto + 0.17, zc), preto)      # (29/12) placa: com 5 linhas o letreiro caía em cima da janela
	_painel_rodas(r, GRADE_Z0 + comp, GRADE_Z0 + GRADE_COMP, y0, alto, preto)
	# cada uma num acabamento (preta não: some na parede preta)
	var acabamentos := [Color(0.93, 0.93, 0.94), Color(0.72, 0.74, 0.77), Color(-1, 0, 0), Color(0.34, 0.35, 0.37), Color(0.62, 0.47, 0.22)]
	var longe := {}             # (30f) pedaço da parede (4 colunas) -> [centro, rodas, {material: [pontos, normais, índices]}]
	for k in lista.size():
		var linha := GRADE_LINHAS - 1 - k / colunas          # a primeira da lista fica em cima
		var col := k % colunas
		var y := RACK_Y0 + linha * cel
		var z := GRADE_Z0 + cel * (col + 0.5)
		var pos := Vector3(PAREDE_X - 0.16, y + 0.02, z)
		var aro := _aro_modelo(str(lista[k][0]), RAIO_RACK * cel / 0.62, 0.2, acabamentos[(col + linha * 2) % acabamentos.size()])
		if aro == null:
			continue
		aro.position = pos
		aro.rotation.y = PI          # face de fora (+X do aro) virada pra dentro da oficina
		r.add_child(aro)
		_roda_longe(longe, col / 4, str(lista[k][0]), aro, acabamentos[(col + linha * 2) % acabamentos.size()])
		var nome := Label3D.new()
		nome.text = str(lista[k][1])
		nome.font_size = 26
		nome.outline_size = 6
		nome.pixel_size = 0.0021
		nome.width = 300
		nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nome.position = Vector3(PAREDE_X - GRADE_FUNDO - 0.005, y - cel / 2.0 + 0.045, z)
		nome.rotation.y = -PI / 2.0
		nome.visibility_range_end = 7.0
		r.add_child(nome)
		aros_rack.append([aro, str(lista[k][0]), str(lista[k][1]), nome, pos])
	_por_longe(r, longe)


## o pedaço de parede que a grade não usa: painel preto com a logo da Drops
func _painel_rodas(r: Node3D, z0: float, z1: float, y0: float, alto: float, preto: Material) -> void:
	var larg := z1 - z0 - 0.12
	if larg < 0.9 or not ResourceLoader.exists("res://imagens/logo_drops_limpa.png"):
		return
	var zc := z0 + 0.12 + larg / 2.0
	_caixa(r, Vector3(0.04, alto, larg), Vector3(PAREDE_X - 0.03, y0 + alto / 2.0, zc), preto)
	var logo := Sprite3D.new()
	logo.texture = load("res://imagens/logo_drops_limpa.png")
	logo.pixel_size = minf((larg - 0.3) / logo.texture.get_width(), (alto - 0.4) / logo.texture.get_height())
	logo.shaded = true
	logo.position = Vector3(PAREDE_X - 0.06, y0 + alto / 2.0, zc)
	logo.rotation.y = -PI / 2.0
	r.add_child(logo)


## um aro da loja (sem pneu), já com material de metal
var _aro_mats: Array = []
## (30f) PAREDE DE RODAS DE LONGE: eram 391 pedidos pra placa e 3 milhões de triângulos, até com você na rua. De longe cada 4
## colunas viram uma malha só (ferramentas/rodas_longe.gd); chegando a 6 m aparecem as rodas inteiras no lugar
static var LONGE_A := float(OS.get_environment("DROPS_LONGE_A")) if OS.has_environment("DROPS_LONGE_A") else 6.0
static var _libs: Array = []
func _roda_longe(longe: Dictionary, parte: int, id: String, aro: Node3D, cor: Color) -> void:
	if not Dados.grafico_alto():
		return
	if _libs.is_empty():
		for a in ["res://modelos/rodas/longe.res", "res://modelos/rodas/longe_pc.res"]:
			if ResourceLoader.exists(a):
				_libs.append(load(a))
	for lib: MeshLibrary in _libs:
		var q := lib.find_item_by_name(id)
		if q < 0:
			continue
		var e: Array = longe.get_or_add(parte, [[], {}])
		(e[0] as Array).append(aro)
		var x: Transform3D = aro.transform * (aro.get_child(0) as Node3D).transform
		var g := Transform3D(aro.transform.basis.orthonormalized(), Vector3.ZERO)
		var mats := _mats_aro(cor)
		var me := lib.get_item_mesh(q) as ArrayMesh
		for s in me.get_surface_count():
			var ar := me.surface_get_arrays(s)
			var d: Array = (e[1] as Dictionary).get_or_add(mats[int(me.surface_get_name(s))], [PackedVector3Array(), PackedVector3Array(), PackedInt32Array()])
			var v: PackedVector3Array = d[0]
			var n: PackedVector3Array = d[1]
			var ix: PackedInt32Array = d[2]
			var b := v.size()
			v.append_array(x * (ar[Mesh.ARRAY_VERTEX] as PackedVector3Array))
			n.append_array(g * (ar[Mesh.ARRAY_NORMAL] as PackedVector3Array))
			for i: int in ar[Mesh.ARRAY_INDEX]:
				ix.append(b + i)
			d[0] = v
			d[1] = n
			d[2] = ix
		return


func _por_longe(r: Node3D, longe: Dictionary) -> void:
	for p in longe:
		var me := ArrayMesh.new()
		var mats := []
		for mt in longe[p][1]:
			var ar := []
			ar.resize(Mesh.ARRAY_MAX)
			ar[Mesh.ARRAY_VERTEX] = longe[p][1][mt][0]
			ar[Mesh.ARRAY_NORMAL] = longe[p][1][mt][1]
			ar[Mesh.ARRAY_INDEX] = longe[p][1][mt][2]
			me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
			mats.append(mt)
		var mi := MeshInstance3D.new()
		mi.name = "RodasLonge%d" % p
		mi.mesh = me
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_begin = LONGE_A
		mi.visibility_range_begin_margin = 0.4
		mi.visibility_range_end = 34.0
		for i in mats.size():
			mi.set_surface_override_material(i, mats[i])
		r.add_child(mi)
		for a: Node3D in longe[p][0]:
			for g: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
				g.visibility_range_end = 0.0
				g.visibility_parent = g.get_path_to(mi)         # só aparece quando a malha de longe some


func _mats_aro(cor: Color) -> Array:
	if _aro_mats.is_empty():
		_aro_mats = [_cromo(Color(0.95, 0.95, 0.97), 0.05), _cromo(Color(0.96, 0.96, 0.98), 0.04), _mat(Color(0.35, 0.35, 0.37), 0.8, 0.4)]
	return [_aro_mats[0] if cor.r < 0.0 else _tinta_roda(cor), _aro_mats[1], _aro_mats[2]]   # cor.r < 0: cromada


func _aro_modelo(id: String, raio: float, largura: float, cor := Color(0.93, 0.93, 0.94)) -> Node3D:
	var arq := Dados.modelo("res://modelos/rodas/%s.glb" % id)
	if not ResourceLoader.exists(arq):
		return null
	var cont := Node3D.new()
	var aro: Node3D = load(arq).instantiate()
	aro.scale = Vector3(largura, raio, raio)
	cont.add_child(aro)
	# (19/12) raios pintados de branco (antes tudo cromado: na parede virava um borrão espelhado) e borda polida
	# (24/12) mesmo material pra todas: a placa desenha as rodas iguais da parede de uma vez só
	var ms := _mats_aro(cor)
	var raios: Material = ms[0]
	var borda: Material = ms[1]
	var tambor: Material = ms[2]
	for n in aro.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 30.0
		for i in mi.mesh.get_surface_count():
			var mt := mi.mesh.surface_get_material(i)
			var nm := mt.resource_name if mt else ""
			var usa := borda if nm in ["LIP", "BOLT"] else (tambor if nm == "BARREL" else raios)
			if nm == "RIM" and mt is BaseMaterial3D and (mt as BaseMaterial3D).albedo_texture:
				usa = _raios_textura(mt as BaseMaterial3D)
			mi.set_surface_override_material(i, usa)
	return cont


## raios desenhados em textura (BBS trançada): tinta prata com recorte e relevo
var _aro_tramado := {}
func _raios_textura(orig: BaseMaterial3D) -> Material:
	if _aro_tramado.has(orig):
		return _aro_tramado[orig]
	var s := ShaderMaterial.new()
	_aro_tramado[orig] = s
	s.shader = load("res://scripts/shaders/roda.gdshader")
	s.set_shader_parameter("reflexo", CarroVisual.reflexo)
	s.set_shader_parameter("forca_reflexo", CarroVisual.forca_reflexo)
	s.set_shader_parameter("tinta", Color(0.93, 0.93, 0.94))
	s.set_shader_parameter("metal", 0.2)
	s.set_shader_parameter("aspereza", 0.42)
	s.set_shader_parameter("brilho", 0.2)
	s.set_shader_parameter("pbr", Dados.grafico_alto())
	s.set_shader_parameter("usa_mascara", true)
	s.set_shader_parameter("mascara", orig.albedo_texture)
	s.set_shader_parameter("relevo", orig.normal_texture)
	return s


func _cromo(cor: Color, aspereza: float) -> Material:
	if not ResourceLoader.exists("res://scripts/shaders/cromo.gdshader"):
		return _mat(cor, 0.85, aspereza)
	var s := ShaderMaterial.new()
	s.shader = load("res://scripts/shaders/cromo.gdshader")
	s.set_shader_parameter("reflexo", CarroVisual.reflexo)
	s.set_shader_parameter("forca_reflexo", CarroVisual.forca_reflexo)
	s.set_shader_parameter("tinta", cor)
	s.set_shader_parameter("aspereza", aspereza)
	s.set_shader_parameter("pbr", Dados.grafico_alto())
	return s


## tinta de roda (branca da parede): pouco metal, reflexo de verdade no PC
var _cache_tinta := {}
func _tinta_roda(cor: Color) -> Material:
	if _cache_tinta.has(cor):
		return _cache_tinta[cor]
	var s := ShaderMaterial.new()
	_cache_tinta[cor] = s
	s.shader = load("res://scripts/shaders/roda.gdshader")
	s.set_shader_parameter("reflexo", CarroVisual.reflexo)
	s.set_shader_parameter("forca_reflexo", CarroVisual.forca_reflexo)
	s.set_shader_parameter("tinta", cor)
	s.set_shader_parameter("metal", 0.2)
	s.set_shader_parameter("aspereza", 0.42)
	s.set_shader_parameter("brilho", 0.2)
	s.set_shader_parameter("pbr", Dados.grafico_alto())
	return s


## (v33) sala gamer no fundo da oficina (modelo que o dono mandou), com colisão nos móveis
## (17/12) oficina mais realista: móveis do pacote Auto Workshop no corredor (bancada vermelha com painel de
## ferramentas, estante de pneus, prateleira com galões, tambor de óleo e pôster) + reflexo de verdade no piso.
## [grupo, posição local (encostado na parede), giro em graus]. O corredor tem 5,4 m: sobra uns 4,5 m pro carro.
const PROPS := "res://modelos/cenario/oficina_props/oficina_props.glb"
## (17/12 noite) tirada a estante de pneus perto do portão (o dono pediu)
const ENFEITES := [
	["bancada", Vector3(4.6, 0, 7.15), 180.0],
	["prateleira_vermelha", Vector3(4.6, 0, 11.0), -90.0],
	["tambor", Vector3(4.15, 0, 12.6), 0.0],
	["poster", Vector3(-0.8, 0, 5.3), 90.0],                 # na parede da casa (lado direito do corredor)
]

const MAX_LONGE := 2.6   # m: peça de um móvel mais longe que isso do centro dele é sobra do pacote

func _enfeitar() -> void:
	if not ResourceLoader.exists(PROPS):
		return
	var cena: Node3D = load(PROPS).instantiate()
	for e in ENFEITES:
		var g := cena.find_child(e[0], true, false) as Node3D
		if g == null:
			continue
		var no := g.duplicate() as Node3D
		# (17/12 noite) peças soltas que vieram longe do móvel no pacote (ex.: a "régua" que ficava no meio do
		# corredor): saem, e a caixa de colisão fica só do tamanho do móvel de verdade
		for filho in no.get_children():
			if filho is Node3D and Vector2((filho as Node3D).position.x, (filho as Node3D).position.z).length() > MAX_LONGE:
				no.remove_child(filho)
				filho.free()
		no.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(e[2])), e[1])
		no.set_meta("parado", true)      # (24/12) ninguém mexe nas peças dele: Leveza.juntar pode juntar
		raiz.add_child(no)
		# caixa de colisão do tamanho do móvel (pessoa e carro não atravessam)
		var cx := AABB()
		var primeiro := true
		for mi in no.find_children("*", "MeshInstance3D", true, false):
			var mm := mi as MeshInstance3D
			mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if e[0] == "poster" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			var a := (no.global_transform.affine_inverse() * mm.global_transform) * mm.get_aabb()
			cx = a if primeiro else cx.merge(a)
			primeiro = false
		if e[0] != "poster" and not primeiro:
			var corpo := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = cx.size
			cs.shape = bs
			cs.position = cx.get_center()
			corpo.add_child(cs)
			no.add_child(corpo)
	cena.free()
	# (19/12) as sondas de reflexo da oficina agora ficam no OficinaLuz (uma da cabine e uma do salão)


func _sala_gamer() -> void:
	var arq := "res://modelos/cenario/sala_gamer.glb"
	if not ResourceLoader.exists(arq):
		return
	var s: Node3D = load(arq).instantiate()
	raiz.add_child(s)
	s.position.z += SALA_RECUO   # (22/11) o sofá entrava na cabine de pintura: a sala toda vai um pouco pro fundo
	for gi in s.find_children("*", "GeometryInstance3D", true, false):
		(gi as GeometryInstance3D).visibility_range_end = 45.0
		(gi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# (19/12) fitas de LED vermelha/laranja/amarela debaixo da mesa: com a luz rebatida nova elas viravam um
		# "sol" no chão perto da cadeira. Continuam acesas, só bem mais fracas
		var mi := gi as MeshInstance3D
		if mi and mi.mesh:
			for i in mi.mesh.get_surface_count():
				var mt := mi.mesh.surface_get_material(i) as StandardMaterial3D
				if mt and mt.emission_enabled and mt.emission_texture == null and mt.emission.get_luminance() > 0.2:
					var fr := mt.duplicate() as StandardMaterial3D
					fr.emission_energy_multiplier = minf(mt.emission_energy_multiplier, 0.25)
					mi.set_surface_override_material(i, fr)
	var corpo := StaticBody3D.new()
	raiz.add_child(corpo)
	# [x0, x1, z0, z1, altura] em coordenadas da oficina
	for b in [[-1.71, 0.13, 23.11, 23.95, 0.62], [-0.71, 0.13, 23.92, 25.63, 0.62],   # sofá em L
			[-4.84, -3.8, 25.39, 27.5, 0.6], [-3.67, -2.77, 25.8, 26.64, 1.0],          # mesa do PC e cadeira
			[-3.51, -0.84, 27.4, 28.21, 0.47]]:                                         # rack da TV
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(b[1] - b[0], b[4], b[3] - b[2])
		cs.shape = bx
		cs.position = Vector3((b[0] + b[1]) / 2.0, b[4] / 2.0, (b[2] + b[3]) / 2.0 + SALA_RECUO)
		corpo.add_child(cs)
	# luz da TV (azul/roxa) iluminando a sala
	var luz := OmniLight3D.new()
	luz.light_color = Color(0.55, 0.45, 1.0)
	# (19/12) ficava colada na cadeira gamer (a 60 cm): fazia uma bola de luz forte no chão. Agora sai da frente
	# da TV, mais fraca e sem brilho espelhado
	luz.light_energy = 0.45
	luz.omni_range = 3.6
	luz.light_specular = 0.15
	luz.position = Vector3(-2.2, 1.15, 27.35 + SALA_RECUO)
	luz.shadow_enabled = false
	raiz.add_child(luz)


## caixa de som da oficina (música baixinha), em cima da estante do fundo
func _caixa_som() -> void:
	var cx := Node3D.new()
	cx.position = CAIXA_SOM
	cx.rotation.y = PI            # frente pra dentro da oficina (de costas pra parede)
	raiz.add_child(cx)
	var preto := _mat(Color(0.05, 0.05, 0.06), 0.1, 0.6)
	var tela := _mat(Color(0.12, 0.12, 0.13), 0.0, 0.9)
	var cone := _mat(Color(0.02, 0.02, 0.02), 0.2, 0.5)
	var amarelo := _mat(AMARELO, 0.2, 0.4, 0.6)
	_caixa(cx, Vector3(0.46, 0.62, 0.36), Vector3(0, 0.31, 0), preto)
	_caixa(cx, Vector3(0.42, 0.58, 0.01), Vector3(0, 0.31, 0.181), tela)
	for y in [0.2, 0.47]:
		var mi := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.15 if y < 0.3 else 0.07
		cy.bottom_radius = cy.top_radius
		cy.height = 0.02
		mi.mesh = cy
		mi.material_override = cone
		mi.rotation.x = PI / 2.0
		mi.position = Vector3(0, y, 0.19)
		cx.add_child(mi)
	_caixa(cx, Vector3(0.12, 0.03, 0.01), Vector3(0.12, 0.57, 0.19), amarelo)   # led
	var som := AudioStreamPlayer3D.new()             # música: fica fora do canal dos efeitos
	som.stream = load(Dados.SOM_FESTA)
	if som.stream is AudioStreamMP3:
		(som.stream as AudioStreamMP3).loop = true
	som.volume_db = -27.0      # (21/11) bem baixinho, de fundo (antes -9 dB)
	som.unit_size = 3.0
	som.max_distance = 25.0
	som.position = Vector3(0, 0.35, 0.2)
	cx.add_child(som)
	Dados.caixa_de_som(som)


## (23/12) quadrados no chão com o nome da área (FUNILARIA no corredor, POLIMENTO embaixo das luzes de formato)
func _areas() -> void:
	var tinta := _mat(Color(1.0, 0.78, 0.04), 0.0, 0.75)
	for k in AREAS:
		var c: Vector3 = AREAS[k][0]
		var t: Vector2 = AREAS[k][1]
		var a := Node3D.new()
		a.name = "area_" + k
		a.position = c + Vector3(0, CHAO_Y, 0)
		raiz.add_child(a)
		for s in [-1.0, 1.0]:
			_caixa(a, Vector3(0.1, 0.004, t.y), Vector3(s * (t.x / 2.0 - 0.05), 0, 0), tinta)
			_caixa(a, Vector3(t.x - 0.2, 0.004, 0.1), Vector3(0, 0, s * (t.y / 2.0 - 0.05)), tinta)
		# o nome no meio, de pé pra quem vem da rua, e pequeno na beirada (aparece com o carro em cima)
		for par in [[0.0, 0.0046], [-(t.y / 2.0 + 0.24), 0.0022]]:
			var l := Label3D.new()
			l.text = str(AREAS[k][2])
			l.font = load("res://fontes/Rajdhani-Bold.ttf")
			l.font_size = 150
			l.pixel_size = float(par[1])
			l.modulate = Color(1.0, 0.78, 0.04)
			l.outline_size = 0
			l.shaded = true
			l.double_sided = false
			l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
			l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			l.transform = Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)), Vector3(0, 0.004, float(par[0])))
			l.visibility_range_end = 45.0
			a.add_child(l)


const CHAO_Y := 0.026                            # tinta em cima do piso

## o carro está em cima do quadrado dessa área?
func carro_na_area(k: String) -> bool:
	if m.carro == null:
		return false
	if k == "cabine":
		return na_cabine(_centro_carro())
	var d: Vector3 = local(_centro_carro()) - (AREAS[k][0] as Vector3)
	return absf(d.x) < 1.1 and absf(d.z) < 1.9 and absf(d.y) < 2.0


## (23/12) desamassar e lixar é na FUNILARIA, polir é no POLIMENTO. avisar = diz pra onde levar o carro
func area_certa(ferr: String, avisar := true) -> bool:
	if not AREA_DE.has(ferr) or carro_na_area(AREA_DE[ferr]) or ("sem_areas" in m and m.sem_areas):
		return true
	if avisar:
		m.toast({"funilaria": "LEVA O CARRO PRO QUADRADO DA FUNILARIA (corredor, do lado da bancada)",
			"polimento": "LEVA O CARRO PRO QUADRADO DO POLIMENTO (salão, embaixo das luzes)",
			"cabine": "LEVA O CARRO PRA DENTRO DA CABINE"}[AREA_DE[ferr]], 3.0)
	return false


## pessoa/carro dentro da Drops (pra abaixar a música do jogo e ouvir o som da oficina)
func dentro(p: Vector3, z0 := 3.6) -> bool:   # (23/12) era 6: a funilaria fica no corredor
	var l := local(p)
	return l.z > z0 and l.z < 29.0 and l.x > -5.5 and l.x < 8.6 and l.y > -5.0 and l.y < (9.0 if l.z > 13.4 else 5.0)


func _sons() -> void:
	# (v33) mais baixo e mais "macio" (antes era alto e áspero)
	_som_motor = AudioStreamPlayer3D.new()
	_som_motor.bus = &"Efeitos"
	_som_motor.stream = _gerar_som(0)
	_som_motor.volume_db = -16.0
	_som_motor.unit_size = 3.0
	_som_motor.max_distance = 18.0
	_som_motor.position = ELEV
	raiz.add_child(_som_motor)
	_som_chave = AudioStreamPlayer3D.new()
	_som_chave.bus = &"Efeitos"
	_som_chave.stream = _gerar_som(1)
	_som_chave.volume_db = -15.0
	_som_chave.unit_size = 3.0
	_som_chave.max_distance = 18.0
	raiz.add_child(_som_chave)


## som feito na hora: 0 = motor hidráulico do elevador (zumbido grave e suave, em loop),
## 1 = parafusadeira (3 apertadinhas com catraca, sem chiado)
func _gerar_som(tipo: int) -> AudioStreamWAV:
	var hz := 22050
	var dur := 1.0 if tipo == 0 else 1.3
	var n := int(hz * dur)
	var b := PackedByteArray()
	b.resize(n * 2)
	var ruido := 0.0
	var ruido2 := 0.0
	for i in n:
		var t := float(i) / hz
		var v := 0.0
		if tipo == 0:
			# 60/120/180 Hz (ciclos inteiros em 1 s: o loop não estala) + chiado de óleo bem filtrado
			v = sin(t * TAU * 60.0) * 0.32 + sin(t * TAU * 120.0) * 0.14 + sin(t * TAU * 180.0) * 0.05
			v *= 0.85 + 0.15 * sin(t * TAU * 4.0)
			ruido += (randf_range(-1, 1) - ruido) * 0.03
			v += ruido * 0.5
		else:
			var k := int(t / 0.42)
			var tl := fmod(t, 0.42)
			var env := 0.0
			if k < 3 and tl < 0.3:
				env = minf(1.0, tl / 0.02) * clampf((0.3 - tl) / 0.08, 0.0, 1.0)
			var catraca := 0.55 + 0.45 * sin(t * TAU * 26.0)       # batidinhas da catraca, arredondadas
			ruido += (randf_range(-1, 1) - ruido) * 0.08
			ruido2 += (ruido - ruido2) * 0.2
			v = (sin(t * TAU * 165.0) * 0.35 + sin(t * TAU * 330.0) * 0.12 + ruido2 * 0.9) * catraca * env
		b.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 20000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = hz
	w.data = b
	if tipo == 0:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = n
	return w


func _ui() -> void:
	barra = ProgressBar.new()
	barra.show_percentage = false
	barra.custom_minimum_size = Vector2(320, 22)
	barra.visible = false
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0, 0, 0, 0.6)
	fundo.set_corner_radius_all(10)
	var cheio := StyleBoxFlat.new()
	cheio.bg_color = AMARELO
	cheio.set_corner_radius_all(10)
	barra.add_theme_stylebox_override("background", fundo)
	barra.add_theme_stylebox_override("fill", cheio)
	m.hud.add_child(barra)


# ======================================================================= estado
func local(p: Vector3) -> Vector3:
	return xf.affine_inverse() * p


func _centro_carro() -> Vector3:
	var d: Dictionary = m.dados
	return m.carro.global_transform * Vector3(0, 0, (float(d["axF"]) + float(d["axR"])) / 2.0)


## o carro está em cima do elevador (centralizado e alinhado)?
func carro_no_elevador() -> bool:
	if m.carro == null:
		return false
	var c := local(_centro_carro())
	var dz: Vector3 = xf.basis.inverse() * (m.carro.global_basis.z as Vector3)
	var lado := Vector3(ELEV_EIXO.z, 0, -ELEV_EIXO.x)
	var d := c - ELEV
	# (19/12) mais folga: o carro entra de lado pelo vão e endireita; o SUBIR ELEVADOR já centraliza e alinha
	return absf(d.dot(lado)) < 1.1 and absf(d.dot(ELEV_EIXO)) < 1.8 and absf(dz.dot(ELEV_EIXO)) > 0.8 and absf(c.y) < 1.5


func pode_entrar_no_carro() -> bool:
	if carro_alto or subindo != 0:
		m.toast("DESCE O ELEVADOR PRIMEIRO")
		return false
	return true


func na_cabine(p: Vector3) -> bool:
	var l := local(p)
	return l.x > CAB_MIN.x and l.x < CAB_MAX.x and l.z > CAB_MIN.y and l.z < CAB_MAX.y and absf(l.y) < 2.0


func _process(dt: float) -> void:
	if m.carro == null:
		if barra_elev:
			barra_elev.visible = false
		return
	_mover_elevador(dt)
	_atualizar_barra()
	if pintando or (mao and mao.ativo) or (laje and (laje.sinuca.ativo or laje.subindo)) or (cima and cima.subindo):
		_acao = ""
		_mostrar_botao()
		return
	if not m.pe or m.pessoa == null:
		_acao = ""
		_mostrar_botao()
		return
	if _mao and m.pessoa.modelo:
		_mao.rotation.y = m.pessoa.modelo.rotation.y
	_instalar(dt)
	var antes := _acao
	_escolher_acao()
	_dicas()
	_mostrar_botao()
	if antes != _acao:
		_alinhar_botoes.call_deferred()


func _mover_elevador(dt: float) -> void:
	if subindo == 0:
		return
	var alvo_h := 0.0 if subindo < 0 else _altura_sapata_carro() + SUBIDA
	altura = move_toward(altura, alvo_h, dt * 0.38)
	# o carro (a parte que aparece) sobe junto com as sapatas; a física fica no chão, travada
	m.elev_y = maxf(0.0, altura - _altura_sapata_carro())
	_posicionar_elevador()
	if is_equal_approx(altura, alvo_h):
		_som_motor.stop()
		if subindo > 0:
			carro_alto = true
		else:
			carro_alto = false
			m.elev_y = 0.0
			_travar(false)
			_conferir_jogo_incompleto()
		subindo = 0
		OficinaLuz.atualizar_reflexo()   # (19/12) o reflexo da cabine passa a mostrar o carro na altura nova


## no elevador o carro não sai do lugar (nem se alguém encostar nele)
func _travar(sim: bool) -> void:
	for p in ["axis_lock_linear_x", "axis_lock_linear_z", "axis_lock_angular_x", "axis_lock_angular_y", "axis_lock_angular_z"]:
		m.carro.set(p, sim)


## altura do assoalho do carro (onde a sapata encosta)
func _altura_sapata_carro() -> float:
	return 0.1


## (23/12) trocou de carro com o outro lá em cima: o elevador volta vazio pro chão
func baixar_ja() -> void:
	rodas_no_lugar()
	if not carro_alto and subindo == 0:
		return
	subindo = 0
	altura = 0.0
	carro_alto = false
	m.elev_y = 0.0
	if _som_motor:
		_som_motor.stop()
	_travar(false)
	_posicionar_elevador()


func _alternar_elevador() -> void:
	if subindo != 0:
		return
	if carro_alto:
		if _mexendo_roda:
			return
		if rodas_no_lugar() > 0:
			m.toast("RODAS DE VOLTA NO LUGAR", 1.6)
		subindo = -1
	else:
		if not carro_no_elevador():
			m.toast("ESTACIONA O CARRO EM CIMA DO ELEVADOR", 2.2)
			return
		# alinha o carro certinho no elevador e trava
		var c := _centro_carro()
		var d: Dictionary = m.dados
		var eixo_mundo: Vector3 = xf.basis * ELEV_EIXO
		var fwd: Vector3 = eixo_mundo if m.carro.global_basis.z.dot(eixo_mundo) > 0.0 else -eixo_mundo
		var b := Basis.looking_at(-fwd, Vector3.UP)
		var centro_mundo := xf * Vector3(ELEV.x, local(c).y, ELEV.z)
		var origem := centro_mundo - b * Vector3(0, 0, (float(d["axF"]) + float(d["axR"])) / 2.0)
		m.carro.linear_velocity = Vector3.ZERO
		m.carro.angular_velocity = Vector3.ZERO
		_base_carro = Transform3D(b, origem)
		m.carro.global_transform = _base_carro
		_travar(true)
		subindo = 1
	_som_motor.play()


# ======================================================================= o que o botão faz
func _escolher_acao() -> void:
	_acao = ""
	_alvo_rack = -1
	_alvo_roda = -1
	if _instalando >= 0:
		return
	var p: Vector3 = m.pessoa.global_position
	var l := local(p)
	if banco and banco.na_mao:
		_acao = "COLOCAR BANCO"
		return
	# 0) (v40) escada da laje e sinuca
	if laje and segurando == "":
		_acao = laje.acao(l)
		if _acao != "":
			return
	# (24/12) segundo andar: lá em cima só vale o que é de lá (as coisas do térreo ficam embaixo do mesmo ponto)
	if cima:
		_acao = cima.acao(l)
		if _acao != "" or cima.em_cima(l):
			return
	# (23/12) ferramentas: pegar/guardar no painel do canto; com ela na mão, perto do carro, o E começa o trabalho
	if posto:
		_acao = posto.acao(l)
		if _acao != "" or posto.na_mao != "" and posto._livre():
			return
	# 1) com roda na mão: instalar / devolver
	if segurando != "":
		var melhor := 9.0
		for i in 4:
			var d := p.distance_to(m.rodas_vis[i].global_position)
			if d < melhor:
				melhor = d
				_alvo_roda = i
		if melhor < 1.6 and carro_no_elevador() and carro_alto:
			_acao = "INSTALAR RODA" if m.visual.id_roda(_alvo_roda) != segurando else ""
			if _acao != "":
				return
		var no_botao := Vector2(l.x - BOTOEIRA.x, l.z - BOTOEIRA.z).length() < 0.9
		if l.x > PAREDE_X - 1.4 and l.z > RACK_Z0 - 0.8 and l.z < RACK_Z1 + 0.8 and not no_botao:
			_acao = "DEVOLVER RODA"
			return
	# 1a) (30/12) de mão vazia, do lado de uma roda com o carro no alto: tirar pra ver a suspensão, ou pôr de volta
	if segurando == "" and carro_alto and subindo == 0 and not _mexendo_roda and not (desm and desm.carregando != "") and absf(local(_centro_carro()).y - l.y) < 2.5:
		var perto := 1.0
		for i in 4:
			var q: Vector3 = m.rodas_vis[i].global_position
			var dq := Vector2(p.x - q.x, p.z - q.z).length()
			if dq < perto:
				perto = dq
				_alvo_roda = i
		if _alvo_roda >= 0:
			_acao = "COLOCAR RODA" if fora[_alvo_roda] else "TIRAR RODA"
			return
	# 1b) (fase 2) perto de uma porta / capô / porta-malas do carro no elevador, ou do cavalete: tirar, guardar, pegar, colocar
	var mesmo_andar: bool = m.carro == null or absf(local(_centro_carro()).y - l.y) < 2.5       # (24/12) o carro pode estar no segundo andar, bem em cima
	if desm and segurando == "" and (mesmo_andar or desm.carregando != ""):
		_acao = desm.acao(p)
		if _acao != "" or desm.carregando != "":
			return
	# 3) parede das rodas
	if segurando == "" and l.x > PAREDE_X - 1.4 and l.z > RACK_Z0 - 0.8 and l.z < RACK_Z1 + 0.8:
		# na coluna em frente da pessoa, na linha escolhida com ▲▼; na primeira pessoa, a roda pra onde ela olha
		var olha := Vector3(0, _linha_y, l.z)
		if m._em_1p:
			var o := local(m.cam.global_position)
			var v := local(m.cam.global_position - m.cam.global_basis.z) - o
			if v.x > 0.2:
				olha = o + v * ((PAREDE_X - 0.2 - o.x) / v.x)
		var melhor := 1.6
		for k in aros_rack.size():
			var q: Vector3 = aros_rack[k][4]
			var d := Vector2(q.z - olha.z, (q.y - olha.y)).length()
			if d < melhor:
				melhor = d
				_alvo_rack = k
		if _alvo_rack >= 0:
			_acao = "PEGAR " + str(aros_rack[_alvo_rack][2]).to_upper()
			return
	# 4) elevador: (v37) só no botão (a botoeira amarela do lado do elevador)
	if Vector2(l.x - BOTOEIRA.x, l.z - BOTOEIRA.z).length() < 1.3 and subindo == 0:
		if carro_alto:
			_acao = "DESCER ELEVADOR"
		elif carro_no_elevador():
			_acao = "SUBIR ELEVADOR"


var _linha_y := RACK_Y0 + GRADE_CEL            # altura da linha escolhida (começa na do meio, na altura da mão)


## (v37) dica que aparece só na primeira vez que a pessoa chega em cada coisa
func _dicas() -> void:
	var p: Vector3 = m.pessoa.global_position
	var l := local(p)
	if cima and cima.em_cima(l):
		cima.dicas(l)
		return
	if l.x > PAREDE_X - 1.4 and l.z > RACK_Z0 - 0.8 and l.z < RACK_Z1 + 0.8:
		_dica("rodas", "PAREDE DAS RODAS: escolha o jogo e aperte PEGAR. A seta ▲▼ troca de linha (na primeira pessoa é só olhar pra ela).\nDepois suba o carro no elevador e instale roda por roda.")
	elif carro_no_elevador() and Vector2(l.x - ELEV.x, l.z - ELEV.z).length() < 3.6:
		_dica("elevador", "ELEVADOR: o carro tem que estar em cima das sapatas azuis.\nVá até o BOTÃO AMARELO do lado pra subir ou descer.")
	elif na_cabine(p) and segurando == "":
		_dica("ferramentas", "CABINE: lavagem e pintura. A WAP fica no canto do fundo e a PISTOLA no canto da entrada.\nPega com E, chega no carro e E de novo.")
	elif Vector2(l.x - 1.45, l.z - 7.5).length() < 3.2 and segurando == "":
		_dica("funilaria", "FUNILARIA: para o carro no quadrado. O MARTELINHO e a LIXADEIRA ficam em cima da bancada.\nPega com E, chega no carro e E de novo: NA MÃO ou INSTANTÂNEO.")
	elif Vector2(l.x - ElevadorCarro.CAIXA_BAIXO.x, l.z - ElevadorCarro.CAIXA_BAIXO.z).length() < 2.2 and l.y < 1.5 and segurando == "":
		_dica("elev", "ELEVADOR DE CARRO: leva pro 2º ANDAR, onde fica a TUNAGEM. De carro: para no salão e aperta G.\nA pé: E no botão amarelo do poste, ou sobe pela escada caracol do canto.")
	elif Vector2(l.x - 2.8, l.z - 20.3).length() < 3.2 and segurando == "":
		_dica("polimento", "POLIMENTO: carro pintado vem pra cá. A POLITRIZ fica no CARRINHO do lado, atrás do sofá.")


func _dica(chave: String, texto: String) -> void:
	if Dados.dicas.has(chave) or OS.has_environment("DROPS_TESTE"):
		return
	Dados.dicas[chave] = true
	Dados.salvar()
	m.toast(texto, 6.0)


func _mostrar_botao() -> void:
	var b: Button = m.botoes.get("acao")
	if b == null:
		return
	b.visible = _acao != ""
	b.text = _acao
	var bb: Button = m.botoes.get("banco")
	if bb and banco:
		bb.visible = m.pe and not banco.na_mao and banco.perto() and not m.pessoa.ocupado()
	var trocar: Button = m.botoes.get("acao_linha")
	if trocar:
		trocar.visible = _acao.begins_with("PEGAR") and _alvo_rack >= 0 and not m._em_1p
	for k in aros_rack.size():
		var sel := k == _alvo_rack
		var lb: Label3D = aros_rack[k][3]
		lb.modulate = AMARELO if sel else Color.WHITE
		(aros_rack[k][0] as Node3D).scale = Vector3.ONE * (1.12 if sel else 1.0)


## os botões de baixo (ação + entrar no carro) ficam encostados no canto direito, qualquer que seja o texto
func _alinhar_botoes() -> void:
	m._alinhar_pe()


func trocar_linha() -> void:
	var alturas := []
	for a in aros_rack:
		var y := snappedf((a[4] as Vector3).y, 0.01)
		if not alturas.has(y):
			alturas.append(y)
	alturas.sort()
	for y in alturas:                                   # sobe uma; na de cima volta pra de baixo
		if y > _linha_y + 0.2:
			_linha_y = y
			return
	_linha_y = alturas[0]


func interagir() -> void:
	if _acao == "":
		return
	if _acao == "COLOCAR BANCO":
		banco.colocar()
	elif _acao == "TIRAR RODA":
		tirar_roda(_alvo_roda)
	elif _acao == "COLOCAR RODA":
		por_roda(_alvo_roda)
	elif cima and cima.e_minha(_acao):
		cima.fazer(_acao)
	elif posto and posto.e_minha(_acao):
		posto.fazer(_acao)
	elif _acao in ["SUBIR NA LAJE", "DESCER DA LAJE", "JOGAR SINUCA"]:
		laje.fazer(_acao)
	elif _acao.begins_with("TIRAR ") or _acao.begins_with("COLOCAR ") or _acao.begins_with("GUARDAR ") \
			or (_acao.begins_with("PEGAR ") and desm and desm._alvo != "" and _alvo_rack < 0):
		desm.fazer(_acao)
	elif _acao == "SUBIR ELEVADOR" or _acao == "DESCER ELEVADOR":
		_alternar_elevador()
	elif _acao.begins_with("PEGAR") and _alvo_rack >= 0:
		_pegar(_alvo_rack)
	elif _acao == "DEVOLVER RODA":
		_soltar()
	elif _acao == "INSTALAR RODA" and _alvo_roda >= 0:
		_instalando = _alvo_roda
		_t_inst = 0.0
		_som_chave.global_position = m.rodas_vis[_alvo_roda].global_position
		_som_chave.play()


# ======================================================================= rodas
func _pegar(k: int) -> void:
	_soltar()
	segurando = str(aros_rack[k][1])
	(aros_rack[k][0] as Node3D).visible = false
	_na_mao = _aro_modelo(segurando, 0.33, 0.22)
	if _na_mao:
		# carrega na frente do peito (gira junto com o personagem)
		_mao = Node3D.new()
		m.pessoa.add_child(_mao)
		_mao.add_child(_na_mao)
		_na_mao.position = Vector3(0, 1.0, 0.42)
		_na_mao.rotation.y = -PI / 2.0     # face pra frente
	m.pessoa.carregando = true
	m.toast("PEGOU: " + str(aros_rack[k][2]).to_upper() + " — LEVA ATÉ O CARRO", 2.4)


func _soltar() -> void:
	if segurando == "":
		return
	for a in aros_rack:
		if a[1] == segurando:
			(a[0] as Node3D).visible = true
	if _mao:
		_mao.queue_free()
		_mao = null
	_na_mao = null
	segurando = ""
	m.pessoa.carregando = false


func _instalar(dt: float) -> void:
	if _instalando < 0:
		barra.visible = false
		return
	var i := _instalando
	var roda: Node3D = m.rodas_vis[i]
	if m.pessoa.global_position.distance_to(roda.global_position) > 2.2 or not carro_alto:
		_instalando = -1
		_som_chave.stop()
		barra.visible = false
		_desfazer_troca(i)
		m.toast("SAIU DE PERTO: NÃO INSTALOU")
		return
	_t_inst += dt
	_mostrar_troca(i, _t_inst / T_INSTALAR)
	barra.visible = true
	barra.value = _t_inst / T_INSTALAR * 100.0
	var tela := m.get_viewport().get_visible_rect().size
	barra.position = Vector2((tela.x - barra.size.x) / 2.0, tela.y * 0.62)
	if _t_inst >= T_INSTALAR:
		# (modo história) cada roda é 1/4 do jogo (aro 16 pra baixo R$ 1 mil, 17-22 R$ 6 mil, 23+ R$ 10 mil)
		var custo_r := int(Dados.custo_roda(int(Dados.cfg().get("aro", 15))) / 4)
		if not Dados.pagar(custo_r):
			_instalando = -1
			barra.visible = false
			_desfazer_troca(i)
			m.toast("SEM DINHEIRO: a roda custa " + Dados.reais(custo_r), 2.0)
			return
		_desfazer_troca(i)
		_trocar_roda(i, segurando)
		_tirar_do_chao(i)
		if _na_mao:
			_na_mao.visible = true
		instaladas[i] = segurando
		_instalando = -1
		barra.visible = false
		# v32: cada roda fica salva na hora (descer o elevador não desfaz mais nada)
		var rs: Array = []
		for k in 4:
			rs.append(m.visual.id_roda(k))
		rs[i] = segurando
		var feitas := 0
		for r in rs:
			if r == segurando:
				feitas += 1
		if feitas >= 4:
			Dados.mudar("roda", segurando)        # jogo completo: vira o "roda" normal
		else:
			Dados.mudar("rodas", rs)
		m.cfg = Dados.cfg()
		m.visual.c = m.cfg
		if feitas >= 4:
			var nome := segurando
			for a in aros_rack:
				if a[1] == segurando:
					nome = str(a[2])
					(a[0] as Node3D).visible = true
			if _mao:
				_mao.queue_free()
				_mao = null
			_na_mao = null
			segurando = ""
			m.pessoa.carregando = false
			instaladas = ["", "", "", ""]
			m.toast("JOGO %s INSTALADO! PODE DESCER O ELEVADOR" % nome.to_upper(), 3.0)
		else:
			m.toast("RODA %d DE 4 INSTALADA (JÁ FICA SALVA)" % feitas, 1.6)


## (30/12) TROCA QUE DÁ PRA VER: a roda velha escorrega pra fora, sobra o cubo com a bolsa e o freio, e a nova entra girando
func _lado(i: int) -> float:
	return -1.0 if i % 2 == 0 else 1.0


func _mostrar_troca(i: int, k: float) -> void:
	var velha: Node3D = m.rodas_vis[i]
	var d := velha.get_child(0) as Node3D
	if not fora[i]:
		var sai := clampf(k / 0.32, 0.0, 1.0)
		d.position.x = _lado(i) * 0.42 * sai * sai
		velha.visible = k < 0.34
	if k > 0.46:
		if _prev == null:
			var c_antes: Dictionary = m.visual.c
			var c2: Dictionary = c_antes.duplicate()
			c2["roda"] = segurando
			m.visual.c = c2
			_prev = m.visual.nova_roda(_lado(i), -1, i < 2)
			m.visual.c = c_antes
			m.corpo_vis.add_child(_prev)
			if _na_mao:
				_na_mao.visible = false
		_prev.transform = velha.transform
		var entra := 1.0 - clampf((k - 0.46) / 0.34, 0.0, 1.0)
		var dp := _prev.get_child(0) as Node3D
		dp.position.x = _lado(i) * 0.42 * entra * entra
		(dp.get_child(0) as Node3D).rotation.x = entra * 2.2


func _desfazer_troca(i: int) -> void:
	if is_instance_valid(_prev):
		_prev.queue_free()
	_prev = null
	if _na_mao:
		_na_mao.visible = true
	var velha: Node3D = m.rodas_vis[i]
	(velha.get_child(0) as Node3D).position.x = 0.0
	velha.visible = not fora[i]


## tira a roda e deita ela no chão, do lado do carro
func tirar_roda(i: int) -> void:
	if i < 0 or fora[i] or _mexendo_roda:
		return
	_mexendo_roda = true
	var r: Node3D = m.rodas_vis[i]
	_som_chave.global_position = r.global_position
	_som_chave.play()
	var tw := create_tween()
	tw.tween_interval(0.7)
	tw.tween_property(r.get_child(0), "position:x", _lado(i) * 0.45, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		_mexendo_roda = false
		if not is_instance_valid(r) or m.rodas_vis[i] != r:
			return
		(r.get_child(0) as Node3D).position.x = 0.0
		r.visible = false
		fora[i] = true
		var n: Node3D = m.visual.nova_roda(_lado(i), i)
		var q := local(r.global_position + m.carro.global_basis.x.normalized() * _lado(i) * 0.62)
		raiz.add_child(n)
		n.position = Vector3(q.x, m.visual.largura(i < 2) * 0.5 + 0.03, q.z)
		n.rotation.z = PI / 2.0 * _lado(i)              # deitada, de face pra cima
		(n.get_child(0) as Node3D).rotation = Vector3.ZERO
		(n.get_child(0) as Node3D).position = Vector3.ZERO
		_no_chao[i] = n
		_dica("suspensao", "Olha a SUSPENSÃO: com a bolsa de ar instalada dá pra abrir o app DROPS AIR daqui mesmo e ver ela encher e murchar."))


func por_roda(i: int) -> void:
	if i < 0 or not fora[i] or _mexendo_roda:
		return
	_mexendo_roda = true
	var r: Node3D = m.rodas_vis[i]
	_tirar_do_chao(i)
	r.visible = true
	var d := r.get_child(0) as Node3D
	d.position.x = _lado(i) * 0.45
	_som_chave.global_position = r.global_position
	_som_chave.play()
	var tw := create_tween()
	tw.tween_property(d, "position:x", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.5)
	tw.tween_callback(func(): _mexendo_roda = false)


func _tirar_do_chao(i: int) -> void:
	fora[i] = false
	if is_instance_valid(_no_chao[i]):
		_no_chao[i].queue_free()
	_no_chao[i] = null


## vai descer o carro (ou trocou de carro): nenhuma roda fica pra trás
func rodas_no_lugar() -> int:
	var n := 0
	for i in 4:
		if fora[i]:
			n += 1
			if i < m.rodas_vis.size() and is_instance_valid(m.rodas_vis[i]):
				m.rodas_vis[i].visible = true
		_tirar_do_chao(i)
	return n


## troca o aro de uma roda só (as outras ficam como estão até terminar o jogo)
func _trocar_roda(i: int, id: String) -> void:
	var velho: Node3D = m.rodas_vis[i]
	var lado := -1.0 if i % 2 == 0 else 1.0
	var c_antes: Dictionary = m.visual.c
	var c2: Dictionary = c_antes.duplicate()
	c2["roda"] = id
	m.visual.c = c2
	var nova: Node3D = m.visual.nova_roda(lado, -1, i < 2)
	m.visual.c = c_antes
	m.corpo_vis.add_child(nova)
	nova.transform = velho.transform
	velho.queue_free()
	m.rodas_vis[i] = nova


## desceu o elevador: o que foi instalado fica (já está salvo roda por roda)
func _conferir_jogo_incompleto() -> void:
	instaladas = ["", "", "", ""]


# ======================================================================= pintura
func abrir_pintura(secao := "pintura") -> void:
	if m.carro == null:
		return
	_secao = secao
	if desm and desm.carregando != "" and secao != "pecas":
		desm.guardar_ja()   # peça na mão vai pro cavalete antes de abrir o menu
	if m.pessoa.global_position.distance_to(m.carro.global_position) > 30.0:
		m.toast("TRAZ O CARRO PRA OFICINA PRA PINTAR", 2.2)
		return
	pintando = true
	# começa olhando do lado de onde você está (da cabine pro carro)
	var de: Vector3 = m.pessoa.global_position - _centro_carro()
	_cam_ang = atan2(de.x, de.z) - 0.8
	_cam_alt = 1.0
	if painel_pintura == null:
		_montar_painel()
	painel_pintura.visible = true
	_tit_painel.text = str(SECOES.get(_secao, ["CABINE DE PINTURA"])[0])
	_encher_painel()
	_int_yaw = 0.0
	_int_pitch = -0.3
	_modo_interior(_secao == "interior")
	m.pe_botoes.visible = false
	m.stick.visible = false
	m.partes_box.visible = false


var _boneco_some := false

func fechar_pintura() -> void:
	if _boneco_some:
		_boneco_some = false
		m.pessoa.corpo_visivel(not m._em_1p)
	OficinaLuz.atualizar_reflexo()   # (19/12) cor/roda nova aparece no reflexo do piso e das paredes da cabine
	pintando = false
	if _secao == "interior":
		_modo_interior(false)
	if painel_pintura:
		painel_pintura.visible = false
	m._estilo_ar()


func _montar_painel() -> void:
	painel_pintura = PanelContainer.new()
	var e := StyleBoxFlat.new()
	e.bg_color = Color(0.04, 0.04, 0.06, 0.88)
	e.border_color = AMARELO
	e.set_border_width_all(3)
	e.set_corner_radius_all(14)
	e.content_margin_left = 18
	e.content_margin_right = 18
	e.content_margin_top = 14
	e.content_margin_bottom = 14
	painel_pintura.add_theme_stylebox_override("panel", e)
	m.hud.add_child(painel_pintura)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	painel_pintura.add_child(v)
	var tit := Label.new()
	tit.text = "CABINE DE PINTURA"
	tit.add_theme_font_size_override("font_size", 28)
	tit.add_theme_color_override("font_color", AMARELO)
	v.add_child(tit)
	_tit_painel = tit
	var rol := ScrollContainer.new()
	_rol = rol
	rol.custom_minimum_size = Vector2(420, 430)
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rol)
	_conteudo = VBoxContainer.new()
	_conteudo.add_theme_constant_override("separation", 8)
	_conteudo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(_conteudo)
	var pronto := Button.new()
	pronto.text = "PRONTO"
	pronto.focus_mode = Control.FOCUS_NONE
	pronto.custom_minimum_size = Vector2(0, 60)
	pronto.add_theme_font_size_override("font_size", 24)
	var sp := StyleBoxFlat.new()
	sp.bg_color = AMARELO
	sp.set_corner_radius_all(10)
	pronto.add_theme_stylebox_override("normal", sp)
	pronto.add_theme_stylebox_override("hover", sp)
	pronto.add_theme_stylebox_override("pressed", sp)
	pronto.add_theme_color_override("font_color", Color.BLACK)
	pronto.add_theme_color_override("font_hover_color", Color.BLACK)
	pronto.add_theme_color_override("font_pressed_color", Color.BLACK)
	pronto.pressed.connect(fechar_pintura)
	v.add_child(pronto)
	painel_pintura.position = Vector2(24, 112)


func _titulo(t: String) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", AMARELO)
	_conteudo.add_child(l)


func _encher_painel() -> void:
	for n in _conteudo.get_children():
		n.queue_free()
	var c := Dados.cfg()
	match _secao:
		"rodas":
			_encher_rodas(c)
			return
		"interior":
			_encher_interior(c)
			return
		"funilaria":
			_encher_funilaria()
			return
		"pecas":
			_encher_pecas()
			return
	# (fase 2) o que pintar: o carro todo ou uma peça só (porta de outra cor, capô...)
	var v: CarroVisual = m.visual
	var ids := []
	for id in v.pecas:
		if v.tem_peca(id):
			ids.append(id)
	if not ids.has(_alvo_pintura):
		_alvo_pintura = ""
	var cp: Dictionary = c.get("cores_pecas", {})
	if not ids.is_empty():
		_titulo("O que pintar")
		var gp := GridContainer.new()
		gp.columns = 2
		gp.add_theme_constant_override("h_separation", 8)
		gp.add_theme_constant_override("v_separation", 8)
		_conteudo.add_child(gp)
		for id in [""] + ids:
			var b := Button.new()
			b.text = "CARRO TODO" if id == "" else v.nome_peca(id)
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(0, 46)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_font_size_override("font_size", 15)
			var marcado: bool = id == _alvo_pintura
			var s: StyleBoxFlat = m._estilo(AMARELO if marcado else Color(0.1, 0.1, 0.12, 0.9), AMARELO if marcado else Color(1, 1, 1, 0.25))
			if id != "" and cp.has(id) and not marcado:
				s.border_color = Color(str(cp[id]))   # peça com cor própria: borda da cor dela
				s.set_border_width_all(3)
			b.add_theme_stylebox_override("normal", s)
			b.add_theme_stylebox_override("hover", s)
			b.add_theme_color_override("font_color", Color.BLACK if marcado else Color.WHITE)
			b.pressed.connect(func(): _alvo_pintura = id; _encher_painel())
			gp.add_child(b)
	_servico(v)
	if _alvo_pintura != "":
		_titulo("Cor: " + v.nome_peca(_alvo_pintura).to_lower())
		_cores(Dados.CORES_TINTA, "peca:" + _alvo_pintura, str(cp.get(_alvo_pintura, c["cor"])))
		var igual := Button.new()
		igual.text = "IGUAL AO RESTO DO CARRO"
		igual.focus_mode = Control.FOCUS_NONE
		igual.custom_minimum_size = Vector2(0, 46)
		igual.add_theme_font_size_override("font_size", 16)
		igual.pressed.connect(_mudar.bind("peca:" + _alvo_pintura, ""))
		_conteudo.add_child(igual)
		return   # acabamento é do carro todo: aparece só no "CARRO TODO"
	_titulo("Cor")
	_cores(Dados.CORES_TINTA, "cor", str(c["cor"]))
	_titulo("Acabamento")
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	_conteudo.add_child(g)
	for o in Dados.ACABAMENTOS:
		var b := Button.new()
		b.text = o[1]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 50)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 17)
		var marcado: bool = o[0] == str(c.get("acabamento", "metal"))
		var s: StyleBoxFlat = m._estilo(AMARELO if marcado else Color(0.1, 0.1, 0.12, 0.9), AMARELO if marcado else Color(1, 1, 1, 0.25))
		b.add_theme_stylebox_override("normal", s)
		b.add_theme_stylebox_override("hover", s)
		b.add_theme_color_override("font_color", Color.BLACK if marcado else Color.WHITE)
		b.pressed.connect(_mudar.bind("acabamento", o[0]))
		g.add_child(b)
	if c.get("acabamento", "") in ["perola", "camaleao"]:
		_titulo("Cor do reflexo")
		_cores(Dados.CORES2, "cor2", str(c.get("cor2", "")))


# ======================================================================= (18/12) menu do elevador (tipo CSR2)
## carro em cima do elevador e você do lado dele: aparece uma barra embaixo pra escolher o que fazer
const SECOES := {"pintura": ["CORES E ACABAMENTO"], "rodas": ["RODAS"], "interior": ["INTERIOR"],
	"funilaria": ["FUNILARIA"], "pecas": ["PEÇAS (PORTAS, CAPÔ, TAMPA)"]}
var _secao := "pintura"
var _tit_painel: Label
var barra_elev: PanelContainer
var _btn_elev: Button
var _ico_subir: Texture2D = load("res://imagens/icones/subir.svg")
var _ico_descer: Texture2D = load("res://imagens/icones/descer.svg")

func _montar_barra() -> void:
	barra_elev = PanelContainer.new()
	var e := StyleBoxFlat.new()
	e.bg_color = Color(0.03, 0.03, 0.05, 0.86)
	e.border_color = AMARELO
	e.border_width_top = 3
	e.set_corner_radius_all(12)
	e.content_margin_left = 6
	e.content_margin_right = 6
	e.content_margin_top = 5
	e.content_margin_bottom = 5
	barra_elev.add_theme_stylebox_override("panel", e)
	m.hud.add_child(barra_elev)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 5)
	barra_elev.add_child(hb)
	# (18/12 noite) ícones no lugar dos textos grandes: [id, ícone, nome pequeno, dica]
	var itens := [["pintura", "cores", "CORES", "Cores e acabamento"],
		["rodas", "rodas", "RODAS", "Cor das rodas"], ["interior", "interior", "INTERIOR", "Cor do interior"],
		["funilaria", "funilaria", "FUNILARIA", "Lavar, lixar, desamassar e polir"], ["pecas", "pecas", "PEÇAS", "Tirar e colocar portas, capô e tampa"],
		["elevador", "subir", "ELEVADOR", "Subir / descer o elevador"]]
	for it in itens:
		var b := Button.new()
		b.text = it[2]
		b.tooltip_text = it[3]
		b.icon = load("res://imagens/icones/%s.svg" % it[1])
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_constant_override("icon_max_width", 30)
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(62, 54)
		b.add_theme_font_size_override("font_size", 10)
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.11, 0.11, 0.13, 0.95)
		s.border_color = Color(1, 1, 1, 0.18)
		s.set_border_width_all(1)
		s.set_corner_radius_all(8)
		var sh: StyleBoxFlat = s.duplicate()
		sh.bg_color = Color(0.2, 0.18, 0.05, 0.95)
		sh.border_color = AMARELO
		b.add_theme_stylebox_override("normal", s)
		b.add_theme_stylebox_override("hover", sh)
		b.add_theme_stylebox_override("pressed", sh)
		b.add_theme_color_override("font_hover_color", AMARELO)
		var id: String = it[0]
		b.pressed.connect(func(): _barra_clique(id))
		hb.add_child(b)
		if id == "elevador":
			_btn_elev = b
	barra_elev.visible = false


var pode_servicos := false
## tecla M / botão SERVIÇOS: mostra e esconde a barra (cores, rodas, interior, funilaria, peças, elevador)
func alternar_barra() -> void:
	if pintando:
		fechar_pintura()
	elif pode_servicos:
		barra_aberta = not barra_aberta
	else:
		m.toast("SERVIÇOS: deixa o carro em cima do elevador e chega perto dele", 2.0)


func _barra_clique(id: String) -> void:
	if m.pessoa and m.pessoa.ocupado():
		return
	match id:
		"elevador":
			_alternar_elevador()
			barra_aberta = false
		_:
			barra_aberta = false
			abrir_pintura(id)


func _atualizar_barra() -> void:
	if barra_elev == null:
		_montar_barra()
	var pode: bool = m.pe and m.pessoa != null and carro_no_elevador() and not pintando and not (mao and mao.ativo) \
		and not (laje and (laje.sinuca.ativo or laje.subindo)) and segurando == "" \
		and m.pessoa.global_position.distance_to(_centro_carro()) < 5.5
	pode_servicos = pode
	if not pode:
		barra_aberta = false
	var bs: Button = m.botoes.get("servicos")
	if bs:
		bs.visible = pode
		bs.text = Dados.sem_tecla("FECHAR (M)" if barra_aberta else "SERVIÇOS (M)")
	var ver := pode and barra_aberta
	if ver != barra_elev.visible:
		barra_elev.visible = ver
	if not ver:
		return
	_btn_elev.icon = _ico_descer if carro_alto else _ico_subir
	_btn_elev.text = "DESCER" if carro_alto else "SUBIR"
	_btn_elev.disabled = subindo != 0
	_atualizar_barra_pos()


func _atualizar_barra_pos() -> void:
	# embaixo, no meio-esquerda (o canto direito é dos botões de ação / entrar no carro)
	var t: Vector2 = m.get_viewport().get_visible_rect().size
	var mg: float = 18.0 + m._margem_segura()
	barra_elev.reset_size()
	# (18/12 noite) encostada no direcional (à esquerda); se for bater nos botões da direita (ação / entrar no carro),
	# sobe e fica em cima deles, alinhada à direita
	var w := barra_elev.size.x
	var h := barra_elev.size.y
	var x := mg + 240.0
	var y := t.y - mg - h
	var pb: Control = m.pe_botoes
	if pb and pb.visible:
		var r := pb.get_global_rect()
		if r.size.x > 1.0 and x + w > r.position.x - 12.0 and y + h > r.position.y:
			x = t.x - mg - w
			y = r.position.y - h - 12.0
	barra_elev.position = Vector2(x, y)


func _encher_rodas(c: Dictionary) -> void:
	_titulo("Cor das rodas")
	_cores(Dados.CORES_RODA + [["Rosa", "#e45a9c"], ["Verde Limão", "#76cc2a"], ["Amarelo", "#ffcf00"]], "cor_roda", str(c.get("cor_roda", "")))
	var gb := GridContainer.new()
	gb.columns = 2
	gb.add_theme_constant_override("h_separation", 8)
	_conteudo.add_child(gb)
	for o in [["polida", "BORDA POLIDA"], ["cor", "BORDA DA COR DA RODA"]]:
		var bb := Button.new()
		bb.text = o[1]
		bb.focus_mode = Control.FOCUS_NONE
		bb.custom_minimum_size = Vector2(0, 46)
		bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bb.add_theme_font_size_override("font_size", 15)
		var mb: bool = o[0] == str(c.get("borda", "polida"))
		var sb: StyleBoxFlat = m._estilo(AMARELO if mb else Color(0.1, 0.1, 0.12, 0.9), AMARELO if mb else Color(1, 1, 1, 0.25))
		bb.add_theme_stylebox_override("normal", sb)
		bb.add_theme_stylebox_override("hover", sb)
		bb.add_theme_color_override("font_color", Color.BLACK if mb else Color.WHITE)
		bb.pressed.connect(_mudar.bind("borda", o[0]))
		gb.add_child(bb)
	_titulo("Pinça de freio")
	_cores(Dados.CORES_PINCA, "cor_pinca", SuspensaoCarro.cor_pinca(m.dados, c))
	var dica := Label.new()
	dica.text = "Trocar o jogo de rodas: suba o carro no elevador, pegue as rodas na parede preta e instale uma por uma."
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dica.add_theme_font_size_override("font_size", 14)
	dica.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8))
	_conteudo.add_child(dica)


func _encher_interior(c: Dictionary) -> void:
	_titulo("Cor do interior (bancos, painel, forros e volante)")
	_cores(Dados.CORES_INTERIOR, "cor_interior", str(c.get("cor_interior", "")))
	var orig := Button.new()
	orig.text = "ORIGINAL DO CARRO"
	orig.focus_mode = Control.FOCUS_NONE
	orig.custom_minimum_size = Vector2(0, 46)
	orig.add_theme_font_size_override("font_size", 16)
	orig.pressed.connect(_mudar.bind("cor_interior", ""))
	_conteudo.add_child(orig)
	var dica := Label.new()
	dica.text = "Dica: tire as portas (PEÇAS) pra ver melhor o interior."
	dica.add_theme_font_size_override("font_size", 14)
	dica.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8))
	_conteudo.add_child(dica)


func _encher_funilaria() -> void:
	_alvo_pintura = ""
	var antes := _conteudo.get_child_count()
	_servico(m.visual)
	if _conteudo.get_child_count() == antes:
		var ok := Label.new()
		ok.text = "Lataria em dia: sem sujeira, ferrugem nem amassado, e pintura lisa."
		ok.add_theme_font_size_override("font_size", 17)
		_conteudo.add_child(ok)


func _encher_pecas() -> void:
	var v: CarroVisual = m.visual
	if v.pecas.is_empty():
		var nada := Label.new()
		nada.text = "Esse carro não tem peças pra tirar."
		_conteudo.add_child(nada)
		return
	_titulo("Tirar e colocar")
	for id in v.pecas:
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 8)
		_conteudo.add_child(linha)
		var lb := Label.new()
		lb.text = v.nome_peca(id)
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lb.add_theme_font_size_override("font_size", 15)
		linha.add_child(lb)
		var acoes := []
		if v.tem_peca(id):
			acoes.append(["TIRAR", func(): fechar_pintura(); desm.tirar_direto(id)])
		elif desm.carregando == id:
			acoes.append(["COLOCAR", func(): fechar_pintura(); desm.colocar_direto(id)])
			acoes.append(["GUARDAR", func(): fechar_pintura(); desm.guardar_direto()])
		elif desm.tem_fora(id):
			acoes.append(["COLOCAR", func(): fechar_pintura(); desm.colocar_direto(id)])
		for a in acoes:
			var b := Button.new()
			b.text = a[0]
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(110, 42)
			b.add_theme_font_size_override("font_size", 15)
			var sb: StyleBoxFlat = m._estilo(AMARELO, AMARELO)
			b.add_theme_stylebox_override("normal", sb)
			b.add_theme_stylebox_override("hover", sb)
			b.add_theme_color_override("font_color", Color.BLACK)
			b.pressed.connect(a[1])
			linha.add_child(b)
	var dica := Label.new()
	dica.text = "O boneco vai sozinho: solta os parafusos, tira a peça e você leva pro cavalete (ou aperta GUARDAR)."
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dica.add_theme_font_size_override("font_size", 14)
	dica.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8))
	_conteudo.add_child(dica)


## (fase 2) serviço de funilaria antes da tinta: lavar, lixar a ferrugem, desamassar (do carro todo ou de uma peça)
## (19/12) VISTORIA da reforma: amassados (martelinho), tinta velha e ferrugem (lixa), sujeira (lavar) e batida
## leve. Cada um dá pra fazer NA MÃO (primeira pessoa) ou mandar o boneco fazer sozinho.
const SERVICOS := [["s", "Sujeira", "LAVAR"], ["f", "Ferrugem", "LIXAR"], ["a", "Amassado da batida", "DESAMASSAR"]]

func _servico(v: CarroVisual) -> void:
	var alvo := "carro" if _alvo_pintura == "" else _alvo_pintura
	var dg := v.desgaste(alvo)
	if _alvo_pintura == "":
		for id in v.pecas:   # no carro todo, conta o pior de todas as peças
			var dp := v.desgaste(id)
			for k in dg:
				dg[k] = maxf(dg[k], dp[k])
	var dentes: Array = v.c.get("amassados", [])
	var lixado := float(v.c.get("lixado", 0.0)) if v.lixa else 0.0
	var velha := float(dg.get("v", 0.0)) * (1.0 - lixado)
	var fer := float(dg["f"]) * (1.0 - lixado)
	var polir_ja := alvo == "carro" and v.precisa_polir()
	var tem: bool = polir_ja or dg["s"] > 0.01 or dg["a"] > 0.01 or velha > 0.01 or fer > 0.01 or (alvo == "carro" and not dentes.is_empty())
	if not tem:
		return
	_titulo("Vistoria" + ("" if _alvo_pintura == "" else ": " + v.nome_peca(_alvo_pintura).to_lower()))
	var ordem := Label.new()
	ordem.text = "1 · FUNILARIA (corredor): desamassar e lixar\n2 · CABINE: lavar com a WAP e pintar\n3 · POLIMENTO (salão): polir\nNA MÃO você faz; INSTANTÂNEO fica pronto em 5 segundos."
	ordem.add_theme_font_size_override("font_size", 13)
	ordem.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8))
	_conteudo.add_child(ordem)
	var linhas: Array = []
	if dg["s"] > 0.01:
		linhas.append(["Sujeira %d%%" % roundi(dg["s"] * 100.0), dg["s"], [["NA MÃO", rapido.na_mao.bind("wap")], ["INSTANTÂNEO", _fazer_servico.bind(alvo, "s", "LAVAR")]] if alvo == "carro" else [["INSTANTÂNEO", _fazer_servico.bind(alvo, "s", "LAVAR")]]])
	if alvo == "carro" and not dentes.is_empty():
		linhas.append(["Amassados: %d" % dentes.size(), minf(dentes.size() / 6.0, 1.0),
			[["NA MÃO", rapido.na_mao.bind("martelo")], ["INSTANTÂNEO", _fazer_servico.bind("carro", "d", "DESAMASSAR")]]])
	if dg["a"] > 0.01:
		linhas.append(["Amassado da batida %d%%" % roundi(dg["a"] * 100.0), dg["a"], [["INSTANTÂNEO", _fazer_servico.bind(alvo, "a", "DESAMASSAR")]]])
	if velha > 0.01 or fer > 0.01:
		var txt := ""
		if velha > 0.01:
			txt = "Tinta velha %d%%" % roundi(velha * 100.0)
		if fer > 0.01:
			txt += ("  ·  " if txt != "" else "") + "Ferrugem %d%%" % roundi(fer * 100.0)
		var bs: Array = [["INSTANTÂNEO", _fazer_servico.bind(alvo, "f", "LIXAR")]]
		if alvo == "carro":
			bs.push_front(["NA MÃO", rapido.na_mao.bind("lixa")])
		linhas.append([txt, maxf(velha, fer), bs])
	if polir_ja:
		var preco := " · " + Dados.reais(Dados.CUSTO_POLIR) if Dados.modo == "historia" and not bool(v.c.get("polir_pago", false)) else ""
		linhas.append(["Pintura sem polir" + preco, 0.3, [["NA MÃO", rapido.na_mao.bind("politriz")], ["INSTANTÂNEO", _fazer_servico.bind("carro", "p", "POLIR")]]])
	for ln in linhas:
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 8)
		_conteudo.add_child(linha)
		var lb := Label.new()
		lb.text = ln[0]
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lb.add_theme_font_size_override("font_size", 16)
		lb.add_theme_color_override("font_color", Color(1, 0.55, 0.35) if float(ln[1]) > 0.5 else Color(1, 0.85, 0.5))
		linha.add_child(lb)
		for bt in ln[2]:
			var b := Button.new()
			b.text = bt[0]
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(0, 42)
			b.add_theme_font_size_override("font_size", 14)
			var s: StyleBoxFlat = m._estilo(AMARELO, AMARELO)
			b.add_theme_stylebox_override("normal", s)
			b.add_theme_stylebox_override("hover", s)
			b.add_theme_color_override("font_color", Color.BLACK)
			b.pressed.connect(bt[1])
			linha.add_child(b)
	# modo livre: dá pra pular a reforma
	if Dados.modo == "livre" and alvo == "carro":
		var nv := Button.new()
		nv.text = "DEIXAR NOVO AGORA (MODO LIVRE)"
		nv.focus_mode = Control.FOCUS_NONE
		nv.custom_minimum_size = Vector2(0, 40)
		nv.add_theme_font_size_override("font_size", 14)
		nv.pressed.connect(restaurar_carro)
		_conteudo.add_child(nv)


## (19/12) modo livre: carro reformado na hora (sem amassado, tinta velha, ferrugem, sujeira nem lixa)
func restaurar_carro() -> void:
	m.visual.restaurar()
	Dados.mudar("amassados", [])
	Dados.mudar("lixado", 0.0)
	_mudar("desgaste", {})
	m.toast("CARRO RESTAURADO!", 1.6)


# ---------------------------------------------------------------- (23/12) polimento
## dá pra polir agora? (avisar = fala por que não)
func pode_polir(avisar := false) -> bool:
	var v: CarroVisual = m.visual
	var txt := ""
	if bool(v.c.get("polido", false)):
		txt = "ESSA PINTURA JÁ TÁ POLIDA"
	elif not v.precisa_polir():
		var dg := v.desgaste("carro")
		if float(dg["v"]) > 0.05 or float(dg["f"]) > 0.05 or float(v.c.get("lixado", 0.0)) > 0.0 and v.lixa != null:
			txt = "TINTA VELHA NÃO PEGA BRILHO: lixa e pinta primeiro"
	if txt != "" and avisar:
		m.toast(txt, 2.2)
	return txt == ""


## o material sai do bolso uma vez por pintura (modo história), na primeira encostada da politriz
var _avisou_grana := 0
func pagar_polimento() -> bool:
	if Dados.modo != "historia" or bool(Dados.cfg().get("polir_pago", false)):
		return true
	if not Dados.pagar(Dados.CUSTO_POLIR):
		if Time.get_ticks_msec() - _avisou_grana > 2500:
			_avisou_grana = Time.get_ticks_msec()
			m.toast("SEM DINHEIRO: polir custa " + Dados.reais(Dados.CUSTO_POLIR), 2.2)
		return false
	Dados.mudar("polir_pago", true)
	m.visual.c["polir_pago"] = true
	m.toast("Massa de polir e boina: " + Dados.reais(Dados.CUSTO_POLIR), 2.2)
	return true


## acabou de pintar: a tinta nova está com casca de laranja, esperando a politriz
## (quanto depende do nível do pintor). true = precisa polir; no nível 10 a tinta já sai lisa
func tinta_fresca(carro_todo := true) -> bool:
	var pele := Dados.pele_do_pintor()
	if pele <= 0.01 and carro_todo:
		polimento_pronto()
		return false
	if carro_todo:
		Dados.mudar("fosca", pele)
		m.visual.c["fosca"] = pele
	Dados.mudar("polido", false)
	Dados.mudar("polir_pago", false)
	m.visual.c["polido"] = false
	m.visual.c["polir_pago"] = false
	m.visual.descartar_polir()
	return pele > 0.01


func polimento_pronto() -> void:
	Dados.mudar("polido", true)
	Dados.mudar("fosca", 0.0)
	Dados.mudar("polir_pago", false)
	m.visual.c["polido"] = true
	m.visual.c["fosca"] = 0.0
	m.visual.c["polir_pago"] = false
	m.visual.descartar_polir()
	if m.visual.camada:
		m.visual.camada.salvar(str(m.visual.d["id"]))
	m.cfg = Dados.cfg()


## (23/12) lavou o carro inteiro com a WAP
func lavou_tudo() -> void:
	var v: CarroVisual = m.visual
	var dg: Dictionary = (Dados.cfg().get("desgaste", {}) as Dictionary).duplicate(true)
	var sujo := false
	for k in dg:
		sujo = sujo or float((dg[k] as Dictionary).get("s", 0.0)) > 0.05
		(dg[k] as Dictionary)["s"] = 0.0
	Dados.mudar("desgaste", dg)
	v.c["desgaste"] = dg
	v._aplicar_cores_pecas()
	if sujo:                              # (lavar carro limpo não dá experiência)
		Dados.ganhar_xp(25, "lavou na mão")
	m.cfg = Dados.cfg()
	m.toast("CARRO LAVADO, BRILHANDO!", 2.6)


## (23/12) lixou o carro inteiro na mão: vale igual ao boneco (a ferrugem e a tinta velha saíram)
func lixou_tudo() -> void:
	var v: CarroVisual = m.visual
	var lx := v.camada_lixa()
	for i in range(3, lx.dados.size(), 4):
		lx.dados[i] = 255
	lx.sujo = true
	lx.mudou = true
	lx.enviar()
	if float(Dados.cfg().get("lixado", 0.0)) < 1.0:
		Dados.ganhar_xp(40, "lixou na mão")
	var dg: Dictionary = (Dados.cfg().get("desgaste", {}) as Dictionary).duplicate(true)
	for k in dg:
		(dg[k] as Dictionary)["f"] = 0.0
	Dados.mudar("desgaste", dg)
	v.c["desgaste"] = dg
	v._aplicar_cores_pecas()


## (19/12) carro todo pintado (pistola cobriu tudo ou cor nova pelo menu): tinta velha, ferrugem e lixa somem
func pintura_nova() -> void:
	var dg: Dictionary = (Dados.cfg().get("desgaste", {}) as Dictionary).duplicate(true)
	for k in dg:
		(dg[k] as Dictionary)["v"] = 0.0
		(dg[k] as Dictionary)["f"] = 0.0
	Dados.mudar("desgaste", dg)
	Dados.mudar("lixado", 0.0)
	m.visual.c["desgaste"] = dg
	m.visual.c["lixado"] = 0.0
	m.visual.descartar_lixa()
	m.visual._aplicar_cores_pecas()


## onde o boneco fica pra mexer numa peça (ou no carro todo): do lado de fora, virado pra ela
func _posto_de_trabalho(alvo: String) -> Array:
	var v: CarroVisual = m.visual
	var centro := _centro_carro()
	var chao_y: float = m.pessoa.global_position.y
	var olhar := centro
	var ponto: Vector3
	if alvo != "carro" and v.pecas.has(alvo):
		olhar = v.centro_peca(alvo)
		var dir := olhar - centro
		dir.y = 0.0
		if dir.length() < 0.05:
			dir = m.carro.global_basis.z
		ponto = olhar + dir.normalized() * 0.75
	else:
		# carro todo: o lado do carro mais perto de onde a pessoa está
		var lado: Vector3 = m.carro.global_basis.x
		if (m.pessoa.global_position - centro).dot(lado) < 0.0:
			lado = -lado
		ponto = centro + lado * (float(m.dados["W"]) / 2.0 + 0.6)
	ponto.y = chao_y
	return [ponto, olhar]


var _pintando_ja := false

## serviço: [animação, segundos, texto, ferramenta na mão]
const ANIM_SERVICO := {"s": ["Interact", 5.0, "LAVANDO", "esponja"], "f": ["Interact", 6.0, "LIXANDO", "lixadeira"],
	"p": ["Interact", 7.0, "POLINDO", "politriz"], "a": ["Idle_Torch", 5.0, "PUXANDO O AMASSADO", "spotter"], "d": ["TreeChopping", 6.0, "BATENDO O MARTELINHO", "martelo"]}

func _fazer_servico(alvo: String, chave: String, nome: String) -> void:
	if m.pessoa and m.pessoa.ocupado():
		return
	if not area_certa({"d": "martelo", "a": "martelo", "f": "lixa", "p": "politriz", "s": "wap"}.get(chave, "")):
		return
	# (modo história) o material do serviço sai do seu bolso
	var custo := Dados.custo_servico(chave, alvo != "carro")
	if chave == "p" and bool(Dados.cfg().get("polir_pago", false)):
		custo = 0   # já tinha comprado a massa pra polir na mão
	if not Dados.pagar(custo):
		m.toast("SEM DINHEIRO: " + nome + " custa " + Dados.reais(custo), 2.0)
		return
	var v: CarroVisual = m.visual
	var antes: Dictionary = (Dados.cfg().get("desgaste", {}) as Dictionary).duplicate(true)
	var dg: Dictionary = antes.duplicate(true)
	var dentes0: Array = (v.c.get("amassados", []) as Array).duplicate(true)
	if chave in ["d", "p"]:
		pass   # (19/12) amassados de verdade: o desgaste não muda, os pontos somem. (23/12) polir também não
	elif alvo == "carro":
		# carro todo: zera aquilo no corpo e em todas as peças
		for k in dg.keys():
			(dg[k] as Dictionary)[chave] = 0.0
		if not dg.has("carro"):
			dg["carro"] = {chave: 0.0}
	else:
		var atual := v.desgaste(alvo)
		atual[chave] = 0.0
		dg[alvo] = atual
	var fim := func():
		if _som_chave:
			_som_chave.global_position = _centro_carro()
			_som_chave.play()
		Dados.ganhar_xp(10 if chave == "s" else 15, {"s": "lavado", "f": "lixado", "a": "desamassado", "d": "desamassado", "p": "polido"}.get(chave, ""))
		if chave == "p":
			polimento_pronto()
			m.toast("POLIDA! Pintura lisinha, igual espelho", 2.4)
			m.visual.atualizar(m.cfg)
			if painel_pintura and painel_pintura.visible:
				_encher_painel()
			return
		if chave == "d":
			v.c["amassados"] = []
			Dados.mudar("amassados", [])
		elif chave == "f" and alvo == "carro":
			# lixou o carro todo: tinta velha e ferrugem saem, fica fosco esperando a tinta
			var lx := v.camada_lixa()
			for i in range(3, lx.dados.size(), 4):
				lx.dados[i] = 255
			lx.sujo = true
			lx.mudou = true
			lx.enviar()
			v.salvar_lixa()
			v._usar_reforma()
			Dados.mudar("lixado", 1.0)
			v.c["lixado"] = 1.0
		_mudar("desgaste", dg)
		if chave == "s":
			v.descartar_lavada()
		m.toast({"LAVAR": "LAVADO! ", "LIXAR": "LIXADO! ", "DESAMASSAR": "DESAMASSADO! "}.get(nome, "") + proximo_passo(), 2.6)
	if m.pessoa == null or not Pessoa.e_ual(m.pessoa.modelo):
		fim.call()
		return
	# o boneco vai até lá e trabalha; o desgaste some aos poucos enquanto ele faz o serviço
	var an: Array = ANIM_SERVICO[chave]
	var posto := _posto_de_trabalho(alvo)
	var passo := [0]
	# (23/12) carro todo: ceninha de 5 s com ele trabalhando em volta (scripts/servico_rapido.gd)
	if alvo == "carro" and rapido:
		var feito := [-1]
		dentes0.sort_custom(func(a, b): return float(a[2]) * signf(float(m.dados["axF"]) - float(m.dados["axR"])) > float(b[2]) * signf(float(m.dados["axF"]) - float(m.dados["axR"])))
		var prog_r := func(k: float):
			var n := int(k * 20.0)
			if n == feito[0]:
				return
			feito[0] = n
			if chave == "a":
				v.c["desgaste"] = _misturar_desgaste(antes, dg, k)
				v._aplicar_cores_pecas()
			elif chave == "d":                     # cada amassado levanta quando o serviço passa por ele
				var dd: Array = dentes0.duplicate(true)
				for j in dd.size():
					dd[j][4] = float(dd[j][4]) * (1.0 - clampf(k * (dd.size() + 1.0) - j, 0.0, 1.0))
				v.c["amassados"] = dd
				v._usar_reforma()
		if rapido.comecar({"s": "wap", "f": "lixa", "p": "politriz"}.get(chave, "martelo"), Color.WHITE, prog_r, fim):
			return
	var prog := func(k: float):
		var n := int(k * 10.0)
		if n == passo[0]:
			return
		passo[0] = n
		var meio := _misturar_desgaste(antes, dg, k)
		v.c["desgaste"] = meio
		if chave == "d":
			var dd: Array = dentes0.duplicate(true)
			for a in dd:
				a[4] = float(a[4]) * (1.0 - k)
			v.c["amassados"] = dd
		elif chave == "p" and float(v.c.get("fosca", 0.0)) > 0.0:
			v.c["fosca"] = maxf(1.0 - k, 0.01)
		v._aplicar_cores_pecas()
		m.toast("%s... %d%%" % [an[2], roundi(k * 100.0)], 0.6)
	var dur := float(an[1])
	if chave == "p":
		dur /= Dados.vel_polir(float(v.c.get("fosca", 1.0)))   # pintura que saiu mais lisa pole mais rápido
	m.pessoa.trabalhar(posto[0], posto[1], str(an[0]), dur, fim, prog, str(an[3]))


## (23/12) o que falta fazer nesse carro, na ordem das áreas
func proximo_passo() -> String:
	var v: CarroVisual = m.visual
	if not (v.c.get("amassados", []) as Array).is_empty():
		return "Agora: tirar os amassados na FUNILARIA."
	var sujo := 0.0
	var ruim := 0.0
	var ids: Array = ["carro"]
	ids.append_array(v.pecas.keys())
	for id in ids:
		var dg := v.desgaste(str(id))
		sujo = maxf(sujo, float(dg["s"]))
		ruim = maxf(ruim, maxf(float(dg["v"]), float(dg["f"])))
	var lixado := float(v.c.get("lixado", 0.0)) >= 0.99
	if ruim > 0.05 and not lixado:
		return "Agora: lixar na FUNILARIA."
	if sujo > 0.05:
		return "Agora: lavar na CABINE."
	if lixado:
		return "Agora: pintar na CABINE."
	if v.precisa_polir():
		return "Agora: polir no POLIMENTO."
	return "Tudo pronto!"


## desgaste no meio do serviço (k = 0 antes, 1 pronto)
func _misturar_desgaste(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var out := {}
	var v: CarroVisual = m.visual
	var ids := ["carro"]
	ids.append_array(v.pecas.keys())
	for id in ids:
		var va := _dg_de(a, str(id))
		var vb := _dg_de(b, str(id))
		out[id] = {"f": lerpf(va["f"], vb["f"], k), "s": lerpf(va["s"], vb["s"], k), "a": lerpf(va["a"], vb["a"], k), "v": lerpf(va["v"], vb["v"], k)}
	return out


func _dg_de(dg: Dictionary, id: String) -> Dictionary:
	var base: Dictionary = dg.get("carro", {})
	var r := {"f": float(base.get("f", 0.0)), "s": float(base.get("s", 0.0)), "a": float(base.get("a", 0.0)), "v": float(base.get("v", 0.0))}
	if id != "carro" and dg.has(id):
		for k in r:
			if (dg[id] as Dictionary).has(k):
				r[k] = float(dg[id][k])
	return r


func _cores(lista: Array, chave: String, atual: String) -> void:
	var g := GridContainer.new()
	g.columns = 6
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	_conteudo.add_child(g)
	for cor in lista:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = cor[0]
		b.custom_minimum_size = Vector2(56, 56)
		var marcado: bool = str(cor[1]).to_lower() == atual.to_lower()
		var s := StyleBoxFlat.new()
		s.bg_color = Color(cor[1])
		s.border_color = AMARELO if marcado else Color("44444c")
		s.set_border_width_all(4 if marcado else 1)
		s.set_corner_radius_all(30)
		b.add_theme_stylebox_override("normal", s)
		b.add_theme_stylebox_override("hover", s)
		b.add_theme_stylebox_override("pressed", s)
		b.pressed.connect(_mudar.bind(chave, cor[1]))
		g.add_child(b)
	var livre := ColorPickerButton.new()
	livre.text = "QUALQUER COR"
	livre.focus_mode = Control.FOCUS_NONE
	livre.custom_minimum_size = Vector2(0, 50)
	livre.add_theme_font_size_override("font_size", 17)
	livre.color = Color(atual) if atual.begins_with("#") else Color.WHITE
	livre.edit_alpha = false
	var pk := livre.get_picker()
	pk.picker_shape = ColorPicker.SHAPE_VHS_CIRCLE
	pk.presets_visible = false
	pk.sampler_visible = false
	pk.color_modes_visible = false
	livre.popup_closed.connect(func(): _mudar(chave, "#" + livre.color.to_html(false)))
	_conteudo.add_child(livre)


func _mudar(chave: String, valor) -> void:
	# pintar de verdade: o boneco vai com a pistola e a cor nova só aparece no fim da demão
	if (chave in ["cor", "cor2", "acabamento"] or chave.begins_with("peca:")) and m.pessoa and Pessoa.e_ual(m.pessoa.modelo) and not _pintando_ja:
		if m.pessoa.ocupado() or not area_certa("pistola"):
			return
		# (modo história) a tinta é cobrada UMA vez, quando o carro sai da oficina (dá pra testar cores à vontade)
		if Dados.modo == "historia" and m.historia:
			var peca_p := chave.substr(5) if chave.begins_with("peca:") else ("" if _alvo_pintura == "" or chave != "cor" else _alvo_pintura)
			if not m.historia.anotar_pintura(peca_p):
				return
		var cor_tinta := Color(str(valor)) if str(valor).begins_with("#") else Color(str(Dados.cfg().get("cor", "#ffffff")))
		var alvo := chave.substr(5) if chave.begins_with("peca:") else ("carro" if _alvo_pintura == "" else _alvo_pintura)
		var posto := _posto_de_trabalho(alvo if m.visual.pecas.has(alvo) else "carro")
		var c2 := chave
		var v2 = valor
		var prog := func(k: float):
			var n := int(k * 10.0)
			m.toast("PINTANDO... %d%%" % (n * 10), 0.6)
		var fim := func():
			if alvo == "carro" and c2 == "cor":
				m.visual.descartar_camada()   # pintou o carro todo por cima: a tinta que tinha da pistola some
			_pintando_ja = true
			_mudar(c2, v2)
			_pintando_ja = false
			m.toast("PINTADO!" + (" Pra ficar lisinha, falta POLIR" if m.visual.precisa_polir() else ""), 2.0)
		if alvo == "carro" and rapido and rapido.comecar("pistola", cor_tinta, Callable(), fim):
			return
		m.pessoa.trabalhar(posto[0], posto[1], "Idle_Torch", 2.5, fim, prog, "pistola", cor_tinta)   # (18/12) era 4.5 s   # braço esticado com a pistola, varrendo
		return
	if chave.begins_with("peca:"):
		# cor de uma peça só: guarda no dicionário de cores das peças ("" = volta pra cor do carro)
		var id := chave.substr(5)
		var cp: Dictionary = (Dados.cfg().get("cores_pecas", {}) as Dictionary).duplicate()
		if str(valor) == "":
			cp.erase(id)
		else:
			cp[id] = valor
		chave = "cores_pecas"
		valor = cp
	var tinta_velha: bool = float(m.visual.desgaste("carro")["v"]) > 0.05 or float(Dados.cfg().get("lixado", 0.0)) > 0.0
	Dados.mudar(chave, valor)
	if chave == "cor":
		pintura_nova()   # (19/12) carro todo pintado de cor nova: sai a tinta velha e a ferrugem
	if chave in ["cor", "cor2", "acabamento"]:
		tinta_fresca()   # (23/12) tinta nova: só fica lisa depois de polir
	if chave == "cor" and tinta_velha:   # (testar cor à vontade não dá experiência)
		Dados.ganhar_xp(15, "pintado")
	m.cfg = Dados.cfg()
	m.visual.atualizar(m.cfg)
	if chave in ["cor_roda", "borda"] and "rodas_vis" in m:
		m.visual.recolorir_rodas(m.rodas_vis)
	if painel_pintura and painel_pintura.visible:
		_encher_painel()



func _unhandled_input(e: InputEvent) -> void:
	if not pintando:
		return
	var rel := Vector2.ZERO
	if e is InputEventScreenDrag:
		rel = (e as InputEventScreenDrag).relative
	elif e is InputEventMouseMotion and ((e as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT):
		rel = (e as InputEventMouseMotion).relative
	if rel != Vector2.ZERO:
		if _secao == "interior":   # (19/12) dentro do carro: arrastar olha em volta (sem sair do lugar)
			_int_yaw = clampf(_int_yaw - rel.x * 0.006, -2.6, 2.6)
			_int_pitch = clampf(_int_pitch - rel.y * 0.004, -0.9, 0.5)
			return
		_cam_ang -= rel.x * 0.008
		_cam_alt = clampf(_cam_alt + rel.y * 0.006, 0.2, 2.2)


var _cam_alt := 1.0
var _int_yaw := 0.0
var _int_pitch := -0.3
var _rol: ScrollContainer


## (19/12) INTERIOR: câmera parada dentro do carro, entre os bancos da frente e um pouco atrás deles, olhando
## pro painel (como se você tivesse sentado no meio). Arrastando dá pra virar e ver os bancos.
func _camera_interior(dt: float) -> void:
	var d: Dictionary = m.dados
	var v: CarroVisual = m.visual
	if v == null:
		return
	var s := signf(float(d["axF"]) - float(d["axR"]))
	# (23/12) no espaço do CORPO, que desce junto quando o carro é rebaixado (antes a câmera ficava na altura do carro
	# original e saía por cima do teto)
	var xf: Transform3D = v.corpo.global_transform
	var p := xf * v.olhos_interior()
	v.neon_luz.visible = false      # o neon de baixo vazava pra dentro e mudava a cor escolhida
	var frente := (xf.basis * Vector3(0, 0, s)).normalized()
	var dir := frente.rotated(Vector3.UP, _int_yaw)
	dir = dir.rotated(dir.cross(Vector3.UP).normalized(), _int_pitch)
	m.cam_pos = p
	m.cam.global_position = p
	m.cam.look_at(p + dir, Vector3.UP)
	m.cam.fov = lerpf(m.cam.fov, 78.0, 1.0 - exp(-dt * 6.0))


func _modo_interior(sim: bool) -> void:
	if m.pessoa:
		m.pessoa.corpo_visivel(not sim and not m._em_1p)
	if _rol:
		_rol.custom_minimum_size = Vector2(330, 180) if sim else Vector2(420, 430)
	if painel_pintura:
		painel_pintura.reset_size()
		var tela := m.get_viewport().get_visible_rect().size
		painel_pintura.position = Vector2(24, tela.y - painel_pintura.size.y - 24) if sim else Vector2(24, 112)
	if sim:
		if not _no_interior:
			_fov_antes = m.cam.fov
			_neon_antes = m.visual.neon_luz.visible if m.visual else false
	elif _no_interior:
		m.cam.fov = _fov_antes
		if m.visual:
			m.visual.neon_luz.visible = _neon_antes
	_no_interior = sim


var _fov_antes := 62.0
var _neon_antes := false
var _no_interior := false


## câmera da pintura: olha pro carro (sem atravessar parede); gira só quando você arrasta
func camera(dt: float) -> bool:
	if rapido and rapido.camera(dt):
		return true
	if laje and laje.sinuca.camera(dt):
		return true
	if mao and mao.camera(dt):
		return true
	if not pintando or m.carro == null:
		return false
	if _secao == "interior":
		_camera_interior(dt)
		return true
	# a câmera fica parada; arrastando o dedo/mouse na tela (fora do menu) ela gira em volta do carro
	var foco := _centro_carro() + Vector3.UP * 0.7
	var dir := Vector3(sin(_cam_ang + 0.8), 0, cos(_cam_ang + 0.8))
	var alvo := foco + dir * 5.2 + Vector3.UP * _cam_alt
	var ray := PhysicsRayQueryParameters3D.create(foco, alvo)
	ray.exclude = [m.carro.get_rid(), m.pessoa.get_rid()]
	var hit: Dictionary = m.get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		alvo = foco + (Vector3(hit["position"]) - foco) * 0.85
	m.cam_pos = m.cam_pos.lerp(alvo, 1.0 - exp(-dt * 4.0))
	m.cam.global_position = m.cam_pos
	m.cam.look_at(foco, Vector3.UP)
	# (23/12) o boneco na frente da câmera tampava o carro no menu: some enquanto estiver no caminho
	var no_meio: bool = Geometry3D.get_closest_point_to_segment(m.pessoa.global_position + Vector3.UP, m.cam_pos, foco).distance_to(m.pessoa.global_position + Vector3.UP) < 0.75
	if no_meio != _boneco_some:
		_boneco_some = no_meio
		m.pessoa.corpo_visivel(not no_meio)
	return true
