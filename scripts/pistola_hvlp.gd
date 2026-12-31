class_name PistolaHVLP
## PISTOLA DE PINTURA. (30/12) modelo novo, feito pelo dono no Meshy e preparado em ferramentas/pistola_meshy.py: saíram os
## escritos de marca, entrou o logo da Drops Garage na caneca e DROPS no cabo. O gatilho aperta por deformação ("aperto").
## Eixos iguais aos da Ferramenta: bico pra frente (+Y), caneca pra cima (+Z), punho pra baixo (−Z). Unidade: metro.

const MODELO := "res://modelos/pecas/pistola.glb"
const EIXO_Z := 0.063         # altura do bico acima da palma
const BICO_Y := 0.115         # ponta do bico (de onde sai a névoa)


static func criar(cor: Color) -> Node3D:
	var r := Node3D.new()
	r.name = "pistola_hvlp"
	var mod: Node3D = (load(MODELO) as PackedScene).instantiate()
	mod.name = "modelo"
	r.add_child(mod)
	var fita := mod.find_child("tinta_caneca", true, false) as MeshInstance3D   # fita na caneca com a cor da tinta que está dentro
	if fita:
		var t := StandardMaterial3D.new()
		t.albedo_color = cor
		t.roughness = 0.3
		fita.material_override = t
	var punho := Node3D.new()          # onde a mão pega
	punho.name = "punho"
	punho.position = Vector3(0, 0.008, 0.022)
	r.add_child(punho)
	for mi in r.find_children("*", "GeometryInstance3D", true, false):
		(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return r


## quanto o gatilho está apertado: 0 = solto, 1 = até o fim
static func apertar(pistola: Node3D, quanto: float) -> void:
	var c := pistola.find_child("corpo", true, false) as MeshInstance3D
	if c and c.get_blend_shape_count() > 0:
		c.set_blend_shape_value(0, quanto)
