class_name Dedos extends Node
## (28/12) CELULAR: o Godot só deixa o PRIMEIRO dedo apertar botão comum. Andando com o polegar no direcional, os outros
## botões (ENTRAR NO CARRO, PEGAR...) não respondiam. Aqui o segundo dedo também aperta: procura o botão embaixo dele.

var _primeiro := -1


func _input(e: InputEvent) -> void:
	if not (e is InputEventScreenTouch):
		return
	if not e.pressed:
		if e.index == _primeiro:
			_primeiro = -1
		return
	if _primeiro < 0:
		_primeiro = e.index
		return
	var alvo: BaseButton = null
	for n in get_tree().root.find_children("*", "BaseButton", true, false):
		var b := n as BaseButton
		if b.is_visible_in_tree() and not b.disabled and b.mouse_filter != Control.MOUSE_FILTER_IGNORE and b.get_global_rect().has_point(e.position):
			alvo = b
	if alvo:
		if alvo.toggle_mode:
			alvo.button_pressed = not alvo.button_pressed
		alvo.pressed.emit()
		get_viewport().set_input_as_handled()
