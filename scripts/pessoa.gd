class_name Pessoa
extends CharacterBody3D
## O mecânico andando a pé: anda, corre, sobe calçada e dança (dança do Thuess copiada pro esqueleto dele).

const ANDA := 1.75   # m/s (v38: perna acompanha o chão, sem patinar)
const CORRE := 4.4
const PASSO_ANDA := 1.35   # velocidade em que a animação de andar pisa certinho (medido no mecânico, 1,75 m)
const PASSO_CORRE := 3.3

## quem dá pra escolher pra andar a pé (modelo com esqueleto do Mixamo: ganha as animações do mecânico)
const PERSONAGENS := [
	{"id": "avatar", "nome": "Você (avatar)", "arq": "res://modelos/personagens/avaturn/drops.glb", "altura": 1.78},
	{"id": "protagonista", "nome": "Você", "arq": "res://modelos/personagens/protagonista.glb", "altura": 1.76},
	{"id": "voce", "nome": "Você (dono da Drops)", "arq": "res://modelos/personagens/voce.glb", "altura": 1.70},
	{"id": "mecanico", "nome": "Mecânico", "arq": "res://modelos/personagens/mecanico.glb", "altura": 1.72},
	{"id": "jack", "nome": "Jack", "arq": "res://modelos/personagens/jack.glb", "altura": 1.80},
	{"id": "steve", "nome": "Steve", "arq": "res://modelos/personagens/steve.glb", "altura": 1.78},
	{"id": "henry", "nome": "Henry", "arq": "res://modelos/personagens/henry.glb", "altura": 1.80},
]
const BASE_ANIM := "res://modelos/personagens/mecanico.glb"
## (fase 2) protagonista novo: corpo e animações do Quaternius no MESMO esqueleto -> nada de adaptar osso (sem braço torto)
const UAL_ANIMS := "res://modelos/personagens/ual_anims.res"
const UAL_NOMES := {"parado": "Idle", "anda": "Walk", "corre": "Jog_Fwd", "danca": "Dance"}
const UAL_PASSO_ANDA := 1.03   # m/s em que o pé apoiado não patina (medido, boneco de 1,81 m)
const UAL_PASSO_CORRE := 4.6
const UAL_ALTURA := 1.81

## guarda-roupa do protagonista (Dados.visual guarda o que o jogador escolheu)
const VISUAL_PADRAO := {"cima": "camiseta", "cor_cima": "#18181b", "baixo": "calca", "cor_baixo": "#2b3a5c",
	"cor_tenis": "#ececea", "cabelo": "social", "barba": true, "cor_cabelo": "castanho", "pele": "media"}
const CABELOS := {"careca": "", "raspado": "cabelo_raspado", "social": "cabelo_social", "comprido": "cabelo_comprido"}
const CORES_CABELO := {"preto": Color(0.12, 0.1, 0.09), "castanho": Color(0.42, 0.29, 0.2), "ruivo": Color(0.85, 0.42, 0.2),
	"loiro": Color(1.25, 1.0, 0.62), "grisalho": Color(1.15, 1.15, 1.15)}
const CORES_ROUPA := [["Preto", "#18181b"], ["Branco", "#ececea"], ["Cinza", "#6b6d72"], ["Amarelo Drops", "#ffd400"],
	["Vermelho", "#b3202a"], ["Azul jeans", "#2b3a5c"], ["Jeans claro", "#6f8db3"], ["Verde", "#2f5d3a"], ["Bege", "#c8b48f"],
	["Rosa", "#e86fb0"], ["Roxo", "#5b3b8c"], ["Laranja", "#e0701f"]]
const PELES := {"clara": Color(1.12, 1.06, 1.04), "media": Color(1, 1, 1), "morena": Color(0.8, 0.68, 0.6), "negra": Color(0.5, 0.4, 0.34)}

var vel_anda := ANDA
var mirando := false     # (18/12) pintando com a pistola: vira pra mira_yaw (não pra onde anda) e anda devagar
var mira_yaw := 0.0
var agachado := false    # (18/12) pintando a parte de baixo do carro
var olhar_fixo := false  # (18/12) primeira pessoa: o corpo vira pra onde a câmera olha (mira_yaw), anda de lado
var carregando := false   # (fase 2) peça/roda na mão: anda devagar com os braços pra frente (sem correr)
var passo_anda := PASSO_ANDA
var passo_corre := PASSO_CORRE
const DANCA := "res://modelos/personagens/dancarino.glb"

var modelo: Node3D
# v32: andar liso — o boneco (e a câmera) ficam entre dois passos da física
var _p_ant := Vector3.ZERO
var _p_cur := Vector3.ZERO
var _tem_p := false
var _base_modelo := Vector3.ZERO
var sem_degrau := false       # (22/12) em cima do banco de pintor: não escala o carro
var avanco := Vector3.ZERO   # (22/12) debruçado sobre o carro: o corpo acompanha o olho
var pos_lisa := Vector3.ZERO
var anim: AnimationPlayer
var atual := ""
var dancando := false
var desejo := Vector3.ZERO      # direção pedida (já no mundo), tamanho 0..1
var correndo := false
var gravidade := 18.0


func _ready() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.7
	col.shape = cap
	col.position.y = 0.85
	add_child(col)
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(50)
	var ficha := Pessoa.ficha(OS.get_environment("DROPS_PERSONAGEM") if OS.has_environment("DROPS_PERSONAGEM") else Dados.personagem)
	modelo = Pessoa.criar(str(ficha["arq"]), float(ficha.get("altura", 1.72)))
	add_child(modelo)
	_base_modelo = modelo.position
	anim = modelo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if Pessoa.e_ual(modelo):
		Pessoa.vestir(modelo, Dados.visual)
		var k := float(ficha.get("altura", 1.76)) / UAL_ALTURA
		passo_anda = UAL_PASSO_ANDA * k
		passo_corre = UAL_PASSO_CORRE * k
		vel_anda = 1.35   # passo normal de gente (a animação do kit é mais calma que a antiga)
		var lib := anim.get_animation_library("drops") if anim else null
		if lib and lib.has_meta("passo") and lib.has_animation("Laco_Walk"):
			# (23/12) andar/trotar/correr de captura de movimento: velocidade e metros por volta medidos no avatar
			var medidas: Dictionary = lib.get_meta("passo")
			for n in ["Walk", "Jog_Fwd", "Sprint"]:
				_metros.append([float(medidas[n][0]) * modelo.scale.x, float(medidas[n][1]) * modelo.scale.x])
			passo_anda = _metros[0][0]
			passo_corre = _metros[2][0]
			vel_anda = 1.45
		_montar_arvore()
		vivo = CorpoVivo.montar(modelo)
		if vivo:
			vivo.owner_modelo = modelo
		_tocar("parado")
	elif anim:
		var esq := modelo.find_child("Skeleton3D", true, false) as Skeleton3D
		if esq and not anim.has_animation("drops/danca"):
			var arq := str(ficha["arq"])
			if not _cache_danca.has(arq):
				_cache_danca[arq] = _animacoes_para(esq, anim, DANCA, [["danca", ""]])
			if _cache_danca[arq].has_animation("danca"):
				anim.get_animation_library("drops").add_animation("danca", _cache_danca[arq].get_animation("danca"))
		_tocar("parado")


## celular na mão direita (aparece quando abre o app da suspensão a pé)
var _celular: Node3D
func segurar_celular(sim: bool) -> void:
	if _celular == null:
		if not sim or modelo == null:
			return
		var esq := modelo.find_child("Skeleton3D", true, false) as Skeleton3D
		if esq == null:
			return
		var osso := -1
		for i in esq.get_bone_count():
			if _chave_osso(esq.get_bone_name(i)) == _chave_osso("RightHand") or esq.get_bone_name(i) == "hand_r":
				osso = i
		if osso < 0:
			return
		var ba := BoneAttachment3D.new()
		ba.bone_idx = osso
		esq.add_child(ba)
		_celular = Node3D.new()
		ba.add_child(_celular)
		var corpo := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.075, 0.155, 0.009)
		corpo.mesh = bm
		var preto := StandardMaterial3D.new()
		preto.albedo_color = Color("0b0b0d")
		preto.roughness = 0.25
		preto.metallic = 0.4
		corpo.material_override = preto
		_celular.add_child(corpo)
		var tela := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.066, 0.14)
		tela.mesh = qm
		var tm := StandardMaterial3D.new()
		tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tm.albedo_color = Color("ffd400")
		tela.material_override = tm
		tela.position.z = 0.0052
		_celular.add_child(tela)
		# o osso vem com a escala do esqueleto: desfaz pra o celular ter o tamanho de verdade
		(func():
			var sc := ba.global_transform.basis.get_scale()
			if sc.x > 0.0001:
				_celular.scale = Vector3.ONE / sc
			_celular.position = Vector3(0, 0.09, 0.03) / maxf(sc.x, 0.0001)).call_deferred()
	_celular.visible = sim


static func ficha(id: String) -> Dictionary:
	for p in PERSONAGENS:
		if p["id"] == id and ResourceLoader.exists(p["arq"]):
			return p
	for p in PERSONAGENS:   # primeiro que existir (o avatar só existe quando o arquivo dele está no projeto)
		if p["id"] == "protagonista" and ResourceLoader.exists(p["arq"]):
			return p
	return PERSONAGENS[1]


## monta um personagem pronto: na altura certa, pé no chão e com as animações "drops/parado", "drops/anda", "drops/corre"
static var _cache_anims := {}
static func criar(arq: String, altura := 1.75) -> Node3D:
	var mod: Node3D = load(arq).instantiate()
	var caixa := _caixa(mod)
	if caixa.size.y > 0.01:
		var k := altura / caixa.size.y
		mod.scale = Vector3.ONE * k
		mod.position.y = -caixa.position.y * k
	var ap := mod.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap == null:
		ap = AnimationPlayer.new()
		ap.name = "AnimationPlayer"
		mod.add_child(ap)
	var esq := mod.find_child("Skeleton3D", true, false) as Skeleton3D
	if esq == null:
		return mod
	if arq.contains("/avaturn/") and ResourceLoader.exists(AVATURN_ANIMS):
		_roupa_avatar(mod)
		mod.set_meta("avatar", true)   # (19/12) avatar do Avaturn: animações do kit já passadas pro esqueleto dele
		if not _cache_anims.has(arq):
			_cache_anims[arq] = load(AVATURN_ANIMS)
	if not _cache_anims.has(arq):
		_cache_anims[arq] = _animacoes_ual(mod, esq) if esq.find_bone("spine_01") >= 0 else _animacoes_para(esq, ap)
	if not ap.has_animation_library("drops"):
		ap.add_animation_library("drops", _cache_anims[arq])
	return mod


static func e_ual(mod: Node) -> bool:
	if mod.has_meta("avatar"):
		return true   # mesmas animações (trabalho, carregar, pistola...), outro esqueleto
	var esq := mod.find_child("Skeleton3D", true, false) as Skeleton3D
	return esq != null and esq.find_bone("spine_01") >= 0


## animações do kit (já no mesmo esqueleto): só aponta as trilhas pro esqueleto deste boneco.
## Ficam com o nome original (Driving, Push, Sitting_Idle...) e com os apelidos do jogo (parado, anda, corre, danca)
static func _animacoes_ual(mod: Node, esq: Skeleton3D) -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	var fonte: AnimationLibrary = load(UAL_ANIMS)
	var caminho := String(mod.get_path_to(esq))
	for n in fonte.get_animation_list():
		var a: Animation = fonte.get_animation(n).duplicate(true)
		for t in a.get_track_count():
			var pth := String(a.track_get_path(t))
			a.track_set_path(t, NodePath(caminho + pth.substr(pth.find(":"))))
		lib.add_animation(n, a)
	for apelido in UAL_NOMES:
		if lib.has_animation(UAL_NOMES[apelido]):
			lib.add_animation(apelido, lib.get_animation(UAL_NOMES[apelido]))
	# parado segurando peça: pernas do "Idle", braços travados na pose do "Walk_Carry"
	if lib.has_animation("Idle") and lib.has_animation("Walk_Carry"):
		var wc := lib.get_animation("Walk_Carry")
		var ci: Animation = lib.get_animation("Idle").duplicate(true)
		for t in ci.get_track_count():
			if ci.track_get_type(t) != Animation.TYPE_ROTATION_3D:
				continue
			var osso := String(ci.track_get_path(t)).get_slice(":", 1)
			if not ["clavicle", "upperarm", "lowerarm", "hand", "thumb", "index", "middle", "ring", "pinky"].any(func(s): return osso.begins_with(s)):
				continue
			var tw := wc.find_track(ci.track_get_path(t), Animation.TYPE_ROTATION_3D)
			if tw < 0:
				continue
			var q := wc.rotation_track_interpolate(tw, 0.3)
			for k in range(ci.track_get_key_count(t) - 1, -1, -1):
				ci.track_remove_key(t, k)
			ci.rotation_track_insert_key(t, 0.0, q)
		lib.add_animation("Carry_Idle", ci)
	# (18/12) pintando com a pistola: pernas do Idle/Walk, braços na pose do "Idle_Torch" (braço esticado pra frente)
	if lib.has_animation("Idle_Torch"):
		for par in [["Mira_Idle", "Idle"], ["Mira_Walk", "Walk"], ["Mira_Agachado", "Crouch_Idle"], ["Mira_Agachado_Anda", "Crouch_Fwd"]]:
			if lib.has_animation(par[1]):
				lib.add_animation(par[0], _bracos_de(lib.get_animation(par[1]), lib.get_animation("Idle_Torch"), 0.6))
	return lib


## (19/12) AVATAR DO AVATURN (esqueleto Mixamo: Hips, Spine, LeftArm...): ossos equivalentes do kit UAL
const UAL_PARA_MIXAMO := {"Hips": "pelvis", "Spine": "spine_01", "Spine1": "spine_02", "Spine2": "spine_03",
	"Neck": "neck_01", "Head": "Head",
	"LeftShoulder": "clavicle_l", "LeftArm": "upperarm_l", "LeftForeArm": "lowerarm_l", "LeftHand": "hand_l",
	"RightShoulder": "clavicle_r", "RightArm": "upperarm_r", "RightForeArm": "lowerarm_r", "RightHand": "hand_r",
	"LeftUpLeg": "thigh_l", "LeftLeg": "calf_l", "LeftFoot": "foot_l", "LeftToeBase": "ball_l",
	"RightUpLeg": "thigh_r", "RightLeg": "calf_r", "RightFoot": "foot_r", "RightToeBase": "ball_r"}
const AVATURN_ANIMS := "res://modelos/personagens/avaturn/drops_anims.res"


static func e_mixamo(mod: Node) -> bool:
	var esq := mod.find_child("Skeleton3D", true, false) as Skeleton3D
	return esq != null and esq.find_bone("Hips") >= 0 and esq.find_bone("LeftUpLeg") >= 0


## passa TODAS as animações do kit UAL (com as derivadas: carregar, mira da pistola...) pro esqueleto Mixamo.
## Mesmo método do _animacoes_para: o giro de cada osso "no mundo" em relação à pose de descanso vai pro osso
## equivalente, com os ossos alinhados (pose T do Avaturn x pose do kit). O quadril também sobe/desce (sentar,
## agachar), na escala da altura de cada um. Roda uma vez (ferramentas/avatar_anims.gd) e fica salvo em .res.
static func retarget_ual(esq: Skeleton3D, raiz: Node) -> AnimationLibrary:
	var fonte: Node3D = load("res://modelos/personagens/protagonista.glb").instantiate()
	var fesq := fonte.find_child("Skeleton3D", true, false) as Skeleton3D
	var flib := _animacoes_ual(fonte, fesq)
	var lib := AnimationLibrary.new()
	var caminho_esq := str(raiz.get_path_to(esq))
	var mapa := {}   # alvo -> fonte
	for i in esq.get_bone_count():
		var nm := esq.get_bone_name(i)
		var fn := ""
		if UAL_PARA_MIXAMO.has(nm):
			fn = UAL_PARA_MIXAMO[nm]
		else:   # dedos: LeftHandIndex1 -> index_01_l
			for dedo in ["Thumb", "Index", "Middle", "Ring", "Pinky"]:
				for L in ["Left", "Right"]:
					var pre: String = L + "Hand" + dedo
					if nm.begins_with(pre) and nm.substr(pre.length()).is_valid_int():
						fn = "%s_%02d_%s" % [dedo.to_lower(), int(nm.substr(pre.length())), "l" if L == "Left" else "r"]
		if fn != "" and fesq.find_bone(fn) >= 0:
			mapa[i] = fesq.find_bone(fn)
	var s_rot := _giro_ate(fesq, fonte)
	var t_rot := _giro_ate(esq, raiz)
	var gs_rest := _globais(fesq, s_rot, {})
	var gt_rest := _globais(esq, t_rot, {})
	var alinha := {}
	var proximo := {"Hips": "Spine", "Spine": "Spine1", "Spine1": "Spine2", "Spine2": "Neck", "Neck": "Head"}
	for L in ["Left", "Right"]:
		proximo[L + "Shoulder"] = L + "Arm"
		proximo[L + "Arm"] = L + "ForeArm"
		proximo[L + "ForeArm"] = L + "Hand"
		proximo[L + "UpLeg"] = L + "Leg"
		proximo[L + "Leg"] = L + "Foot"
		proximo[L + "Foot"] = L + "ToeBase"
		for dedo in ["Thumb", "Index", "Middle", "Ring", "Pinky"]:
			proximo[L + "Hand" + dedo + "1"] = L + "Hand" + dedo + "2"
			proximo[L + "Hand" + dedo + "2"] = L + "Hand" + dedo + "3"
	for bi in mapa:
		var nm := esq.get_bone_name(bi)
		if not proximo.has(nm):
			continue
		var filho_t := esq.find_bone(proximo[nm])
		if filho_t < 0 or not mapa.has(filho_t):
			continue
		var fi: int = mapa[bi]
		var filho_s: int = mapa[filho_t]
		var dt: Vector3 = t_rot * (esq.get_bone_global_rest(filho_t).origin - esq.get_bone_global_rest(bi).origin)
		var ds: Vector3 = s_rot * (fesq.get_bone_global_rest(filho_s).origin - fesq.get_bone_global_rest(fi).origin)
		if dt.length() > 0.01 and ds.length() > 0.01:
			alinha[bi] = Quaternion(dt.normalized(), ds.normalized())
	# quem não tem alinhamento próprio (ponta de dedo, dedão 3...) herda o do osso de cima
	for bi in esq.get_bone_count():
		if alinha.has(bi):
			continue
		var pai := esq.get_bone_parent(bi)
		if pai >= 0 and alinha.has(pai) and mapa.has(bi):
			alinha[bi] = alinha[pai]
	# quadril: altura de cada um (pra sentar/agachar na medida certa)
	var hips_t := esq.find_bone("Hips")
	var pelvis_s := fesq.find_bone("pelvis")
	var k_alt := 1.0
	var hs: Vector3 = s_rot * fesq.get_bone_global_rest(pelvis_s).origin
	var ht: Vector3 = t_rot * esq.get_bone_global_rest(hips_t).origin
	if hs.y > 0.1:
		k_alt = ht.y / hs.y
	var hips_pai_t := esq.get_bone_parent(hips_t)
	for n in flib.get_animation_list():
		var origem: Animation = flib.get_animation(n)
		var nova := Animation.new()
		nova.length = origem.length
		nova.loop_mode = origem.loop_mode
		var trilha := {}
		var trilha_pos := -1
		var tempos := {}
		for t in origem.get_track_count():
			var tipo := origem.track_get_type(t)
			var fi := fesq.find_bone(str(origem.track_get_path(t).get_concatenated_subnames()))
			if fi < 0:
				continue
			if tipo == Animation.TYPE_ROTATION_3D:
				trilha[fi] = t
			elif tipo == Animation.TYPE_POSITION_3D and fi == pelvis_s:
				trilha_pos = t
			else:
				continue
			for c in origem.track_get_key_count(t):
				tempos[snappedf(origem.track_get_key_time(t, c), 0.001)] = true
		var lista := tempos.keys()
		lista.sort()
		if lista.is_empty():
			lista = [0.0]
		var novas := {}
		for bi in mapa:
			var nt := nova.add_track(Animation.TYPE_ROTATION_3D)
			nova.track_set_path(nt, NodePath(caminho_esq + ":" + esq.get_bone_name(bi)))
			novas[bi] = nt
		var np := -1
		if trilha_pos >= 0:
			np = nova.add_track(Animation.TYPE_POSITION_3D)
			nova.track_set_path(np, NodePath(caminho_esq + ":Hips"))
		for tm in lista:
			var locais := {}
			for fi in trilha:
				locais[fi] = origem.rotation_track_interpolate(trilha[fi], tm)
			var gs := _globais(fesq, s_rot, locais)
			var gt := {}
			for bi in esq.get_bone_count():
				var pai := esq.get_bone_parent(bi)
				var gpai: Quaternion = t_rot if pai < 0 else gt[pai]
				if mapa.has(bi):
					var fi: int = mapa[bi]
					var delta: Quaternion = gs[fi] * (gs_rest[fi] as Quaternion).inverse()
					if alinha.has(bi):
						delta = delta * (alinha[bi] as Quaternion)
					gt[bi] = (delta * gt_rest[bi]).normalized()
					nova.rotation_track_insert_key(novas[bi], tm, (gpai.inverse() * gt[bi]).normalized())
				else:
					gt[bi] = gpai * esq.get_bone_rest(bi).basis.get_rotation_quaternion()
			if np >= 0:
				# deslocamento do quadril em relação ao descanso, no "mundo", na escala do avatar
				var ps: Vector3 = origem.position_track_interpolate(trilha_pos, tm)
				var pai_s := fesq.get_bone_parent(pelvis_s)
				var base_s: Transform3D = fesq.get_bone_global_rest(pai_s) if pai_s >= 0 else Transform3D.IDENTITY
				var d_mundo: Vector3 = s_rot * (base_s * ps - base_s * fesq.get_bone_rest(pelvis_s).origin)
				var q_pai: Quaternion = t_rot if hips_pai_t < 0 else t_rot * esq.get_bone_global_rest(hips_pai_t).basis.get_rotation_quaternion()
				var d_local: Vector3 = q_pai.inverse() * d_mundo
				nova.position_track_insert_key(np, tm, esq.get_bone_rest(hips_t).origin + d_local * k_alt)
		lib.add_animation(n, nova)
	# giro que a ferramenta precisa na mão do avatar pra ficar igual à mão do kit
	for par in [["r", "RightHand", "hand_r"], ["l", "LeftHand", "hand_l"]]:
		var bi := esq.find_bone(par[1])
		var fi := fesq.find_bone(par[2])
		if bi >= 0 and fi >= 0:
			var al: Quaternion = alinha.get(bi, Quaternion.IDENTITY)
			lib.set_meta("corr_" + par[0], ((gt_rest[bi] as Quaternion).inverse() * al.inverse() * (gs_rest[fi] as Quaternion)).normalized())
	fonte.free()
	return lib


## animação 'base' com os braços travados na pose de 'bracos' no tempo t (pernas e quadril continuam os da base)
static func _bracos_de(base: Animation, bracos: Animation, t: float) -> Animation:
	var a: Animation = base.duplicate(true)
	for k in a.get_track_count():
		if a.track_get_type(k) != Animation.TYPE_ROTATION_3D:
			continue
		var osso := String(a.track_get_path(k)).get_slice(":", 1)
		if not ["clavicle", "upperarm", "lowerarm", "hand", "thumb", "index", "middle", "ring", "pinky", "neck", "head"].any(func(s): return osso.begins_with(s)):
			continue
		var tw := bracos.find_track(a.track_get_path(k), Animation.TYPE_ROTATION_3D)
		if tw < 0:
			continue
		var q := bracos.rotation_track_interpolate(tw, t)
		for i in range(a.track_get_key_count(k) - 1, -1, -1):
			a.track_remove_key(k, i)
		a.rotation_track_insert_key(k, 0.0, q)
	return a


## veste o protagonista: mostra a roupa escolhida, esconde a pele que ela cobre, pinta roupa, cabelo e pele
const COBRE := {"camiseta": ["tronco", "ombro"], "regata": ["tronco"], "calca": ["quadril", "coxa", "joelho", "canela"],
	"bermuda": ["quadril", "coxa", "joelho"], "tenis": ["pe", "tornozelo"], "sola": []}
static func vestir(mod: Node, visual: Dictionary) -> void:
	if mod.has_meta("avatar"):
		return   # o avatar já vem vestido (moletom, calça, tênis do Avaturn)
	var v := VISUAL_PADRAO.duplicate()
	v.merge(visual, true)
	var usando := [str(v["cima"]), str(v["baixo"]), "tenis", "sola"]
	var coberto := []
	for r in usando:
		coberto.append_array(COBRE.get(r, []))
	var cabelo := str(CABELOS.get(str(v["cabelo"]), "cabelo_social"))
	var cor_cab: Color = CORES_CABELO.get(str(v["cor_cabelo"]), CORES_CABELO["castanho"])
	for mi: MeshInstance3D in mod.find_children("*", "MeshInstance3D", true, false):
		var n := String(mi.name)
		var cor := Color(-1, 0, 0)
		if n.begins_with("roupa_"):
			var r := n.substr(6)
			mi.visible = r in usando
			cor = Color(str(v["cor_cima"])) if r in ["camiseta", "regata"] else (Color(str(v["cor_baixo"])) if r in ["calca", "bermuda"] else (Color(str(v["cor_tenis"])) if r == "tenis" else cor))
		elif n.begins_with("corpo_"):
			mi.visible = not (n.substr(6) in coberto)
			cor = PELES.get(str(v["pele"]), Color.WHITE)
		elif n.begins_with("cabelo_") or n == "barba" or n == "sobrancelha":
			mi.visible = n == cabelo or n == "sobrancelha" or (n == "barba" and bool(v["barba"]))
			cor = cor_cab
		if cor.r >= 0.0 and mi.visible and mi.mesh:
			var m0 := mi.mesh.surface_get_material(0)
			if m0 is StandardMaterial3D:
				var m: StandardMaterial3D = m0.duplicate()
				m.albedo_color = cor
				if n.begins_with("roupa_") and n != "roupa_tenis" and n != "roupa_sola":
					_tecido(m, n)
				mi.material_override = m


## (18/12) cara de pano: fosco, trama + dobras no relevo, brilho de tecido na beirada, os dois lados aparecem
## (antes era a cor lisa em cima do corpo e parecia gente pelada pintada)
static var _relevo_pano: Dictionary = {}
static func _tecido(m: StandardMaterial3D, n: String) -> void:
	m.roughness = 0.93
	m.metallic = 0.0
	m.metallic_specular = 0.25
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.rim_enabled = true
	m.rim = 0.35
	m.rim_tint = 0.65
	var jeans := n == "roupa_calca" or n == "roupa_bermuda"
	var k := "jeans" if jeans else "malha"
	if not _relevo_pano.has(k):
		var ns := FastNoiseLite.new()
		ns.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		ns.frequency = 0.012 if jeans else 0.008      # dobras largas, não pelo
		ns.fractal_octaves = 2
		var tx := NoiseTexture2D.new()
		tx.width = 512
		tx.height = 512
		tx.seamless = true
		tx.as_normal_map = true
		tx.bump_strength = 2.5
		tx.noise = ns
		_relevo_pano[k] = tx
	m.normal_enabled = true
	m.normal_texture = _relevo_pano[k]
	m.normal_scale = 0.35 if jeans else 0.3
	m.uv1_scale = Vector3(2, 2, 1)


## (23/12) roupa do avatar: a do Avaturn vinha com chamas soltas na calça e o material da calça era um espelho
## (aspereza 0, metal 1: dava um clarão branco no joelho). Agora é pano preto com a logo da Drops (ferramentas/roupa_drops.py)
const ROUPA_AVATAR := "res://modelos/personagens/avaturn/roupa_drops.png"
static var _mat_roupa: StandardMaterial3D
static func _roupa_avatar(mod: Node) -> void:
	if not ResourceLoader.exists(ROUPA_AVATAR):
		return
	for mi: MeshInstance3D in mod.find_children("avaturn_look_0*", "MeshInstance3D", true, false):
		if _mat_roupa == null:
			_mat_roupa = (mi.mesh.surface_get_material(0) as StandardMaterial3D).duplicate()
			_mat_roupa.albedo_texture = load(ROUPA_AVATAR)
			_mat_roupa.metallic = 0.0
			_mat_roupa.metallic_texture = null
			_mat_roupa.roughness = 0.92
			_mat_roupa.roughness_texture = null
			_mat_roupa.metallic_specular = 0.3
			_mat_roupa.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR   # onde eram as chamas: recorte
			_mat_roupa.alpha_scissor_threshold = 0.5
			_mat_roupa.cull_mode = BaseMaterial3D.CULL_DISABLED
			_mat_roupa.rim_enabled = true
			_mat_roupa.rim = 0.25
			_mat_roupa.rim_tint = 0.6
		mi.set_surface_override_material(0, _mat_roupa)


## personagem dançando (festinha/encontro): a dança do dançarino passada pro esqueleto dele, já tocando
static var _cache_danca := {}
static func criar_dancando(arq: String, altura := 1.75) -> Node3D:
	var mod: Node3D = load(arq).instantiate()
	var caixa := _caixa(mod)
	if caixa.size.y > 0.01:
		var k := altura / caixa.size.y
		mod.scale = Vector3.ONE * k
		mod.position.y = -caixa.position.y * k
	var ap := mod.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap == null:
		ap = AnimationPlayer.new()
		ap.name = "AnimationPlayer"
		mod.add_child(ap)
	var esq := mod.find_child("Skeleton3D", true, false) as Skeleton3D
	if esq == null:
		return mod
	if arq.contains("/avaturn/"):
		_roupa_avatar(mod)
	if not _cache_danca.has(arq):
		_cache_danca[arq] = _animacoes_para(esq, ap, DANCA, [["danca", ""]])
	if not ap.has_animation_library("drops"):
		ap.add_animation_library("drops", _cache_danca[arq])
	if ap.has_animation("drops/danca"):
		ap.play("drops/danca")
	return mod


## só os giros (a dança não pode arrastar o boneco nem mexer no tamanho dos ossos)
static func _so_giros(a: Animation) -> Animation:
	for t in range(a.get_track_count() - 1, -1, -1):
		var tp := a.track_get_type(t)
		if tp == Animation.TYPE_SCALE_3D or (tp == Animation.TYPE_POSITION_3D and not str(a.track_get_path(t)).contains("Hips")):
			a.remove_track(t)
	return a


## copia andar/correr/parado do mecânico pro esqueleto de outro personagem (mesmos nomes de osso do Mixamo),
## corrigindo a diferença de pose de descanso de cada osso
static func _animacoes_para(esq: Skeleton3D, ap: AnimationPlayer, arq_fonte := BASE_ANIM, pares := [["parado", "Fa"], ["anda", "andar"], ["corre", "run"]]) -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	var fonte: Node3D = load(arq_fonte).instantiate()
	var fap := fonte.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var fesq := fonte.find_child("Skeleton3D", true, false) as Skeleton3D
	if fap == null or fesq == null:
		fonte.free()
		return lib
	var raiz := ap.get_node(ap.root_node)
	var caminho_esq := str(raiz.get_path_to(esq))
	var mesmo := fesq.get_bone_count() == esq.get_bone_count() and fesq.get_bone_name(0) == esq.get_bone_name(0)
	# osso do alvo <- osso da fonte (nomes do Mixamo)
	var por_chave := {}
	for i in fesq.get_bone_count():
		por_chave[_chave_osso(fesq.get_bone_name(i))] = i
	var mapa := {}   # alvo -> fonte
	for i in esq.get_bone_count():
		var k := _chave_osso(esq.get_bone_name(i))
		if por_chave.has(k):
			mapa[i] = por_chave[k]
	var s_rot := _giro_ate(fesq, fonte)
	var t_rot := _giro_ate(esq, esq.owner if esq.owner else esq.get_parent())
	var gs_rest := _globais(fesq, s_rot, {})
	var gt_rest := _globais(esq, t_rot, {})
	# poses de descanso diferentes (T x A): alinha a direção dos ossos principais do alvo com a da fonte.
	# Mão, dedos e cabeça não se alinham sozinhos (osso curto/torto dá pulso quebrado e dedo torto):
	# herdam o alinhamento do osso de cima, então ficam retos em relação ao antebraço/pescoço.
	var alinha := {}
	var proximo := {"Hips": "Spine", "Spine": "Spine1", "Spine1": "Spine2", "Spine2": "Neck", "Neck": "Head"}
	for L in ["Left", "Right"]:
		proximo[L + "Shoulder"] = L + "Arm"
		proximo[L + "Arm"] = L + "ForeArm"
		proximo[L + "ForeArm"] = L + "Hand"
		proximo[L + "UpLeg"] = L + "Leg"
		proximo[L + "Leg"] = L + "Foot"
		proximo[L + "Foot"] = L + "ToeBase"
	var t_por_chave := {}
	for bi in mapa:
		t_por_chave[_chave_osso(esq.get_bone_name(bi))] = bi
	for bi in mapa:
		var k := _chave_osso(esq.get_bone_name(bi))
		if not proximo.has(k) or not t_por_chave.has(proximo[k]):
			continue
		var filho_t: int = t_por_chave[proximo[k]]
		var fi: int = mapa[bi]
		var filho_s: int = mapa[filho_t]
		var dt: Vector3 = t_rot * (esq.get_bone_global_rest(filho_t).origin - esq.get_bone_global_rest(bi).origin)
		var ds: Vector3 = s_rot * (fesq.get_bone_global_rest(filho_s).origin - fesq.get_bone_global_rest(fi).origin)
		if dt.length() > 0.03 and ds.length() > 0.03:   # osso "colado" no pai (Auto-Rig Pro) não dá direção confiável
			alinha[bi] = Quaternion(dt.normalized(), ds.normalized())
	# quem não tem alinhamento próprio herda o do osso de cima (em ordem: pai antes do filho)
	var herdar := func(eu: Callable, bi: int) -> Variant:
		if alinha.has(bi):
			return alinha[bi]
		var pai := esq.get_bone_parent(bi)
		if pai < 0:
			return null
		var q = eu.call(eu, pai)
		if q != null and mapa.has(bi):
			alinha[bi] = q
		return q
	for bi in mapa:
		herdar.call(herdar, bi)
	for par in pares:
		var origem: Animation = null
		for n in fap.get_animation_list():
			if n.begins_with(par[1]):
				origem = fap.get_animation(n)
		if origem == null:
			continue
		var nova := Animation.new()
		nova.length = origem.length
		nova.loop_mode = Animation.LOOP_LINEAR
		if mesmo:
			nova = origem.duplicate(true)
			nova.loop_mode = Animation.LOOP_LINEAR
			if par[0] != "parado":
				_tirar_deslocamento(nova, esq, t_rot.inverse() * Vector3.UP)
			if par[0] == "danca":
				nova = _so_giros(nova)
			lib.add_animation(par[0], nova)
			continue
		# trilhas de giro da fonte por osso + todos os tempos de chave
		var trilha := {}
		var tempos := {}
		for t in origem.get_track_count():
			if origem.track_get_type(t) != Animation.TYPE_ROTATION_3D:
				continue
			var fi := fesq.find_bone(str(origem.track_get_path(t).get_concatenated_subnames()))
			if fi < 0:
				continue
			trilha[fi] = t
			for c in origem.track_get_key_count(t):
				tempos[snappedf(origem.track_get_key_time(t, c), 0.001)] = true
		var lista := tempos.keys()
		lista.sort()
		var novas := {}
		for bi in mapa:
			var nt := nova.add_track(Animation.TYPE_ROTATION_3D)
			nova.track_set_path(nt, NodePath(caminho_esq + ":" + esq.get_bone_name(bi)))
			novas[bi] = nt
		for tm in lista:
			var locais := {}
			for fi in trilha:
				locais[fi] = origem.rotation_track_interpolate(trilha[fi], tm)
			var gs := _globais(fesq, s_rot, locais)
			# mesmo giro "no mundo" (em relação à pose de descanso) aplicado ao osso do alvo
			var gt := {}
			for bi in esq.get_bone_count():
				var pai := esq.get_bone_parent(bi)
				var gpai: Quaternion = t_rot if pai < 0 else gt[pai]
				if mapa.has(bi):
					var fi: int = mapa[bi]
					var delta: Quaternion = gs[fi] * (gs_rest[fi] as Quaternion).inverse()
					if alinha.has(bi):
						delta = delta * (alinha[bi] as Quaternion)
					gt[bi] = (delta * gt_rest[bi]).normalized()
					nova.rotation_track_insert_key(novas[bi], tm, (gpai.inverse() * gt[bi]).normalized())
				else:
					gt[bi] = gpai * esq.get_bone_rest(bi).basis.get_rotation_quaternion()
		lib.add_animation(par[0], nova)
	fonte.free()
	return lib


## giro global de cada osso (com o giro do esqueleto dentro do modelo); 'locais' troca o giro de descanso por um animado
static func _globais(sk: Skeleton3D, base: Quaternion, locais: Dictionary) -> Dictionary:
	var g := {}
	for i in sk.get_bone_count():
		var pai := sk.get_bone_parent(i)
		var l: Quaternion = locais[i] if locais.has(i) else sk.get_bone_rest(i).basis.get_rotation_quaternion()
		g[i] = ((base if pai < 0 else g[pai]) * l).normalized()
	return g


## giro do nó do esqueleto em relação a um nó de cima (ex.: Armature girada -90° no Sketchfab)
static func _giro_ate(n: Node, raiz: Node) -> Quaternion:
	var q := Quaternion.IDENTITY
	var x: Node = n
	while x != null and x != raiz:
		if x is Node3D:
			q = (x as Node3D).quaternion * q
		x = x.get_parent()
	return q


static func _caixa(raiz: Node3D) -> AABB:
	var cx := AABB()
	var primeira := true
	for n in raiz.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		var b: AABB = m.transform * m.get_aabb()
		var p := m.get_parent()
		while p and p != raiz:
			if p is Node3D:
				b = (p as Node3D).transform * b
			p = p.get_parent()
		cx = b if primeira else cx.merge(b)
		primeira = false
	return cx


## as animações de andar/correr empurram o quadril pra frente: o jogo é quem anda, então zera isso
static func _tirar_deslocamento(a: Animation, esq: Skeleton3D = null, cima := Vector3.UP) -> void:
	for t in a.get_track_count():
		if a.track_get_type(t) != Animation.TYPE_POSITION_3D:
			continue
		if not str(a.track_get_path(t)).contains("Hips"):
			continue
		var n := a.track_get_key_count(t)
		if n == 0:
			continue
		# quadril fica no lugar dele de descanso (no chão do jogo): sobra só o sobe-desce e o balanço pros lados
		var ref: Vector3 = a.track_get_key_value(t, 0)
		if esq:
			var hi := esq.find_bone(str(a.track_get_path(t).get_concatenated_subnames()))
			if hi >= 0:
				ref = esq.get_bone_rest(hi).origin
		var up := cima.normalized()
		var h0: Vector3 = (a.track_get_key_value(t, 0) as Vector3) - ref
		var hN: Vector3 = (a.track_get_key_value(t, n - 1) as Vector3) - ref
		h0 -= up * h0.dot(up)
		hN -= up * hN.dot(up)
		var media := Vector3.ZERO
		for k in n:
			var v: Vector3 = (a.track_get_key_value(t, k) as Vector3) - ref
			v -= up * v.dot(up)
			media += v - h0.lerp(hN, float(k) / maxf(1.0, float(n - 1)))
		media /= float(n)
		for k in n:
			var v: Vector3 = a.track_get_key_value(t, k)
			var d := v - ref
			var hz := d - up * d.dot(up)
			var tend := h0.lerp(hN, float(k) / maxf(1.0, float(n - 1)))
			a.track_set_key_value(t, k, ref + up * d.dot(up) + (hz - tend - media))


static func _chave_osso(n: String) -> String:
	var s := n.replace("mixamorig:", "").replace("mixamorig_", "").replace("mixamorig", "").replace("_Armature", "")
	var i := s.rfind("_")
	if i > 0 and s.substr(i + 1).is_valid_int():
		s = s.substr(0, i)
	return s


## (17/12) andar sem "robô": em vez de trocar seco entre parado / andar / correr, uma AnimationTree mistura as três
## pela velocidade de verdade (BlendSpace1D com os passos sincronizados). Ao acelerar, o passo vai alongando aos
## poucos; ao parar, desacelera. As outras animações (trabalho, dança, sentar, carregar) entram por cima com
## transição suave de 0,25 s. Só no protagonista do kit novo (esqueleto UAL).
var arvore: AnimationTree
var _bt: AnimationNodeBlendTree
var _slot := 0
var _inclina := 0.0
var _giro_ant := 0.0
const LOCO := ["parado", "anda", "corre"]


## (23/12) CAPTURA: com os passos de captura de movimento a árvore é outra. Os três passos (andar, trotar, correr)
## têm a mesma duração e a mesma fase, então misturam sem embolar a perna; o "parado" fica fora dessa mistura (com o
## ritmo dele) e de vez em quando faz uma coisa diferente (coça a cabeça, mão na cintura).
var _metros := []             # [velocidade natural, metros por volta] de andar / trotar / correr
var vivo: CorpoVivo           # cabeça que olha, peito que puxa a curva
var gesto := {}               # (23/12) serviço instantâneo: {"ponto", "tomba", "curva"} manda no corpo enquanto trabalha
var olha_yaw := 0.0           # pra onde a câmera olha (a cabeça acompanha)
var olha := false
var _mexe := [0.0, 0.0]       # quanto é passo (1) e quanto é parado (0), com mola
var _giro_vel := [0.0, 0.0]
var _vel_ant := 0.0
var _quieto := 0.0
var _prox_mania := 9.0
var _mania := 0


func _montar_arvore() -> void:
	if anim == null or not anim.has_animation("drops/Idle") or not anim.has_animation("drops/Walk"):
		return
	_bt = AnimationNodeBlendTree.new()
	var bs := AnimationNodeBlendSpace1D.new()
	bs.sync = true
	bs.min_space = 0.0
	bs.max_space = 8.0
	var pontos := [["drops/Idle", 0.0], ["drops/Walk", passo_anda], ["drops/Jog_Fwd", passo_corre], ["drops/Sprint", passo_corre * 1.45]]
	if not _metros.is_empty():
		pontos = [["drops/Laco_Walk", _metros[0][0]], ["drops/Laco_Jog_Fwd", _metros[1][0]], ["drops/Laco_Sprint", _metros[2][0]]]
	for par in pontos:
		if not anim.has_animation(par[0]):
			continue
		var an := AnimationNodeAnimation.new()
		an.animation = par[0]
		bs.add_blend_point(an, par[1], -1, StringName(str(par[0]).get_file()))
	if _metros.is_empty():
		_bt.add_node("loco", bs, Vector2(0, 0))
	else:
		_bt.add_node("passos", bs, Vector2(-900, 0))
		_bt.add_node("fase", AnimationNodeTimeSeek.new(), Vector2(-700, 0))
		_bt.add_node("ritmo", AnimationNodeTimeScale.new(), Vector2(-500, 0))
		for par in [["em_pe", "drops/Idle"], ["mania", "drops/Idle_b"]]:
			var an := AnimationNodeAnimation.new()
			an.animation = par[1]
			_bt.add_node(par[0], an, Vector2(-700, 200))
		var os := AnimationNodeOneShot.new()
		os.fadein_time = 0.7
		os.fadeout_time = 0.8
		_bt.add_node("quieto", os, Vector2(-500, 200))
		_bt.add_node("loco", AnimationNodeBlend2.new(), Vector2(-200, 0))
		_bt.connect_node("fase", 0, "passos")
		_bt.connect_node("ritmo", 0, "fase")
		_bt.connect_node("quieto", 0, "em_pe")
		_bt.connect_node("quieto", 1, "mania")
		_bt.connect_node("loco", 0, "quieto")
		_bt.connect_node("loco", 1, "ritmo")
	for n in ["a", "b"]:
		var an := AnimationNodeAnimation.new()
		an.animation = "drops/Idle"
		_bt.add_node(n, an, Vector2(0, 200))
	var tr := AnimationNodeTransition.new()
	tr.xfade_time = 0.25
	for n in ["loco", "a", "b"]:
		tr.add_input(n)
	for i in 3:
		tr.set_input_reset(i, i > 0)   # animação de trabalho/sentar começa do começo
	_bt.add_node("tr", tr, Vector2(300, 0))
	_bt.add_node("ts", AnimationNodeTimeScale.new(), Vector2(500, 0))
	_bt.connect_node("tr", 0, "loco")
	_bt.connect_node("tr", 1, "a")
	_bt.connect_node("tr", 2, "b")
	_bt.connect_node("ts", 0, "tr")
	_bt.connect_node("output", 0, "ts")
	arvore = AnimationTree.new()
	arvore.name = "Andar"
	arvore.tree_root = _bt
	anim.get_parent().add_child(arvore)
	arvore.root_node = arvore.get_path_to(anim.get_node(anim.root_node))
	arvore.anim_player = arvore.get_path_to(anim)
	arvore.active = true
	arvore.set("parameters/ts/scale", 1.0)
	if not _metros.is_empty():
		arvore.set("parameters/passos/blend_position", _metros[0][0])
		arvore.set("parameters/loco/blend_amount", 0.0)


## (23/12) velocidade de verdade -> mistura dos passos, ritmo da perna (o pé apoiado não patina) e parado
func _andar_captura(dt: float, v: float) -> void:
	var w: Array = _metros[0]
	var j: Array = _metros[1]
	var s: Array = _metros[2]
	var alvo: float = w[0]
	if v > CORRE * 0.97:
		alvo = s[0]
	elif v > j[0]:
		alvo = lerpf(j[0], s[0], (v - j[0]) / maxf(CORRE * 0.97 - j[0], 0.01))
	elif v > vel_anda:
		alvo = lerpf(w[0], j[0], (v - vel_anda) / maxf(j[0] - vel_anda, 0.01))
	var bp := lerpf(float(arvore.get("parameters/passos/blend_position")), alvo, 1.0 - exp(-dt * 11.0))
	arvore.set("parameters/passos/blend_position", bp)
	var metros: float = lerpf(w[1], j[1], clampf((bp - w[0]) / (j[0] - w[0]), 0.0, 1.0)) if bp < j[0] \
		else lerpf(j[1], s[1], clampf((bp - j[0]) / (s[0] - j[0]), 0.0, 1.0))
	arvore.set("parameters/ritmo/scale", maxf(v, 0.75) / metros)
	if v > 0.12 and _mexe[0] < 0.04 and _vel_ant <= 0.12:
		arvore.set("parameters/fase/seek_request", 0.2)   # sai andando com as pernas juntas, uma já indo pra frente
	_vel_ant = v
	CorpoVivo.mola(_mexe, smoothstep(0.08, 0.7, v), 17.0 if v > 0.4 else 13.0, dt)
	arvore.set("parameters/loco/blend_amount", clampf(_mexe[0], 0.0, 1.0))
	# parado há um tempo: faz alguma coisa de gente
	_quieto = _quieto + dt if v < 0.05 else 0.0
	if v > 0.05 and bool(arvore.get("parameters/quieto/active")):
		arvore.set("parameters/quieto/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	elif _quieto > _prox_mania and not bool(arvore.get("parameters/quieto/active")):
		_mania = 1 - _mania
		(_bt.get_node("mania") as AnimationNodeAnimation).animation = "drops/Idle_b" if _mania == 1 else "drops/Idle_c"
		arvore.set("parameters/quieto/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
		_quieto = 0.0
		_prox_mania = randf_range(12.0, 22.0)
	if not (atual in LOCO):
		arvore.set("parameters/tr/transition_request", "loco")
	atual = "corre" if v > 2.6 else ("anda" if v > 0.15 else "parado")
	arvore.set("parameters/ts/scale", 1.0)


## cabeça, peito e tronco (CorpoVivo): alvos a cada quadro da tela
func _vida(dt: float) -> void:
	if vivo == null:
		return
	vivo.ponto = gesto.get("ponto")
	if not gesto.is_empty():
		vivo.forca = 1.0
		vivo.olhar = 0.0
		vivo.curva = float(gesto.get("curva", 0.0))
		vivo.tomba = float(gesto.get("tomba", 0.0))
		vivo.passo(dt)
		return
	var livre := _trab.is_empty() and not dancando and not mirando and not olhar_fixo
	vivo.forca = (0.0 if not livre else (0.6 if carregando else 1.0))
	var d := wrapf(olha_yaw - modelo.rotation.y, -PI, PI)
	var mania := arvore != null and not _metros.is_empty() and bool(arvore.get("parameters/quieto/active"))
	# olha pra onde a câmera olha até uns 80°; câmera atrás da nuca (olhando de frente pro boneco) volta a olhar reto
	vivo.olhar = 0.0 if not olha or mania or absf(d) > 2.2 else clampf(d, -1.3, 1.3) * (1.0 if _plano < 2.6 else 0.6)
	var falta := wrapf(_yaw_alvo - modelo.rotation.y, -PI, PI) if _girar else 0.0
	vivo.curva = clampf(falta * 0.55, -0.5, 0.5)
	var ac := (_plano - _plano_ant) / maxf(dt, 0.001)
	_plano_ant = _plano
	_acel = lerpf(_acel, ac, 1.0 - exp(-dt * 9.0))
	vivo.tomba = clampf(_acel * 0.018, -0.16, 0.16)
	vivo.passo(dt)


var _acel := 0.0
var _plano_ant := 0.0


## ritmo da animação (1 = normal). Com a árvore, quem manda é o TimeScale dela.
func ritmo(v: float) -> void:
	if arvore:
		arvore.set("parameters/ts/scale", v)
	elif anim:
		anim.speed_scale = v


func _tocar(qual: String) -> void:
	if arvore:
		if qual == atual:
			return
		if qual in LOCO:
			# força a mistura pro lugar certo (quem anda sem física, ex.: escada da laje)
			if _metros.is_empty():
				arvore.set("parameters/loco/blend_position", [0.0, passo_anda, passo_corre][LOCO.find(qual)])
			else:
				var m: Array = _metros[0 if qual != "corre" else 2]
				_mexe = [0.0 if qual == "parado" else 1.0, 0.0]
				arvore.set("parameters/passos/blend_position", m[0])
				arvore.set("parameters/ritmo/scale", float(m[0]) / float(m[1]))
				arvore.set("parameters/loco/blend_amount", _mexe[0])
			if not (atual in LOCO):
				arvore.set("parameters/tr/transition_request", "loco")
			atual = qual
			return
		var nome2 := "drops/" + qual
		if not anim.has_animation(nome2):
			return
		_slot = 1 - _slot
		var slot := "a" if _slot == 0 else "b"
		(_bt.get_node(slot) as AnimationNodeAnimation).animation = nome2
		arvore.set("parameters/tr/transition_request", slot)
		atual = qual
		return
	if anim == null or qual == atual:
		return
	var nome := ""
	if anim.has_animation("drops/" + qual):
		nome = "drops/" + qual
	elif qual == "danca" and anim.has_animation("danca"):
		nome = "danca"
	if nome == "":
		return
	atual = qual
	anim.play(nome, 0.25)


## (fase 2) trabalho na oficina: anda até 'ponto', vira pra 'olhar', faz a animação por 'dur' segundos.
## 'progresso' recebe 0..1 enquanto trabalha; 'ao_fim' roda no final. Enquanto isso o controle fica travado.
var _trab := {}

func ocupado() -> bool:
	return not _trab.is_empty()


func trabalhar(ponto: Vector3, olhar: Vector3, animacao: String, dur: float, ao_fim: Callable = Callable(), progresso: Callable = Callable(), ferramenta := "", cor := Color.WHITE) -> void:
	if not _trab.is_empty() and (_trab["fim"] as Callable).is_valid():
		(_trab["fim"] as Callable).call()   # o anterior termina na hora
	segurar("")
	_trab = {"ponto": ponto, "olhar": olhar, "anim": animacao, "dur": dur, "t": 0.0, "andando": 0.0, "ferr": ferramenta, "cor": cor,
		"fim": ao_fim, "prog": progresso, "fase": "ir" if Vector2(ponto.x - global_position.x, ponto.z - global_position.z).length() > 0.35 else "fazer"}
	dancando = false


## ferramenta na mão direita ("" = mão vazia)
var _ferr: Node3D
func segurar(nome: String, cor := Color.WHITE) -> void:
	if _ferr:
		_ferr.get_parent().get_parent().queue_free()   # BoneAttachment (ferramenta -> giro -> osso)
		_ferr = null
	if nome == "" or modelo == null:
		return
	var esq := modelo.find_child("Skeleton3D", true, false) as Skeleton3D
	var mao: String = Ferramenta.MAO.get(nome, "r")
	var osso := "hand_" + mao
	var corr := Quaternion.IDENTITY
	if esq and esq.find_bone(osso) < 0 and modelo.has_meta("avatar"):
		# (19/12) avatar (Mixamo): mão com outro nome e outro "eixo" — a ferramenta gira pra ficar igual na mão
		osso = "RightHand" if mao == "r" else "LeftHand"
		var lib: AnimationLibrary = _cache_anims.get("res://modelos/personagens/avaturn/drops.glb")
		if lib and lib.has_meta("corr_" + mao):
			corr = lib.get_meta("corr_" + mao)
	if esq == null or esq.find_bone(osso) < 0:
		return
	var ba := BoneAttachment3D.new()
	ba.bone_name = osso
	esq.add_child(ba)
	var giro := Node3D.new()
	giro.quaternion = corr
	ba.add_child(giro)
	_ferr = Ferramenta.criar(nome, cor, mao == "l")
	giro.add_child(_ferr)


func _trabalho(dt: float) -> void:
	var tb := _trab
	if tb["fase"] == "ir":
		var d := Vector3(tb["ponto"].x - global_position.x, 0, tb["ponto"].z - global_position.z)
		tb["andando"] += dt
		if d.length() < 0.3 or tb["andando"] > 3.0:
			if d.length() >= 0.3:   # travou em alguma coisa: chega de uma vez
				global_position = Vector3(tb["ponto"].x, global_position.y, tb["ponto"].z)
			tb["fase"] = "fazer"
			desejo = Vector3.ZERO
			if str(tb["ferr"]) != "":
				segurar(str(tb["ferr"]), tb["cor"])
				Ferramenta.soltar(_ferr, true)
		else:
			desejo = d.normalized()
			correndo = false
		return
	desejo = Vector3.ZERO
	var o: Vector3 = tb["olhar"] - global_position
	if Vector2(o.x, o.z).length() > 0.05:
		var yaw := atan2(o.x, o.z)
		if str(tb["ferr"]) == "pistola":
			# demão de tinta: o corpo varre de um lado pro outro, devagar (a pistola fica na mão esquerda, esticada)
			yaw += sin(float(tb["t"]) * 2.4) * 0.38
		_yaw_alvo = yaw
		_girar = true
	_tocar(str(tb["anim"]))
	ritmo(1.0)
	tb["t"] += dt
	var k := clampf(float(tb["t"]) / maxf(float(tb["dur"]), 0.01), 0.0, 1.0)
	if (tb["prog"] as Callable).is_valid():
		(tb["prog"] as Callable).call(k)
	if k >= 1.0:
		var fim: Callable = tb["fim"]
		_trab = {}
		segurar("")
		_tocar("parado")
		if fim.is_valid():
			fim.call()


## corpo inclina um pouquinho pra dentro da curva e pra frente quando corre (tira a cara de boneco duro)
func _balanco(dt: float, plano: float) -> void:
	if modelo == null:
		return
	var giro := modelo.rotation.y
	var w := wrapf(giro - _giro_ant, -PI, PI) / maxf(dt, 0.001)
	_giro_ant = giro
	var lado := clampf(-w * plano * 0.025, -0.14, 0.14) if _trab.is_empty() and not dancando else 0.0
	_inclina = lerpf(_inclina, lado, 1.0 - exp(-dt * 8.0))
	var frente := clampf((plano - 2.0) * 0.025, 0.0, 0.08) if not carregando else 0.0
	modelo.rotation.z = _inclina
	modelo.rotation.x = lerpf(modelo.rotation.x, frente, 1.0 - exp(-dt * 6.0))


func dancar(sim: bool) -> void:
	dancando = sim
	if sim:
		_tocar("danca")


## (18/12) primeira pessoa: esconde o corpo (fica só a sombra). O que está na mão (peça, roda, ferramenta) continua.
func corpo_visivel(sim: bool) -> void:
	if modelo == null:
		return
	for n in modelo.find_children("*", "GeometryInstance3D", true, false):
		var a: Node = n.get_parent()
		var na_mao := false
		while a and a != modelo:
			if a is BoneAttachment3D:
				na_mao = true
				break
			a = a.get_parent()
		if not na_mao:
			(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sim else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func lisa() -> Vector3:
	if not _tem_p:
		return global_position
	return _p_ant.lerp(_p_cur, clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0))


## (17/12 noite) boneco menos "travado": o giro, a inclinação e a subida de degrau eram feitos no passo da
## física (60 vezes por segundo) e davam tranco em monitor de 75/144 Hz ou quando o FPS oscila. Agora a física
## só diz pra onde virar e o visual gira liso a cada quadro da tela.
var _yaw_alvo := 0.0
var _girar := false
var _degrau_y := 0.0      # subiu degrau de uma vez: o boneco desce visualmente e "sobe" em ~0,15 s
var _plano := 0.0
var _dir_lisa := Vector3.ZERO   # (18/12) direção em que o boneco anda, girando aos poucos (faz curva, não "esquina")

func _process(dt: float) -> void:
	if modelo == null:
		return
	pos_lisa = lisa()
	_degrau_y = lerpf(_degrau_y, 0.0, 1.0 - exp(-dt * 16.0))
	modelo.position = _base_modelo + (pos_lisa - global_position) + Vector3(0, _degrau_y, 0) + avanco
	if _girar:
		# (23/12) giro com mola: começa e termina macio (antes saía virado de uma vez e ia freando: cara de boneco)
		var vel_giro := 14.0 if not _trab.is_empty() else (30.0 if (mirando or olhar_fixo) else (15.0 if _plano < 2.6 else 13.0))
		_giro_vel[0] = 0.0
		var falta := wrapf(_yaw_alvo - modelo.rotation.y, -PI, PI)
		CorpoVivo.mola(_giro_vel, falta, vel_giro, dt)
		modelo.rotation.y = wrapf(modelo.rotation.y + _giro_vel[0], -PI, PI)
	else:
		_giro_vel[1] = 0.0
	_balanco(dt, _plano)
	_vida(dt)


func _physics_process(dt: float) -> void:
	var agora := global_position
	if not _tem_p or agora.distance_to(_p_cur) > 3.0:   # teleporte/entrou no carro: sem interpolar
		_p_cur = agora
	_p_ant = _p_cur
	_p_cur = agora
	_tem_p = true
	if not _trab.is_empty():
		_trabalho(dt)
	var vel := (CORRE if correndo and not carregando and not mirando else vel_anda * ((0.45 if agachado else 0.7) if mirando else 1.0)) * minf(1.0, desejo.length())
	# (18/12) andar menos "quadrado": no teclado a direção pula de 90° em 90°. Agora o rumo gira aos poucos
	# (faz curva como gente), mais rápido andando que correndo; meia-volta é quase na hora (não dá a volta inteira).
	# Mirando/primeira pessoa continua na hora (anda de lado pra pintar).
	var quer_dir := desejo.normalized() if desejo.length() > 0.05 else Vector3.ZERO
	if quer_dir != Vector3.ZERO:
		if _dir_lisa == Vector3.ZERO or mirando or olhar_fixo or not _trab.is_empty():
			_dir_lisa = quer_dir
		else:
			var ang := _dir_lisa.signed_angle_to(quer_dir, Vector3.UP)
			var giro_max := (11.0 if correndo else 15.0) * dt   # (18/12 noite) era 5,5/8: ficou "travado"
			if absf(ang) > 2.4:
				giro_max *= 3.0      # meia-volta: vira rápido no lugar
			_dir_lisa = _dir_lisa.rotated(Vector3.UP, clampf(ang, -giro_max, giro_max)).normalized()
	var alvo := _dir_lisa * vel if quer_dir != Vector3.ZERO else Vector3.ZERO
	if quer_dir == Vector3.ZERO and Vector2(velocity.x, velocity.z).length() < 0.05:
		_dir_lisa = Vector3.ZERO
	# arranca e para rápido, com só um tiquinho de peso (7/9 era seco demais, 4,5/6,5 ficou lerdo/travado)
	# (23/12) e com teto de arrancada/freada (m/s²): correr não sai de 0 a 4,4 m/s num piscar, dá uns passos pra embalar
	var k := 1.0 - exp(-dt * (10.0 if alvo.length() > 0.05 else 12.0))
	var muda := (Vector3(alvo.x, 0, alvo.z) - Vector3(velocity.x, 0, velocity.z)) * k
	if not (mirando or olhar_fixo):
		muda = muda.limit_length((13.0 if alvo.length() > 0.05 else 17.0) * dt)
	velocity.x += muda.x
	velocity.z += muda.z
	if not is_on_floor():
		velocity.y -= gravidade * dt
	# sobe degrau (calçada, piso da oficina): se vai bater, tenta passar 30 cm mais alto
	var anda := Vector3(velocity.x, 0, velocity.z) * dt
	# (23/12) só quando é quina de verdade: rampa, ladeira e escada têm o chão inclinado, e o pulinho de 32 cm a cada
	# quadro nelas deixava o boneco subindo aos solavancos
	var bate := KinematicCollision3D.new()
	if anda.length() > 0.001 and not sem_degrau and test_move(global_transform, anda, bate) and bate.get_normal().y < cos(floor_max_angle):
		var acima := global_transform.translated(Vector3.UP * 0.32)
		if not test_move(global_transform, Vector3.UP * 0.32) and not test_move(acima, anda):
			global_position += Vector3.UP * 0.32
			_degrau_y -= 0.32   # a cápsula pulou; o boneco acompanha suave (sem tranco)
	var y_antes := global_position.y
	move_and_slide()
	var queda := global_position.y - y_antes
	if queda < -0.08 and is_on_floor() and queda > -0.5:
		_degrau_y -= queda   # desceu degrau/caiu do pulinho: sem tranco também
	_degrau_y = clampf(_degrau_y, -0.5, 0.5)
	var plano := Vector2(velocity.x, velocity.z).length()
	_plano = plano
	if mirando or olhar_fixo:
		_yaw_alvo = mira_yaw
		_girar = true
	elif plano > 0.3:
		if dancando and desejo.length() > 0.1:
			dancando = false
		_yaw_alvo = atan2(velocity.x, velocity.z)
		_girar = true
	elif _trab.is_empty():
		_girar = false
	if not _trab.is_empty() and _trab["fase"] == "fazer":
		pass   # a animação do trabalho manda
	elif mirando and anim and anim.has_animation("drops/Mira_Walk"):
		correndo = false
		var ag := agachado and anim.has_animation("drops/Mira_Agachado")
		if plano > 0.15:
			_tocar("Mira_Agachado_Anda" if ag else "Mira_Walk")
			ritmo(clampf(plano / passo_anda, 0.5, 1.3))
		else:
			_tocar("Mira_Agachado" if ag else "Mira_Idle")
			ritmo(1.0)
	elif carregando and anim and anim.has_animation("drops/Walk_Carry"):
		correndo = false
		if plano > 0.15:
			_tocar("Walk_Carry")
			ritmo(clampf(plano / passo_anda, 0.6, 1.4))
		else:
			_tocar("Carry_Idle" if anim.has_animation("drops/Carry_Idle") else "Walk_Carry")
			ritmo(1.0)
	elif dancando:
		_tocar("danca")
	elif arvore and not _metros.is_empty():
		_andar_captura(dt, plano)
	elif arvore:
		# mistura contínua parado -> andar -> trotar -> correr pela velocidade de verdade
		# (17/12 noite) a velocidade de andar (1,35 m/s) caía entre "andar" e "trotar" na mistura: o boneco andava
		# com meio passo de trote e o pé patinava. Agora a velocidade de verdade é convertida pro ponto certo da
		# mistura (andando = 100% andar, correndo = 100% trote) e o ritmo da perna acompanha o chão.
		var alvo_bp := _ponto_mistura(plano)
		var bp := float(arvore.get("parameters/loco/blend_position"))
		bp = lerpf(bp, alvo_bp, 1.0 - exp(-dt * 10.0))
		arvore.set("parameters/loco/blend_position", bp)
		if not (atual in LOCO):
			arvore.set("parameters/tr/transition_request", "loco")
		atual = "corre" if plano > 2.6 else ("anda" if plano > 0.15 else "parado")
		ritmo(clampf(plano / bp, 0.9, 1.4) if bp > 0.4 else 1.0)
	else:
		_tocar("corre" if plano > 2.6 else ("anda" if plano > 0.3 else "parado"))
		# ritmo da perna = velocidade de verdade (pé não patina nem fica frenético)
		if anim and atual == "anda":
			anim.speed_scale = clampf(plano / passo_anda, 0.6, 1.5)
		elif anim and atual == "corre":
			anim.speed_scale = clampf(plano / passo_corre, 0.85, 1.4)
		elif anim:
			anim.speed_scale = 1.0


## velocidade de verdade (m/s) -> ponto da mistura parado/andar/trotar: o passo da animação casa com o chão
func _ponto_mistura(v: float) -> float:
	if v <= vel_anda:
		return v / maxf(vel_anda, 0.01) * passo_anda
	if v <= CORRE:
		return lerpf(passo_anda, passo_corre, (v - vel_anda) / maxf(CORRE - vel_anda, 0.01))
	return passo_corre * v / CORRE
