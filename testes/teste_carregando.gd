extends Node
## teste: garagem -> rolê pela tela de carregamento, conta quadros e tempo
var _f := 0
var _t0 := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_trocar.call_deferred()


func _trocar() -> void:
	# o teste fica pendurado na raiz (não é apagado quando a cena muda); a garagem vira a cena atual
	var raiz := get_tree().root
	var g: Node = load("res://cenas/garagem.tscn").instantiate()
	raiz.add_child(g)
	get_tree().current_scene = g

func _process(_dt: float) -> void:
	_f += 1
	if _f == 60:
		print("tc carregando visivel no inicio? ", Carregando.ativo())
		_t0 = Time.get_ticks_msec()
		Carregando.ir("res://cenas/main.tscn")
	if _f > 60 and _f % 20 == 0:
		var c := get_tree().current_scene
		print("tc quadro ", _f, " cena ", c.scene_file_path if c else "-", " tela ", Carregando.ativo(), " barra ", snappedf(Carregando._barra.value, 0.01), " ms ", Time.get_ticks_msec() - _t0)
	if _f == 400:
		get_tree().quit()
