class_name BracoPintor
## (20/12) BRAÇO DO PINTOR na primeira pessoa: antes só aparecia a pistola solta na frente da câmera.
## Agora tem a mão de luva nitrílica preta segurando o punho (dois dedos no gatilho, que puxam quando pinta)
## e o antebraço com a manga do moletom saindo do canto da tela.
## Também a ESCADINHA (plataforma de pintor com rodinhas) pra alcançar o teto e o capô.
## Tudo feito em código, sem arquivo de modelo. Unidade: metro.

const LUVA := Color(0.045, 0.045, 0.05)
const MANGA := Color(0.17, 0.2, 0.14)        # moletom verde-escuro
const PUNHO_MANGA := Color(0.1, 0.11, 0.09)  # punho de ribana


static func _mat(c: Color, aspereza := 0.6, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = aspereza
	m.metallic = metal
	return m


## segmento de capsula entre dois pontos (no espaço do pai)
static func _osso(pai: Node3D, a: Vector3, b: Vector3, raio: float, mat: Material) -> MeshInstance3D:
	var cap := CapsuleMesh.new()
	cap.radius = raio
	cap.height = maxf(a.distance_to(b) + raio * 2.0, raio * 2.01)
	cap.radial_segments = 12
	cap.rings = 4
	var mi := MeshInstance3D.new()
	mi.mesh = cap
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	mi.transform = Transform3D(Basis(x, y, x.cross(y)).orthonormalized(), (a + b) / 2.0)
	return mi


## dedo dobrado: lista de pontos (juntas) ligados por cápsulas que afinam
static func _dedo(pai: Node3D, pts: Array, raio: float, mat: Material) -> void:
	for i in pts.size() - 1:
		_osso(pai, pts[i], pts[i + 1], raio * (1.0 - 0.1 * i), mat)
		if i > 0:
			_bola(pai, raio * (1.0 - 0.1 * i) * 1.02, pts[i], mat)   # junta arredondada (sem emenda aparecendo)


static func _bola(pai: Node3D, raio: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = raio
	s.height = raio * 2.0
	s.radial_segments = 12
	s.rings = 6
	var mi := MeshInstance3D.new()
	mi.mesh = s
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mi


## mão de luva no punho da PistolaHVLP. 'punho' = nó "punho" da pistola (eixo dele: −Z = pra baixo no cabo,
## +Y = frente do cabo). Devolve [nó dos dedos do gatilho (gira pra puxar), marcador do pulso].
static func mao(punho: Node3D) -> Array:
	var luva := _mat(LUVA, 0.35)                   # nitrílica: meio brilhante
	var m := Node3D.new()
	m.name = "mao_luva"
	punho.add_child(m)
	# a Ferramenta espelha a pistola da mão direita (escala X −1): desespelha pra mão ficar do lado certo
	m.scale = Vector3(-1, 1, 1)
	# (corte do cabo: meia-largura X 0,010 · meia-profundidade Y 0,0145 · vai de Z +0,009 a −0,109; frente = +Y)
	# palma e costas da mão: encostadas do lado de fora (+X) e atrás do cabo (−Y)
	var palma := _bola(m, 0.04, Vector3(0.024, -0.014, -0.052), luva)
	palma.scale = Vector3(0.48, 0.72, 1.2)
	var dorso := _bola(m, 0.036, Vector3(0.03, -0.02, -0.05), luva)
	dorso.scale = Vector3(0.55, 0.85, 1.2)
	# anelar e mindinho abraçam o cabo pela frente, do lado de fora pro de dentro
	for k in 2:
		var z := -0.068 - k * 0.021
		var r := 0.0085 - k * 0.0011
		_dedo(m, [Vector3(0.022, 0.01, z), Vector3(0.015, 0.026, z), Vector3(-0.003, 0.027, z - 0.002),
			Vector3(-0.016, 0.014, z - 0.004)], r, luva)
	# indicador e médio no gatilho de dois dedos (na frente do cabo, mais pra cima): giram juntos com ele
	var gat := Node3D.new()
	gat.name = "dedos_gatilho"
	gat.position = Vector3(0.021, 0.012, -0.016)   # junta dos nós dos dedos (o pivô do aperto)
	m.add_child(gat)
	for k in 2:
		var z := 0.01 - k * 0.022
		_dedo(gat, [Vector3(0.0, 0.0, z), Vector3(-0.004, 0.022, z), Vector3(-0.016, 0.038, z - 0.003),
			Vector3(-0.03, 0.035, z - 0.006)], 0.0086, luva)
	# polegar: sai da base da palma, passa por trás/em cima do cabo e desce do lado de dentro
	_dedo(m, [Vector3(0.026, -0.03, -0.022), Vector3(0.01, -0.03, 0.0), Vector3(-0.01, -0.022, -0.002),
		Vector3(-0.019, -0.008, -0.014)], 0.0098, luva)
	# pulso (a manga liga aqui): atrás e um pouco abaixo da mão
	var pulso := Node3D.new()
	pulso.name = "pulso"
	pulso.position = Vector3(0.026, -0.06, -0.078)
	m.add_child(pulso)
	_osso(m, Vector3(0.028, -0.03, -0.062), pulso.position, 0.027, luva)
	return [gat, pulso]


## antebraço: cano da luva + punho de ribana + manga do moletom. Comprimento ao longo de −Y a partir do pulso
## (o pintura_mao coloca a ponta no pulso e aponta pro ombro, fora da tela).
static func antebraco() -> Node3D:
	var a := Node3D.new()
	a.name = "antebraco"
	var luva := _mat(LUVA, 0.35)
	var ribana := _mat(PUNHO_MANGA, 0.95)
	var manga := _mat(MANGA, 0.92)
	var p := [[0.0, 0.03, 0.029, luva], [0.03, 0.075, 0.031, luva], [0.075, 0.13, 0.043, ribana],
		[0.13, 1.3, 0.052, manga]]
	for s in p:
		var cil := CylinderMesh.new()
		cil.top_radius = float(s[2])
		cil.bottom_radius = float(s[2]) * (1.12 if s[3] == manga else 1.02)
		cil.height = float(s[1]) - float(s[0])
		cil.radial_segments = 16
		var mi := MeshInstance3D.new()
		mi.mesh = cil
		mi.material_override = s[3]
		mi.position = Vector3(0, -(float(s[0]) + float(s[1])) / 2.0, 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		a.add_child(mi)
	# dobras da manga (anéis um pouco mais largos)
	for k in 3:
		var t := TorusMesh.new()
		t.inner_radius = 0.05
		t.outer_radius = 0.062
		t.rings = 16
		t.ring_segments = 8
		var mi := MeshInstance3D.new()
		mi.mesh = t
		mi.material_override = manga
		mi.position = Vector3(0, -0.17 - k * 0.07, 0)
		mi.scale = Vector3(1.0, 0.6, 1.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		a.add_child(mi)
	return a


## banco de pintor (plataforma de alumínio): 1,2 m de comprimento pra andar em cima, um degrau na frente (+Z) e
## piso antiderrapante com beirada amarela. Origem no chão, no meio da plataforma. Quem usa: BancoPintor.
const ALTURA := 0.45
const COMPRIMENTO := 1.2

static func plataforma() -> Node3D:
	var p := Node3D.new()
	p.name = "banco"
	var alu := _mat(Color(0.72, 0.73, 0.75), 0.38, 0.9)
	var piso := _mat(Color(0.16, 0.16, 0.17), 0.95)
	var amarelo := _mat(Color(0.93, 0.68, 0.06), 0.6)
	var preto := _mat(Color(0.04, 0.04, 0.04), 0.85)
	var cx := func(tam: Vector3, pos: Vector3, mat: Material, giro := Vector3.ZERO) -> void:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = tam
		mi.mesh = b
		mi.material_override = mat
		mi.position = pos
		mi.rotation = giro
		p.add_child(mi)
	var c := COMPRIMENTO
	# [altura do piso, z do meio, profundidade] da plataforma e do degrau
	for q in [[ALTURA, 0.0, 0.42], [ALTURA * 0.5, 0.34, 0.24]]:
		var y: float = q[0]
		var z: float = q[1]
		var f: float = q[2]
		cx.call(Vector3(c, 0.045, f), Vector3(0, y - 0.026, z), alu)                      # quadro
		cx.call(Vector3(c - 0.05, 0.004, f - 0.05), Vector3(0, y - 0.002, z), piso)      # borracha
		for k in int((f - 0.07) / 0.035):                                                # frisos antiderrapantes
			cx.call(Vector3(c - 0.08, 0.003, 0.012), Vector3(0, y + 0.001, z - f / 2.0 + 0.05 + k * 0.035), piso)
		for s in [-1.0, 1.0]:
			cx.call(Vector3(c, 0.006, 0.022), Vector3(0, y - 0.001, z + s * (f / 2.0 - 0.011)), amarelo)
	for sx in [-1.0, 1.0]:
		var x: float = sx * (c / 2.0 - 0.05)
		cx.call(Vector3(0.035, ALTURA - 0.05, 0.035), Vector3(x, ALTURA / 2.0 - 0.01, -0.18), alu)
		cx.call(Vector3(0.035, ALTURA - 0.05, 0.035), Vector3(x, ALTURA / 2.0 - 0.01, 0.18), alu)
		cx.call(Vector3(0.035, ALTURA * 0.5 - 0.05, 0.035), Vector3(x, ALTURA * 0.25 - 0.01, 0.43), alu)
		cx.call(Vector3(0.028, 0.028, 0.62), Vector3(x, 0.09, 0.125), alu)               # travessa de lado
		cx.call(Vector3(0.022, 0.022, 0.46), Vector3(x, 0.265, 0.0), alu, Vector3(0.85, 0, 0))   # mão-francesa
		for z in [-0.18, 0.18, 0.43]:
			cx.call(Vector3(0.05, 0.02, 0.05), Vector3(x, 0.01, z), preto)               # sapata de borracha
	cx.call(Vector3(c - 0.1, 0.028, 0.028), Vector3(0, 0.12, -0.18), alu)
	return p
