extends Node
## (19/12) gera as animações do avatar do Avaturn (esqueleto Mixamo) a partir do kit UAL do jogo e salva em
## Pessoa.AVATURN_ANIMS. Uso: godot --headless --path . res://ferramentas/avatar_anims.tscn
## Também junta as animações que vieram do Avaturn (parado/andar/correr/dança), se existirem, com o prefixo "av_".

func _ready() -> void:
	var mod: Node3D = load("res://modelos/personagens/avaturn/drops.glb").instantiate()
	add_child(mod)
	var esq := mod.find_child("Skeleton3D", true, false) as Skeleton3D
	var t0 := Time.get_ticks_msec()
	var lib := Pessoa.retarget_ual(esq, mod)
	print("avatar: ", lib.get_animation_list().size(), " animações em ", Time.get_ticks_msec() - t0, " ms")
	# danças/andar do próprio Avaturn (mesmo esqueleto: só aponta a trilha pro esqueleto daqui)
	var caminho := str(mod.get_path_to(esq))
	for par in [["drops_danca", "av_danca"], ["anim_a", "av_a"], ["anim_b", "av_b"], ["anim_d", "av_d"]]:
		var arq := "res://modelos/personagens/avaturn/%s.glb" % par[0]
		if not ResourceLoader.exists(arq):
			continue
		var cena: Node = load(arq).instantiate()
		var ap := cena.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap and ap.get_animation_list().size() > 0:
			var a: Animation = ap.get_animation(ap.get_animation_list()[0]).duplicate(true)
			for t in a.get_track_count():
				var pth := str(a.track_get_path(t))
				var i := pth.find(":")
				if i >= 0:
					a.track_set_path(t, NodePath(caminho + pth.substr(i)))
			a.loop_mode = Animation.LOOP_LINEAR
			lib.add_animation(par[1], a)
		cena.free()
	_captura(lib, esq, mod)
	for apelido in {"parado": "Idle", "anda": "Walk", "corre": "Sprint", "danca": "Dance"}:
		var de: String = {"parado": "Idle", "anda": "Walk", "corre": "Sprint", "danca": "Dance"}[apelido]
		if lib.has_animation(de):
			lib.add_animation(apelido, lib.get_animation(de))
	var err := ResourceSaver.save(lib, Pessoa.AVATURN_ANIMS, ResourceSaver.FLAG_COMPRESS)
	print("avatar: salvo ", Pessoa.AVATURN_ANIMS, " err=", err)
	get_tree().quit()


## (23/12) parado, andar, trotar e correr vêm de captura de movimento de gente de verdade (CMU), no lugar das do kit
## (o parado do kit é pose de briga: perna aberta e punho fechado; o andar é curto e o trote é dobrado pra frente)
func _captura(lib: AnimationLibrary, esq: Skeleton3D, mod: Node3D) -> void:
	var MA := preload("res://ferramentas/mocap_avatar.gd")
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://ferramentas/mocap_clipes.json"))
	var maos := lib.get_animation("Idle")
	var velho := {}
	for n in ["Walk_Carry", "Carry_Idle", "Mira_Idle", "Mira_Walk"]:
		velho[n] = lib.get_animation(n)
	var passo := {}
	for par in [["parado", "Idle"], ["parado_b", "Idle_b"], ["parado_c", "Idle_c"], ["anda", "Walk"], ["trote", "Jog_Fwd"], ["corre", "Sprint"]]:
		var a: Animation = MA.criar(esq, mod, c[par[0]], maos)
		if lib.has_animation(par[1]):
			lib.remove_animation(par[1])
		lib.add_animation(par[1], a)
		if float(c[par[0]]["vel"]) > 0.0:
			# velocidade (m/s) e metros por volta (2 passos), no boneco em escala 1
			var v := (float(a.get_meta("vel")) + float(a.get_meta("vel_captura"))) / 2.0
			passo[par[1]] = [v, v * a.length]
			lib.add_animation("Laco_" + par[1], MA.em_um_segundo(a))
		print("captura ", par[1], " ", snappedf(a.length, 0.01), " s ", passo.get(par[1], []))
	lib.set_meta("passo", passo)
	for par in [["Walk_Carry", "Walk"], ["Carry_Idle", "Idle"], ["Mira_Idle", "Idle"], ["Mira_Walk", "Walk"]]:
		var pose: Animation = velho[par[0]]
		lib.remove_animation(par[0])
		lib.add_animation(par[0], MA.com_bracos(lib.get_animation(par[1]), pose, 0.3 if pose.length > 0.3 else 0.0))
	for n in ["Interact", "PickUp_Table", "Idle_FoldArms", "Idle_TalkingPhone", "Idle_Talking"]:
		if lib.has_animation(n):
			var g: Animation = lib.get_animation(n)
			lib.remove_animation(n)
			lib.add_animation(n, MA.com_pernas(g, lib.get_animation("Idle")))
