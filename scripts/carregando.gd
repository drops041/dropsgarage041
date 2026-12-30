extends CanvasLayer
## TELA DE CARREGAMENTO (autoload "Carregando").
## Cobre a tela com o logo da Drops e uma barra enquanto o jogo abre, troca de tela (garagem <-> rolê <-> história)
## ou monta um carro pesado. Assim o jogo não parece travado: a tela aparece ANTES do trabalho pesado começar.
##   Carregando.ir("res://cenas/main.tscn")           -> troca de cena com a tela na frente
##   Carregando.durante(func(): ..., "Trocando carro") -> cobre a tela enquanto roda algo pesado

const LOGO := "res://imagens/logo_drops_limpa.png"
const DICAS := [
	"Dica: na oficina, aperte Z pra desfazer a última demão de tinta.",
	"Dica: escolha a cor no misturador antes de pegar a pistola.",
	"Dica: pinte de 15 a 30 cm da lataria: perto demais escorre, longe demais fica fina.",
	"Dica: Q agacha pra pintar a parte de baixo das portas e a saia.",
	"Dica: R gira o leque da pistola (em pé ou deitado).",
	"Dica: F11 ou Alt+Enter liga e desliga a tela cheia.",
	"Dica: na garagem dá pra abrir portas, capô e tampa pra ver por dentro.",
]

var _fundo: ColorRect
var _logo: TextureRect
var _texto: Label
var _dica: Label
var _barra: ProgressBar
var _caminho := ""
var _ocupado := false
var _mostrado := 0.0           # barra mostrada (anda suave até o progresso de verdade)
var _alvo := 0.0
var _giro := 0.0
var _tw: Tween
var _vez := 0                  # cada vez que a tela aparece ganha um número; só a última pode sumir


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_montar()
	# abrindo o jogo: a primeira cena já está sendo montada; a tela some depois que ela desenhar uns quadros
	_mostrar("Abrindo a oficina")
	_alvo = 1.0
	_soltar_depois.call_deferred(4)


func _montar() -> void:
	_fundo = ColorRect.new()
	_fundo.color = Color(0.05, 0.05, 0.055)
	_fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fundo.mouse_filter = Control.MOUSE_FILTER_STOP   # não deixa clicar no que está atrás
	add_child(_fundo)
	var caixa := VBoxContainer.new()
	caixa.set_anchors_preset(Control.PRESET_CENTER)
	caixa.grow_horizontal = Control.GROW_DIRECTION_BOTH
	caixa.grow_vertical = Control.GROW_DIRECTION_BOTH
	caixa.alignment = BoxContainer.ALIGNMENT_CENTER
	caixa.add_theme_constant_override("separation", 18)
	_fundo.add_child(caixa)
	_logo = TextureRect.new()
	if ResourceLoader.exists(LOGO):
		_logo.texture = load(LOGO)
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.custom_minimum_size = Vector2(420, 236)
	caixa.add_child(_logo)
	_texto = Label.new()
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto.add_theme_font_size_override("font_size", 26)
	_texto.add_theme_color_override("font_color", Color("#ffd23f"))
	caixa.add_child(_texto)
	_barra = ProgressBar.new()
	_barra.custom_minimum_size = Vector2(460, 14)
	_barra.show_percentage = false
	_barra.min_value = 0.0
	_barra.max_value = 1.0
	var fundo_b := StyleBoxFlat.new()
	fundo_b.bg_color = Color(1, 1, 1, 0.08)
	fundo_b.set_corner_radius_all(7)
	var cheio := StyleBoxFlat.new()
	cheio.bg_color = Color("#ffd23f")
	cheio.set_corner_radius_all(7)
	_barra.add_theme_stylebox_override("background", fundo_b)
	_barra.add_theme_stylebox_override("fill", cheio)
	caixa.add_child(_barra)
	_dica = Label.new()
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica.add_theme_font_size_override("font_size", 16)
	_dica.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	caixa.add_child(_dica)
	_fundo.visible = false


func _mostrar(texto: String) -> void:
	_vez += 1
	_texto.text = texto + "..."
	var ds := DICAS.filter(func(d: String): return not (Dados.celular() and (d.contains("F11") or d.contains("Dica: R "))))
	_dica.text = Dados.sem_tecla(ds[randi() % ds.size()])
	_mostrado = 0.0
	_alvo = 0.05
	_barra.value = 0.0
	if _tw:
		_tw.kill()
	_fundo.modulate.a = 1.0
	_fundo.visible = true


func ativo() -> bool:
	return _fundo.visible


## troca de cena com a tela de carregamento na frente
func ir(caminho: String, texto := "Carregando") -> void:
	if _ocupado:
		return
	_ocupado = true
	_caminho = caminho
	_mostrar(texto)
	_alvo = 0.35
	await _quadros(6)   # garante que a tela de carregamento já apareceu (e a barra andou um pouco)
	# (carregar em outra thread travava o Godot com os modelos .glb, então a cena nova é montada aqui mesmo:
	#  a tela fica parada uns segundos, mas com o logo e "Carregando" na frente em vez da tela congelada)
	_mostrado = 0.7
	_alvo = 0.7
	_barra.value = 0.7
	_texto.text = "Montando o mapa..." if caminho.ends_with("main.tscn") else texto + "..."
	await _quadros(2)
	get_tree().change_scene_to_file(caminho)
	await get_tree().process_frame
	if caminho.ends_with("main.tscn"):      # (30/12) o que travava na rua é preparado aqui, com a tela na frente (scripts/aquecer.gd)
		await _quadros(2)
		var cena := get_tree().current_scene
		if cena and cena.scene_file_path == caminho:
			await load("res://scripts/aquecer.gd").preparar(cena, self)
	_ocupado = false
	_alvo = 1.0
	_soltar_depois(5)


## a barra e o texto durante um carregamento comprido
func andar(texto: String, quanto: float) -> void:
	_texto.text = texto + "..."
	_alvo = quanto
	_mostrado = quanto


## cobre a tela enquanto roda algo pesado no meio do jogo (ex.: trocar de carro)
func durante(trabalho: Callable, texto := "Carregando") -> void:
	if _ocupado:
		trabalho.call()
		return
	_ocupado = true
	_mostrar(texto)
	_alvo = 0.6
	await _quadros(2)
	trabalho.call()
	_alvo = 1.0
	_ocupado = false
	_soltar_depois(3)


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## espera a cena nova desenhar alguns quadros (sombras e materiais compilando) e some suave
func _soltar_depois(n: int) -> void:
	var vez := _vez
	await _quadros(n)
	if _ocupado or vez != _vez:
		return
	_tw = create_tween()
	_tw.tween_property(_fundo, "modulate:a", 0.0, 0.35)
	_tw.tween_callback(func():
		if not _ocupado:
			_fundo.visible = false
			_fundo.modulate.a = 1.0)


func _process(dt: float) -> void:
	if not _fundo.visible:
		return
	_mostrado = move_toward(_mostrado, _alvo, dt * 0.9)
	_barra.value = _mostrado
	_giro += dt
	_logo.modulate.a = 0.85 + 0.15 * sin(_giro * 3.0)   # "respira": mostra que não travou
