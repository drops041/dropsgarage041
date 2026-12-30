extends Node3D
## (30/12) SOMBRA LEVE DENTRO DA OFICINA. O Godot só refaz a sombra de uma lâmpada quando alguma coisa se mexe perto dela. O
## boneco respira e o carro parado treme um tiquinho na física: por causa dos dois, as 5 lâmpadas com sombra refaziam a
## oficina inteira todo quadro (medido no PC do dono: 65 -> 87 fps sem isso). Aqui, no térreo da Drops:
##   - carro parado sem ninguém dirigindo: fica PRESO (não treme) e com a sombra de verdade, que só é refeita se algo mexer nele;
##   - com alguém no volante, ou com a música do jogo tocando (a lataria pula no grave e refaria a sombra todo quadro: 72 fps): fica só com a sombra de contato que já tinha embaixo dele;
##   - o boneco ganha uma sombra macia no chão, puxada pro lado contrário da lâmpada mais perto.
## Lá fora, no segundo andar e com o carro levantado, tudo volta a fazer sombra de verdade.
const LAMPADAS := [Vector3(1.6, 3.9, 16.8), Vector3(0.5, 3.9, 25.8), Vector3(6.4, 3.9, 18.0)]     # as do salão com sombra (mapa_cic.gd)
const SO := GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
const OFF := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

var m: Node
var mancha: MeshInstance3D
var _t := 0.0
var _boneco := false
var _carro := false
var _puxa := Vector3.ZERO
var _preso := 0                # o carro que foi preso aqui (0 = nenhum)
var _quieto := 0.0             # há quanto tempo ele está parado
var _onde := Vector3.ZERO      # e onde


func iniciar(main: Node) -> void:
	m = main
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var tx := GradientTexture2D.new()
	tx.gradient = g
	tx.width = 64
	tx.height = 64
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(0.5, 0.5)
	tx.fill_to = Vector2(0.5, 0.0)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.albedo_color = Color(0, 0, 0, 0.62)
	mt.albedo_texture = tx
	mt.render_priority = -1
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.orientation = PlaneMesh.FACE_Y
	mancha = MeshInstance3D.new()
	mancha.mesh = q
	mancha.material_override = mt
	mancha.cast_shadow = OFF
	mancha.visible = false
	add_child(mancha)


func _no_terreo(p: Vector3) -> bool:
	var c: Vector3 = m.mapa.drops_local(p)
	return c.x > -5.8 and c.x < 8.8 and c.z > 6.0 and c.z < 29.2 and c.y > -0.5 and c.y < 1.2


func _process(dt: float) -> void:
	if m == null or m.mapa == null or m.mapa.drops == null or not is_instance_valid(m.pessoa) or not is_instance_valid(m.carro):
		return
	_t -= dt
	if _t <= 0.0:
		_t = 0.4
		_boneco = _trocar(m.pessoa, _vale() and _no_terreo(m.pessoa.global_position), _boneco)
		_carro = _trocar(m.carro, _vale() and (not m.pe or Dados.musica.playing) and m.elev_y < 0.05 and _no_terreo(m.carro.global_position), _carro)
	mancha.visible = _boneco and m.pe and m.pessoa.is_visible_in_tree()
	if mancha.visible:
		_por_mancha(dt)


func _vale() -> bool:
	return Dados.grafico_alto() and not Dados.celular() and not OS.has_environment("DROPS_SEM_ALIVIO")


## prende o carro parado no térreo quando ninguém está dirigindo e solta assim que alguém entra ou usa um elevador
func _physics_process(dt: float) -> void:
	if m == null or m.mapa == null or m.mapa.drops == null or m.oficina == null or not is_instance_valid(m.carro):
		return
	var of: Node = m.oficina
	var c: VehicleBody3D = m.carro
	if _preso != 0 and (_preso != c.get_instance_id() or not c.freeze):      # trocou de carro, ou alguém já soltou
		_preso = 0
	if of.dina.ativo or of.elev.ativo or of.elev.levando():      # o rolo e o elevador de carro prendem e soltam sozinhos
		_preso = 0
		_quieto = 0.0
		return
	var pode: bool = _vale() and m.pe and not m.motorista.ocupado() and not of.carro_alto and of.subindo == 0 and _no_terreo(c.global_position)
	if _preso != 0:
		if not pode:
			m.soltar_carro()
			_preso = 0
			_quieto = 0.0
		return
	# parado = não saiu do lugar (a velocidade não serve: mesmo quieto o Godot marca 0,10 m/s, o puxão da gravidade daquele passo)
	if not pode or c.freeze or c.global_position.distance_to(_onde) > 0.01 or not m.rodas.all(func(w): return w.is_in_contact()):
		_onde = c.global_position
		_quieto = 0.0
		return
	_quieto += dt
	if _quieto > 0.5:
		m.prender_carro()
		_preso = c.get_instance_id()


func _trocar(n: Node, tira: bool, tirado: bool) -> bool:
	if tira or tirado:                       # (repassa enquanto está tirado: peça e roda nova também entram)
		for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
			if tira:
				tirar(g)
			else:
				devolver(g)
	return tira


static func tirar(g: GeometryInstance3D) -> void:
	if g.cast_shadow == OFF or not g.visible:
		return
	g.set_meta("sombra_era", g.cast_shadow)
	if g.cast_shadow == SO:
		g.visible = false                    # malha que só existe pra sombra: some (desligar a sombra faria ela aparecer)
	else:
		g.cast_shadow = OFF


static func devolver(g: GeometryInstance3D) -> void:
	if not g.has_meta("sombra_era"):
		return
	var era: int = g.get_meta("sombra_era")
	g.remove_meta("sombra_era")
	if era == SO:
		g.visible = true
	elif g.cast_shadow == OFF:
		g.cast_shadow = era as GeometryInstance3D.ShadowCastingSetting


func _por_mancha(dt: float) -> void:
	var p: Vector3 = m.pessoa.lisa()
	var c: Vector3 = m.mapa.drops_local(p)
	var melhor := Vector3.ZERO
	var d := INF
	for l: Vector3 in LAMPADAS:
		var v := Vector3(c.x - l.x, 0, c.z - l.z)
		if v.length() < d:
			d = v.length()
			melhor = v
	var quer: Vector3 = (m.mapa.drops_xf.basis * melhor).normalized() * clampf(d * 0.28, 0.0, 0.9)
	_puxa = _puxa.lerp(quer, 1.0 - exp(-dt * 4.0))       # trocou de lâmpada: a sombra gira macio
	var dir := _puxa.normalized() if _puxa.length() > 0.02 else Vector3.BACK
	mancha.global_transform = Transform3D(Basis(Vector3.UP.cross(dir) * 0.85, Vector3.UP, dir * (0.85 + _puxa.length())), p + _puxa * 0.45 + Vector3.UP * 0.014)
