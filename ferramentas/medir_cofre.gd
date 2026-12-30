extends SceneTree
## (29/12) mede quais carros vêm sem motor embaixo do capô e grava no carros.json ("cofre_vazio"), pro jogo não medir rodando.
## Rodar quando entrar carro novo:  godot --headless --path . --script ferramentas/medir_cofre.gd
func _process(_d: float) -> bool:
	var D: Node = root.get_node("Dados")
	var motor: GDScript = load("res://scripts/motor_generico.gd")
	var txt := FileAccess.get_file_as_string("res://carros.json")
	for c in D.carros:
		c.erase("cofre_vazio")
		var cv = load("res://scripts/carro_visual.gd").new()
		cv.enfeite = true
		root.add_child(cv)
		cv.montar(c, (c["padrao"] as Dictionary).duplicate(true), true)
		if cv.pecas.has("PCA"):
			var vazio: bool = motor.cofre_vazio(cv.modelo, cv.pecas["PCA"])
			print("cofre ", c["id"], " ", vazio)
			var chave := "\"id\": \"%s\"," % c["id"]
			assert(txt.count(chave) == 1)
			var i := txt.find(chave)
			var velho := RegEx.create_from_string("^\\s*\"cofre_vazio\": (true|false),").search(txt.substr(i + chave.length(), 40))
			if velho:
				txt = txt.left(i + chave.length()) + txt.substr(i + chave.length() + velho.get_string().length())
			txt = txt.insert(i + chave.length(), " \"cofre_vazio\": %s," % ("true" if vazio else "false"))
		cv.free()
	var f := FileAccess.open("res://carros.json", FileAccess.WRITE)
	f.store_string(txt)
	f.close()
	quit()
	return true
