extends SceneTree
## (19/12) gera as animações do avatar do Avaturn (esqueleto Mixamo) a partir do kit UAL do jogo e salva em
## Pessoa.AVATURN_ANIMS. Uso: godot --headless --path . --script res://ferramentas/avatar_anims.gd
## Também junta as animações que vieram do Avaturn (parado/andar/correr/dança), se existirem, com o prefixo "av_".

func _initialize() -> void:
	var mod: Node3D = load("res://modelos/personagens/avaturn/drops.glb").instantiate()
	root.add_child(mod)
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
	for apelido in Pessoa.UAL_NOMES:
		if lib.has_animation(Pessoa.UAL_NOMES[apelido]):
			lib.add_animation(apelido, lib.get_animation(Pessoa.UAL_NOMES[apelido]))
	var err := ResourceSaver.save(lib, Pessoa.AVATURN_ANIMS, ResourceSaver.FLAG_COMPRESS)
	print("avatar: salvo ", Pessoa.AVATURN_ANIMS, " err=", err)
	quit()
